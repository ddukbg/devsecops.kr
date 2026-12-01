#!/usr/bin/env bash
# check_supply_chain_gates.sh — 읽기 전용 점검 (아무것도 수정하지 않습니다)
#
# 확인하는 것
#   1) 저장소 워크플로에 Claude Security 플러그인 잡이 있는지, 버전이 고정됐는지
#   2) npm 설정이 GitHub Package Firewall을 보는지, 저장소 .npmrc에 토큰이 커밋됐는지
#   3) AWS 리전이 Continuum 지원 리전(us-east-1, us-west-2)인지
#
# 사용법
#   bash check_supply_chain_gates.sh            # 현재 디렉터리 기준
#   bash check_supply_chain_gates.sh --path DIR # 다른 저장소 지정
#
# 종료 코드는 항상 0입니다. 경고는 출력으로만 알립니다.

set -u

TARGET="."
if [ "${1:-}" = "--path" ] && [ -n "${2:-}" ]; then
  TARGET="$2"
fi

if [ ! -d "$TARGET" ]; then
  printf 'ERROR  디렉터리를 찾을 수 없습니다: %s\n' "$TARGET"
  exit 0
fi

ok=0
warn=0
info=0

pass() { ok=$((ok + 1)); printf '[OK]   %s\n' "$1"; }
note() { warn=$((warn + 1)); printf '[WARN] %s\n' "$1"; }
inf()  { info=$((info + 1)); printf '[INFO] %s\n' "$1"; }

printf '== CI/CD 공급망 게이트 점검 ==\n'
printf '대상: %s\n' "$TARGET"
printf '기준일: 2026-12-01 (제품 사양은 바뀔 수 있습니다)\n\n'

# ---------------------------------------------------------------- 1. Claude Security
printf -- '-- 1. Claude Security (GitHub Actions PR 스캔)\n'
WF_DIR="$TARGET/.github/workflows"
if [ -d "$WF_DIR" ]; then
  hits=$(grep -rl "claude-security" "$WF_DIR" 2>/dev/null | grep -E '\.ya?ml$' || true)
  if [ -n "$hits" ]; then
    pass "워크플로에서 claude-security를 찾았습니다."
    for f in $hits; do
      printf '       %s\n' "$f"
      if grep -q "anthropics/claude-plugins-official/plugins/claude-security@" "$f"; then
        pin=$(grep -o "anthropics/claude-plugins-official/plugins/claude-security@[^[:space:]]*" "$f" | head -n 1)
        pass "uses가 고정됐습니다: $pin"
      else
        note "uses에 @<커밋> 고정이 보이지 않습니다. 문서 기준 0.13.0 커밋은 d0d514288960e7a78e1a76e4a3ec694416458726 입니다."
      fi
      fo=$(grep -E '^[[:space:]]*fail_on:[[:space:]]*' "$f" | head -n 1 | sed 's/.*fail_on:[[:space:]]*//')
      if [ -n "$fo" ]; then
        inf "fail_on = $fo (기본값 high: CRITICAL·HIGH 1건이면 실패)"
      else
        inf "fail_on이 없으면 기본값 high로 동작합니다."
      fi
      if grep -q "runs-on:.*self-hosted" "$f"; then
        note "self-hosted 러너가 보입니다. 이 잡은 GitHub-hosted Linux 러너에서만 돕니다."
      fi
    done
  else
    note "claude-security 잡이 없습니다. (베타 플러그인 GitHub Actions 잡, 2026-11-30)"
  fi
else
    note ".github/workflows 디렉터리가 없습니다."
fi

# ---------------------------------------------------------------- 2. Package Firewall
printf -- '\n-- 2. GitHub Package Firewall (npm install 게이트)\n'
found_registry=""
for f in "$TARGET/.npmrc" "$HOME/.npmrc"; do
  if [ -f "$f" ]; then
    reg=$(grep -E '^[[:space:]]*registry[[:space:]]*=' "$f" | tail -n 1 | sed 's/^[^=]*=[[:space:]]*//')
    if [ -n "$reg" ]; then
      printf '       %s → %s\n' "$f" "$reg"
      found_registry="$reg"
      case "$reg" in
        *package-firewall.githubapp.com*) pass "firewall 프록시를 사용합니다." ;;
        *registry.npmjs.org*) note "공개 npm 레지스트리를 직접 봅니다. firewall을 쓰려면 주소를 바꿔야 합니다." ;;
        *) inf "firewall 주소가 아닙니다: $reg" ;;
      esac
    fi
  fi
done
if [ -z "$found_registry" ]; then
  note "registry 설정을 찾지 못했습니다(.npmrc 없음). 기본값은 registry.npmjs.org입니다."
fi

if [ -f "$TARGET/.npmrc" ] && grep -qE '_authToken[[:space:]]*=[[:space:]]*[^$]' "$TARGET/.npmrc"; then
  note "저장소 .npmrc에 토큰이 그대로 들어 있습니다. 시크릿으로 옮기고 커밋에서 제거하세요."
else
  pass "저장소 .npmrc에 평문 토큰이 보이지 않습니다."
fi

lock=""
for l in package-lock.json pnpm-lock.yaml yarn.lock bun.lockb; do
  [ -f "$TARGET/$l" ] && lock="$lock $l"
done
if [ -n "$lock" ]; then
  inf "락파일:$lock (버전 고정 여부를 여기서 확인)"
else
  inf "락파일이 없습니다. 설치 시점에 버전이 흔들릴 수 있습니다."
fi
inf "정책 기본값: 악성코드 차단 켜짐 / 취약점 Critical만 / SLSA 다운그레이드 켜짐 / 새 install 스크립트 켜짐 / 최소 경과일 1일"

# ---------------------------------------------------------------- 3. Continuum
printf -- '\n-- 3. AWS Continuum (code vulnerabilities)\n'
region="${AWS_REGION:-${AWS_DEFAULT_REGION:-}}"
if [ -z "$region" ] && command -v aws >/dev/null 2>&1; then
  region=$(aws configure get region 2>/dev/null || true)
fi
if [ -n "$region" ]; then
  case "$region" in
    us-east-1|us-west-2) pass "리전 $region 은 Continuum code vulnerabilities GA 리전입니다." ;;
    *) note "리전 $region 은 Continuum code vulnerabilities 지원 리전이 아닙니다(us-east-1, us-west-2)." ;;
  esac
else
  note "AWS 리전을 확인하지 못했습니다(AWS_REGION·프로파일 없음)."
fi
if command -v aws >/dev/null 2>&1; then
  inf "AWS CLI 있음: $(aws --version 2>&1 | head -n 1)"
else
  inf "AWS CLI가 없어 리전·환경 조회는 건너뜁니다."
fi
inf "Learn 모드가 기본입니다. Enforce 전환 전에 증거 등급(Static proven / 실행 증명)을 먼저 확인하세요."

printf -- '\n== 요약: OK %d · WARN %d · INFO %d ==\n' "$ok" "$warn" "$info"
printf '이 스크립트는 읽기만 합니다. 정책 변경·설치·배포는 하지 않습니다.\n'
exit 0
