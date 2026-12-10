#!/usr/bin/env bash
# check_tf_secrets_audit.sh
# HashiCorp HCP Terraform 비인가 접근 사고(HCSEC-2026-64, 2026-12-09) 대응용 읽기 전용 점검 스크립트.
#
# 목적: Terraform 저장소와 state 사본에서 "복구 후 교체해야 할 자격증명"의 위치를 먼저 세어 둔다.
#       값을 출력하지 않고 키 이름과 파일 위치만 보여 준다.
# 동작: 읽기만 한다. 파일 생성·수정·삭제, terraform init/plan/apply, 네트워크 호출 없음.
# 사용:
#   bash check_tf_secrets_audit.sh            # 현재 디렉터리
#   bash check_tf_secrets_audit.sh --dir /srv/infra
#   bash check_tf_secrets_audit.sh --self-test
# 종료 코드: 0=발견 없음, 1=확인 권고, 2=즉시 조치 권고(스크립트 오류는 99)
set -u

TARGET="."
MODE="scan"

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) TARGET="${2:-}"; shift 2 ;;
    --self-test) MODE="selftest"; shift ;;
    -h|--help) sed -n '2,17p' "$0"; exit 0 ;;
    *) echo "알 수 없는 옵션: $1 (--help 참고)" >&2; exit 99 ;;
  esac
done

FINDINGS=""
add() { FINDINGS="${FINDINGS}$1|$2|$3
"; }

have_git="no"
if git -C "$TARGET" rev-parse --is-inside-work-tree >/dev/null 2>&1; then have_git="yes"; fi

scan_dir() {
  local d="$1"
  FINDINGS=""

  # 01. state 파일 존재 여부
  local states
  states=$(find "$d" -maxdepth 6 -type f \( -name '*.tfstate' -o -name '*.tfstate.backup' \) 2>/dev/null | head -50)
  if [ -n "$states" ]; then
    while IFS= read -r f; do
      add "WARN" "STATE_PRESENT" "state 파일이 디스크에 있음: ${f#$d/}"
      if [ "$have_git" = "yes" ] && git -C "$d" ls-files --error-unmatch "${f#$d/}" >/dev/null 2>&1; then
        add "CRIT" "STATE_TRACKED" "state가 git 추적 대상임(평문 시크릿 포함 가능): ${f#$d/}"
      fi
    done <<EOF
$states
EOF
  fi

  # 02. state 안의 시크릿 키 이름
  if [ -n "$states" ]; then
    while IFS= read -r f; do
      local keys
      keys=$(grep -ohiE '"[A-Za-z0-9_.-]*(password|passwd|secret|token|private_key|access_key|api_key|credential|connection_string)[A-Za-z0-9_.-]*"[[:space:]]*:' "$f" 2>/dev/null | sed 's/[[:space:]]*:$//' | sort -u | head -20)
      if [ -n "$keys" ]; then
        add "CRIT" "STATE_SECRET_KEYS" "state에 자격증명으로 보이는 키가 있음(${f#$d/}): $(echo "$keys" | tr '\n' ' ')"
      fi
    done <<EOF
$states
EOF
  fi

  # 03. .gitignore가 state를 무시하는지
  if [ -n "$states" ]; then
    if [ ! -f "$d/.gitignore" ] || ! grep -qE '(^|/)\*?\.tfstate' "$d/.gitignore" 2>/dev/null; then
      add "WARN" "GITIGNORE_TFSTATE" ".gitignore에 *.tfstate 규칙이 없음"
    fi
  fi

  # 04. tfvars 평문 시크릿
  local tfvars
  tfvars=$(find "$d" -maxdepth 6 -type f -name '*.tfvars' 2>/dev/null | head -50)
  if [ -n "$tfvars" ]; then
    while IFS= read -r f; do
      local hits
      hits=$(grep -ohiE '^[[:space:]]*[A-Za-z0-9_-]*(password|passwd|secret|token|private_key|access_key|api_key|credential)[A-Za-z0-9_-]*[[:space:]]*=' "$f" 2>/dev/null | sed 's/[[:space:]]*=$//' | sort -u | head -20)
      if [ -n "$hits" ]; then
        add "WARN" "TFVARS_SECRET" "tfvars에 평문 시크릿 변수: ${f#$d/} → $(echo "$hits" | tr '\n' ' ')"
      fi
    done <<EOF
$tfvars
EOF
  fi

  # 05. lock 파일 고정 여부 (.tf가 있는 디렉터리마다)
  local tfs lock_dirs missing=""
  tfs=$(find "$d" -maxdepth 6 -type f -name '*.tf' -not -path '*/.terraform/*' 2>/dev/null | head -200)
  if [ -n "$tfs" ]; then
    lock_dirs=$(echo "$tfs" | xargs -n1 dirname 2>/dev/null | sort -u)
    while IFS= read -r dir; do
      [ -z "$dir" ] && continue
      if [ ! -f "$dir/.terraform.lock.hcl" ]; then
        rel="${dir#"$d"}"; rel="${rel#/}"; [ -z "$rel" ] && rel="."
        missing="${missing}${rel} "$'\n'
      fi
    done <<EOF
$lock_dirs
EOF
    if [ -n "${missing:-}" ]; then
      add "WARN" "LOCK_MISSING" "provider 고정(.terraform.lock.hcl)이 없는 디렉터리: $(echo "$missing" | tr '\n' ' ' | sed 's/ *$//')"
    fi
  fi

  # 06. 자동 업그레이드 설정(Dependabot/Renovate)
  local dep
  for dep in "$d/.github/dependabot.yml" "$d/.github/dependabot.yaml" "$d/dependabot.yml" "$d/renovate.json" "$d/.github/renovate.json" "$d/.renovaterc" "$d/renovaterc.json"; do
    [ -f "$dep" ] || continue
    if grep -qiE 'terraform|hashicorp' "$dep" 2>/dev/null; then
      add "WARN" "AUTO_UPGRADE" "Terraform 자동 업그레이드 설정이 있음(조사 종료까지 일시 중지 권고): ${dep#$d/}"
    fi
  done

  # 07. HCP Terraform(원격 백엔드) 사용 여부
  if [ -n "$tfs" ]; then
    local hcp
    hcp=$(echo "$tfs" | xargs grep -lE 'cloud[[:space:]]*\{|backend[[:space:]]+"remote"|app\.terraform\.io|TFE_HOSTNAME' 2>/dev/null | head -5)
    if [ -n "$hcp" ]; then
      add "INFO" "HCP_BACKEND" "HCP Terraform(원격 실행/state) 사용 흔적: $(echo "$hcp" | sed "s#$d/##g" | tr '\n' ' ')"
    fi
  fi

  # 08. 평문 환경 파일
  local envs
  envs=$(find "$d" -maxdepth 3 -type f \( -name '.env' -o -name '.env.*' \) -not -name '*.example' -not -name '*.sample' 2>/dev/null | head -20)
  if [ -n "$envs" ]; then
    while IFS= read -r f; do
      if grep -qiE '(password|secret|token|key)=' "$f" 2>/dev/null; then
        add "WARN" "ENV_PLAINTEXT" ".env에 자격증명으로 보이는 항목: ${f#$d/}"
      fi
    done <<EOF
$envs
EOF
  fi
}

print_report() {
  local d="$1" crit warn info
  crit=$(printf '%s' "$FINDINGS" | grep -c '^CRIT|' || true)
  warn=$(printf '%s' "$FINDINGS" | grep -c '^WARN|' || true)
  info=$(printf '%s' "$FINDINGS" | grep -c '^INFO|' || true)

  echo "HCP Terraform 대응 점검 · 대상: $(cd "$d" && pwd)"
  echo "읽기 전용 · 파일을 만들거나 바꾸지 않습니다"
  echo "------------------------------------------------------------"
  if [ -z "$FINDINGS" ]; then
    echo "발견 없음: state·tfvars·lock·자동 업그레이드에서 손볼 항목이 없습니다."
  else
    printf '%s' "$FINDINGS" | while IFS='|' read -r sev id msg; do
      [ -z "${sev:-}" ] && continue
      case "$sev" in
        CRIT) tag="[즉시] " ;;
        WARN) tag="[확인] " ;;
        *)    tag="[참고] " ;;
      esac
      printf '%s%s  %s\n' "$tag" "$id" "$msg"
    done
  fi
  echo "------------------------------------------------------------"
  printf '요약: 즉시 %s · 확인 %s · 참고 %s\n' "$crit" "$warn" "$info"
  if [ "$crit" -gt 0 ]; then
    echo "다음: state에 든 자격증명의 소유자와 교체 경로를 먼저 적고, git 추적 state는 이력에서 제거하십시오."
    return 2
  elif [ "$warn" -gt 0 ]; then
    echo "다음: lock 파일 고정과 자동 업그레이드 중지부터 적용하십시오(HashiCorp 권고)."
    return 1
  fi
  return 0
}

run_selftest() {
  local tmp pass=0 fail=0
  tmp=$(mktemp -d)
  mkdir -p "$tmp/dirty/.github" "$tmp/dirty/sub" "$tmp/clean/.github"

  cat > "$tmp/dirty/main.tf" <<'EOF'
terraform { cloud { organization = "example" } }
EOF
  cat > "$tmp/dirty/terraform.tfstate" <<'EOF'
{"resources":[{"instances":[{"attributes":{"password":"hunter2","access_key":"AKIAEXAMPLE","secret_key":"abc"}}]}]}
EOF
  cat > "$tmp/dirty/terraform.tfvars" <<'EOF'
db_password = "s3cr3t"
EOF
  printf 'node_modules/\n' > "$tmp/dirty/.gitignore"
  cat > "$tmp/dirty/.github/dependabot.yml" <<'EOF'
version: 2
updates:
  - package-ecosystem: "terraform"
    directory: "/"
EOF
  printf 'API_TOKEN=abc123\n' > "$tmp/dirty/.env"
  cat > "$tmp/dirty/sub/main.tf" <<'EOF'
resource "null_resource" "x" {}
EOF

  cat > "$tmp/clean/main.tf" <<'EOF'
terraform { required_providers { aws = { source = "hashicorp/aws" } } }
EOF
  printf 'provider "registry.terraform.io/hashicorp/aws" { version = "6.75.0" }\n' > "$tmp/clean/.terraform.lock.hcl"
  printf '*.tfstate\n.env\n' > "$tmp/clean/.gitignore"
  printf 'version: 2\nupdates:\n  - package-ecosystem: "github-actions"\n' > "$tmp/clean/.github/dependabot.yml"

  local has_git_saved="$have_git"
  have_git="no"

  scan_dir "$tmp/dirty"
  for id in STATE_PRESENT STATE_SECRET_KEYS GITIGNORE_TFSTATE TFVARS_SECRET LOCK_MISSING AUTO_UPGRADE HCP_BACKEND ENV_PLAINTEXT; do
    if printf '%s' "$FINDINGS" | grep -q "|$id|"; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: $id 미탐지"; fi
  done
  print_report "$tmp/dirty" >/dev/null; local rc=$?
  if [ "$rc" -eq 2 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: dirty 종료코드 $rc (기대 2)"; fi

  scan_dir "$tmp/clean"
  if ! printf '%s' "$FINDINGS" | grep -q 'STATE_SECRET_KEYS\|TFVARS_SECRET\|LOCK_MISSING\|AUTO_UPGRADE\|ENV_PLAINTEXT'; then
    pass=$((pass+1))
  else
    fail=$((fail+1)); echo "FAIL: clean 디렉터리에서 오탐"; printf '%s' "$FINDINGS"
  fi
  print_report "$tmp/clean" >/dev/null; rc=$?
  if [ "$rc" -eq 0 ]; then pass=$((pass+1)); else fail=$((fail+1)); echo "FAIL: clean 종료코드 $rc (기대 0)"; fi

  have_git="$has_git_saved"
  rm -rf "$tmp"
  printf 'self-test: %s/%s 통과\n' "$pass" "$((pass+fail))"
  [ "$fail" -eq 0 ] || return 1
}

if [ "$MODE" = "selftest" ]; then
  run_selftest || exit 1
  exit 0
fi

if [ ! -d "$TARGET" ]; then
  echo "대상 디렉터리가 없습니다: $TARGET" >&2
  exit 99
fi

scan_dir "$TARGET"
print_report "$TARGET"
exit $?
