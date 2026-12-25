#!/usr/bin/env bash
set -euo pipefail
src="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$src/../.." && pwd)"
trial="$(mktemp -d)"
trap 'rm -rf -- "$trial"' EXIT

first="$trial/first project"
second="$trial/second"
mkdir -p "$first/.harness" "$second/.harness" "$trial/units"
touch "$first/.harness/project.yaml" "$second/.harness/project.yaml"

printf '  # projects\r\n  \r\n  %s  \r\n%s\n%s' "$first" relative "$second" > "$trial/projects"
status=0
"$src/drain-projects.sh" "$trial/projects" >"$trial/output" 2>&1 || status=$?
[[ "$status" == 1 ]]
grep -Fq '하네스 프로젝트 또는 표식 경로 오류' "$trial/output"
test -f "$first/.harness/runtime/drain"
test -f "$second/.harness/runtime/drain"
test "$(stat -c %a "$first/.harness/runtime/drain")" = 600

before="$(stat -c '%i:%y' "$first/.harness/runtime/drain")"
printf '%s\n%s\n' "$first" "$second" > "$trial/projects"
"$src/drain-projects.sh" "$trial/projects" >/dev/null
test "$(stat -c '%i:%y' "$first/.harness/runtime/drain")" = "$before"

status=0
ROOT_FOR_TEST="$first" bash -c 'source "$1/lib/core.sh"; ROOT=$ROOT_FOR_TEST; require_dispatch_open' _ "$repo" >/dev/null 2>&1 || status=$?
[[ "$status" == 3 ]]
rm -- "$first/.harness/runtime/drain"
ROOT_FOR_TEST="$first" bash -c 'source "$1/lib/core.sh"; ROOT=$ROOT_FOR_TEST; require_dispatch_open' _ "$repo"

printf 'keep\n' > "$trial/untouched"
ln -s "$trial/untouched" "$first/.harness/runtime/drain"
status=0
"$src/drain-projects.sh" "$trial/projects" >/dev/null 2>&1 || status=$?
[[ "$status" == 1 ]]
test "$(cat "$trial/untouched")" = keep
alias_dir="$trial/project alias"
bad_harness="$trial/harness link"
bad_runtime="$trial/runtime link"
mkdir -p "$bad_harness" "$bad_runtime/.harness" "$trial/external-runtime" "$trial/external-harness"
touch "$bad_runtime/.harness/project.yaml" "$trial/external-harness/project.yaml"
ln -s "$second" "$alias_dir"
ln -s "$trial/external-harness" "$bad_harness/.harness"
ln -s "$trial/external-runtime" "$bad_runtime/.harness/runtime"
printf '%s\n%s\n%s\n' "$alias_dir" "$bad_harness" "$bad_runtime" > "$trial/projects"
status=0
"$src/drain-projects.sh" "$trial/projects" >/dev/null 2>&1 || status=$?
[[ "$status" == 1 ]]
test ! -e "$trial/external-harness/runtime"
test ! -e "$trial/external-runtime/drain"

printf '# empty configuration\n' > "$trial/projects"
status=0
"$src/drain-projects.sh" "$trial/projects" >/dev/null 2>&1 || status=$?
[[ "$status" == 2 ]]
status=0
"$src/drain-projects.sh" "$trial/absent-project-list" >/dev/null 2>&1 || status=$?
[[ "$status" == 2 ]]
status=0
"$src/drain-projects.sh" >/dev/null 2>&1 || status=$?
[[ "$status" == 2 ]]

# 분석에는 유닛을 설치하지 않고 실행 파일 경로만 작업공간으로 대체한다.
instance="$(id -un)"
cp -- "$src/drain-projects.sh" "$trial/herdr-harness-drain"
cp -- "$src/herdr-harness-drain@.timer" "$trial/units/herdr-harness-drain@$instance.timer"
cp -- "$src/herdr-harness-cutoff.timer" "$trial/units/"
sed "s|/usr/local/libexec/herdr-harness-drain|$trial/herdr-harness-drain|" \
  "$src/herdr-harness-drain@.service" > "$trial/units/herdr-harness-drain@$instance.service"
SYSTEMD_UNIT_PATH="$trial/units:/lib/systemd/system" systemd-analyze verify --man=no "$trial/units/"*.timer "$trial/units/"*.service
grep -qx 'OnBootSec=170min' "$src/herdr-harness-drain@.timer"
grep -qx 'OnBootSec=180min' "$src/herdr-harness-cutoff.timer"
grep -qx 'Unit=poweroff.target' "$src/herdr-harness-cutoff.timer"
printf 'PASS: marker creation, failure isolation, admission, idempotence, symlink protection, config errors, and unit syntax\n'
