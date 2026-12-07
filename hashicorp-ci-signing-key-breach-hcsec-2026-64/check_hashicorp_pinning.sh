#!/usr/bin/env bash
# check_hashicorp_pinning.sh
# HashiCorp CI 침해(HCSEC-2026-64, 2026-12-07) 대응 읽기 전용 점검 스크립트.
# 아무것도 수정하지 않습니다. 저장소를 읽고 결과만 출력합니다.
#
#   ./check_hashicorp_pinning.sh [--log <파일>] [--self-test] [대상 디렉터리]
#
# 종료 코드: 0 = 조치 필요 없음, 1 = 확인 필요(경고/위험), 2 = 사용법 오류
set -uo pipefail

IOC_IPS=("154.192.25.245" "32.197.127.15" "84.75.40.249")
IOC_DOMAINS=("euploading.com" "app.lhr.life" "lhr.life" "webhook.site")
COMMIT_EMAIL="github-team-secure-vault-core@ibm.com"

OK=0
WARN=0
CRIT=0

say()  { printf '%s\n' "$*"; }
ok()   { OK=$((OK+1));   printf '  [OK]   %s\n' "$*"; }
warn() { WARN=$((WARN+1)); printf '  [WARN] %s\n' "$*"; }
crit() { CRIT=$((CRIT+1)); printf '  [FAIL] %s\n' "$*"; }

usage() {
  cat <<'USAGE'
사용법:
  ./check_hashicorp_pinning.sh              # 현재 디렉터리 점검
  ./check_hashicorp_pinning.sh <디렉터리>    # 지정한 저장소 점검
  ./check_hashicorp_pinning.sh --log <파일>  # CI/감사 로그에서 IOC 검색
  ./check_hashicorp_pinning.sh --self-test  # 내장 픽스처로 동작 검증

점검 항목:
  1) .terraform.lock.hcl 존재 여부
  2) .tf 파일의 느슨한 버전 제약(>=, ~>)
  3) lock 파일에 기록된 HashiCorp 제공자 버전(기준선 대조)
  4) Dependabot / Renovate 자동 업그레이드 설정
  5) 워크플로의 terraform init -upgrade · :latest 태그
  6) --log 지정 시 IOC 5종·악성 커밋 이메일 검색
USAGE
}

# ---------------------------------------------------------------- 1) lock 파일
check_lock() {
  local dir="$1" n
  n=$(find "$dir" -name '.terraform.lock.hcl' -not -path '*/.terraform/*' 2>/dev/null | wc -l | tr -d ' ')
  LOCK_COUNT="$n"
  if [ "$n" -eq 0 ]; then
    warn "LOCK 0  .terraform.lock.hcl 없음 — terraform init 후 커밋해야 버전이 고정됩니다"
  else
    ok "LOCK $n  .terraform.lock.hcl ${n}개 발견"
  fi
}

# ---------------------------------------------------------------- 2) 느슨한 제약
check_constraints() {
  local dir="$1" out
  out=$(grep -rn --include='*.tf' -E 'version[[:space:]]*=[[:space:]]*"(>=|~>|>|<)' "$dir" 2>/dev/null | head -20)
  if [ -n "$out" ]; then
    UNPINNED=$(printf '%s\n' "$out" | wc -l | tr -d ' ')
    warn "TFCONSTRAINT $UNPINNED  느슨한 버전 제약(>=, ~>) — 정확한 버전으로 고정 권장"
    printf '%s\n' "$out" | sed 's/^/         /' | cut -c1-140
  else
    UNPINNED=0
    ok "TFCONSTRAINT 0  느슨한 버전 제약 없음"
  fi
}

# ---------------------------------------------------------------- 3) 제공자 버전
check_providers() {
  local dir="$1" f
  local baseline_aws="6.75.0" baseline_azurerm="5.16.0" baseline_google="8.12.0" baseline_hcp="0.115.0"
  for f in $(find "$dir" -name '.terraform.lock.hcl' -not -path '*/.terraform/*' 2>/dev/null); do
    local prov ver
    for prov in aws azurerm google hcp; do
      ver=$(awk -v p="hashicorp/$prov\"" '
        /^provider / { inblock = ($0 ~ p) }
        inblock && /^[[:space:]]*version[[:space:]]*=/ {
          gsub(/.*= *"/, ""); gsub(/".*/, ""); print; exit
        }' "$f" 2>/dev/null)
      [ -z "$ver" ] && continue
      local base="" name=""
      case "$prov" in
        aws)     base="$baseline_aws";     name="terraform-provider-aws" ;;
        azurerm) base="$baseline_azurerm"; name="terraform-provider-azurerm" ;;
        google)  base="$baseline_google";  name="terraform-provider-google" ;;
        hcp)     base="$baseline_hcp";     name="terraform-provider-hcp" ;;
      esac
      if [ "$ver" = "$base" ]; then
        ok "PROVIDER $name $ver  12-05 이전 릴리스와 일치"
      else
        warn "PROVIDER $name $ver  기준 $base (12-05 이전 최신). 새 릴리스인지 확인 필요"
      fi
    done
  done
}

# ---------------------------------------------------------------- 4) 자동 업그레이드
check_autoupgrade() {
  local dir="$1"
  local dep="" ren=""
  for c in "$dir/.github/dependabot.yml" "$dir/.github/dependabot.yaml" "$dir/dependabot.yml"; do
    [ -f "$c" ] && dep="$c" && break
  done
  if [ -n "$dep" ]; then
    if grep -q 'package-ecosystem:[[:space:]]*"*terraform' "$dep" 2>/dev/null; then
      if grep -q 'ignore:' "$dep" 2>/dev/null; then
        ok "DEPENDABOT  terraform 생태계 + ignore 규칙 있음 ($dep)"
      else
        warn "DEPENDABOT  terraform 생태계 자동 업데이트가 켜져 있고 ignore 규칙이 없음 ($dep)"
      fi
    else
      ok "DEPENDABOT  terraform 생태계 없음 ($dep)"
    fi
  else
    warn "DEPENDABOT  설정 파일 없음 — GitHub 기본 Dependabot alerts/security updates 확인 필요"
  fi
  for c in "$dir/renovate.json" "$dir/renovate.json5" "$dir/.github/renovate.json" "$dir/.renovaterc"; do
    [ -f "$c" ] && ren="$c" && break
  done
  if [ -n "$ren" ]; then
    warn "RENOVATE  설정 있음 ($ren) — hashicorp/* 패키지 규칙 일시 중지 확인"
  else
    ok "RENOVATE  설정 없음"
  fi
}

# ---------------------------------------------------------------- 5) 워크플로
check_workflows() {
  local dir="$1" hits=0
  for f in $(find "$dir/.github/workflows" -maxdepth 1 -type f \( -name '*.yml' -o -name '*.yaml' \) 2>/dev/null); do
    if grep -qE 'terraform[[:space:]]+init[^\n]*-upgrade|providers[[:space:]]+lock[^\n]*-upgrade' "$f" 2>/dev/null; then
      warn "WORKFLOW  $(basename "$f") 에 terraform init -upgrade 포함"; hits=$((hits+1))
    fi
    if grep -qE ':latest([[:space:]".,;]|$)' "$f" 2>/dev/null; then
      warn "WORKFLOW  $(basename "$f") 에 :latest 태그"; hits=$((hits+1))
    fi
  done
  [ "$hits" -eq 0 ] && ok "WORKFLOW  -upgrade / :latest 사용 없음"
}

# ---------------------------------------------------------------- 6) 로그 IOC
check_log() {
  local log="$1" ip d total=0
  [ -f "$log" ] || { crit "LOG  파일 없음: $log"; return; }
  for ip in "${IOC_IPS[@]}"; do
    local c; c=$(grep -cF "$ip" "$log" 2>/dev/null || true)
    if [ "${c:-0}" -gt 0 ]; then crit "IOC  IP $ip  ${c}건"; total=$((total+c)); fi
  done
  for d in "${IOC_DOMAINS[@]}"; do
    local c; c=$(grep -cF "$d" "$log" 2>/dev/null || true)
    if [ "${c:-0}" -gt 0 ]; then crit "IOC  도메인 $d  ${c}건"; total=$((total+c)); fi
  done
  local e; e=$(grep -cF "$COMMIT_EMAIL" "$log" 2>/dev/null || true)
  if [ "${e:-0}" -gt 0 ]; then crit "IOC  커밋 이메일 $COMMIT_EMAIL  ${e}건"; total=$((total+e)); fi
  local b; b=$(grep -cE 'probe-[0-9]{4}|zz_probe_[0-9]{4}_test\.go|PROBE6404B' "$log" 2>/dev/null || true)
  if [ "${b:-0}" -gt 0 ]; then crit "IOC  공격자 브랜치/테스트 흔적  ${b}건"; total=$((total+b)); fi
  LOG_HITS="$total"
  if [ "$total" -eq 0 ]; then ok "IOC  0  지정한 로그에서 일치 항목 없음"; fi
}

# ---------------------------------------------------------------- main
run_checks() {
  local dir="$1" log="${2:-}"
  say ""
  say "HashiCorp HCSEC-2026-64 점검  $(date -u '+%Y-%m-%dT%H:%M:%SZ')  dir=$dir"
  say "--------------------------------------------------------------"
  check_lock "$dir"
  check_constraints "$dir"
  check_providers "$dir"
  check_autoupgrade "$dir"
  check_workflows "$dir"
  [ -n "$log" ] && check_log "$log"
  say "--------------------------------------------------------------"
  say "결과  OK=$OK  WARN=$WARN  FAIL=$CRIT"
  if [ "$CRIT" -gt 0 ]; then
    say "판정  위험 — IOC 일치 항목이 있습니다. 자격증명 회전·로그 보존 후 사고 대응 절차를 따르세요."
    return 1
  elif [ "$WARN" -gt 0 ]; then
    say "판정  확인 필요 — 위 경고 항목을 확인하세요. 새 릴리스는 12-05 이전 버전으로 고정하는 동안 받지 마세요."
    return 1
  fi
  say "판정  12-05 이전 버전 고정 상태로 보입니다. HashiCorp 키 회전 공지를 계속 확인하세요."
  return 0
}

self_test() {
  local tmp pass=0 fail=0 script rc
  script="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")"
  tmp=$(mktemp -d)
  mkdir -p "$tmp/a" "$tmp/b/.github/workflows" "$tmp/c/.github/workflows"

  # A: lock 없음 → LOCK 0 경고
  out=$(bash "$script" "$tmp/a" 2>&1 || true)
  if printf '%s' "$out" | grep -q 'LOCK 0'; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case A: LOCK 0 미검출"; fi

  # B: 고정 버전 + lock + dependabot ignore → 정상
  cat > "$tmp/b/.terraform.lock.hcl" <<'EOF'
provider "registry.terraform.io/hashicorp/aws" {
  version     = "6.75.0"
  constraints = "6.75.0"
}
provider "registry.terraform.io/hashicorp/azurerm" {
  version = "5.16.0"
}
EOF
  cat > "$tmp/b/.github/dependabot.yml" <<'EOF'
version: 2
updates:
  - package-ecosystem: "terraform"
    directory: "/"
    schedule:
      interval: "weekly"
    ignore:
      - dependency-name: "hashicorp/*"
EOF
  out=$(bash "$script" "$tmp/b" 2>&1 || true)
  if printf '%s' "$out" | grep -q 'PROVIDER terraform-provider-aws 6.75.0'; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case B: aws 버전 미검출"; fi
  if printf '%s' "$out" | grep -q 'DEPENDABOT  terraform 생태계 + ignore'; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case B: dependabot ignore 미검출"; fi

  # C: 느슨한 제약 + -upgrade + :latest
  printf 'terraform {\n  required_providers {\n    aws = {\n      version = ">= 5.0"\n    }\n  }\n}\n' > "$tmp/c/main.tf"
  cat > "$tmp/c/.github/workflows/ci.yml" <<'EOF'
jobs:
  plan:
    steps:
      - run: terraform init -upgrade
      - run: docker run hashicorp/terraform:latest version
EOF
  out=$(bash "$script" "$tmp/c" 2>&1 || true)
  if printf '%s' "$out" | grep -q 'TFCONSTRAINT 1'; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case C: 느슨한 제약 미검출"; fi
  if printf '%s' "$out" | grep -q 'terraform init -upgrade'; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case C: -upgrade 미검출"; fi
  if printf '%s' "$out" | grep -q ':latest 태그'; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case C: latest 태그 미검출"; fi

  # D: 로그 IOC
  cat > "$tmp/log_hit.txt" <<'EOF'
2026-12-05T13:59:46Z workflow docs-check posting to 196135808be492.app.lhr.life
2026-12-05T14:07:45Z POST http://32.197.127.15:8443/secrets
commit author: Vault Automation <github-team-secure-vault-core@ibm.com>
branch probe-6404-az1 created
EOF
  out=$(bash "$script" --log "$tmp/log_hit.txt" "$tmp/a" 2>&1 || true)
  if printf '%s' "$out" | grep -q 'IOC  IP 32.197.127.15'; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case D: IP 미검출"; fi
  if printf '%s' "$out" | grep -q '커밋 이메일'; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case D: 커밋 이메일 미검출"; fi

  # E: 깨끗한 로그 → IOC 0
  echo "2026-12-05T10:00:00Z build ok" > "$tmp/log_clean.txt"
  out=$(bash "$script" --log "$tmp/log_clean.txt" "$tmp/b" 2>&1 || true)
  if printf '%s' "$out" | grep -q 'IOC  0'; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case E: IOC 0 미검출"; fi

  # F: 종료 코드 — 경고 있으면 1, 없으면 0
  bash "$script" "$tmp/b" >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case F: 정상 픽스처 종료코드 $rc"; fi
  bash "$script" "$tmp/a" >/dev/null 2>&1; rc=$?
  if [ "$rc" -eq 1 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "  FAIL case F: 경고 픽스처 종료코드 $rc"; fi

  rm -rf "$tmp"
  say ""
  say "SELF-TEST  PASS=${pass}  FAIL=${fail}"
  [ "$fail" -eq 0 ] || return 1
  return 0
}

# ---------------------------------------------------------------- args
TARGET=""
LOGFILE=""
case "${1:-}" in
  -h|--help) usage; exit 0 ;;
  --self-test) self_test; exit $? ;;
esac
while [ $# -gt 0 ]; do
  case "$1" in
    --log) LOGFILE="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) TARGET="$1"; shift ;;
  esac
done
[ -z "$TARGET" ] && TARGET="."
[ -d "$TARGET" ] || { echo "디렉터리가 아닙니다: $TARGET" >&2; usage; exit 2; }

run_checks "$TARGET" "$LOGFILE"
exit $?
