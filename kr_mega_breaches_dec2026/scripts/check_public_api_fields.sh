#!/usr/bin/env bash
# check_public_api_fields.sh
# 인증 없이 열린 조회 API가 개인정보성 필드를 돌려주는지, 호출 제한 헤더가 있는지 확인하는 점검 보조 도구.
# 사용법: ./check_public_api_fields.sh "https://example.com/api/merchants?q=test"
# 주의: 본인 소유/점검 권한이 있는 대상에만 실행하세요. 여러 번 연속 호출하지 마세요(1회 조회 후 판단).

set -u
URL="${1:-}"
if [ -z "$URL" ]; then
  echo "usage: $0 <public-json-url>" >&2
  exit 2
fi

TMP="$(mktemp)"
trap 'rm -f "$TMP" "$TMP.h"' EXIT

echo "[1/3] GET $URL"
code=$(curl -sS -o "$TMP" -D "$TMP.h" -w '%{http_code}' --max-time 15 "$URL")
echo "  HTTP $code"
if [ "$code" != "200" ]; then
  echo "  200이 아니면 공개 조회가 아니거나 차단된 상태입니다. 결과를 그대로 두고 원인을 확인하세요."
  exit 0
fi

echo
echo "[2/3] 개인정보성 필드 탐색 (응답 본문)"
# 응답에서 key 이름만 뽑아 개인정보성 패턴과 비교한다.
keys=$(grep -oE '"[A-Za-z0-9_]+"[[:space:]]*:' "$TMP" | tr -d '":' | sort -u)
hits=$(printf '%s\n' "$keys" | grep -Ei 'name|phone|mobile|tel|email|addr|account|bank|rrn|jumin|resident|birth|ssn|owner|ceo|contact' || true)
if [ -n "$hits" ]; then
  echo "  ⚠ 개인정보성 의심 키:"
  printf '%s\n' "$hits" | sed 's/^/    - /'
  echo "  화면에 필요한 항목만 남기고 서버 응답에서 제거하세요(필드 최소화)."
else
  echo "  개인정보성 키 없음 (응답이 비었거나 필드명이 다를 수 있으니 본문을 직접 확인)"
fi

echo
echo "[3/3] 호출 제한·캐시 헤더"
for h in x-ratelimit-limit x-ratelimit-remaining retry-after cache-control; do
  line=$(grep -i "^$h" "$TMP.h" | head -1 | tr -d '\r' || true)
  if [ -n "$line" ]; then
    echo "  $line"
  else
    echo "  (없음) $h"
  fi
done
echo
echo "정리:"
echo "  - 필드 최소화: 응답 스키마에서 연락처·계좌·주민번호류 제거"
echo "  - 호출 제한: IP·세션 단위 레이트리밋, 비정상 대량 조회 알림"
echo "  - 봇 차단: 비정상 User-Agent·패턴 반복 조회 차단, 우회 IP 대역 모니터링"
