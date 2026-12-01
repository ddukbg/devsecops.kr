#!/usr/bin/env bash
# check_pacing_updates.sh
# 프론티어 AI 속도 조절 발표(2026-11-30)의 원문과 관련 문서가 바뀌었는지 확인하는 읽기 전용 스크립트.
# 하는 일: 각 URL의 HTTP 상태와 Last-Modified를 출력하고, 원문에 핵심 문구가 아직 있는지 검사한다.
# 하지 않는 일: 아무것도 저장·수정·전송하지 않는다. GET/HEAD 요청만 보낸다.
#
# 사용:
#   bash check_pacing_updates.sh            # 상태 + 핵심 문구 확인
#   bash check_pacing_updates.sh --status   # HTTP 상태만
#   bash check_pacing_updates.sh --json     # 기계가 읽기 쉬운 출력
#
# 종료 코드: 0 = 모두 정상, 1 = 요청 실패 1건 이상, 2 = 원문 문구가 사라짐(발표 내용 변경 가능)

set -u

STATUS_ONLY=0
JSON=0
for arg in "$@"; do
  case "$arg" in
    --status) STATUS_ONLY=1 ;;
    --json) JSON=1 ;;
    -h|--help) sed -n '2,16p' "$0"; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 64 ;;
  esac
done

TMPDIR_LOCAL="$(mktemp -d)"
trap 'rm -rf "$TMPDIR_LOCAL"' EXIT

# url|설명|확인할 핵심 문구(없으면 빈 문자열)
ENTRIES=(
"https://darioamodei.com/post/we-must-pace-the-frontier-part-2|아모데이 에세이 Part 2 (2026-11-30)|delayed the pretraining of our next model by at least six weeks"
"https://openai.com/index/people-must-remain-in-control-of-the-future|오픈AI 글 (2026-11-30)|evolving limits on how smart superintelligence becomes relative to people"
"https://openai.com/index/perplexity-and-intelligence/|오픈AI 수석과학자 퍼플렉시티 글 (2026-11-22)|how well a model predicts the next token"
"https://www.anthropic.com/responsible-scaling-policy|앤트로픽 RSP (정책 문서)|"
"https://openai.com/index/towards-safety-cases-for-frontier-ai-training/|오픈AI 안전 사례 문서|"
)

fail=0
changed=0
out=()

for entry in "${ENTRIES[@]}"; do
  url="${entry%%|*}"
  rest="${entry#*|}"
  label="${rest%%|*}"
  needle="${rest#*|}"

  if [ "$STATUS_ONLY" -eq 1 ]; then
    code="$(curl -sS -o /dev/null -w '%{http_code}' -L --max-time 20 "$url" 2>/dev/null)"
  else
    body="$TMPDIR_LOCAL/body.html"
    code="$(curl -sS -L --max-time 20 -o "$body" -w '%{http_code}' "$url" 2>/dev/null)"
  fi

  [ -z "$code" ] && code="000"
  if [ "$code" != "200" ]; then
    fail=1
  fi

  state="확인 없음"
  if [ "$STATUS_ONLY" -eq 0 ] && [ -n "$needle" ] && [ "$code" = "200" ]; then
    if grep -qF -- "$needle" "$body"; then
      state="문구 유지"
    else
      state="문구 없음(확인 필요)"
      changed=1
    fi
  fi

  if [ "$JSON" -eq 1 ]; then
    out+=("{\"url\":\"$url\",\"label\":\"$label\",\"status\":\"$code\",\"check\":\"$state\"}")
  else
    printf '%s\n   %s  %s\n' "$label" "$code" "$state"
    printf '   %s\n' "$url"
  fi
done

if [ "$JSON" -eq 1 ]; then
  printf '{\n  "checked_at": "%s",\n  "results": [%s]\n}\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$(IFS=,; echo "${out[*]}")"
fi

if [ "$fail" -ne 0 ]; then
  echo "[!] 요청 실패가 있습니다. 네트워크·프록시·차단 여부를 확인하세요." >&2
  exit 1
fi
if [ "$changed" -ne 0 ]; then
  echo "[!] 핵심 문구가 사라진 문서가 있습니다. 발표 내용이 수정됐을 수 있으니 원문을 직접 확인하세요." >&2
  exit 2
fi
exit 0
