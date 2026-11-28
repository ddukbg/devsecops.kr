#!/usr/bin/env bash
# check_pqc_tls.sh — 하이브리드 키 교환(X25519MLKEM768) 협상 여부 점검
# 읽기 전용. 대상 서버에 변경을 가하지 않고 TLS 핸드셰이크만 시도한다.
#
# 사용:
#   ./check_pqc_tls.sh naver.com kakao.com github.com
#   ./check_pqc_tls.sh --file hosts.txt --csv > pqc_audit.csv
#   cat hosts.txt | ./check_pqc_tls.sh
#
# 필요한 것: OpenSSL 3.5 이상 (이 버전부터 X25519MLKEM768 그룹 이름을 안다)
# 판정:
#   PQ        하이브리드 X25519MLKEM768 협상 (수집 후 복호화 위협에 대해 키 교환이 보호됨)
#   CLASSIC   TLS 1.3 이지만 클래식 그룹(X25519/P-256)으로 협상
#   TLS12     TLS 1.2 이하 — 하이브리드 그룹은 TLS 1.3 전용이라 해당 없음
#   NO_TLS13  TLS 1.3 협상 실패
#   FAIL      연결 실패 (DNS·방화벽·미들박스 분할 차단 등 — 미적용과 구분해 읽어야 함)

set -uo pipefail

TIMEOUT=10
CSV=0
FILE=""
HOSTS=()

usage() {
  sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
  exit "${1:-0}"
}

while [ $# -gt 0 ]; do
  case "$1" in
    --csv) CSV=1; shift ;;
    --timeout) TIMEOUT="${2:-10}"; shift 2 ;;
    -f|--file) FILE="${2:-}"; shift 2 ;;
    -h|--help) usage 0 ;;
    -*) echo "알 수 없는 옵션: $1" >&2; usage 2 ;;
    *) HOSTS+=("$1"); shift ;;
  esac
done

if [ -n "$FILE" ]; then
  if [ ! -r "$FILE" ]; then echo "파일을 읽을 수 없습니다: $FILE" >&2; exit 2; fi
  while IFS= read -r line; do
    case "$line" in \#*|"") continue ;; esac
    HOSTS+=("$line")
  done < "$FILE"
fi

if [ ${#HOSTS[@]} -eq 0 ]; then
  if [ ! -t 0 ]; then
    while IFS= read -r line; do
      case "$line" in \#*|"") continue ;; esac
      HOSTS+=("$line")
    done
  fi
fi

if [ ${#HOSTS[@]} -eq 0 ]; then
  echo "도메인을 하나 이상 지정하세요." >&2
  usage 2
fi

# ── OpenSSL 버전 확인 ────────────────────────────────────────
OSSL_RAW="$(openssl version 2>/dev/null)"
if [ -z "$OSSL_RAW" ]; then
  echo "openssl 을 찾을 수 없습니다." >&2
  exit 2
fi
OSSL_VER="${OSSL_RAW#OpenSSL }"
OSSL_VER="${OSSL_VER%% *}"
MAJ="${OSSL_VER%%.*}"
REST="${OSSL_VER#*.}"
MIN="${REST%%.*}"
if [ "$MAJ" -lt 3 ] || { [ "$MAJ" -eq 3 ] && [ "$MIN" -lt 5 ]; }; then
  echo "OpenSSL ${OSSL_VER} — 3.5 이상이어야 X25519MLKEM768 을 점검할 수 있습니다." >&2
  echo "이 버전에서는 이 그룹을 모르므로 결과가 항상 CLASSIC 로 나옵니다." >&2
  exit 2
fi

TO=""
if command -v timeout >/dev/null 2>&1; then TO="timeout ${TIMEOUT}"; fi

field() {
  # 출력에서 "키: 값" 형태의 한 줄을 찾아 값만 돌려준다 (awk 없는 환경 대응)
  local line
  while IFS= read -r line; do
    case "$line" in
      "$2"*) printf '%s' "${line#"$2"}" | tr -d '\r'; return 0 ;;
    esac
  done <<EOF
$1
EOF
  return 1
}

if [ "$CSV" -eq 1 ]; then
  echo "host,tls_version,ciphersuite,group,verdict"
else
  echo "OpenSSL ${OSSL_VER} · 타임아웃 ${TIMEOUT}s · 읽기 전용"
  printf '%-28s %-8s %-18s %s\n' "HOST" "TLS" "GROUP" "VERDICT"
  printf '%-28s %-8s %-18s %s\n' "----------------------------" "--------" "------------------" "-----------------------------"
fi

PQ=0; CLASSIC=0; OTHER=0

for raw in "${HOSTS[@]}"; do
  host="${raw%%/*}"
  host="${host#http://}"; host="${host#https://}"
  host="${host%%:*}"; host="${host%%,*}"
  host="$(printf '%s' "$host" | tr -d '[:space:]')"
  [ -z "$host" ] && continue

  out="$($TO openssl s_client -connect "${host}:443" -servername "$host" -brief </dev/null 2>&1 || true)"

  ver="$(field "$out" "Protocol version: ")"
  cs="$(field "$out" "Ciphersuite: ")"
  grp="$(field "$out" "Negotiated TLS1.3 group: ")"

  if [ -z "$ver" ]; then
    verdict="FAIL"
    OTHER=$((OTHER+1))
  elif printf '%s' "$ver" | grep -qE 'TLSv1\.[23]' ; then
    if [ -n "$grp" ] && printf '%s' "$grp" | grep -qi 'MLKEM'; then
      verdict="PQ"; PQ=$((PQ+1))
    elif [ -n "$grp" ]; then
      verdict="CLASSIC"; CLASSIC=$((CLASSIC+1))
    elif printf '%s' "$ver" | grep -q 'TLSv1.3'; then
      verdict="CLASSIC"; CLASSIC=$((CLASSIC+1))
    else
      verdict="TLS12"; OTHER=$((OTHER+1))
    fi
  else
    verdict="NO_TLS13"
    OTHER=$((OTHER+1))
  fi

  [ -n "$grp" ] || grp="-"
  [ -n "$ver" ] || ver="-"
  [ -n "$cs" ]  || cs="-"

  if [ "$CSV" -eq 1 ]; then
    echo "${host},${ver},${cs},${grp},${verdict}"
  else
    printf '%-28s %-8s %-18s %s\n' "$host" "$ver" "$grp" "$verdict"
  fi
done

if [ "$CSV" -eq 0 ]; then
  echo
  echo "요약: PQ ${PQ} · CLASSIC ${CLASSIC} · 그 외/실패 ${OTHER}"
  echo "CLASSIC 은 'TLS 1.3 + 클래식 그룹'입니다. 취약점이 아니라 아직 하이브리드를 켜지 않은 상태입니다."
  echo "FAIL 은 미적용과 다릅니다. DNS·방화벽·커진 ClientHello 분할 차단을 먼저 확인하세요."
fi

exit 0
