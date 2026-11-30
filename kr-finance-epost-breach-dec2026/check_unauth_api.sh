#!/usr/bin/env bash
# check_unauth_api.sh — 비회원 조회 API 읽기 전용 점검 (GET only)
#
# 목적: 우리 서비스의 조회 엔드포인트가 인증 없이 개인정보를 반환하는지,
#       호출량 제한이 걸려 있는지 확인한다.
# 원칙: GET 요청만 보낸다. POST/PUT/PATCH/DELETE 없음.
#       한 엔드포인트에 최대 --max 회(기본 3), 요청 간 --delay 초(기본 1).
#       소유·운영 권한이 있는 도메인에만 실행한다.
#
# 사용 예:
#   ./check_unauth_api.sh --url "https://my.example.com/api/delivery/change?regno=602133184472"
#   ./check_unauth_api.sh --url "https://my.example.com/api/order" --param ordNo \
#       --values "100001,100002,100003"
#   ./check_unauth_api.sh --url "https://my.example.com/api/order" --param ordNo \
#       --values-file order_numbers.txt --max 2 --delay 2
#
# 옵션:
#   --url URL            대상 (필수). 쿼리스트링이 포함돼 있으면 그대로 1회 호출한다.
#   --param NAME         --values와 함께 쓸 파라미터 이름
#   --values CSV         쉼표로 구분한 값 목록 (최대 --max 개만 사용)
#   --values-file PATH   값 목록 파일 (한 줄에 하나)
#   --max N              엔드포인트당 최대 요청 수 (기본 3, 최대 5)
#   --delay SEC          요청 간격 초 (기본 1)
#   --header "K: V"      추가 헤더 (예: 쿠키 없는 상태 확인용. 인증 헤더는 넣지 않는다)
#   --timeout SEC        요청 타임아웃 (기본 10)
#   -h, --help           도움말
#
# 종료 코드: 0 정상 실행(결과와 무관), 2 사용법 오류, 3 curl 없음

set -u

URL=""
PARAM=""
VALUES=""
VALUES_FILE=""
MAXREQ=3
DELAY=1
TIMEOUT=10
EXTRA_HEADER=""

usage() {
  sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --url) URL="${2:-}"; shift 2 ;;
    --param) PARAM="${2:-}"; shift 2 ;;
    --values) VALUES="${2:-}"; shift 2 ;;
    --values-file) VALUES_FILE="${2:-}"; shift 2 ;;
    --max) MAXREQ="${2:-}"; shift 2 ;;
    --delay) DELAY="${2:-}"; shift 2 ;;
    --timeout) TIMEOUT="${2:-}"; shift 2 ;;
    --header) EXTRA_HEADER="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 인자: $1" >&2; usage; exit 2 ;;
  esac
done

if [ -z "$URL" ]; then
  echo "[!] --url 이 필요합니다." >&2
  usage
  exit 2
fi

case "$URL" in
  http://*|https://*) : ;;
  *) echo "[!] http(s) URL만 지원합니다." >&2; exit 2 ;;
esac

case "$URL" in
  *localhost*|*127.0.0.1*) : ;;
  *) echo "[i] 소유·운영 권한이 있는 도메인인지 확인하세요: $URL" ;;
esac

if ! command -v curl >/dev/null 2>&1; then
  echo "[!] curl 이 필요합니다." >&2
  exit 3
fi

case "$MAXREQ" in
  ''|*[!0-9]*) echo "[!] --max 는 숫자여야 합니다." >&2; exit 2 ;;
esac
[ "$MAXREQ" -gt 5 ] && MAXREQ=5
[ "$MAXREQ" -lt 1 ] && MAXREQ=1

# 값 목록 구성
TARGETS=""
if [ -n "$VALUES_FILE" ]; then
  if [ ! -r "$VALUES_FILE" ]; then
    echo "[!] 값을 읽을 수 없습니다: $VALUES_FILE" >&2
    exit 2
  fi
  TARGETS="$(grep -v '^[[:space:]]*$' "$VALUES_FILE" | head -n "$MAXREQ")"
elif [ -n "$VALUES" ]; then
  TARGETS="$(printf '%s' "$VALUES" | tr ',' '\n' | head -n "$MAXREQ")"
fi

TMP_BODY="$(mktemp)"
TMP_META="$(mktemp)"
trap 'rm -f "$TMP_BODY" "$TMP_META"' EXIT

echo "== 비회원 조회 API 점검 =="
echo "대상      : $URL"
echo "요청 방식 : GET only, 인증 헤더 없음, 최대 ${MAXREQ}회 / ${DELAY}초 간격"
echo

probe() {
  local target="$1" label="$2"
  : > "$TMP_BODY"

  local -a hdr_args=()
  [ -n "$EXTRA_HEADER" ] && hdr_args=(-H "$EXTRA_HEADER")

  # -sS 조용히, -o 본문 저장, -w 메타만 출력. -L 은 쓰지 않는다(리다이렉트 추적은 별도 판단).
  local meta
  meta="$(curl -sS --max-time "$TIMEOUT" -o "$TMP_BODY" \
      -A "devsecops.kr-check/1.0 (read-only)" \
      "${hdr_args[@]}" \
      -w 'code=%{http_code} time=%{time_total} size=%{size_download}' \
      "$target" 2>&1)" || true

  local code time size
  code="$(printf '%s' "$meta" | sed -n 's/.*code=\([0-9]*\).*/\1/p')"
  time="$(printf '%s' "$meta" | sed -n 's/.*time=\([0-9.]*\).*/\1/p')"
  size="$(printf '%s' "$meta" | sed -n 's/.*size=\([0-9]*\).*/\1/p')"

  # 레이트리밋 / 인증 관련 헤더는 별도 1회 헤드 요청 대신 -D 로 받는다
  local rl="none"
  local hdrs
  hdrs="$(curl -sS -I --max-time "$TIMEOUT" "${hdr_args[@]}" "$target" 2>/dev/null \
      | tr -d '\r' || true)"
  if printf '%s' "$hdrs" | grep -qi '^ratelimit-\|^x-ratelimit-\|^retry-after:'; then
    rl="$(printf '%s' "$hdrs" | grep -i '^ratelimit-\|^x-ratelimit-' | head -n 2 | tr '\n' ' ')"
  fi

  # 본문 내 개인정보 패턴 (마스킹된 값이 아니라 원문 형태가 잡히면 위험)
  local pii=""
  if [ -s "$TMP_BODY" ]; then
    grep -Eq '01[016789][- ]?[0-9]{3,4}[- ]?[0-9]{4}' "$TMP_BODY" && pii="${pii}MOBILE "
    grep -Eq '[0-9]{6}[- ]?[1-4][0-9]{6}' "$TMP_BODY" && pii="${pii}RRN "
    grep -Eqi '"(ci|conn_?info|di)"[[:space:]]*:[[:space:]]*"[A-Za-z0-9+/=]{20,}"' "$TMP_BODY" && pii="${pii}CI "
    grep -Eqi '"(name|addr|address|tel|phone|mobile)"[[:space:]]*:[[:space:]]*"[^"]{2,}"' "$TMP_BODY" && pii="${pii}FIELD "
  fi
  [ -z "$pii" ] && pii="no"

  printf '%-34s code=%-4s time=%-7s size=%-8s PII=%-24s RL=%s\n' \
    "$label" "${code:-ERR}" "${time:-0}" "${size:-0}" "$pii" "$rl"

  if [ -s "$TMP_BODY" ] && [ "$pii" != "no" ]; then
    echo "    ↳ 본문 앞부분(120바이트): $(head -c 120 "$TMP_BODY" | tr -d '\n' | tr -c '[:print:]' '.')"
  fi
  return 0
}

if [ -n "$TARGETS" ] && [ -n "$PARAM" ]; then
  i=0
  while IFS= read -r v; do
    [ -z "$v" ] && continue
    i=$((i + 1))
    sep='?'
    case "$URL" in *\?*) sep='&' ;; esac
    probe "${URL}${sep}${PARAM}=${v}" "#${i} ${PARAM}=${v}"
    [ "$i" -lt "$MAXREQ" ] && sleep "$DELAY"
  done <<EOF
$TARGETS
EOF
elif [ -n "$TARGETS" ] && [ -z "$PARAM" ]; then
  echo "[!] --values 를 쓰려면 --param 이 필요합니다." >&2
  exit 2
else
  probe "$URL" "single"
fi

echo
echo "판단 기준"
echo "  - code=200 이고 PII 에 MOBILE/RRN/CI/FIELD 가 있으면: 인증 없이 개인정보가 나온다"
echo "  - RL=none 이면: 같은 요청 반복을 막는 호출량 제한이 응답에 보이지 않는다(서버 내부 제한은 별도 확인)"
echo "  - code=401/403 이 정상. 404 도 허용 가능하나, 존재 여부가 새는지 함께 본다"
echo "  - code=200 이어도 응답이 마스킹·토큰화돼 있으면 노출 아님. 실제 값을 눈으로 확인할 것"
