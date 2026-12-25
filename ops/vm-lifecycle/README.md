# 예약형 하네스 VM 종료 설정

종료가 승인된 전용 하네스 VM에서 사용한다. VM 부팅 후 170분에 실행 계정이 프로젝트별 신규 배정을 중지한다. 180분에는 별도 타이머가 정상 시스템 종료를 요청한다. 프로젝트 준비 작업의 성공이나 완료가 두 번째 타이머의 선행 조건은 아니다. 180분은 종료 요청 기준이다. 실제 VM에서 종료 요청과 정지 상태 전환 시각을 각각 기록한다. 정지 완료가 3시간 이내여야 하는 운영안에서는 계측한 종료 시간만큼 요청 시각을 앞당긴다.

## 대상 VM에 준비

1. 신규 배정을 막는 `drain` 표식을 인식하는 하네스 버전을 해당 프로젝트에 설치한다.
2. `/etc/herdr-harness/esk1223.projects`에 심볼릭 링크 없이 해석되는 대상 프로젝트의 절대 경로를 한 줄씩 기록한다. 종료 준비 서비스는 `esk1223`로 실행된다. 목록은 관리자 소유로 두고, 이 계정에는 목록 읽기와 각 프로젝트의 `.harness/runtime/` 쓰기 권한을 준다.
3. `drain-projects.sh`를 `/usr/local/libexec/herdr-harness-drain`으로 설치하고, 이 디렉터리의 서비스·타이머 파일을 시스템 유닛 디렉터리에 둔다.
4. 양쪽 타이머를 활성화해 다음 부팅부터 적용한다.

```sh
sudo systemctl daemon-reload
sudo systemctl enable herdr-harness-drain@esk1223.timer herdr-harness-cutoff.timer
```

부팅 기준 시각이 이미 지난 타이머는 시작과 동시에 발동할 수 있다. 현재 부팅에는 `enable --now`를 실행하지 않는다. 축소 타이머 시험은 별도 시험 VM에서 수행한다. [Ubuntu systemd.timer 매뉴얼](https://manpages.ubuntu.com/manpages/jammy/man5/systemd.timer.5.html)

## 재기동 후 작업 재개

서비스가 만든 `.harness/runtime/drain` 표식은 재기동 후에도 유지된다. 현재 작업 상태와 변경 중인 worktree, 남은 잠금, 외부 게시 이력을 확인한다. 검토가 끝난 프로젝트의 표식을 지운 뒤 `run`을 재개한다. 게시·배포는 각 프로젝트의 승인 절차를 따른다.

## 오프라인 확인

```sh
bash ops/vm-lifecycle/test.sh
```

이 시험은 임시 프로젝트의 배정 중지와 유닛 문법을 확인한다. 실제 VM에 설치하기 전 축소된 타이머로 배정 중지·종료·재기동을 시험하고, 실제 부팅 기준 180분에 종료 요청과 VM 상태 변경이 일어나는지 확인한다.
