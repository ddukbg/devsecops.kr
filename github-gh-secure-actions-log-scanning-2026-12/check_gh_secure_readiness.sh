#!/usr/bin/env bash
# check_gh_secure_readiness.sh — GitHub `gh secure` + Actions 워크플로 로그 시크릿 스캐닝 준비 상태 점검
#
# 읽기 전용입니다. 저장소 설정·코드·워크플로를 변경하지 않고 GET/status 조회만 합니다.
# 토큰·시크릿 값은 출력하지 않습니다(존재 여부와 패턴 위치만 표시).
#
# 사용법:
#   ./check_gh_secure_readiness.sh                  # 현재 디렉터리 저장소
#   ./check_gh_secure_readiness.sh --repo owner/name
#   ./check_gh_secure_readiness.sh --dir /path/to/repo
#   ./check_gh_secure_readiness.sh --self-test      # 판정 로직만 검사(네트워크 없음)
#
# 종료 코드: 0 = 모두 확인됨, 1 = 손볼 항목 있음, 2 = 확인 불가 항목 있음
set -uo pipefail

VERSION="1.0.0 (2026-12-10)"
MODE="check"
REPO=""
DIR="."

usage() {
  sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
}

while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO="${2:-}"; shift 2 ;;
    --dir) DIR="${2:-}"; shift 2 ;;
    --self-test) MODE="self-test"; shift ;;
    -h|--help) usage ;;
    -v|--version) echo "$VERSION"; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; exit 64 ;;
  esac
done

if [ -t 1 ]; then
  C_OK=$'\033[36m'; C_WARN=$'\033[33m'; C_BAD=$'\033[31m'; C_DIM=$'\033[2m'; C_OFF=$'\033[0m'
else
  C_OK=""; C_WARN=""; C_BAD=""; C_DIM=""; C_OFF=""
fi

N_PASS=0; N_WARN=0; N_FAIL=0; N_UNKNOWN=0

ok()   { N_PASS=$((N_PASS+1));    printf "%s[OK]%s   %s\n" "$C_OK" "$C_OFF" "$1"; }
warn() { N_WARN=$((N_WARN+1));    printf "%s[WARN]%s %s\n" "$C_WARN" "$C_OFF" "$1"; }
bad()  { N_FAIL=$((N_FAIL+1));    printf "%s[FAIL]%s %s\n" "$C_BAD" "$C_OFF" "$1"; }
unk()  { N_UNKNOWN=$((N_UNKNOWN+1)); printf "%s[?]%s    %s\n" "$C_DIM" "$C_OFF" "$1"; }
note() { printf "%s       %s%s\n" "$C_DIM" "$1" "$C_OFF"; }

# ---------------------------------------------------------------- 워크플로 패턴 스캔
# 인자: 디렉터리. 결과를 전역 카운터에 더한다.
scan_workflows() {
  local root="$1"
  local wf_dir="$root/.github/workflows"
  local files=0

  if [ ! -d "$wf_dir" ]; then
    unk "$wf_dir 없음 — 워크플로 파일을 찾지 못했습니다"
    return 0
  fi

  files=$(find "$wf_dir" -maxdepth 1 -type f \( -name '*.yml' -o -name '*.yaml' \) 2>/dev/null | wc -l | tr -d ' ')
  if [ "$files" = "0" ]; then
    unk "$wf_dir 에 .yml/.yaml 워크플로가 없습니다"
    return 0
  fi
  note "워크플로 파일 ${files}개 검사"

  # 1) 시크릿을 그대로 출력하는 줄
  local printed
  printed=$(grep -rnE '(echo|printf|cat <<|env:)[^#]*secrets\.[A-Za-z0-9_]+' "$wf_dir" 2>/dev/null | grep -v 'add-mask' || true)
  if [ -n "$printed" ]; then
    local n
    n=$(printf '%s\n' "$printed" | wc -l | tr -d ' ')
    bad "시크릿을 출력할 수 있는 줄 ${n}개"
    printf '%s\n' "$printed" | head -5 | sed 's/^/         /'
    [ "$n" -gt 5 ] && note "…외 $((n-5))개"
    note "값을 지우려면 해당 줄을 없애고, 어떻게든 출력해야 하면 먼저 ::add-mask:: 로 가리세요"
  else
    ok "secrets.* 를 직접 echo/printf 하는 줄 없음"
  fi

  # 2) set -x (실행 명령과 환경변수가 로그에 그대로 남는다)
  local xtrace
  xtrace=$(grep -rn 'set -x' "$wf_dir" 2>/dev/null || true)
  if [ -n "$xtrace" ]; then
    warn "set -x 사용 $(printf '%s\n' "$xtrace" | wc -l | tr -d ' ')곳 — 런타임 토큰이 환경에 있으면 로그에 남습니다"
    printf '%s\n' "$xtrace" | head -3 | sed 's/^/         /'
  else
    ok "set -x 없음"
  fi

  # 3) add-mask 사용(런타임 토큰을 가리는 유일한 수단)
  local masked
  masked=$(grep -rn '::add-mask::' "$wf_dir" 2>/dev/null | wc -l | tr -d ' ')
  if [ "$masked" = "0" ]; then
    note "::add-mask:: 사용 없음 — API 응답·curl 로 받은 토큰을 출력하는 워크플로가 있으면 추가하세요"
  else
    ok "::add-mask:: 사용 ${masked}곳"
  fi

  # 4) 권한 최소화
  local perms
  perms=$(grep -rn '^permissions:' "$wf_dir" 2>/dev/null | wc -l | tr -d ' ')
  if [ "$perms" = "0" ]; then
    warn "permissions: 블록이 있는 워크플로 없음 — GITHUB_TOKEN 기본 권한이 넓게 열립니다"
  else
    ok "permissions: 블록 ${perms}곳"
  fi
}

# ---------------------------------------------------------------- 판정 로직(자체 시험)
self_test() {
  local tmp rc=0
  tmp=$(mktemp -d)
  mkdir -p "$tmp/.github/workflows"

  cat > "$tmp/.github/workflows/bad.yml" <<'YML'
name: bad
on: push
jobs:
  a:
    runs-on: ubuntu-latest
    steps:
      - run: |
          set -x
          echo "${{ secrets.DEPLOY_KEY }}"
YML

  cat > "$tmp/.github/workflows/good.yml" <<'YML'
name: good
on: push
permissions:
  contents: read
jobs:
  a:
    runs-on: ubuntu-latest
    steps:
      - run: |
          TOKEN=$(curl -s "$API" | jq -r .token)
          echo "::add-mask::$TOKEN"
YML

  # 스캐너를 서브셸에서 돌려 카운터만 뽑는다
  local out
  out=$( scan_workflows "$tmp" 2>&1 )
  echo "$out" | sed 's/^/    /'

  case "$out" in
    *"시크릿을 출력할 수 있는 줄"*) echo "    -> 시크릿 출력 탐지: PASS";;
    *) echo "    -> 시크릿 출력 탐지: FAIL"; rc=1;;
  esac
  case "$out" in
    *"set -x 사용"*) echo "    -> set -x 탐지: PASS";;
    *) echo "    -> set -x 탐지: FAIL"; rc=1;;
  esac
  case "$out" in
    *"::add-mask:: 사용 1곳"*) echo "    -> add-mask 집계: PASS";;
    *) echo "    -> add-mask 집계: FAIL"; rc=1;;
  esac
  case "$out" in
    *"permissions: 블록 1곳"*) echo "    -> permissions 집계: PASS";;
    *) echo "    -> permissions 집계: FAIL"; rc=1;;
  esac

  # 워크플로가 없는 디렉터리
  mkdir -p "$tmp/empty"
  out=$( scan_workflows "$tmp/empty" 2>&1 )
  case "$out" in
    *"없음"*) echo "    -> 빈 디렉터리 처리: PASS";;
    *) echo "    -> 빈 디렉터리 처리: FAIL"; rc=1;;
  esac

  if [ "$rc" = "0" ]; then
    echo "SELF-TEST: 5/5 통과"
  else
    echo "SELF-TEST: 실패"
  fi
  rm -rf "$tmp"
  return "$rc"
}

# ---------------------------------------------------------------- 본 검사
main() {
  echo "gh secure · Actions 로그 시크릿 스캐닝 준비 점검  v$VERSION"
  echo "읽기 전용 · 설정/코드 변경 없음"
  echo

  # 1. gh CLI
  if ! command -v gh >/dev/null 2>&1; then
    unk "gh CLI 없음 — gh secure를 쓸 수 없습니다(https://cli.github.com)"
  else
    ok "gh $(gh --version 2>/dev/null | head -1 | awk '{print $3}')"
    if gh auth status >/dev/null 2>&1; then
      ok "gh 로그인 상태 정상"
    else
      warn "gh 로그인 안 됨 — gh auth login 필요"
    fi
  fi

  # 2. gh-secure 확장
  if command -v gh >/dev/null 2>&1; then
    if gh extension list 2>/dev/null | grep -q 'gh-secure'; then
      ok "gh-secure 확장 설치됨"
      note "설치되어 있으면 'gh secure status'로 5개 설정 상태를 확인할 수 있습니다(변경 없음)"
    else
      warn "gh-secure 미설치 — gh extension install GitHubSecurityLab/gh-secure"
    fi
  fi

  # 3. 대상 저장소
  local repo="$REPO"
  if [ -z "$repo" ] && command -v gh >/dev/null 2>&1; then
    repo=$(gh repo view --json nameWithOwner -q .nameWithOwner 2>/dev/null || true)
  fi
  if [ -z "$repo" ]; then
    unk "대상 저장소 미확인 — --repo owner/name 으로 지정하세요(API 검사는 생략)"
  else
    note "대상: $repo"

    if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then
      if gh extension list 2>/dev/null | grep -q 'gh-secure'; then
        echo
        echo "-- gh secure status (읽기 전용) --"
        gh secure status --repo "$repo" 2>&1 | sed 's/^/    /' || unk "gh secure status 실행 실패"
      fi

      echo
      echo "-- REST 조회 --"
      # secret scanning / push protection / dependabot
      local sa
      sa=$(gh api "repos/$repo" -q '.security_and_analysis' 2>/dev/null || true)
      if [ -z "$sa" ] || [ "$sa" = "null" ]; then
        unk "security_and_analysis 조회 불가(권한 또는 비공개 저장소 플랜)"
      else
        local ss ppp dup
        ss=$(gh api "repos/$repo" -q '.security_and_analysis.secret_scanning.status // "unknown"' 2>/dev/null)
        ppp=$(gh api "repos/$repo" -q '.security_and_analysis.secret_scanning_push_protection.status // "unknown"' 2>/dev/null)
        dup=$(gh api "repos/$repo" -q '.security_and_analysis.dependabot_security_updates.status // "unknown"' 2>/dev/null)
        [ "$ss" = "enabled" ] && ok "secret scanning: enabled" || warn "secret scanning: ${ss:-unknown}"
        [ "$ppp" = "enabled" ] && ok "push protection: enabled" || bad "push protection: ${ppp:-unknown} — 커밋 단계 차단이 꺼져 있습니다"
        [ "$dup" = "enabled" ] && ok "dependabot security updates: enabled" || warn "dependabot security updates: ${dup:-unknown}"
      fi

      # private vulnerability reporting
      if gh api -X GET "repos/$repo/private-vulnerability-reporting" >/dev/null 2>&1; then
        ok "private vulnerability reporting: enabled"
      else
        warn "private vulnerability reporting: 꺼져 있거나 조회 불가 — Security > Advisories 에서 켜세요"
      fi

      # branch protection
      local br
      br=$(gh api "repos/$repo" -q '.default_branch' 2>/dev/null || echo main)
      if gh api "repos/$repo/branches/$br/protection" >/dev/null 2>&1; then
        ok "branch protection($br): 설정됨"
      else
        warn "branch protection($br): 없음 또는 rulesets만 사용"
      fi

      # rulesets
      local rs
      rs=$(gh api "repos/$repo/rulesets" -q 'length' 2>/dev/null || echo "?")
      note "rulesets: ${rs}개 (gh secure는 rulesets가 있으면 legacy 브랜치 보호 전에 확인을 요청합니다)"

      # Actions 워크플로 로그 시크릿 스캐닝 GA(2026-12-08)
      echo
      unk "Actions 로그 시크릿 스캐닝은 Enterprise 설정(Policies > Advanced Security)에서 켭니다"
      note "API로 개별 저장소 정책을 읽는 공개 엔드포인트는 확인되지 않았습니다([미확인])"
      note "조건: GitHub Enterprise Cloud + Secret Protection 또는 GHAS · 기본값 OFF · 켠 뒤 완료된 실행만"
    else
      unk "gh 로그인 또는 gh CLI 없음 — API 검사 생략"
    fi
  fi

  # 4. 워크플로 패턴
  echo
  echo "-- .github/workflows 패턴 --"
  scan_workflows "$DIR"

  # 5. 요약
  echo
  echo "-- 요약 --"
  printf "    OK %d · WARN %d · FAIL %d · 확인 불가 %d\n" "$N_PASS" "$N_WARN" "$N_FAIL" "$N_UNKNOWN"
  echo "    gh secure는 공개 저장소 설정만 바꾸고 코드는 건드리지 않습니다."

  if [ "$N_FAIL" -gt 0 ]; then
    return 1
  fi
  if [ "$N_UNKNOWN" -gt 0 ]; then
    return 2
  fi
  return 0
}

if [ "$MODE" = "self-test" ]; then
  self_test
  exit $?
fi

main
exit $?
