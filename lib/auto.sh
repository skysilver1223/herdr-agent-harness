# herdr-harness: 자동 진행(run)과 교체 규칙.
# run은 상주하지 않는다. 사람 결정이 필요한 지점·시간 상한·더 진행할 것이 없을 때 끝난다.
# 각 단계는 별도 프로세스의 harness 명령으로 실행하므로 모든 게이트를 그대로 거친다.
# harness.sh가 source한다. 단독 실행하지 않는다.

RUN_LOG=""
RUN_SHOWN=0               # 마지막으로 화면에 줄을 낸 시각(epoch)
RUN_DONE=0                # 결과를 남겼는가 — 남기지 못하고 끝나면 비정상 종료로 기록한다
RUN_NAP=""                # 기다리는 중인 sleep의 pid
declare -gA RUN_LAST=()   # Task별 마지막으로 로그에 남긴 줄

# 로그 파일에 먼저 쓰고 화면(stdout)에도 낸다. 화면 쪽이 끊기면 PIPE trap(141)으로 멈추되 그때까지의 기록은 남는다.
run_log() { local l; l="$(date +%T) $*"; printf '%s\n' "$l" >>"$RUN_LOG"; printf '%s\n' "$l" 2>/dev/null; RUN_SHOWN=$(date +%s); }

# 하위 명령을 실행하고 결과 한 줄을 로그에 남긴다 → OUT·RC.
# 같은 Task의 직전 줄과 같으면(착수 대기 중 재시도, 실행 중 관측) 다시 남기지 않는다. 로그에는 바뀐 것만 남는다.
run_child() {
  local line
  if [[ "$1" == dispatch || ( "$1" == transition && ( "${3:-}" == active || "${3:-}" == reviewing ) ) ]] &&
    dispatch_suspended; then
    OUT="종료 준비 또는 실행 상한으로 신규 배정을 중지했습니다."
    RC=3
  else
    harness_child "$@"
  fi
  line="  $* → $( ((RC == 0)) && echo ok || echo "실패: $(last_line)")"
  if [[ "${RUN_LAST[${2:-_}]:-}" != "$line" ]]; then RUN_LAST[${2:-_}]="$line"; run_log "$line"; fi
  return "$RC"
}

# 바뀐 것 없이 기다릴 때 사람이 보는 화면에만 내는 요약 한 줄. 로그 파일에는 쓰지 않는다(로그를 따라 읽는 쪽을 깨우지 않게).
run_beat() {  # STARTED(epoch) 실행_중 착수_대기 보류 — 목록은 공백으로 구분
  local s="진행 중 ($(( ($(date +%s) - $1) / 60 ))분) — 실행 중: $2"
  [[ -z "$3" ]] || s+=" · 착수 대기: $3"
  [[ -z "$4" ]] || s+=" · 보류: $4"
  printf '%s %s\n' "$(date +%T)" "$s" 2>/dev/null
  RUN_SHOWN=$(date +%s)
}

# poll 대기. sleep을 백그라운드로 두고 기다린다 — 전경 sleep은 끝날 때까지 trap(중단 신호)을 미룬다.
run_nap() {
  [[ -z "${HARNESS_NO_SLEEP:-}" ]] || return 0
  sleep "$1" & RUN_NAP=$!
  wait "$RUN_NAP" || true
  RUN_NAP=""
}

# 프로세스를 다시 알아볼 정체: 부팅 ID + 시작 시각(/proc/PID/stat 22번째 칸). pid가 다시 쓰여도 달라진다.
# 읽을 수 없으면 빈 값, 좀비면 zombie(이미 끝났다).
run_proc_id() {  # PID
  local s b=""
  local -a f
  { read -r s <"/proc/$1/stat"; } 2>/dev/null || return 0
  read -r -a f <<<"${s##*) }"   # 명령 이름에 공백·괄호가 있어도 마지막 ')' 뒤부터 센다: f[0]=3번째 칸(state)
  [[ "${f[0]:-}" != Z ]] || { printf zombie; return 0; }
  { read -r b </proc/sys/kernel/random/boot_id; } 2>/dev/null || true
  printf '%s %s' "$b" "${f[19]:-}"
}

# run 잠금 상태 (run·status·upgrade·approve가 같은 기준으로 본다) → none | nopid | live:PID | dead
run_lock_state() {  # LOCK(.harness/runtime/run-<m>.lock)
  local p want got
  [[ -d "$1" ]] || { echo none; return 0; }
  p="$(cat "$1/pid" 2>/dev/null || true)"
  if [[ -z "$p" ]]; then echo nopid; return 0; fi
  if [[ ! "$p" =~ ^[1-9][0-9]*$ ]] || ! kill -0 "$p" 2>/dev/null; then echo dead; return 0; fi
  # 강제 종료(SIGKILL·WSL 재시작)로 남은 잠금의 pid를 다른 프로세스가 다시 쓸 수 있다. 잠글 때 적어 둔 정체와
  # 다르면 그 run이 아니다. 정체를 적지 않은 옛 잠금이나 지금 정체를 읽을 수 없으면 pid만 본다(두 run이 함께 돌지 않게).
  want="$(cat "$1/start" 2>/dev/null || true)"
  if [[ -n "$want" ]]; then
    got="$(run_proc_id "$p")"
    [[ -z "$got" || "$got" == "$want" ]] || { echo dead; return 0; }
  fi
  echo "live:$p"
}

# 잠금을 쥔 run이 살아 있으면 거절한다. pid가 죽은 잠금은 지나간다(잠글 때 회수한다).
run_lock_check() {  # LOCK MILESTONE
  local s
  s="$(run_lock_state "$1")"
  case "$s" in
    # 잠금 폴더를 만든 직후 pid를 쓰기 전일 수 있어 pid가 없으면 도는 중으로 본다(두 run이 함께 돌지 않게).
    nopid) die "$2 자동 진행 잠금($(rel "$1"))에 pid가 없습니다. 막 시작하는 run이 아니면(몇 초 뒤에도 그대로면) 그 폴더를 지운 뒤 다시 실행한다." ;;
    live:*) die "$2 자동 진행이 이미 실행 중입니다 (pid ${s#live:}). 새로 띄우지 말고 그 run을 확인한다: status · 로그 .harness/runtime/run-$2.log (그 pid가 run이 아니면(ps -p ${s#live:}) $(rel "$1") 폴더를 지운다)" ;;
  esac
}

# 중단 신호: 정리(run_exit)가 두 번째 신호에 끊기지 않게 먼저 막고 끝낸다.
run_stop() { trap '' INT TERM HUP PIPE; exit "$1"; }

# 결과를 남기지 못하고 끝나면(오류·중단) 로그와 결과 파일에도 남긴다. 로그를 따라 읽는 Orchestrator와 status가 끝난 것을 알게.
# 기록·정리를 먼저 하고 화면 알림은 마지막에 한다. 정리 중에는 신호나 끊긴 출력으로 멈추지 않는다.
run_exit() {  # RC MILESTONE LOCK
  local msg="" why
  set +e; trap - ERR; trap '' PIPE INT TERM HUP
  [[ -z "$RUN_NAP" ]] || kill "$RUN_NAP" 2>/dev/null || true
  if (( ! RUN_DONE )); then
    case "$1" in
      129|130|143) why="신호로 중단" ;;
      141) why="출력이 끊김" ;;
      *) why="오류 — 이 터미널(Pane)의 마지막 오류를 확인한다" ;;
    esac
    msg="$(date +%T) run $2 비정상 종료 (exit $1, $why) — 결과를 남기지 못했습니다"
    printf '%s\n' "$msg" >>"$RUN_LOG" 2>/dev/null || true
    printf '%s error\n' "$(now)" >"$ROOT/.harness/runtime/run-$2.result" 2>/dev/null || true
  fi
  rm -rf -- "$3"; rm -f -- ${TMP_FILES[@]+"${TMP_FILES[@]}"}
  [[ -z "$msg" ]] || printf '%s\n' "$msg" >&2 2>/dev/null || true
}

last_line() { { grep -v '^\[harness\]' <<<"$OUT" || true; } | { grep -v '^[[:space:]]*$' || true; } | tail -n 1; }

reviews_for_attempt() {  # TASK N → 그 attempt를 대상으로 dispatch된 Review 수
  local f c=0
  for f in "$ROOT"/.harness/reviews/"$1"-review-*.harness.md; do
    [[ -f "$f" ]] || continue
    [[ "$(rec_get "$f" '검토 대상')" != "attempt $2 "* ]] || c=$((c + 1))
  done
  printf '%s' "$c"
}

# --------------------------------------------------------------------------
# 교체 규칙 — project.yaml failover.<사유>가 auto일 때만 자동으로 교체한다. 기본은 ask
# (멈추고 사용자에게). 사람이 provider off로 표시한 Provider를 피하는 것은 이미 정해진 결정이라
# 묻지 않는다(자동 감지로 표시된 것은 failover.quota_exhausted 규칙을 따른다).
# 다른 회사 에이전트가 남지 않으면 review.fallback_level까지만 같은 회사 검토로 낮추고 기록한다.
# --------------------------------------------------------------------------

# 이 함수들은 failover가 if 안에서 불려 set -e가 꺼진 채로 돈다. die할 수 있는 판정은 먼저 변수로 받고
# 실패하면 1(사용자 판단)을 돌려준다 — 판정 실패를 통과로 삼키지 않는다.

# 같은 회사 검토가 허용되는지 따지고, 다른 모델이 필요하면 Reviewer 등급을 고른다.
# 결과: SP_LEVEL(새로 기록할 검토 수준, 이미 허용되면 빈 값), SP_TIER(바꿀 Reviewer 등급). 허용 안 되면 1.
plan_same_provider() {  # TASK ROLE PROVIDER
  local t="$1" role="$2" p="$3" tf fb req target wm rm tier m wt rt
  SP_LEVEL=""; SP_TIER=""
  tf="$(task_file "$t")" || return 1
  fb="$(fallback_level)" || return 1
  req="$(required_level "$t")" || return 1
  wt="$(task_tier "$tf" worker)" || return 1
  rt="$(task_tier "$tf" reviewer)" || return 1
  if (( $(level_rank "$req") <= 2 )); then target="$req"
  elif [[ "$fb" != none ]]; then target="$fb"
  else return 1; fi
  # 직접 지정 모델은 Provider마다 다르므로 Provider가 바뀌는 쪽은 등급 매핑 모델로 계산한다.
  if [[ "$role" == reviewer ]]; then
    wm="$(rec_get "$(att_record "$t" "$(last_attempt "$t")")" 모델)"
    rm="$(pget models "${p}_$rt")"
  else
    wm="$(pget models "${p}_$wt")"
    rm="$(task_model "$tf" reviewer "$p")" || return 1
  fi
  if [[ "$target" == cross_model && "$(actual_level "$p" "$wm" "$p" "$rm")" != cross_model ]]; then
    # 다른 모델임을 확인할 수 있어야 한다: Worker 모델을 모르면(Provider 기본값) cross_model은 성립하지 않는다.
    if [[ -n "$wm" && "$wm" != "Provider 기본값" ]]; then
      for tier in standard light premium; do
        m="$(pget models "${p}_$tier")"
        [[ -n "$m" && "$m" != "$wm" ]] || continue
        model_approved "$t" reviewer "$p" "$tier" "$m" || continue
        SP_TIER="$tier"; break
      done
    fi
    if [[ -z "$SP_TIER" ]]; then
      [[ "$fb" == same_model ]] || return 1
      target=same_model
    fi
  fi
  (( $(level_rank "$target") >= $(level_rank "$req") )) || SP_LEVEL="$target"
  return 0
}

# 교체 뒤 배정(Provider·등급·모델)이 계획 승인과 검토 수준을 만족하는지 바꾸기 전에 확인한다.
preflight_assignment() {  # TASK ROLE NEXT REVIEWER_TIER TARGET_LEVEL
  local t="$1" role="$2" next="$3" rtier="$4" target="$5" tf w r wt rt mw mr wm
  tf="$(task_file "$t")" || return 1
  if [[ "$role" == worker ]]; then w="$next"; r="$(yget "$tf" reviewer)" || return 1; else w="$(yget "$tf" primary_worker)" || return 1; r="$next"; fi
  if [[ "$role" == worker ]]; then
    wt="$(task_tier "$tf" worker)" || return 1
    mw="$(pget models "${w}_$wt")"           # 교체되는 쪽은 직접 지정 모델을 지우고 등급 매핑을 쓴다
    model_approved "$t" worker "$w" "$wt" "$mw" || return 1
    wm="$mw"
  else
    wm="$(rec_get "$(att_record "$t" "$(last_attempt "$t")")" 모델)"
  fi
  if [[ "$role" == reviewer || -n "$rtier" ]]; then
    if [[ -n "$rtier" ]]; then rt="$rtier"; else rt="$(task_tier "$tf" reviewer)" || return 1; fi
    mr="$(pget models "${r}_$rt")"
    model_approved "$t" reviewer "$r" "$rt" "$mr" || return 1
  else
    mr="$(task_model "$tf" reviewer "$r")" || return 1
  fi
  (( $(level_rank "$(actual_level "$w" "$wm" "$r" "$mr")") >= $(level_rank "$target") ))
}

failover() {  # TASK ROLE REASON DETAIL → 0 자동 처리함, 1 사용자 판단 필요
  local t="$1" role="$2" reason="$3" detail="$4" tf cur other next p k max n hand cwd rule note="" user_off=0 req
  ! dispatch_suspended || return 1
  tf="$(task_file "$t")" || return 1
  if [[ "$role" == worker ]]; then cur="$(yget "$tf" primary_worker)" || return 1; other="$(yget "$tf" reviewer)" || return 1
  else cur="$(yget "$tf" reviewer)" || return 1; other="$(yget "$tf" primary_worker)" || return 1; fi
  # 사람이 provider off로 표시한 Provider를 피하는 것은 이미 정해진 결정이라 묻지 않고, 교체 횟수에도 넣지 않는다.
  if [[ "$reason" == provider_off && "$(provider_off_source "$cur")" == user ]]; then user_off=1; fi
  if (( ! user_off )); then
    rule="$reason"; [[ "$rule" != provider_off ]] || rule=quota_exhausted
    [[ "$(pget failover "$rule" ask)" == auto ]] || return 1
    max="$(pnum failover max_per_task 1)" || return 1
    k="$(grep -l '^- 자동 교체: yes' "$ROOT"/.harness/handovers/"$t"-handover-*.md 2>/dev/null | wc -l)"
    (( k < max )) || return 1
  fi
  req="$(required_level "$t")" || return 1
  next=""
  for p in $(pget providers fallback_chain | tr -d '[],'); do
    if [[ "$p" != "$cur" && "$p" != "$other" ]] && is_provider "$p" && ! provider_off "$p"; then next="$p"; break; fi
  done
  SP_LEVEL=""; SP_TIER=""
  if [[ -n "$next" ]]; then
    preflight_assignment "$t" "$role" "$next" "" "$req" || return 1
  else
    { is_provider "$other" && ! provider_off "$other"; } || return 1
    plan_same_provider "$t" "$role" "$other" || return 1
    next="$other"
    preflight_assignment "$t" "$role" "$next" "$SP_TIER" "${SP_LEVEL:-$req}" || return 1
    note="다른 회사 에이전트가 없어 같은 회사 검토로 진행 (검토 수준 $(level_name "${SP_LEVEL:-$req}"))"
  fi
  ! dispatch_suspended || return 1
  harness_child close "$t" "$role" --force
  n=$(( $(last_n "$ROOT/.harness/handovers" "$t-handover-" .md) + 1 ))
  hand="$ROOT/.harness/handovers/$t-handover-$n.md"
  cwd="$(task_cwd "$t")"
  mkdir -p "$(dirname "$hand")"
  {
    printf '# Handover: %s-handover-%s (자동)\n\n- 자동 교체: %s\n- 일시: %s\n- 역할: %s\n- 사유: %s %s\n- 원작업자: %s → 대상: %s\n' \
      "$t" "$n" "$( ((user_off)) && echo 'no (사용자가 사용 불가로 표시한 Provider를 대체)' || echo yes)" \
      "$(now)" "$role" "$reason" "$detail" "$cur" "$next"
    [[ -z "$note" ]] || printf -- '- 검토: %s\n' "$note"
    printf '\n## 작업 공간 상태 (%s)\n\n```text\n%s\n```\n\n' "$cwd" "$(git -C "$cwd" status --short 2>/dev/null || true)"
    printf '## 다음 한 단계\n\n%s가 같은 작업 공간에서 이어서 수행한다. 직전 Harness 증빙과 보고서를 먼저 읽는다.\n' "$next"
  } >"$hand"
  if [[ "$role" == worker ]]; then
    if [[ "$(yget "$tf" status)" == active ]]; then
      harness_child transition "$t" handover_required; (( RC == 0 )) || return 1
    fi
    set_field "$tf" primary_worker "$next"
    [[ -z "$(yget "$tf" worker_model)" ]] || set_field "$tf" worker_model "''"   # 직접 지정 모델은 Provider마다 다르다
    harness_child transition "$t" ready; (( RC == 0 )) || return 1
  else
    set_field "$tf" reviewer "$next"
    [[ -z "$(yget "$tf" reviewer_model)" ]] || set_field "$tf" reviewer_model "''"
  fi
  if [[ -n "$SP_TIER" ]]; then
    upsert_field "$tf" reviewer_tier "$SP_TIER"
    [[ -z "$(yget "$tf" reviewer_model)" ]] || set_field "$tf" reviewer_model "''"
  fi
  [[ -z "$SP_LEVEL" ]] || record_level "$t" "$SP_LEVEL" "$req" \
    "다른 회사 에이전트를 쓸 수 없어 자동으로 낮춤: $reason $detail (원작업자 $cur)" "자동 (review.fallback_level)"
  commit_harness "$t 자동 교체 $cur → $next ($reason)"
  unset 'RUN_LAST[$t]'   # 상태를 run_child 밖에서 바꿨다 — 교체 뒤 다시 착수하는 줄도 새로 남긴다
  run_log "  자동 교체: $t $role $cur → $next ($reason)${note:+ — $note}"
  return 0
}

hold() {  # TASK REASON — 이 Task는 사용자 판단 전까지 건너뛴다
  STEP_STOP="$2"
  run_log "  보류: $1 — $2"
}

on_agent_failure() {  # TASK ROLE REASON DETAIL
  if failover "$1" "$2" "$3" "$4"; then STEP_PROGRESS=1
  else hold "$1" "$2 $3 ${4:-} — 교체 규칙이 없어 사용자 승인 필요 (project.yaml failover)"; fi
}

quota_of() { sed -n 's/^quota_signal=//p' <<<"$OUT"; }   # 마지막 하위 명령 출력의 한도 소진 문구

# Agent가 비정상으로 멈췄을 때만 원인을 고른다. 정상 종료 화면의 429·rate limit 문구(테스트 출력 등)는 보지 않는다.
agent_failed() {  # TASK ROLE DETAIL
  local q prov
  q="$(quota_of)"
  if [[ -n "$q" ]]; then
    # 쿼터가 바닥난 Provider는 다른 Task에서도 헛시도하지 않도록 사용 불가로 표시한다(provider on으로 해제).
    prov="$(yget "$(task_file "$1")" "$( [[ "$2" == worker ]] && echo primary_worker || echo reviewer)")"
    mark_provider_off "$prov" "쿼터 소진 감지: $q" auto
    run_log "  $prov 사용 불가 표시 (쿼터 소진 감지)"
    on_agent_failure "$1" "$2" quota_exhausted "$q"
  else
    on_agent_failure "$1" "$2" agent_error "$3"
  fi
}

dispatch_role() {  # TASK ROLE — 게이트 거부는 보류, Agent 기동·전달 실패는 교체 규칙
  local res prov
  prov="$(yget "$(task_file "$1")" "$( [[ "$2" == worker ]] && echo primary_worker || echo reviewer)")"
  if provider_off "$prov"; then
    if failover "$1" "$2" provider_off "$prov 사용 불가 ($(provider_off_reason "$prov"))"; then STEP_PROGRESS=1
    else hold "$1" "$2 Provider $prov 사용 불가 — 대신할 에이전트가 없거나 교체·검토 수준 규칙이 없어 사용자 판단 필요"; fi
    return 0
  fi
  if run_child dispatch "$1" "$2"; then STEP_PROGRESS=1; STEP_RUNNING=1; return 0; fi
  res="$(sed -n 's/^dispatch_result=//p' <<<"$OUT")"
  if [[ -z "$res" ]]; then hold "$1" "$(last_line)"; else agent_failed "$1" "$2" "$res"; fi
  return 0
}

step_worker() {
  local t="$1" meta res report n
  meta="$(meta_file "$t" worker)"
  if [[ ! -f "$meta" ]] || grep -q '^closed=' "$meta"; then dispatch_role "$t" worker; return 0; fi
  run_child observe "$t" worker || { hold "$t" "$(last_line)"; return 0; }
  res="$(sed -n 's/^observe_result=//p' <<<"$OUT")"
  case "$res" in
    running) STEP_RUNNING=1 ;;
    settled)
      n="$(last_attempt "$t")"; report="$(att_report "$t" "$n")"
      if [[ ! -s "$report" ]]; then
        if [[ -n "$(quota_of)" ]]; then agent_failed "$t" worker "보고서 없이 종료"; return 0; fi
        hold "$t" "Worker가 보고서 없이 끝났습니다 — Pane·로그($(rel "$(meta_get "$meta" log)")) 확인 후 close $t worker → 다시 run"; return 0
      fi
      if grep -q '결과: BLOCKED' "$report"; then hold "$t" "Worker가 BLOCKED를 보고했습니다: $(rel "$report") — 답을 파일로 적고 close $t worker → dispatch $t worker --extra-prompt <파일>"; return 0; fi
      run_child close "$t" worker || { hold "$t" "$(last_line)"; return 0; }
      STEP_PROGRESS=1
      if run_child transition "$t" submitted; then
        run_child transition "$t" reviewing || { hold "$t" "$(last_line)"; return 0; }
        dispatch_role "$t" reviewer
      elif ! grep -Eq 'AC 검증 실패|AC 결과가 빠졌습니다' <<<"$OUT"; then
        hold "$t" "$(last_line)"
      fi ;;   # AC 실패는 증빙이 남았고 다음 순회에서 새 attempt를 띄운다(상한은 dispatch가 강제)
    blocked)
      if [[ -n "$(quota_of)" ]]; then agent_failed "$t" worker blocked
      else hold "$t" "Worker가 입력을 기다립니다 (blocked) — Pane에서 확인"; fi ;;
    agent_lost) agent_failed "$t" worker "agent_lost $(sed -n 's/^agent_screen=//p' <<<"$OUT")" ;;
    *) hold "$t" "Worker 상태 $res — 확인 필요" ;;
  esac
  return 0
}

apply_verdict() {
  local t="$1" r v n
  r="$(last_review "$t")"; v="$(review_verdict "$(rev_file "$t" "$r")")"; n="$(last_attempt "$t")"
  case "$v" in
    APPROVED)
      if run_child transition "$t" awaiting_approval; then STEP_PROGRESS=1; return 0; fi
      case "$(rec_last "$(rev_record "$t" "$r")" 통합)" in
        CONFLICT*|FAIL*) run_child transition "$t" changes_requested && STEP_PROGRESS=1 || hold "$t" "$(last_line)" ;;
        BLOCKED*) hold "$t" "통합 보류 — $(rec_last "$(rev_record "$t" "$r")" 통합)" ;;
        *)  # Review가 게이트를 통과하지 못했다(AC 대조 누락 등) — 한 번 더 검토받는다.
          if (( $(reviews_for_attempt "$t" "$n") < 2 )); then dispatch_role "$t" reviewer
          else hold "$t" "Review가 게이트를 통과하지 못했습니다: $(last_line)"; fi ;;
      esac ;;
    CHANGES_REQUESTED) run_child transition "$t" changes_requested && STEP_PROGRESS=1 || hold "$t" "$(last_line)" ;;
    *)
      if (( $(reviews_for_attempt "$t" "$n") < 2 )); then dispatch_role "$t" reviewer
      else hold "$t" "Review 판정을 읽을 수 없습니다: $(rel "$(rev_file "$t" "$r")")"; fi ;;
  esac
  return 0
}

step_reviewer() {
  local t="$1" meta res r n
  meta="$(meta_file "$t" reviewer)"
  if [[ ! -f "$meta" ]] || grep -q '^closed=' "$meta"; then
    r="$(last_review "$t")"; n="$(last_attempt "$t")"
    # 끝난 Review가 최신 attempt 대상이면 판정을 반영하고, 아니면 Reviewer를 띄운다.
    if (( r > 0 )) && [[ "$(rec_last "$(rev_record "$t" "$r")" 결과)" == settled && "$(rec_get "$(rev_record "$t" "$r")" '검토 대상')" == "attempt $n "* ]]; then
      apply_verdict "$t"; return 0
    fi
    if (( $(reviews_for_attempt "$t" "$n") >= 2 )); then hold "$t" "Reviewer가 두 번 판정을 남기지 못했습니다"; return 0; fi
    dispatch_role "$t" reviewer
    return 0
  fi
  run_child observe "$t" reviewer || { hold "$t" "$(last_line)"; return 0; }
  res="$(sed -n 's/^observe_result=//p' <<<"$OUT")"
  case "$res" in
    running) STEP_RUNNING=1 ;;
    settled) run_child close "$t" reviewer || { hold "$t" "$(last_line)"; return 0; }; apply_verdict "$t" ;;
    blocked)
      if [[ -n "$(quota_of)" ]]; then agent_failed "$t" reviewer blocked
      else hold "$t" "Reviewer가 입력을 기다립니다 (blocked)"; fi ;;
    agent_lost) agent_failed "$t" reviewer "agent_lost $(sed -n 's/^agent_screen=//p' <<<"$OUT")" ;;
    *) hold "$t" "Reviewer 상태 $res — 확인 필요" ;;
  esac
  return 0
}

step_task() {  # TASK → STEP_PROGRESS STEP_RUNNING STEP_STOP STEP_WAIT
  local t="$1" st
  STEP_PROGRESS=0; STEP_RUNNING=0; STEP_STOP=""; STEP_WAIT=""
  st="$(yget "$ROOT/.harness/tasks/$t.yaml" status)"
  case "$st" in
    ready)
      # 착수 실패(선행 Task·동시 상한·범위 충돌)는 다른 Task가 진행되면 풀리므로 대기로 둔다.
      if run_child transition "$t" active; then STEP_PROGRESS=1; else STEP_WAIT="$t: $(last_line)"; fi ;;
    active) step_worker "$t" ;;
    submitted) run_child transition "$t" reviewing && STEP_PROGRESS=1 || hold "$t" "$(last_line)" ;;
    reviewing) step_reviewer "$t" ;;
    changes_requested) run_child transition "$t" ready && STEP_PROGRESS=1 || hold "$t" "$(last_line)" ;;
    blocked|handover_required) hold "$t" "$st — 사용자 판단 필요" ;;
    draft) hold "$t" "draft — 계획 승인 필요" ;;
  esac
  return 0
}

cmd_run() {
  local m="${1:-}" max_min poll=30 in_pane=0 lock started beat result="" progressed t st endl summary wait_sec
  local -x HARNESS_RUN_DEADLINE=""
  local -a tasks=() waits=() busy=() wids=() holds=()
  local -A held=()
  [[ -n "$m" ]] || die "사용법: run MILESTONE [--max-minutes N] [--poll SEC] [--in-pane]"
  need_id "$m"; shift
  max_min="$(pnum limits run_max_minutes 240)"
  while (( $# )); do
    case "$1" in
      --max-minutes) [[ "${2:-}" =~ ^[1-9][0-9]*$ ]] || die "--max-minutes에는 분이 필요합니다."; max_min="$2"; shift 2 ;;
      --poll) [[ "${2:-}" =~ ^[1-9][0-9]*$ ]] || die "--poll에는 초가 필요합니다."; poll="$2"; shift 2 ;;
      --in-pane) in_pane=1; shift ;;
      *) die "알 수 없는 run 옵션: $1" ;;
    esac
  done
  require_human run
  command -v herdr >/dev/null 2>&1 || die "herdr 명령이 없습니다."
  [[ "${HERDR_ENV:-}" == 1 ]] || die "run은 Herdr Pane 안(HERDR_ENV=1)에서 실행한다."
  mapfile -t tasks < <(milestone_tasks "$m")
  (( ${#tasks[@]} > 0 )) || die "$m에 속한 Task가 없습니다."
  [[ -f "$(plan_file "$m")" ]] || die "$m 계획이 승인되지 않았습니다 (approve-plan $m --confirm-user-approval)."
  lock="$ROOT/.harness/runtime/run-$m.lock"
  run_lock_check "$lock" "$m"   # 이미 도는 run이 있으면 Pane을 만들기 전에 거절한다(새 Pane이 곧바로 실패해 남지 않게)

  if (( in_pane )); then
    # Orchestrator의 도구 실행 시간 제한을 피해 별도 Pane에서 돌린다.
    hcap herdr pane split --current --direction down --cwd "$ROOT" --no-focus
    (( RC == 0 )) || die "herdr pane split 실패: $OUT"
    t="$(jfield "$OUT" pane_id)"
    [[ -n "$t" ]] || die "pane_id를 읽지 못했습니다: $OUT"
    # run이 끝나면 결과와 상관없이 Pane을 닫는다(결과·보류 사유는 로그와 status에 남는다).
    # 오류·중단으로 끝났을 때(종료 코드가 0이 아님)만 사람이 볼 수 있게 남긴다.
    if ! herdr pane run "$t" "$(printf '%q ' bash "$HARNESS_BIN" -C "$ROOT" run "$m" --max-minutes "$max_min" --poll "$poll")&& herdr pane close $(printf '%q' "$t")" >/dev/null; then
      herdr pane close "$t" >/dev/null 2>&1 || true
      die "Pane $t에서 run을 시작하지 못했습니다."
    fi
    info "자동 진행을 Pane $t에서 시작했습니다. 끝나면 Pane은 스스로 닫힙니다(오류로 끝나면 남음). 확인: status · 로그: .harness/runtime/run-$m.log"
    return 0
  fi

  mkdir -p "$ROOT/.harness/runtime"
  if ! mkdir "$lock" 2>/dev/null; then
    run_lock_check "$lock" "$m"   # 그 사이 다른 run이 잡았으면 거절, 죽은 run의 잠금이면 회수
    rm -rf -- "$lock"; mkdir "$lock"
  fi
  printf '%s\n' "$$" >"$lock/pid"
  run_proc_id "$$" >"$lock/start"   # pid가 다시 쓰여도 이 run인지 알아보게
  RUN_LOG="$ROOT/.harness/runtime/run-$m.log"
  trap "run_exit \$? $(printf '%q %q' "$m" "$lock")" EXIT
  trap 'run_stop 130' INT; trap 'run_stop 143' TERM; trap 'run_stop 129' HUP; trap 'run_stop 141' PIPE
  # 결과가 나기 전에는 running. 강제 종료(SIGKILL·WSL 종료)로 이 값이 남으면 status가 중단으로 보인다.
  printf '%s running\n' "$(now)" >"$ROOT/.harness/runtime/run-$m.result"
  started=$(date +%s); HARNESS_RUN_DEADLINE=$(( started + max_min * 60 ))
  beat="${HARNESS_RUN_BEAT:-600}"; [[ "$beat" =~ ^[0-9]+$ ]] && beat=$((10#$beat)) || beat=600   # 화면 요약 간격(초)
  run_log "run $m 시작 (Task ${#tasks[@]}개, 상한 ${max_min}분)"

  while :; do
    progressed=0; waits=(); busy=(); wids=(); holds=()
    for t in "${tasks[@]}"; do
      [[ -z "${held[$t]:-}" ]] || { holds+=("$t"); continue; }
      step_task "$t"
      (( STEP_PROGRESS == 0 )) || progressed=1
      (( STEP_RUNNING == 0 )) || busy+=("$t")
      [[ -z "$STEP_WAIT" ]] || { waits+=("$STEP_WAIT"); wids+=("$t"); }
      [[ -z "$STEP_STOP" ]] || { held[$t]="$STEP_STOP"; holds+=("$t"); }
    done
    result=milestone_ready
    for t in "${tasks[@]}"; do
      st="$(yget "$ROOT/.harness/tasks/$t.yaml" status)"
      [[ "$st" == awaiting_approval || "$st" == completed ]] || { result=""; break; }
    done
    [[ -z "$result" ]] || break
    wait_sec=$(( HARNESS_RUN_DEADLINE - $(date +%s) ))
    if (( wait_sec <= 0 )); then result=time_limit; break; fi
    if (( progressed == 0 && ${#busy[@]} == 0 )); then
      if [[ -e "$ROOT/.harness/runtime/drain" ]]; then result=draining; break; fi
      if (( ${#held[@]} > 0 )); then result=user_needed; else result=stuck; fi
      break
    fi
    if (( ! progressed )); then
      (( $(date +%s) - RUN_SHOWN < beat )) || run_beat "$started" "${busy[*]}" "${wids[*]}" "${holds[*]}"
      run_nap "$(( wait_sec < poll ? wait_sec : poll ))"
    fi
  done

  # 기록(종료 줄·요약·결과)을 먼저 끝내고 화면에 낸다. 화면이 끊겨도 결과는 이미 남아 있다.
  endl="$(date +%T) run $m 종료: $result"
  summary="$(
    printf '\n## %s 자동 진행 결과: %s\n\n' "$m" "$result"
    for t in "${tasks[@]}"; do
      printf -- '- %s: %s%s\n' "$t" "$(yget "$ROOT/.harness/tasks/$t.yaml" status)" "${held[$t]:+ — ${held[$t]}}"
    done
    (( ${#waits[@]} == 0 )) || printf '\n착수 대기:\n%s\n' "$(printf -- '- %s\n' "${waits[@]}")"
    case "$result" in
      milestone_ready) printf '\n다음: 사용자가 결과를 확인하고 승인하면 approve %s --confirm-user-approval\n' "$m" ;;
      user_needed) printf '\n다음: 위 보류 사유를 사용자와 해결한 뒤 run %s를 다시 실행한다.\n' "$m" ;;
      time_limit) printf '\n다음: 진행 중인 Agent는 그대로 둔다. run %s를 다시 실행하면 이어서 진행한다.\n' "$m" ;;
      draining) printf '\n다음: 작업과 잠금을 대조한 후 종료 준비 표시를 해제해야 새 작업을 시작할 수 있다.\n' ;;
      stuck) printf '\n다음: 진행할 수 있는 Task가 없습니다. status로 원인을 확인한다.\n' ;;
    esac
  )"
  printf '%s\n%s\n' "$endl" "$summary" >>"$RUN_LOG"
  printf '%s %s\n' "$(now)" "$result" >"$ROOT/.harness/runtime/run-$m.result"
  RUN_DONE=1
  printf '%s\n%s\nrun_result=%s\n' "$endl" "$summary" "$result" 2>/dev/null
}
