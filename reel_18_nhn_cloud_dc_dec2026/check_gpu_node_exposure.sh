#!/usr/bin/env bash
# check_gpu_node_exposure.sh — GPU 노드 침해 흔적 읽기 전용 점검
# 기준: 2026-12-06 NHN클라우드 공지 (전남광주 데이터센터 일부 서버, 엔비디아 GPU 드라이버 취약점 경유)
# 아무것도 변경하지 않습니다. 설정·버전·소켓·파일 목록을 읽고 판단만 출력합니다.
# 사용: bash check_gpu_node_exposure.sh [--since 2026-11-29] [--strict] [--self-test]
set -u

SINCE="2026-11-29"
STRICT=0
SELF_TEST=0

usage() {
  cat <<'EOF'
사용법: bash check_gpu_node_exposure.sh [옵션]

  --since DATE    침입 시도로 특정된 기준일 (기본: 2026-11-29)
  --strict        경고가 1개 이상이면 종료 코드 1
  --self-test     파서 로직만 픽스처로 검증하고 종료
  -h, --help      이 도움말

읽기 전용입니다. 드라이버를 설치·재시작하지 않고, 커널 모듈을 내리지 않으며,
외부로 요청을 보내지도 않습니다. 출력된 목록을 보고 조치 여부를 판단합니다.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --since) SINCE="${2:-}"; shift 2 ;;
    --strict) STRICT=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage; exit 1 ;;
  esac
done

OK=0; WARN=0; INFO=0
ok()   { printf '  [OK]   %s\n' "$*"; OK=$((OK+1)); }
warn() { printf '  [WARN] %s\n' "$*"; WARN=$((WARN+1)); }
info() { printf '  [INFO] %s\n' "$*"; INFO=$((INFO+1)); }

have() { command -v "$1" >/dev/null 2>&1; }

# ---------------------------------------------------------------- parsers
# "535.104.05" 같은 드라이버 버전에서 major.minor만 뽑는다 (branch 비교용)
ver_branch() {
  printf '%s' "$1" | sed -E 's/^[^0-9]*//' | awk -F. '{print $1"."$2}'
}

# a<b 이면 0, 아니면 1  (점 표기 버전 비교)
ver_lt() {
  local a="$1" b="$2"
  [ "$a" = "$b" ] && return 1
  local IFS=.
  local -a A=($a) B=($b)
  local i n=${#A[@]}
  [ ${#B[@]} -gt "$n" ] && n=${#B[@]}
  for ((i=0; i<n; i++)); do
    local x="${A[i]:-0}" y="${B[i]:-0}"
    case "$x" in ''|*[!0-9]*) x=0 ;; esac
    case "$y" in ''|*[!0-9]*) y=0 ;; esac
    if [ "$x" -lt "$y" ]; then return 0; fi
    if [ "$x" -gt "$y" ]; then return 1; fi
  done
  return 1
}

# ss -tunp 출력에서 사설·루프백이 아닌 ESTABLISHED 연결만 "ip:port|proc" 로
parse_remote_conns() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  awk '
    $1=="tcp" || $1=="udp" {
      peer=$6; proc=""
      for (i=7; i<=NF; i++) { line=line" "$i }
      if (match(line, /"[^"]+"/)) { proc=substr(line, RSTART+1, RLENGTH-2) }
      n=split(peer, p, ":")
      ip=p[1]; for (k=2;k<n;k++) ip=ip":"p[k]
      port=p[n]
      if (ip=="127.0.0.1" || ip=="::1" || ip=="*" || ip ~ /^0\.0\.0\.0$/ || ip ~ /^::$/) next
      if (ip ~ /^10\./) next
      if (ip ~ /^192\.168\./) next
      if (ip ~ /^172\.(1[6-9]|2[0-9]|3[01])\./) next
      if (ip ~ /^169\.254\./) next
      if (ip ~ /^fe80:/) next
      print ip ":" port "|" (proc==""?"-":proc)
    }' "$f" | sort -u
}

# find -newermt 출력에서 점검 대상만 "경로" 로
parse_recent() {
  local f="$1"
  [ -r "$f" ] || { echo "missing"; return; }
  grep -vE '^[[:space:]]*$' "$f" | sed -E 's#^\./##' | sort -u
}

# nvidia-container-toolkit 버전 문자열에서 숫자만 (v1.14.6 → 1.14.6)
parse_ctk_ver() {
  printf '%s' "$1" | grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1
}

# ---------------------------------------------------------------- self test
if [ "$SELF_TEST" -eq 1 ]; then
  TMPD="$(mktemp -d)"
  trap 'rm -rf "$TMPD"' EXIT
  fail=0
  expect() { if [ "$2" != "$3" ]; then echo "FAIL $1: got '$2' want '$3'"; fail=1; fi; }

  expect "branch-1" "$(ver_branch '535.104.05')" "535.104"
  expect "branch-2" "$(ver_branch '550.54')" "550.54"
  expect "branch-3" "$(ver_branch '  470.239.06')" "470.239"

  ver_lt "535.104" "535.113" && r=lt || r=ge
  expect "verlt-1" "$r" "lt"
  ver_lt "550.54" "535.113" && r=lt || r=ge
  expect "verlt-2" "$r" "ge"
  ver_lt "535.104" "535.104" && r=lt || r=ge
  expect "verlt-3" "$r" "ge"

  cat > "$TMPD/ss.txt" <<'EOF'
Netid State  Recv-Q Send-Q Local Address:Port Peer Address:Port Process
tcp   ESTAB  0      0      10.0.3.14:44321    52.78.19.4:443    users:(("python3",pid=812,fd=7))
tcp   ESTAB  0      0      10.0.3.14:22       10.0.3.1:51234    users:(("sshd",pid=901,fd=3))
tcp   ESTAB  0      0      10.0.3.14:40001    172.16.4.9:8080   users:(("node",pid=644,fd=21))
tcp   ESTAB  0      0      10.0.3.14:40002    127.0.0.1:6379    users:(("redis-cli",pid=77,fd=5))
EOF
  out="$(parse_remote_conns "$TMPD/ss.txt")"
  expect "conn-count" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" "1"
  expect "conn-1" "$(printf '%s\n' "$out" | head -1)" "52.78.19.4:443|python3"

  cat > "$TMPD/find.txt" <<'EOF'
./etc/cron.d/backup
./usr/local/bin/gpu-collectd
./tmp/.x

EOF
  out="$(parse_recent "$TMPD/find.txt")"
  expect "recent-count" "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" "3"
  expect "recent-1" "$(printf '%s\n' "$out" | head -1)" "etc/cron.d/backup"

  expect "ctk-1" "$(parse_ctk_ver 'NVIDIA Container Toolkit CLI version 1.17.3')" "1.17.3"
  expect "ctk-2" "$(parse_ctk_ver 'v1.14.6')" "1.14.6"

  if [ "$fail" -eq 0 ]; then
    echo "SELF-TEST OK (파서 11건)"
    exit 0
  fi
  echo "SELF-TEST FAILED"
  exit 1
fi

# ---------------------------------------------------------------- 1. GPU 스택
echo "1. GPU 드라이버 · 컨테이너 툴킷"
DRV=""
if have nvidia-smi && nvidia-smi -L >/dev/null 2>&1; then
  DRV="$(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null | head -1 | tr -d ' ')"
  GPUCNT="$(nvidia-smi -L 2>/dev/null | grep -c '^GPU')"
  info "GPU ${GPUCNT}개 · nvidia-smi 드라이버 ${DRV:-확인불가}"
else
  info "nvidia-smi 없음 또는 드라이버 미로드 (CPU 노드면 정상)"
fi

if [ -r /proc/driver/nvidia/version ]; then
  KMOD="$(awk '{print $8}' /proc/driver/nvidia/version 2>/dev/null | head -1)"
  info "커널 모듈 버전 ${KMOD:-확인불가}"
  if [ -n "$DRV" ] && [ -n "$KMOD" ] && [ "$(ver_branch "$DRV")" != "$(ver_branch "$KMOD")" ]; then
    warn "사용자 영역($DRV)과 커널 모듈($KMOD) 버전이 다릅니다 — 업그레이드 후 재부팅이 안 된 상태일 수 있습니다"
  fi
else
  info "/proc/driver/nvidia/version 없음 (모듈 미로드)"
fi

if have modinfo; then
  MT="$(modinfo nvidia 2>/dev/null | awk -F: '/^version:/ {gsub(/ /,"",$2); print $2}')"
  [ -n "${MT:-}" ] && info "modinfo nvidia version $MT"
fi

PKG=""
if have dpkg-query; then
  PKG="$(dpkg-query -W -f='${Package} ${Version}\n' 'nvidia-driver-*' 'libnvidia-compute-*' 2>/dev/null | head -3 | paste -sd' ' -)"
elif have rpm; then
  PKG="$(rpm -qa 'nvidia*' 2>/dev/null | head -3 | paste -sd' ' -)"
fi
[ -n "${PKG:-}" ] && info "설치 패키지: $PKG"

CTK=""
if have nvidia-ctk; then
  CTK="$(parse_ctk_ver "$(nvidia-ctk --version 2>/dev/null | head -2 | paste -sd' ' -)")"
  info "nvidia-ctk ${CTK:-확인불가}"
elif [ -x /usr/bin/nvidia-container-toolkit ]; then
  CTK="$(parse_ctk_ver "$(/usr/bin/nvidia-container-toolkit --version 2>/dev/null | head -1)")"
  info "nvidia-container-toolkit ${CTK:-확인불가}"
else
  info "nvidia-ctk 없음 (GPU 컨테이너를 쓰지 않으면 정상)"
fi

if [ -n "${CTK:-}" ]; then
  if ver_lt "$CTK" "1.16.0"; then
    warn "Container Toolkit $CTK 는 1.16.0 미만입니다 — 배포판 최신 보안 패치 버전과 대조하세요"
  else
    ok "Container Toolkit $CTK (1.16.0 이상)"
  fi
fi

CFG="/etc/nvidia-container-runtime/config.toml"
if [ -r "$CFG" ]; then
  if grep -qE '^\s*no-cgroups\s*=\s*true' "$CFG" 2>/dev/null; then
    warn "$CFG 에 no-cgroups = true — 컨테이너가 GPU 장치를 직접 잡습니다. 필요 여부를 확인하세요"
  else
    ok "nvidia-container-runtime cgroup 격리 유지"
  fi
else
  info "$CFG 없음"
fi
echo

# ---------------------------------------------------------------- 2. 이그레스
echo "2. ${SINCE} 이후 아웃바운드 흔적"
SSOUT=""
if have ss; then
  SSOUT="$(ss -tunp 2>/dev/null)"
elif have netstat; then
  SSOUT="$(netstat -tunp 2>/dev/null | tail -n +3)"
fi
TMPSS="$(mktemp)"
printf '%s\n' "$SSOUT" > "$TMPSS"
CONNS="$(parse_remote_conns "$TMPSS")"
rm -f "$TMPSS"
if [ -z "$CONNS" ] || [ "$CONNS" = "missing" ]; then
  ok "지금 열려 있는 외부 연결 없음 (현재 시점 기준)"
else
  warn "외부로 열린 연결 $(printf '%s\n' "$CONNS" | wc -l | tr -d ' ')건 — 프로세스와 목적지를 확인하세요"
  printf '%s\n' "$CONNS" | sed 's/^/         /'
fi

if have journalctl; then
  N="$(journalctl --since "$SINCE" 2>/dev/null | grep -ciE 'nvidia|gpu' || true)"
  [ "${N:-0}" -gt 0 ] && info "systemd 저널의 GPU 관련 기록 ${N}건 — 크래시·모듈 재로드 시각을 확인하세요"
fi

for d in /etc/systemd/system /etc/cron.d /etc/cron.daily /var/spool/cron; do
  [ -d "$d" ] || continue
  TMPF="$(mktemp)"
  find "$d" -maxdepth 2 -type f -newermt "$SINCE" 2>/dev/null > "$TMPF"
  R="$(parse_recent "$TMPF")"
  rm -f "$TMPF"
  if [ -n "$R" ]; then
    warn "${SINCE} 이후 $d 에서 수정된 파일 — 예약 작업·서비스 추가 여부 확인"
    printf '%s\n' "$R" | sed 's/^/         /'
  fi
done
echo

# ---------------------------------------------------------------- 3. 권한·키
echo "3. 관리자 권한 · 키 · 계정"
if have getent; then
  SUDOERS="$(getent group sudo 2>/dev/null | cut -d: -f4)"
  WHEEL="$(getent group wheel 2>/dev/null | cut -d: -f4)"
  ALL="$(printf '%s,%s' "${SUDOERS:-}" "${WHEEL:-}" | sed 's/^,*//; s/,*$//')"
  if [ -n "$ALL" ]; then
    info "관리자 그룹 구성원: $ALL"
    case "$ALL" in *,*) warn "관리자 권한 계정이 2개 이상입니다 — 사고 시 계정별 세션·키를 따로 확인해야 합니다" ;; esac
  else
    ok "관리자 그룹 구성원 없음"
  fi
fi

for k in /root/.ssh/authorized_keys /home/*/.ssh/authorized_keys; do
  [ -r "$k" ] || continue
  C="$(grep -cvE '^\s*(#|$)' "$k" 2>/dev/null || echo 0)"
  [ "${C:-0}" -gt 0 ] && info "$k 키 ${C}개"
done

if [ -d /root/.ssh ]; then
  TMPF="$(mktemp)"
  find /root/.ssh /home/*/.ssh -maxdepth 1 -type f -newermt "$SINCE" 2>/dev/null > "$TMPF"
  R="$(parse_recent "$TMPF")"
  rm -f "$TMPF"
  [ -n "$R" ] && { warn "${SINCE} 이후 수정된 SSH 키 파일"; printf '%s\n' "$R" | sed 's/^/         /'; }
fi

if have docker; then
  N="$(docker ps --format '{{.Names}} {{.Image}}' 2>/dev/null | grep -ci nvidia || true)"
  info "nvidia 이미지로 도는 컨테이너 ${N:-0}개"
  PRIV="$(docker ps --format '{{.Names}}' 2>/dev/null | while read -r c; do
      [ -z "$c" ] && continue
      if docker inspect -f '{{.HostConfig.Privileged}}' "$c" 2>/dev/null | grep -q true; then echo "$c"; fi
    done | paste -sd' ' -)"
  [ -n "${PRIV:-}" ] && warn "privileged 컨테이너: $PRIV — GPU 노드에서는 호스트 탈출 경로가 됩니다"
fi
echo

echo "요약: OK $OK · WARN $WARN · INFO $INFO"
echo "이 스크립트는 읽기 전용입니다. 실제 조치(드라이버 패치·키 회전·권한 축소)는 변경 창구를 거쳐 적용하세요."
echo "참고: 특정 CVE 번호는 2026-12-07 기준 공개되지 않았습니다. 벤더 권고가 나오면 버전 비교 기준을 그 값으로 바꾸세요."

if [ "$STRICT" -eq 1 ] && [ "$WARN" -gt 0 ]; then exit 1; fi
exit 0
