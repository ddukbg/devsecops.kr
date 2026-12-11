#!/usr/bin/env bash
# check_api_idor_audit.sh
# 강남언니(힐링페이퍼) 상담 조회 API 유출(2026-07·09) 대응 —
# 객체 단위 인가(BOLA/IDOR)·대량 조회 제한·민감 이미지 노출을 읽기 전용으로 점검한다.
#
# 사용법
#   bash check_api_idor_audit.sh --src ./app [--src ./api] [--csv]
#   bash check_api_idor_audit.sh --src ./app --live --base https://staging.example.com \
#        --id-path '/api/consultations/{id}' --id-b 4821 --token-a "$A" --token-b "$B"
#   bash check_api_idor_audit.sh --self-test
#
# 종료 코드: 0 = 후보 없음, 1 = 확인 필요 후보 있음, 2 = 사용법 오류/점검 불가
# 파일을 만들거나 고치지 않는다. --live 는 GET 요청만 보낸다.

set -u
LC_ALL=C

SRCS=""
CSV=0
SELF_TEST=0
LIVE=0
BASE=""
ID_PATH=""
ID_B=""
TOKEN_A=""
TOKEN_B=""
MAX_LIST=5

usage() {
  sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --src) SRCS="${SRCS} ${2:-}"; shift 2 ;;
    --csv) CSV=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --live) LIVE=1; shift ;;
    --base) BASE="${2:-}"; shift 2 ;;
    --id-path) ID_PATH="${2:-}"; shift 2 ;;
    --id-b) ID_B="${2:-}"; shift 2 ;;
    --token-a) TOKEN_A="${2:-}"; shift 2 ;;
    --token-b) TOKEN_B="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

FINDINGS=0
CHECKS=0
PASSED=0
ERR=0
SELFTEST_TMP=""

report() { # level label detail
  [ "$1" = "ERR" ] && ERR=1
  if [ "$CSV" -eq 1 ]; then
    printf '%s,%s,%s\n' "$1" "$2" "$3"
  else
    printf '[%-4s] %-26s %s\n' "$1" "$2" "$3"
  fi
}

note() { [ "$CSV" -eq 1 ] || printf '%s\n' "$1"; }

# ---------- grep helpers ----------
# list_grep PATTERN DIR -> prints "file:line:text", sets GREP_COUNT
GREP_COUNT=0
list_grep() { # pattern dir
  local pat="$1" dir="$2" out
  out=$(grep -rInE "$pat" "$dir" \
        --include='*.py' --include='*.js' --include='*.ts' --include='*.java' \
        --include='*.kt' --include='*.go' --include='*.rb' --include='*.php' \
        --include='*.yml' --include='*.yaml' --include='*.conf' --include='*.json' \
        2>/dev/null | head -n "$MAX_LIST")
  GREP_COUNT=$(printf '%s' "$out" | grep -c . || true)
  printf '%s' "$out"
}

check_dir() { # dir
  local dir="$1" out n=0

  if [ ! -d "$dir" ]; then
    report ERR "path" "$dir: 디렉터리 없음"
    FINDINGS=$((FINDINGS + 1))
    return 1
  fi

  # 1) 객체 조회에 소유자 조건이 붙지 않은 흔한 형태
  out=$(list_grep '\.findById\(|objects\.get\(pk=|\.objects\.filter\(id=.*req|req\.params\.id' "$dir")
  if [ "$GREP_COUNT" -gt 0 ]; then
    report WARN "object-lookup" "$dir: 소유자 조건 확인 필요 ${GREP_COUNT}건(표시 최대 ${MAX_LIST})"
    printf '%s\n' "$out" | sed 's/^/       /' | grep .
    FINDINGS=$((FINDINGS + 1))
  else
    note "[ OK ] object-lookup            $dir: 의심 패턴 없음"
  fi

  # 2) 같은 줄에 소유자 조건이 함께 있는 경우는 제외 (수동 확인용 안내)
  out=$(list_grep 'tenant_id|user_id|owner_id|account_id' "$dir")
  note "[INFO] owner-scope             $dir: 소유자 조건 키워드 ${GREP_COUNT}건"

  # 3) 공개 읽기 ACL / 공개 버킷 URL
  out=$(list_grep "public-read|publicRead|getPublicUrl|ACL: *['\"]public|acl=['\"]public" "$dir")
  if [ "$GREP_COUNT" -gt 0 ]; then
    report WARN "public-object" "$dir: 공개 읽기 설정 ${GREP_COUNT}건"
    printf '%s\n' "$out" | sed 's/^/       /' | grep .
    FINDINGS=$((FINDINGS + 1))
  else
    note "[ OK ] public-object           $dir: 공개 읽기 설정 없음"
  fi

  # 4) Presigned URL 만료 시간
  out=$(list_grep 'getSignedUrl|presign|generate_presigned_url' "$dir")
  local signed="$GREP_COUNT"
  out_exp=$(list_grep 'expiresIn|ExpiresIn|Expires' "$dir")
  local exp="$GREP_COUNT"
  if [ "$signed" -gt 0 ] && [ "$exp" -eq 0 ]; then
    report WARN "presign-expiry" "$dir: Presigned URL ${signed}건, 만료 설정 미확인"
    FINDINGS=$((FINDINGS + 1))
  elif [ "$signed" -gt 0 ]; then
    note "[INFO] presign-expiry         $dir: Presigned ${signed}건 / 만료 설정 ${exp}건 — 값이 3600초 이하인지 확인"
  else
    note "[ OK ] presign-expiry         $dir: Presigned URL 사용 없음"
  fi

  # 5) 대량 조회 제한 설정
  out=$(list_grep 'rateLimit|rate_limit|throttle|limit_req|RateLimiter|bucket4j' "$dir")
  if [ "$GREP_COUNT" -gt 0 ]; then
    note "[ OK ] rate-limit             $dir: 제한 설정 ${GREP_COUNT}건"
    PASSED=$((PASSED + 1))
  else
    report WARN "rate-limit" "$dir: 조회 제한 설정을 찾지 못함"
    FINDINGS=$((FINDINGS + 1))
  fi

  # 6) 감사 로그
  out=$(list_grep 'audit_log|auditLog|access_log|accessLog' "$dir")
  if [ "$GREP_COUNT" -gt 0 ]; then
    note "[ OK ] audit-log              $dir: 감사 로그 설정 ${GREP_COUNT}건"
  else
    report WARN "audit-log" "$dir: 조회 감사 로그 키워드를 찾지 못함"
    FINDINGS=$((FINDINGS + 1))
  fi
  return 0
}

live_check() {
  if ! command -v curl >/dev/null 2>&1; then
    report ERR "live" "curl 없음 — 실시간 점검 생략"
    FINDINGS=$((FINDINGS + 1))
    return 1
  fi
  if [ -z "$BASE" ] || [ -z "$ID_PATH" ] || [ -z "$ID_B" ]; then
    report ERR "live" "--base --id-path --id-b 가 필요합니다"
    FINDINGS=$((FINDINGS + 1))
    return 1
  fi
  if [ -z "$TOKEN_A" ] || [ -z "$TOKEN_B" ]; then
    report ERR "live" "--token-a --token-b 가 필요합니다 (계정 A로 계정 B의 객체를 조회)"
    FINDINGS=$((FINDINGS + 1))
    return 1
  fi
  local url="${BASE}${ID_PATH//\{id\}/$ID_B}"
  local code_a code_b
  code_a=$(curl -s -o /dev/null -w '%{http_code}' -X GET -H "Authorization: Bearer $TOKEN_A" "$url")
  code_b=$(curl -s -o /dev/null -w '%{http_code}' -X GET -H "Authorization: Bearer $TOKEN_B" "$url")
  if [ "$code_a" = "200" ] && [ "$code_b" = "200" ]; then
    report FAIL "live-idor" "A가 B의 객체를 읽었습니다 ($code_a/$code_b) — 객체 단위 인가 확인 필요"
    FINDINGS=$((FINDINGS + 1))
  elif [ "$code_a" = "403" ] || [ "$code_a" = "404" ]; then
    note "[ OK ] live-idor             A의 접근 차단 ($code_a) / B 소유자 응답 $code_b"
  else
    report WARN "live-idor" "예상 밖 응답 (A $code_a / B $code_b) — 수동 확인"
    FINDINGS=$((FINDINGS + 1))
  fi
}

# ---------- self-test ----------
self_test() {
  local tmp total=0 ok=0
  tmp=$(mktemp -d)
  SELFTEST_TMP="$tmp"
  trap 'rm -rf "$SELFTEST_TMP"' EXIT

  mkdir -p "$tmp/app"
  cat > "$tmp/app/consult.py" <<'PY'
from django.shortcuts import get_object_or_404
def detail(request, pk):
    row = Consultation.objects.get(pk=pk)
    return row
PY
  cat > "$tmp/app/upload.js" <<'JS'
const url = await s3.getSignedUrl('getObject', { Bucket: b, Key: k });
const acl = { ACL: 'public-read' };
JS
  cat > "$tmp/app/ratelimit.js" <<'JS'
app.use(rateLimit({ windowMs: 60000, max: 60 }));
JS
  printf 'audit_log = true\n' > "$tmp/app/logging.conf"

  total=$((total + 1))
  list_grep '\.findById\(|objects\.get\(pk=|\.objects\.filter\(id=.*req|req\.params\.id' "$tmp/app" >/dev/null
  if [ "$GREP_COUNT" -eq 1 ]; then ok=$((ok + 1)); echo "[PASS] object-lookup 1건"; else echo "[FAIL] object-lookup ($GREP_COUNT)"; fi

  total=$((total + 1))
  list_grep "public-read|publicRead|getPublicUrl|ACL: *['\"]public|acl=['\"]public" "$tmp/app" >/dev/null
  if [ "$GREP_COUNT" -eq 1 ]; then ok=$((ok + 1)); echo "[PASS] public-object 1건"; else echo "[FAIL] public-object ($GREP_COUNT)"; fi

  total=$((total + 1))
  list_grep 'getSignedUrl|presign|generate_presigned_url' "$tmp/app" >/dev/null
  if [ "$GREP_COUNT" -eq 1 ]; then ok=$((ok + 1)); echo "[PASS] presign 1건"; else echo "[FAIL] presign ($GREP_COUNT)"; fi

  total=$((total + 1))
  list_grep 'expiresIn|ExpiresIn|Expires' "$tmp/app" >/dev/null
  if [ "$GREP_COUNT" -eq 0 ]; then ok=$((ok + 1)); echo "[PASS] 만료 설정 없음 감지"; else echo "[FAIL] expires ($GREP_COUNT)"; fi

  total=$((total + 1))
  list_grep 'rateLimit|rate_limit|throttle|limit_req|RateLimiter|bucket4j' "$tmp/app" >/dev/null
  if [ "$GREP_COUNT" -eq 1 ]; then ok=$((ok + 1)); echo "[PASS] rate-limit 1건"; else echo "[FAIL] rate-limit ($GREP_COUNT)"; fi

  total=$((total + 1))
  list_grep 'audit_log|auditLog|access_log|accessLog' "$tmp/app" >/dev/null
  if [ "$GREP_COUNT" -eq 1 ]; then ok=$((ok + 1)); echo "[PASS] audit-log 1건"; else echo "[FAIL] audit-log ($GREP_COUNT)"; fi

  # 실제 스캔이 후보를 세는지 (CSV 출력 형태)
  total=$((total + 1))
  local out
  out=$(bash "$0" --src "$tmp/app" --csv 2>/dev/null | grep -c '^WARN' || true)
  if [ "$out" -ge 2 ]; then ok=$((ok + 1)); echo "[PASS] 스캔 CSV WARN ${out}건"; else echo "[FAIL] 스캔 CSV WARN ($out)"; fi

  # 없는 경로는 종료 코드 2
  total=$((total + 1))
  bash "$0" --src "$tmp/none" >/dev/null 2>&1
  if [ "$?" -eq 2 ]; then ok=$((ok + 1)); echo "[PASS] 없는 경로 exit 2"; else echo "[FAIL] 없는 경로 exit"; fi

  # --live 인자 누락은 exit 2
  total=$((total + 1))
  bash "$0" --live --base https://example.com >/dev/null 2>&1
  if [ "$?" -eq 2 ]; then ok=$((ok + 1)); echo "[PASS] live 인자 누락 exit 2"; else echo "[FAIL] live 인자 누락"; fi

  # 사용법 출력
  total=$((total + 1))
  bash "$0" --help 2>/dev/null | grep -q 'check_api_idor_audit' && ok=$((ok + 1)) && echo "[PASS] help 출력" || echo "[FAIL] help"

  echo "self-test: $ok/$total"
  [ "$ok" -eq "$total" ]
}

# ---------- main ----------
if [ "$SELF_TEST" -eq 1 ]; then
  self_test
  exit $?
fi

if [ -z "$SRCS" ] && [ "$LIVE" -eq 0 ]; then
  usage
  exit 2
fi

note "강남언니 상담 조회 API 유출 점검 (읽기 전용)"
note "기준: 객체 단위 인가(BOLA/IDOR) · 대량 조회 제한 · 민감 이미지 URL"
note ""

if [ -n "$SRCS" ]; then
  for d in $SRCS; do
    check_dir "$d"
    note ""
  done
fi

if [ "$LIVE" -eq 1 ]; then
  live_check
fi

if [ "$ERR" -eq 1 ]; then
  note "결과: 점검 불가 (경로·인자 확인)"
  exit 2
fi
if [ "$FINDINGS" -eq 0 ]; then
  note "결과: 확인 필요 후보 없음"
  exit 0
fi
note "결과: 확인 필요 후보 ${FINDINGS}건 (0 = 없음 / 1 = 있음 / 2 = 사용 오류)"
exit 1
