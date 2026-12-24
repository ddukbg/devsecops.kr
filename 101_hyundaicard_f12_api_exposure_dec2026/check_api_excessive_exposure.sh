#!/usr/bin/env bash
# check_api_excessive_exposure.sh — public lookup API "excessive data exposure" check (read-only)
#
# 101편 「현대카드 가맹점주 정보 약 84만 건 유출 — 2016년 외주 개발 '가맹점별 적립률 조회' 응답값에 개인정보 6종」
# - 2026-12-24 개인정보보호위원회 제출 자료(김형연 의원실)에 사고 원인이 '개발 실수'로 명시됐다.
#   2016년 외주업체가 만든 비로그인 공개 페이지 '가맹점별 적립률 조회'의 API가 원래는
#   가맹점명·적립률만 내려줘야 했는데, 개발 오류로 가맹점주 이름·예금주명·전화번호·자택주소·이메일·
#   계좌번호 6종을 응답값에 그대로 담아 내려줬다(화면에는 안 보여도 F12 개발자 도구에서는 보임).
# - 이 스크립트는 로컬 코드·설정·JSON 샘플 파일을 읽기만 한다. 아무것도 실행·수정·전송하지 않고
#   네트워크·외부 API를 호출하지 않는다.
#
# 검사 항목 (WARN = 사람이 확인):
#   (1) json_sensitive_fields          — 응답 JSON 샘플에 점주·개인 민감 필드가 들어 있음
#   (2) openapi_sensitive_property     — OpenAPI 스키마에 민감 필드가 property로 선언돼 있음
#   (3) openapi_public_sensitive       — OpenAPI에 보안(security) 정의 없이 민감 필드 응답이 열려 있음
#   (4) entity_returned_directly       — Express res.json(변수) / res.send(변수)처럼 객체를 통째로 반환
#   (5) fastapi_response_model_missing — FastAPI 라우트에 response_model(응답 모델)이 없음
#   (6) fastapi_dict_return            — FastAPI가 ORM 객체를 __dict__/vars() 그대로 반환
#   (7) jpa_entity_returned            — Spring 컨트롤러가 Repository.findAll() 결과를 그대로 반환
#   (8) spring_entity_as_response      — Spring @RestController 메서드가 엔티티로 보이는 타입을 반환
#   (9) public_lookup_route            — 인증 미들웨어 없는 공개 조회 키워드 라우트(조건부 WARN/INFO)
#   INFO: json_sample_clean · openapi_security_present · allowlist_object_literal ·
#         fastapi_response_model_present · dto_present · route_auth_likely · scan.files
#
# 사용법:
#   bash check_api_excessive_exposure.sh
#   bash check_api_excessive_exposure.sh --dir ./api --dir ./openapi
#   bash check_api_excessive_exposure.sh --dir . --json
#   bash check_api_excessive_exposure.sh --self-test
#
# 종료 코드: 0 = WARN 없음(INFO만), 1 = WARN 발견, 2 = 사용법/실행 오류

set -u
export LC_ALL="${LC_ALL:-C.utf8}"

JSON=0
SELF_TEST=0
QUIET=0
DIRS=()
HAVE_DIR_ARG=0

usage() {
  sed -n '2,40p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIRS+=("${2:-}"); HAVE_DIR_ARG=1; [ -n "${2:-}" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

FINDINGS=0
INFOS=0
JSON_ITEMS=""
SCANNED=0
TEST_PASS=0
TEST_FAIL=0

# 점주·개인 민감 필드 이름 (camelCase·snake_case·kebab)
SENS='owner[_-]?name|owner[_-]?phone|owner[_-]?tel|owner[_-]?email|owner[_-]?address|owner[_-]?addr|account[_-]?holder|account[_-]?no|account[_-]?num(ber)?|bank[_-]?account|bank[_-]?name|acct[_-]?no|depositor|holder[_-]?name|resident[_-]?no|resident[_-]?num(ber)?|jumin|rrn|ssn|birth[_-]?date|phone[_-]?num(ber)?|mobile|home[_-]?tel|home[_-]?phone|zip[_-]?code'
SENS_JSON="\"(${SENS})\"[[:space:]]*:"
SENS_YAML="^[[:space:]]+[\"']?(${SENS})[\"']?[[:space:]]*:"

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' ' '
}

record() {
  local level="$1" check="$2" detail="$3"
  case "$level" in
    WARN|FAIL) FINDINGS=$((FINDINGS + 1)) ;;
    INFO) INFOS=$((INFOS + 1)) ;;
  esac
  if [ "$JSON" -eq 1 ]; then
    local comma=","
    [ -z "$JSON_ITEMS" ] && comma=""
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"${check}\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-32s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

# ------------------------------------------------------------------ scanners
scan_json_sample() {
  local f="$1" keys hits
  hits="$(grep -o -E -i "$SENS_JSON" "$f" 2>/dev/null | sed -E 's/[":[:space:]]//g' | sort -u | tr '\n' ',' | sed 's/,$//')"
  if [ -n "$hits" ]; then
    record WARN json_sensitive_fields "${f}: 응답 샘플에 개인 민감 필드 — ${hits}"
  else
    record INFO json_sample_clean "${f}: 민감 필드 없음"
  fi
}

scan_openapi() {
  local f="$1" hits has_sec
  hits="$(grep -o -E -i "$SENS_YAML" "$f" 2>/dev/null | sed -E 's/^[[:space:]]+//; s/["'"'"':[:space:]]//g; s/^-//' | sort -u | tr '\n' ',' | sed 's/,$//')"
  has_sec="$(grep -c -E '^[[:space:]]*security:|securitySchemes|"security"' "$f" 2>/dev/null)"
  if [ -n "$hits" ]; then
    record WARN openapi_sensitive_property "${f}: OpenAPI 스키마에 민감 속성 — ${hits}"
    if [ "${has_sec:-0}" -eq 0 ]; then
      record WARN openapi_public_sensitive "${f}: security 정의 없이 민감 속성 응답 노출 — 공개 조회 응답인지 확인"
    else
      record INFO openapi_security_present "${f}: security 정의 있음"
    fi
  else
    record INFO openapi_schemas "${f}: 민감 속성 없음 (OpenAPI)"
    [ "${has_sec:-0}" -gt 0 ] && record INFO openapi_security_present "${f}: security 정의 있음"
  fi
}

scan_js() {
  local f="$1" n ln line pat
  # res.json(x) / res.send(x) where x is not an object literal
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    ln="${hit%%:*}"
    line="${hit#*:}"
    # skip comments
    case "$(printf '%s' "$line" | sed 's/^[[:space:]]*//')" in
      //*|'*'*) continue ;;
    esac
    pat="$(printf '%s' "$line" | sed -E 's/.*(res|reply)\.(json|send)\([[:space:]]*\{.*/OBJ/')"
    if [ "$pat" = "OBJ" ]; then
      record INFO allowlist_object_literal "${f}:${ln}: res.json({ ... }) 객체 리터럴 — 응답 항목을 직접 고르는 형태"
    elif printf '%s' "$line" | grep -q -E '(res|reply)\.(json|send)\(' ; then
      record WARN entity_returned_directly "${f}:${ln}: res.json/send(변수) — 응답 객체를 통째로 반환하는지 확인"
    fi
  done < <(grep -n -E '(res|reply)\.(json|send)\(' "$f" 2>/dev/null)

  # public lookup routes without auth middleware
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    ln="${hit%%:*}"
    line="${hit#*:}"
    case "$line" in *'/*'*|*'//'*) ;; esac
    if printf '%s' "$line" | grep -q -E -i 'auth|requireLogin|isLogin|passport|jwt|token|verify|guard'; then
      record INFO route_auth_likely "${f}:${ln}: 인증 미들웨어가 붙은 라우트"
    elif printf '%s' "$line" | grep -q -E -i "(route|get|post|all)\(['\"][^'\"]*(lookup|search|public|rate|merchant|store|shop|branch)"; then
      record WARN public_lookup_route "${f}:${ln}: 인증 미들웨어 없는 공개 조회로 보이는 라우트 — 응답 필드 확인"
    fi
  done < <(grep -n -E "(app|router)\.(get|post|put|all)\(['\"]" "$f" 2>/dev/null)
}

scan_py() {
  local f="$1" n
  if ! grep -q -E '@(app|router|bp)\.(get|post|put|api_route)\(' "$f" 2>/dev/null; then return 0; fi
  if grep -q 'response_model[[:space:]]*=' "$f" 2>/dev/null; then
    record INFO fastapi_response_model_present "${f}: response_model 지정 있음"
  else
    record WARN fastapi_response_model_missing "${f}: FastAPI 라우트에 response_model 없음 — 응답 필드를 허용 목록으로 고정"
  fi
  if grep -q -E 'return[[:space:]]+[A-Za-z_][A-Za-z0-9_\.]*\.__dict__|return[[:space:]]+vars\(' "$f" 2>/dev/null; then
    record WARN fastapi_dict_return "${f}: ORM/모델 객체를 __dict__·vars() 그대로 반환 — 응답 DTO로 분리"
  fi
  if grep -q -E 'class[[:space:]]+[A-Za-z0-9_]*(Response|Resp|Out|Dto)[A-Za-z0-9_]*\(' "$f" 2>/dev/null; then
    record INFO dto_present "${f}: 응답 모델(DTO) 클래스 있음"
  fi
}

scan_java() {
  local f="$1"
  if ! grep -q -E '@(RestController|Controller|RequestMapping|GetMapping|PostMapping)' "$f" 2>/dev/null; then return 0; fi
  if grep -q -E 'Repository\.[[:space:]]*find(All|By[A-Za-z0-9_]*)[[:space:]]*\(' "$f" 2>/dev/null && grep -q -E 'return[[:space:]]+[^;]*Repository\.' "$f" 2>/dev/null; then
    record WARN jpa_entity_returned "${f}: Repository 조회 결과를 그대로 반환 — 엔티티 대신 응답 DTO로 변환"
  fi
  if grep -q -E 'public[[:space:]]+(ResponseEntity<[^>]*>|List<[^>]*>|[A-Z][A-Za-z0-9_]*)[[:space:]]+[a-zA-Z0-9_]+\([^)]*\)' "$f" 2>/dev/null; then
    if grep -q -E 'public[[:space:]]+(ResponseEntity<)?[[:space:]]*(User|Merchant|Owner|Member|Customer|Account|Store)[A-Za-z0-9_]*(Entity)?[[:space:]]*>' "$f" 2>/dev/null; then
      record WARN spring_entity_as_response "${f}: Spring 컨트롤러가 엔티티 타입을 응답으로 반환 — 응답 DTO 분리 확인"
    fi
  fi
  if grep -q -E '(Dto|Response)[[:space:]]+[a-zA-Z0-9_]+\(|\btoDto\(|\bfrom\(' "$f" 2>/dev/null; then
    record INFO dto_present "${f}: 응답 DTO 참조 있음"
  fi
}

scan_file() {
  local f="$1" base
  base="$(basename "$f")"
  SCANNED=$((SCANNED + 1))
  case "$base" in
    package.json|tsconfig.json|tsconfig.*.json|composer.json|*.lock|package-lock.json|*min.json) return 0 ;;
  esac
  case "$f" in
    *.json|*.yaml|*.yml)
      if grep -q -E '"openapi"|^openapi:' "$f" 2>/dev/null && grep -q -E '"paths"|^paths:' "$f" 2>/dev/null; then
        scan_openapi "$f"
      else
        case "$f" in
          *.json) scan_json_sample "$f" ;;
          *) scan_openapi "$f" ;;
        esac
      fi
      ;;
    *.js|*.ts|*.mjs|*.cjs) scan_js "$f" ;;
    *.java|*.kt) scan_java "$f" ;;
    *.py) scan_py "$f" ;;
  esac
}

collect_files() {
  local d
  for d in "${DIRS[@]:-}"; do
    [ -n "$d" ] || continue
    if [ ! -e "$d" ]; then echo "path not found: $d" >&2; exit 2; fi
    find "$d" \
      \( -path '*/node_modules' -o -path '*/.git' -o -path '*/dist' -o -path '*/build' -o -path '*/vendor' -o -path '*/.venv' \) -prune -o \
      -type f \( -name '*.json' -o -name '*.yaml' -o -name '*.yml' -o -name '*.js' -o -name '*.ts' -o -name '*.mjs' -o -name '*.cjs' -o -name '*.java' -o -name '*.kt' -o -name '*.py' \) -print 2>/dev/null
  done
}

# ------------------------------------------------------------------ self-test
self_test() {
  local tmp ok fail
  tmp="$(mktemp -d)"
  trap 'rm -rf "$tmp"' RETURN
  ok=0; fail=0

  mkdir -p "$tmp/openapi_pub" "$tmp/openapi_sec" "$tmp/express_bad" "$tmp/express_ok" \
           "$tmp/json_bad" "$tmp/json_ok" "$tmp/fastapi_bad" "$tmp/fastapi_ok" \
           "$tmp/java_bad" "$tmp/java_ok" "$tmp/route_pub" "$tmp/route_auth" "$tmp/clean"

  cat > "$tmp/openapi_pub/openapi.yaml" <<'YAML'
openapi: 3.0.3
info:
  title: merchant lookup
paths:
  /api/merchant/rate:
    get:
      summary: lookup
      responses:
        '200':
          description: ok
          content:
            application/json:
              schema:
                type: object
                properties:
                  name: { type: string }
                  rate: { type: string }
                  owner_name: { type: string }
                  account_no: { type: string }
YAML

  cat > "$tmp/openapi_sec/openapi.yaml" <<'YAML'
openapi: 3.0.3
info:
  title: merchant lookup
security:
  - bearerAuth: []
paths:
  /api/merchant/rate:
    get:
      responses:
        '200':
          description: ok
          content:
            application/json:
              schema:
                properties:
                  name: { type: string }
                  owner_phone: { type: string }
YAML

  cat > "$tmp/express_bad/app.js" <<'JS'
app.get('/api/merchant/rate', async (req, res) => {
  const merchant = await Merchant.findOne({ name: req.query.name });
  res.json(merchant);
});
JS

  cat > "$tmp/express_ok/app.js" <<'JS'
app.get('/api/merchant/rate', requireAuth, async (req, res) => {
  const m = await Merchant.findOne({ name: req.query.name });
  res.json({ name: m.name, rate: m.rate });
});
JS

  cat > "$tmp/json_bad/response.json" <<'JSON'
{"name":"diner","rate":"1.5%","owner_name":"HONG","owner_phone":"010","account_no":"****"}
JSON

  cat > "$tmp/json_ok/response.json" <<'JSON'
{"name":"diner","rate":"1.5%"}
JSON

  cat > "$tmp/fastapi_bad/main.py" <<'PY'
@app.get("/api/merchant/rate")
def lookup(name: str):
    m = db.query(Merchant).filter_by(name=name).first()
    return m.__dict__
PY

  cat > "$tmp/fastapi_ok/main.py" <<'PY'
class MerchantOut(BaseModel):
    name: str
    rate: str

@app.get("/api/merchant/rate", response_model=MerchantOut)
def lookup(name: str) -> MerchantOut:
    return MerchantOut(name="diner", rate="1.5%")
PY

  cat > "$tmp/java_bad/MerchantController.java" <<'JAVA'
@RestController
public class MerchantController {
  @GetMapping("/api/merchant/rate")
  public MerchantEntity rate() {
    return merchantRepository.findAll().get(0);
  }
}
JAVA

  cat > "$tmp/java_ok/MerchantController.java" <<'JAVA'
@RestController
public class MerchantController {
  @GetMapping("/api/merchant/rate")
  public ResponseEntity<MerchantResponseDto> rate() {
    MerchantResponseDto dto = merchantService.toDto(1L);
    return ResponseEntity.ok(dto);
  }
}
JAVA

  cat > "$tmp/route_pub/app.js" <<'JS'
router.get('/api/merchant/lookup', (req, res) => {
  res.json({ name: 'x', rate: '1%' });
});
JS

  cat > "$tmp/route_auth/app.js" <<'JS'
router.get('/api/merchant/lookup', requireAuth, (req, res) => {
  res.json({ name: 'x', rate: '1%' });
});
JS

  echo '# nothing here' > "$tmp/clean/README.md"
  echo '{"name":"demo","version":"1.0.0"}' > "$tmp/clean/package.json"

  expect() {
    local label="$1" file="$2" pattern="$3"
    if grep -q -E "$pattern" "$file"; then ok=$((ok + 1)); else fail=$((fail + 1)); printf 'FAIL: %s (want %s)\n' "$label" "$pattern"; fi
  }

  local o
  o="$(bash "$0" --dir "$tmp/openapi_pub" 2>&1)"; echo "$o" > "$tmp/o1"
  expect "openapi public sensitive property" "$tmp/o1" '\[WARN\] openapi_sensitive_property'
  expect "openapi public security missing" "$tmp/o1" '\[WARN\] openapi_public_sensitive'

  o="$(bash "$0" --dir "$tmp/openapi_sec" 2>&1)"; echo "$o" > "$tmp/o2"
  expect "openapi secure has property warn" "$tmp/o2" '\[WARN\] openapi_sensitive_property'
  expect "openapi secure has security info" "$tmp/o2" '\[INFO\] openapi_security_present'

  o="$(bash "$0" --dir "$tmp/express_bad" 2>&1)"; echo "$o" > "$tmp/o3"
  expect "express entity returned" "$tmp/o3" '\[WARN\] entity_returned_directly'

  o="$(bash "$0" --dir "$tmp/express_ok" 2>&1)"; echo "$o" > "$tmp/o4"
  expect "express allowlist object literal" "$tmp/o4" '\[INFO\] allowlist_object_literal'
  expect "express auth route info" "$tmp/o4" '\[INFO\] route_auth_likely'

  o="$(bash "$0" --dir "$tmp/json_bad" 2>&1)"; echo "$o" > "$tmp/o5"
  expect "json sensitive fields" "$tmp/o5" '\[WARN\] json_sensitive_fields'

  o="$(bash "$0" --dir "$tmp/json_ok" 2>&1)"; echo "$o" > "$tmp/o6"
  expect "json clean" "$tmp/o6" '\[INFO\] json_sample_clean'

  o="$(bash "$0" --dir "$tmp/fastapi_bad" 2>&1)"; echo "$o" > "$tmp/o7"
  expect "fastapi response_model missing" "$tmp/o7" '\[WARN\] fastapi_response_model_missing'
  expect "fastapi dict return" "$tmp/o7" '\[WARN\] fastapi_dict_return'

  o="$(bash "$0" --dir "$tmp/fastapi_ok" 2>&1)"; echo "$o" > "$tmp/o8"
  expect "fastapi response model present" "$tmp/o8" '\[INFO\] fastapi_response_model_present'
  expect "fastapi dto present" "$tmp/o8" '\[INFO\] dto_present'

  o="$(bash "$0" --dir "$tmp/java_bad" 2>&1)"; echo "$o" > "$tmp/o9"
  expect "java jpa entity returned" "$tmp/o9" '\[WARN\] jpa_entity_returned'

  o="$(bash "$0" --dir "$tmp/java_ok" 2>&1)"; echo "$o" > "$tmp/o10"
  expect "java dto present" "$tmp/o10" '\[INFO\] dto_present'

  o="$(bash "$0" --dir "$tmp/route_pub" 2>&1)"; echo "$o" > "$tmp/o11"
  expect "public lookup route warn" "$tmp/o11" '\[WARN\] public_lookup_route'

  o="$(bash "$0" --dir "$tmp/clean" 2>&1)"; echo "$o" > "$tmp/o12"
  expect "clean has scan.files info" "$tmp/o12" '\[INFO\] scan\.files'

  # exit codes
  bash "$0" --dir "$tmp/clean" >/dev/null 2>&1; [ $? -eq 0 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: clean exit 0"; }
  bash "$0" --dir "$tmp/json_bad" >/dev/null 2>&1; [ $? -eq 1 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: warn exit 1"; }
  bash "$0" --dir /no/such/path >/dev/null 2>&1; [ $? -eq 2 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: missing path exit 2"; }
  bash "$0" --dir >/dev/null 2>&1; [ $? -eq 2 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: --dir no arg exit 2"; }
  bash "$0" --help >/dev/null 2>&1; [ $? -eq 0 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: help exit 0"; }
  bash "$0" --bogus >/dev/null 2>&1; [ $? -eq 2 ] && ok=$((ok + 1)) || { fail=$((fail + 1)); echo "FAIL: unknown option exit 2"; }

  # json output valid and contains warnings count
  o="$(bash "$0" --dir "$tmp/json_bad" --json 2>&1)"; echo "$o" > "$tmp/o13"
  expect "json output has tool" "$tmp/o13" '"tool":"check_api_excessive_exposure"'
  expect "json output warnings>=1" "$tmp/o13" '"warnings":1'
  if printf '%s' "$o" | python3 -c 'import sys,json; json.load(sys.stdin)' 2>/dev/null; then ok=$((ok + 1)); else fail=$((fail + 1)); echo "FAIL: json parse"; fi

  # json clean has 0 warnings
  o="$(bash "$0" --dir "$tmp/clean" --json 2>&1)"; echo "$o" > "$tmp/o14"
  expect "json clean warnings 0" "$tmp/o14" '"warnings":0'

  rm -rf "$tmp"
  trap - RETURN
  TEST_PASS=$ok
  TEST_FAIL=$fail
  printf 'self-test: %d/%d passed\n' "$ok" "$((ok + fail))"
  [ "$fail" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  self_test
  exit $?
fi

if [ "$HAVE_DIR_ARG" -eq 0 ]; then
  DIRS=(".")
fi

for d in "${DIRS[@]}"; do
  if [ ! -e "$d" ]; then echo "path not found: $d" >&2; exit 2; fi
done

while IFS= read -r f; do
  [ -n "$f" ] || continue
  scan_file "$f"
done < <(collect_files)

record INFO scan.files "files scanned: ${SCANNED}"

if [ "$JSON" -eq 1 ]; then
  printf '{"tool":"check_api_excessive_exposure","version":"1.0","warnings":%d,"infos":%d,"scanned":%d,"findings":[%s]}\n' \
    "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf '\nsummary: %d warning(s), %d info, %d file(s) scanned\n' "$FINDINGS" "$INFOS" "$SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
