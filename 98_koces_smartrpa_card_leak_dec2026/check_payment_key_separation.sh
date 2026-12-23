#!/usr/bin/env bash
# check_payment_key_separation.sh — payment card key-separation & decryption hygiene review (read-only)
#
# 98편 「한국신용카드결제 KOCES SmartRPA — 암호화된 카드번호 + 복호화 함수 실행」 (KOCES)
# - 2026-12-12 11:24 KST 외부인의 비인가 접근 → 2026-12-16 18:51 KST 인지 → 12-17 금감원·KISA·개인정보위 신고.
# - KOCES 공지(12-19 게시·12-22 내용추가): "SmartRPA에서 관리하는 암호화된 신용카드번호와 복호화 관련 함수가
#   함께 실행된 사실이 확인되었습니다." 유출 항목: 고객번호·이름·신용카드번호 / 현금영수증 발급 관련 휴대전화번호.
#   유효기간·CVC는 현재까지 확인된 유출 항목에 미포함.
# - 이 스크립트는 저장소·설정 파일에서 카드번호 복호화 경로와 키 분리 상태를 읽기 전용으로 점검한다.
#   아무것도 실행·전송·수정하지 않는다.
#
# 검사 항목 (WARN = 사람이 확인):
#   (1) decrypt_call_site        — decrypt( · AES_DECRYPT · unpad · .decrypt( 등 복호화 호출 지점
#   (2) encrypt_decrypt_same_file— 같은 파일·모듈에 encrypt와 decrypt가 함께 있음
#   (3) hardcoded_key            — 코드 안 키 문자열·SecretKeySpec·PRIVATE KEY 블록
#   (4) plaintext_pan            — SQL/엔티티의 평문 카드번호 컬럼·CVC·트랙2 저장
#   (5) ip_allow_all             — 0.0.0.0/0 · ::/0 · allow-any IP 설정
#   (6) secret_in_config         — .env·application.yml 등 설정 파일의 키/시크릿 문자열
#   (7) decrypt_without_audit    — 복호화 호출이 있는데 감사 로그·로깅 흔적이 없음
#   (8) rpa_admin_account        — RPA·배치 설정에 admin/root 계정·광범위 권한
#   INFO: decrypt_no_keyservice  — 복호화가 있는데 KMS/HSM/Vault/토큰화 참조가 없음
#
# 사용법:
#   bash check_payment_key_separation.sh
#   bash check_payment_key_separation.sh --dir ./repo
#   bash check_payment_key_separation.sh --dir ./repo --json
#   bash check_payment_key_separation.sh --self-test
#
# 종료 코드: 0 = WARN 없음(INFO만), 1 = WARN 발견, 2 = 사용법/실행 오류

set -u
export LC_ALL="${LC_ALL:-C.utf8}"

JSON=0
SELF_TEST=0
QUIET=0
DIRS=()

usage() {
  sed -n '2,33p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIRS+=("${2:-}"); [ -n "${2:-}" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ "${#DIRS[@]}" -eq 0 ]; then
  DIRS=(".")
fi

FINDINGS=0
INFOS=0
JSON_ITEMS=""
SCANNED=0
TEST_PASS=0
TEST_FAIL=0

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
      printf '[%-4s] %-28s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

# ------------------------------------------------------------------ pattern helpers
# print "lineno:line" matches of ERE pattern in file (max 5)
matches() {
  local pat="$1" file="$2"
  grep -nE -e "$pat" "$file" 2>/dev/null | head -5
}

first_lines() {
  printf '%s' "$1" | cut -d: -f1 | paste -sd ' ' -
}

# file extensions we scan as text
is_scannable() {
  local f="$1" base
  base="$(basename "$f")"
  case "$base" in
    .env|.env.*|*.env|application*.yml|application*.yaml|application*.properties|*.conf|*.cfg|*.ini|*.tf|*.tfvars) return 0 ;;
  esac
  case "$f" in
    *.py|*.java|*.kt|*.kts|*.js|*.ts|*.tsx|*.jsx|*.go|*.rb|*.php|*.cs|*.rs|*.sql|*.sh|*.ps1|*.xml|*.json|*.yaml|*.yml|*.properties|*.conf|*.cfg|*.ini|*.tf|*.tfvars|*.md|*.txt) return 0 ;;
  esac
  return 1
}

scan_file() {
  local root="$1" rel="$2"
  local f="$root/$rel"
  [ -f "$f" ] || return 0
  # skip large / binary
  local size
  size=$(wc -c < "$f" 2>/dev/null || echo 0)
  [ "$size" -le 2097152 ] || return 0
  if grep -Iq . "$f" 2>/dev/null; then :; else return 0; fi
  SCANNED=$((SCANNED + 1))

  local m nums base
  base="$(basename "$f")"

  # (1) decrypt call sites
  m="$(matches '(^|[^a-zA-Z_])(decrypt[A-Za-z_]*|AES_DECRYPT|DECRYPT_CARD)[[:space:]]*\(|AES_DECRYPT[[:space:]]*\(|\.decrypt[[:space:]]*\(|unpad[[:space:]]*\(' "$f")"
  if [ -n "$m" ]; then
    nums="$(first_lines "$m")"
    record WARN "decrypt_call_site" "$rel: 카드번호 복호화 추정 호출 $(printf '%s\n' "$m" | wc -l | tr -d ' ')건 (L${nums}) — 이 계정·서버가 카드번호 원문에 닿는지 확인"
    # (2) encrypt & decrypt in same file
    if grep -qE '(encrypt[A-Za-z_]*[[:space:]]*\(|AES_ENCRYPT|Cipher\.getInstance|\.encrypt[[:space:]]*\()' "$f" 2>/dev/null; then
      record WARN "encrypt_decrypt_same_file" "$rel: 암호화와 복호화가 같은 파일·모듈에 있음 — 키를 같은 서버·계정이 들고 있는지 확인"
    fi
    # (7) decrypt without audit logging
    if ! grep -qiE '(audit|logger\.[a-z]+\(|log\.(info|warn|error)|logging\.|telemetry|metric|trace)' "$f" 2>/dev/null; then
      record WARN "decrypt_without_audit" "$rel: 복호화 호출이 있는데 감사 로그·로깅 흔적이 없음 — 호출자·건수·대상 기록 필요"
    fi
    # INFO: no KMS/HSM/vault/token reference
    if ! grep -qiE '(kms|hsm|vault|keyvault|key_vault|token[_-]?vault|tokeniz|tokenis|kek)' "$f" 2>/dev/null; then
      record INFO "decrypt_no_keyservice" "$rel: 복호화가 있는데 KMS·HSM·Vault·토큰화 참조 없음"
    fi
  fi

  # (3) hardcoded key material
  m="$(matches '-----BEGIN (RSA |EC |OPENSSH )?PRIVATE KEY-----|SecretKeySpec[[:space:]]*\(|(DECRYPT|CARD|PAN|AES)[A-Z0-9_]*KEY[[:space:]]*[:=][[:space:]]*["'"'"'][^"'"'"']{8,}["'"'"']|(decrypt|card|pan)[A-Za-z0-9_]*key[[:space:]]*[:=][[:space:]]*["'"'"'][^"'"'"']{8,}["'"'"']' "$f")"
  if [ -n "$m" ]; then
    nums="$(first_lines "$m")"
    record WARN "hardcoded_key" "$rel: 코드에 키 문자열·SecretKeySpec·개인키 블록 추정 (L${nums}) — 키 관리 서비스로 분리"
  fi

  # (4) plaintext PAN columns / CVC / track2
  case "$f" in
    *.sql|*.java|*.kt|*.py|*.js|*.ts|*.cs|*.xml)
      m="$(matches '(card_?no|card_?number|pan)[[:space:]]+(varchar|char|text|bigint|number|nchar)' "$f")"
      if [ -n "$m" ]; then
        nums="$(first_lines "$m")"
        record WARN "plaintext_pan" "$rel: 카드번호 컬럼 정의 추정 (L${nums}) — 암호문·토큰·마스킹 값만 저장하는지 확인"
      fi
      m="$(matches '(cvv|cvc|track_?2|service_?code)[[:space:]:=]+(varchar|char|text|string|["'"'"'])' "$f")"
      if [ -n "$m" ]; then
        nums="$(first_lines "$m")"
        record WARN "cvc_or_track_storage" "$rel: CVC·트랙2·서비스코드 저장 추정 (L${nums}) — 저장 금지 항목인지 확인"
      fi
      ;;
  esac

  # (5) any-IP allowlist
  m="$(matches '0\.0\.0\.0/0|::/0|"[[:space:]]*allow_?any|AllowAnyIp|allow[_-]?all[_-]?ip' "$f")"
  if [ -n "$m" ]; then
    nums="$(first_lines "$m")"
    record WARN "ip_allow_all" "$rel: 전체 IP 허용(0.0.0.0/0 등) 설정 (L${nums}) — 허용 IP 화이트리스트·해외 IP 차단 확인"
  fi

  # (6) secret in config / env
  case "$base" in
    .env|.env.*|*.env|application*.yml|application*.yaml|application*.properties|*.conf|*.cfg|*.ini|*.tfvars|*.properties)
      m="$(grep -niE -e '(^|[^A-Za-z])([A-Z0-9_]*(KEY|SECRET|PASSWORD|PASSWD|PWD)[A-Z0-9_]*)[[:space:]]*[:=][[:space:]]*[^[:space:]#]{6,}' "$f" 2>/dev/null | head -5)"
      if [ -n "$m" ]; then
        # ignore obvious placeholders
        m="$(printf '%s\n' "$m" | grep -viE 'CHANGE_?ME|example|sample|placeholder|<[^>]+>|xxxx|\$\{|process\.env|getenv|vault' || true)"
      fi
      if [ -n "$m" ]; then
        nums="$(first_lines "$m")"
        record WARN "secret_in_config" "$rel: 설정 파일에 키·시크릿 문자열 추정 (L${nums}) — 시크릿 저장소·환경변수 주입으로 분리"
      fi
      ;;
  esac

  # (8) RPA/admin account with broad privilege
  m="$(matches '(rpa|RPA|batch)[A-Za-z0-9_-]*(admin|root)|(admin|root)[A-Za-z0-9_-]*(rpa|batch)|RPA_(ADMIN|ROOT)|grant[[:space:]]+all[[:space:]]+.*(rpa|batch)' "$f")"
  if [ -n "$m" ]; then
    nums="$(first_lines "$m")"
    record WARN "rpa_admin_account" "$rel: RPA·배치 계정에 admin/root 권한 추정 (L${nums}) — 최소 권한·읽기 전용 계정으로 분리"
  fi
}

scan_dir() {
  local d="$1" f rel
  while IFS= read -r -d '' f; do
    rel="${f#./}"
    case "/$rel/" in
      */.git/*|*/node_modules/*|*/.venv/*|*/venv/*|*/env/*|*/vendor/*|*/dist/*|*/build/*|*/.next/*|*/.cache/*) continue ;;
    esac
    is_scannable "$f" || continue
    scan_file "$d" "$rel"
  done < <(cd "$d" && find . -type f -size -2M ! -path '*/.git/*' ! -path '*/node_modules/*' ! -path '*/.venv/*' ! -path '*/venv/*' ! -path '*/vendor/*' ! -path '*/dist/*' ! -path '*/build/*' ! -path '*/.next/*' ! -path '*/.cache/*' -print0 2>/dev/null)
}

# ------------------------------------------------------------------ self-test
assert_eq() { local name="$1" got="$2" want="$3"; if [ "$got" = "$want" ]; then TEST_PASS=$((TEST_PASS + 1)); else TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: got [$got] want [$want]"; fi; }
assert_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;; *) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: missing [$needle]" ;; esac; }
assert_not_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: unexpected [$needle]" ;; *) TEST_PASS=$((TEST_PASS + 1)) ;; esac; }

run_self_test() {
  local tmp out rc
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/dirty/app" "$tmp/dirty/config" "$tmp/dirty/deploy" "$tmp/dirty/db" "$tmp/dirty/scripts" "$tmp/clean/app" "$tmp/clean/deploy"

  cat > "$tmp/dirty/app/PaymentService.java" <<'JAVA'
package pay;

import javax.crypto.Cipher;
import javax.crypto.spec.SecretKeySpec;

public class PaymentService {
    private static final String CARD_DECRYPT_KEY = "00112233445566778899aabbccddeeff";

    public String decryptCard(String enc) throws Exception {
        SecretKeySpec key = new SecretKeySpec(CARD_DECRYPT_KEY.getBytes(), "AES");
        Cipher c = Cipher.getInstance("AES/ECB/PKCS5Padding");
        c.init(Cipher.DECRYPT_MODE, key);
        return new String(c.doFinal(enc.getBytes()));
    }

    public String encryptCard(String pan) throws Exception {
        SecretKeySpec key = new SecretKeySpec(CARD_DECRYPT_KEY.getBytes(), "AES");
        Cipher c = Cipher.getInstance("AES/ECB/PKCS5Padding");
        c.init(Cipher.ENCRYPT_MODE, key);
        return new String(c.doFinal(pan.getBytes()));
    }
}
JAVA

  cat > "$tmp/dirty/config/application.yml" <<'YML'
spring:
  datasource:
    password: db-real-pass-0011
pay:
  card:
    decrypt-key: 00112233445566778899aabbccddeeff
    allowed-ips: 0.0.0.0/0
YML

  cat > "$tmp/dirty/deploy/sg.tf" <<'TF'
resource "aws_security_group_rule" "rpa" {
  cidr_blocks = ["0.0.0.0/0"]
  description = "smartrpa admin"
}
TF

  cat > "$tmp/dirty/db/schema.sql" <<'SQL'
CREATE TABLE payment_card (
  card_no varchar(16) NOT NULL,
  cvv varchar(3),
  card_token varchar(64)
);
SQL

  cat > "$tmp/dirty/scripts/rpa_admin.sh" <<'SH'
#!/usr/bin/env bash
export RPA_ADMIN_PASSWORD=smartrpa1234
psql "postgresql://rpa_admin@db/settle" -c "select AES_DECRYPT(card_no) from payment_card;"
SH

  cat > "$tmp/clean/app/CardVault.java" <<'JAVA'
package pay;

public class CardVault {
    // KMS unwrap is called only from the tokenized service; every call is audited.
    public String revealLast4(String token) {
        audit.log("vault.reveal", token);
        String masked = kms.unwrapToken(token);   // kms on token, never PAN
        return masked.substring(masked.length() - 4);
    }
}
JAVA

  cat > "$tmp/clean/deploy/sg.tf" <<'TF'
resource "aws_security_group_rule" "rpa" {
  cidr_blocks = ["10.20.0.0/16"]
  description = "rpa internal only"
}
TF

  # --- helper unit checks
  assert_eq "is_scannable-yes" "$(is_scannable foo/app.py && echo y || echo n)" "y"
  assert_eq "is_scannable-env" "$(is_scannable foo/.env.production && echo y || echo n)" "y"
  assert_eq "is_scannable-no" "$(is_scannable foo/logo.png && echo y || echo n)" "n"
  out="$(first_lines $'12:abc\n34:def')"
  assert_eq "first_lines" "$out" "12 34"

  # --- dirty repo end-to-end (JSON)
  out="$(bash "$0" --dir "$tmp/dirty" --json 2>/dev/null)"; rc=$?
  assert_eq "dirty-exit-1" "$rc" "1"
  assert_contains "dirty-json-ok-false" "$out" '"ok":false'
  assert_contains "dirty-decrypt-site" "$out" "decrypt_call_site"
  assert_contains "dirty-same-file" "$out" "encrypt_decrypt_same_file"
  assert_contains "dirty-hardcoded" "$out" "hardcoded_key"
  assert_contains "dirty-no-audit" "$out" "decrypt_without_audit"
  assert_contains "dirty-pan" "$out" "plaintext_pan"
  assert_contains "dirty-cvc" "$out" "cvc_or_track_storage"
  assert_contains "dirty-ip" "$out" "ip_allow_all"
  assert_contains "dirty-secret" "$out" "secret_in_config"
  assert_contains "dirty-rpa" "$out" "rpa_admin_account"
  assert_contains "dirty-findings" "$out" '"findings":'

  # --- clean repo end-to-end
  out="$(bash "$0" --dir "$tmp/clean" --json 2>/dev/null)"; rc=$?
  assert_eq "clean-exit-0" "$rc" "0"
  assert_contains "clean-json-ok-true" "$out" '"ok":true'
  assert_not_contains "clean-no-warn" "$out" '"level":"WARN"'

  # --- text mode smoke
  out="$(bash "$0" --dir "$tmp/dirty" 2>/dev/null)"; rc=$?
  assert_eq "text-exit-1" "$rc" "1"
  assert_contains "text-warn" "$out" "[WARN]"
  out="$(bash "$0" --dir "$tmp/clean" 2>/dev/null)"; rc=$?
  assert_eq "text-exit-0" "$rc" "0"

  # --- quiet hides INFO
  out="$(bash "$0" --dir "$tmp/clean" --quiet 2>/dev/null)"
  assert_not_contains "quiet-no-info" "$out" "[INFO]"

  # --- usage errors
  bash "$0" --dir "$tmp/does-not-exist" >/dev/null 2>&1; rc=$?
  assert_eq "exit-2-missing-dir" "$rc" "2"
  bash "$0" --nope >/dev/null 2>&1; rc=$?
  assert_eq "exit-2-bad-option" "$rc" "2"
  bash "$0" --help >/dev/null 2>&1; rc=$?
  assert_eq "exit-0-help" "$rc" "0"

  rm -rf "$tmp"
  printf 'self-test: %d/%d passed\n' "$TEST_PASS" "$((TEST_PASS + TEST_FAIL))"
  [ "$TEST_FAIL" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

# ------------------------------------------------------------------ main
for p in "${DIRS[@]}"; do
  if [ ! -d "$p" ] && [ ! -f "$p" ]; then
    echo "not a directory or file: $p" >&2
    exit 2
  fi
done

for p in "${DIRS[@]}"; do
  if [ -d "$p" ]; then
    scan_dir "$p"
  fi
done

record INFO "scan.files" "$SCANNED file(s) scanned under: ${DIRS[*]}"

if [ "$JSON" -eq 1 ]; then
  if [ "$FINDINGS" -gt 0 ]; then OK=false; else OK=true; fi
  printf '{"ok":%s,"findings":%d,"infos":%d,"scanned":%d,"items":[%s]}\n' "$OK" "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf 'summary: %d warning(s), %d info, %d file(s) scanned\n' "$FINDINGS" "$INFOS" "$SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
