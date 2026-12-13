#!/usr/bin/env bash
# check_gpu_pod_isolation.sh — 임대 GPU 파드(멀티테넌트 GPU 클라우드) 격리 점검
#
# 확인하는 것
#   1) 파드에서 클라우드 메타데이터 서비스(IMDS, 169.254.169.254)가 응답하는지
#   2) 작업 디렉터리·공유 볼륨에 .env·키 파일·장기 자격증명이 있는지 (파일명만)
#   3) 공유 스토리지가 쓰기 가능으로 마운트되어 있는지, 저장 암호화(LUKS)가 있는지
#   4) 파드가 지워진 뒤 남은 볼륨·디렉터리가 있는지
#
# 바꾸는 것은 없습니다. 읽기(get/list/stat)만 하고 종료 코드로 결과를 알립니다.
#   0 = 조치 필요 없음     1 = 조치 필요     2 = 판별 불가(도구 없음·권한 없음)
#
# 사용법
#   bash check_gpu_pod_isolation.sh                  # 현재 디렉터리 기준
#   bash check_gpu_pod_isolation.sh --dir /workspace # 점검할 디렉터리 지정
#   bash check_gpu_pod_isolation.sh --json           # JSON 한 줄 출력
#   bash check_gpu_pod_isolation.sh --self-test      # 판정 로직 자체 점검(클라우드 불필요)
#
# 기준: Lava Security, "Cross-Tenant Escape in Neoclouds" (2026-12-10)
#       Runpod 보안 공지 EUR-IS-3 (2026-12-13)
#       확인 기준일 2026-12-14. 특정 CVE가 아니라 배포 설정 결함입니다.
#
# 주의: 이 스크립트는 진단만 합니다. 자격 증명 교체·데이터 이동은 사내 절차를 따르세요.

set -u

DIR="."
MODE="run"

for arg in "$@"; do
  case "$arg" in
    --self-test) MODE="self-test" ;;
    --json) MODE="json" ;;
    --dir) MODE="dir-next" ;;
    -h|--help) sed -n '1,30p' "$0"; exit 0 ;;
    *)
      if [ "$MODE" = "dir-next" ]; then DIR="$arg"; MODE="run"; fi
      ;;
  esac
done

NEED=0
UNKNOWN=0
LINES=""

say() { LINES="${LINES}$1
"; }
need() { NEED=1; say "[조치] $1"; }
hlp()  { say "         $1"; }
unk()  { UNKNOWN=1; say "[미확인] $1"; }
ok()   { say "[확인] $1"; }

have() { command -v "$1" >/dev/null 2>&1; }

# ---------------------------------------------------------------- 판정 로직
# judge_imds <http_code> <body_len>  ->  OPEN | TOKEN | CLOSED | UNKNOWN
judge_imds() {
  code="$1"; len="$2"
  case "$code" in
    000|"") echo "CLOSED" ;;
    200) if [ "${len:-0}" -gt 0 ]; then echo "OPEN"; else echo "UNKNOWN"; fi ;;
    401|403) echo "TOKEN" ;;
    404) echo "CLOSED" ;;
    *) echo "UNKNOWN" ;;
  esac
}

# judge_secret_files <count>  ->  CLEAN | REVIEW | RISK
judge_secret_files() {
  n="${1:-0}"
  if [ "$n" -eq 0 ]; then echo "CLEAN"
  elif [ "$n" -le 2 ]; then echo "REVIEW"
  else echo "RISK"; fi
}

# judge_shared_mount <rw 0/1> <nfs_like 0/1>  ->  OK | REVIEW
judge_shared_mount() {
  rw="$1"; net="$2"
  if [ "$rw" = "1" ] && [ "$net" = "1" ]; then echo "REVIEW"; else echo "OK"; fi
}

# judge_luks <crypt_count>  ->  OK | REVIEW
judge_luks() {
  if [ "${1:-0}" -gt 0 ]; then echo "OK"; else echo "REVIEW"; fi
}

# ---------------------------------------------------------------- 점검 1: IMDS
check_imds() {
  if ! have curl; then unk "curl이 없어 메타데이터 서비스 점검을 건너뜁니다"; return; fi

  tmp="${TMPDIR:-/tmp}/.imds_probe.$$"
  : > "$tmp" 2>/dev/null || tmp=""
  code=$(curl -s -o "${tmp:-/dev/null}" -w '%{http_code}' -m 3 \
         http://169.254.169.254/latest/meta-data/ 2>/dev/null) || code="000"
  len=0
  if [ -n "$tmp" ] && [ -f "$tmp" ]; then len=$(wc -c < "$tmp" | tr -d ' '); fi
  [ -z "$len" ] && len=0
  rm -f "$tmp"

  case "$(judge_imds "${code}" "${len}")" in
    OPEN) need "파드에서 메타데이터 서비스가 응답합니다 (HTTP ${code}, ${len} bytes). 호스트 자격 증명이 노출될 수 있는 환경입니다" ;;
    TOKEN) ok "메타데이터 서비스가 토큰을 요구합니다 (HTTP ${code}) — IMDSv2 방식" ;;
    CLOSED) ok "메타데이터 서비스가 응답하지 않습니다 (code=${code})" ;;
    *) unk "메타데이터 서비스 응답을 판별하지 못했습니다 (HTTP ${code})" ;;
  esac

  # user-data(cloud-init)는 호스트 부트스트랩 문서라 열리면 즉시 위험합니다
  if [ "${code}" = "200" ]; then
    ucode=$(curl -s -o /dev/null -w '%{http_code}' -m 3 \
            http://169.254.169.254/latest/user-data 2>/dev/null) || ucode="000"
    if [ "$ucode" = "200" ]; then
      need "메타데이터에서 cloud-init(user-data) 문서를 읽을 수 있습니다 — 호스트 계정 정보 노출 경로"
    fi
  fi
}

# ---------------------------------------------------------------- 점검 2: 시크릿 파일
check_secret_files() {
  if [ ! -d "$DIR" ]; then unk "디렉터리를 찾지 못했습니다: $DIR"; return; fi

  names=$(find "$DIR" -maxdepth 3 -type f \
            \( -name ".env" -o -name ".env.*" -o -name "*.pem" -o -name "id_rsa" \
               -o -name "id_ed25519" -o -name ".netrc" -o -name "credentials" \
               -o -name "*.tfstate" -o -name "*.tfvars" \) 2>/dev/null | head -20)
  n=$(printf '%s' "$names" | grep -c . 2>/dev/null || true)
  [ -z "$n" ] && n=0

  case "$(judge_secret_files "$n")" in
    CLEAN) ok "이름으로 찾은 시크릿 파일이 없습니다 (${DIR}, 깊이 3)" ;;
    REVIEW) need "시크릿 파일 ${n}개가 공유 볼륨에 있습니다. 시크릿 매니저·단기 토큰으로 옮기세요" ;;
    RISK) need "시크릿 파일 ${n}개가 공유 볼륨에 있습니다. 볼륨을 공유 스토리지로 쓰는 환경이면 지금 옮기세요" ;;
  esac
  if [ "$n" -gt 0 ]; then
    i=0
    while IFS= read -r path; do
      [ -z "$path" ] && continue
      hlp "$path"
      i=$((i + 1)); [ "$i" -ge 10 ] && break
    done <<EOF
$names
EOF
  fi

  if have grep; then
    keys=$(grep -rlIE --exclude-dir=.git \
             'AKIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{20,}|sk-[A-Za-z0-9]{20,}|hf_[A-Za-z0-9]{30,}' \
             "$DIR" 2>/dev/null | head -10)
    kn=$(printf '%s' "$keys" | grep -c . 2>/dev/null || true)
    [ -z "$kn" ] && kn=0
    if [ "$kn" -gt 0 ]; then
      need "장기 자격증명 패턴이 들어 있는 파일 ${kn}개 (파일명만 표시, 내용은 읽지 않음)"
      while IFS= read -r path; do
        [ -z "$path" ] && continue
        hlp "$path"
      done <<EOF
$keys
EOF
    else
      ok "AWS·GitHub·OpenAI·HuggingFace 장기 키 패턴이 보이지 않습니다"
    fi
  else
    unk "grep이 없어 자격증명 패턴 검사를 건너뜁니다"
  fi
}

# ---------------------------------------------------------------- 점검 3: 공유 마운트·암호화
check_mounts() {
  if [ ! -r /proc/mounts ]; then unk "/proc/mounts를 읽을 수 없습니다"; return; fi

  net=$(awk '$3 ~ /^(fuse|fuse\..*|nfs|nfs4|cifs|9p|virtiofs)$/ {print $2" ("$3", "$4")"}' /proc/mounts | head -10)
  nn=$(printf '%s' "$net" | grep -c . 2>/dev/null || true)
  [ -z "$nn" ] && nn=0
  rwflag=0
  if printf '%s' "$net" | grep -q '(.*rw'; then rwflag=1; fi

  if [ "$nn" -eq 0 ]; then
    ok "네트워크·공유 파일시스템 마운트가 보이지 않습니다"
  else
    case "$(judge_shared_mount "$rwflag" 1)" in
      REVIEW) need "공유 파일시스템이 쓰기 가능으로 마운트되어 있습니다 — 올리는 데이터는 암호화해서 넣으세요" ;;
      *) ok "공유 파일시스템 마운트 ${nn}개 (읽기 전용 또는 판별 불가)" ;;
    esac
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      hlp "$line"
    done <<EOF
$net
EOF
  fi

  crypt=0
  if have lsblk; then
    crypt=$(lsblk -o FSTYPE 2>/dev/null | grep -c 'crypto_LUKS' 2>/dev/null || true)
    [ -z "$crypt" ] && crypt=0
  fi
  if [ "$crypt" -gt 0 ]; then
    ok "LUKS 암호화 볼륨 ${crypt}개가 보입니다 (플랫폼 디스크 암호화 여부와 별개)"
  else
    ok "LUKS 흔적 없음 — 저장 암호화는 플랫폼 기본값에 의존합니다. 민감 데이터는 쓰기 전에 직접 암호화하세요"
  fi
}

# ---------------------------------------------------------------- 점검 4: 볼륨 잔여물
check_residue() {
  if [ ! -d "$DIR" ]; then return; fi
  top=$(find "$DIR" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')
  ok "하위 디렉터리 ${top}개 — 파드 삭제 뒤에도 남는지 콘솔에서 확인하세요"
  if have du; then
    big=$(du -sh "$DIR" 2>/dev/null | awk '{print $1}')
    [ -n "${big:-}" ] && ok "현재 사용량 ${big} (과금·잔여물 확인용)"
  fi
}

# ---------------------------------------------------------------- self-test
self_test() {
  fails=0; total=0
  chk() {
    total=$((total + 1))
    if [ "$2" = "$3" ]; then
      echo "  ok   $1 -> $2"
    else
      echo "  FAIL $1 -> $2 (기대 $3)"; fails=$((fails + 1))
    fi
  }
  echo "판정 로직 자체 점검"
  chk "IMDS 000 (연결 실패)"  "$(judge_imds 000 0)"   "CLOSED"
  chk "IMDS 200 12bytes"      "$(judge_imds 200 12)"  "OPEN"
  chk "IMDS 200 0byte"        "$(judge_imds 200 0)"   "UNKNOWN"
  chk "IMDS 401 (토큰 요구)"   "$(judge_imds 401 0)"   "TOKEN"
  chk "secret 0"              "$(judge_secret_files 0)" "CLEAN"
  chk "secret 2"              "$(judge_secret_files 2)" "REVIEW"
  chk "secret 5"              "$(judge_secret_files 5)" "RISK"
  chk "mount rw+net"          "$(judge_shared_mount 1 1)" "REVIEW"
  chk "mount ro+net"          "$(judge_shared_mount 0 1)" "OK"
  chk "luks 1"                "$(judge_luks 1)" "OK"
  chk "luks 0"                "$(judge_luks 0)" "REVIEW"
  echo
  echo "${total}건 중 ${fails}건 실패"
  [ "$fails" -eq 0 ] && return 0 || return 1
}

# ---------------------------------------------------------------- main
if [ "$MODE" = "self-test" ]; then
  self_test
  exit $?
fi

say "임대 GPU 파드 격리 점검  dir=${DIR}  $(date '+%Y-%m-%d %H:%M:%S')"
say ""
check_imds
check_secret_files
check_mounts
check_residue

if [ "$MODE" = "json" ]; then
  printf '{"need":%d,"unknown":%d,"lines":[' "$NEED" "$UNKNOWN"
  first=1
  printf '%s' "$LINES" | while IFS= read -r line; do
    [ -z "$line" ] && continue
    esc=$(printf '%s' "$line" | sed 's/\\/\\\\/g; s/"/\\"/g')
    if [ "$first" -eq 1 ]; then first=0; else printf ','; fi
    printf '"%s"' "$esc"
  done
  printf ']}\n'
else
  printf '%s' "$LINES"
fi

if [ "$NEED" -eq 1 ]; then exit 1; fi
if [ "$UNKNOWN" -eq 1 ]; then exit 2; fi
exit 0
