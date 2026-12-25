#!/usr/bin/env bash
# 종료 준비에 들어간 프로젝트의 신규 작업 요청을 막는다.
set -uo pipefail
umask 077

if [[ $# != 1 || ! -f "$1" || ! -r "$1" ]]; then
  printf '읽을 수 있는 프로젝트 경로 목록이 필요합니다.\n' >&2
  exit 2
fi

mark_project() (
  local project="$1"
  [[ "$project" == /* ]] || return 1
  cd -P -- "$project/.harness" || return 1
  [[ "$PWD" == "$project/.harness" && -f project.yaml && ! -L project.yaml && ! -L runtime ]] || return 1
  mkdir -p -- runtime || return 1
  cd -P -- runtime || return 1
  [[ "$PWD" == "$project/.harness/runtime" ]] || return 1

  if [[ ! -e drain && ! -L drain ]]; then
    ( set -o noclobber; : > drain ) 2>/dev/null || true
  fi
  [[ -f drain && ! -L drain ]]
)

list="$1"
status=0
count=0
while IFS= read -r project || [[ -n "$project" ]]; do
  project="${project%$'\r'}"
  project="${project#"${project%%[![:blank:]]*}"}"
  project="${project%"${project##*[![:blank:]]}"}"
  [[ -n "$project" && "$project" != \#* ]] || continue
  count=$((count + 1))
  if mark_project "$project"; then
    printf '신규 배정 중지: %s\n' "$project"
  else
    printf '하네스 프로젝트 또는 표식 경로 오류: %s\n' "$project" >&2
    status=1
  fi
done < "$list"

if (( count == 0 )); then
  printf '프로젝트 경로 목록이 비어 있습니다.\n' >&2
  exit 2
fi
exit "$status"
