#!/usr/bin/env bash
# check_keycloak_idp_bypass.sh — Keycloak identity-brokering auth bypass review (read-only)
#
# 92편 「Keycloak 외부 IdP(identity brokering) 인증 우회 CVE-2026-127227」 (KEYCLOAK)
# - 2026-12-15 공개·패치: CVSS 3.1 9.6 Critical (CWE-841), Red Hat Bugzilla 2572646.
# - 완료 플래그가 완료한 사용자와 묶이지 않아, 외부 IdP 브로커링 환경에서 공격자 본인 계정 +
#   피해자 아이디만으로 realm 관리자까지 로그인할 수 있었음(26.8.3 · RH build 26.4.19/26.6.10 ·
#   RHSSO 7.6.15에서 수정).
# - 이 스크립트는 사건 재현이 아니라, 사내 저장소·매니페스트·realm 설정·로그에서 먼저 볼
#   "노출 단서"만 읽기 전용으로 검사한다:
#   (1) Keycloak/RHBK/RHSSO 이미지·차트 버전이 고정 버전보다 낮은지(26.8.3·26.4.19·26.6.10·7.6.15)
#   (2) 버전 태그가 latest 등으로 고정되지 않았는지
#   (3) 외부 IdP(providerId) 브로커링 설정이 있는지 — 발동 조건
#   (4) resetPasswordAllowed(true) '비밀번호 찾기'가 켜져 있는지 — PoC 재현 경로 단서
#   (5) eventsEnabled(false) — 로그인 이벤트가 꺼져 사후 추적이 어려운지
#   (6) --log 로 준 로그에서 after-post-broker-login · /reset-credentials · RESET_PASSWORD 흔적
# - 아무것도 수정하지 않으며, 어디에도 전송하지 않는다. 파일 내용은 120자까지만 출력한다.
#
# 사용법:
#   bash check_keycloak_idp_bypass.sh --dir ./deploy --dir ./keycloak-config
#   bash check_keycloak_idp_bypass.sh --dir . --log ./logs/access.log --json
#   bash check_keycloak_idp_bypass.sh --self-test
#
# 종료 코드: 0 = WARN/FAIL 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u

DIR="."
JSON=0
SELF_TEST=0
QUIET=0
LOG=""

usage() {
  sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'
}

DIRS=()
while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIRS+=("${2:-}"); [ -n "${2:-}" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --log) LOG="${2:-}"; [ -n "$LOG" ] || { echo "--log needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ "${#DIRS[@]}" -eq 0 ]; then
  DIRS=("$DIR")
fi

# ------------------------------------------------------------------ globals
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
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"$(json_escape "$check")\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-32s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

emit_hits() {
  local text="$1" hit level rest check detail
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    level="${hit%%|*}"
    rest="${hit#*|}"
    check="${rest%%|*}"
    detail="${rest#*|}"
    record "$level" "$check" "$detail"
  done <<< "$text"
}

# ------------------------------------------------------------------ scanners
# scan_file ABSFILE RELNAME — print hits for one text file
scan_file() {
  local f="$1" rel="$2" out

  # (1)(2) Keycloak / RHBK / RHSSO image or chart version lines
  out="$(awk -v rel="$rel" '
    function classify(v,   a, n, maj, min, pat) {
      sub(/[-_].*$/, "", v)
      n = split(v, a, ".")
      if (n < 2) return "unknown"
      maj = a[1] + 0; min = a[2] + 0; pat = (n >= 3 ? a[3] + 0 : 0)
      if (maj == 7 && min == 6) return (pat < 15 ? "vuln-rhsso" : "fixed")
      if (maj == 26) {
        if (min == 8) return (pat < 3 ? "vuln" : "fixed")
        if (min == 6) return (pat < 10 ? "vuln" : "fixed")
        if (min == 4) return (pat < 19 ? "vuln" : "fixed")
        if (min < 8) return "vuln"
        return "fixed"
      }
      return "unknown"
    }
    /^[[:space:]]*(#|\/\/|\*|--)/ { next }
    {
      L = tolower($0)
      if (L !~ /(keycloak|rhbk|rh-sso|redhat-sso|jboss-sso|sso76|sso7)/) next
      if (L ~ /(image|tag|version)[^a-z0-9]*[:=]?[[:space:]]*[^[:space:]]*keycloak[^[:space:]]*:latest/ || L ~ /keycloak[^[:space:]]*:latest/) {
        printf "WARN|kc.version_unpinned|%s:%d: %s\n", rel, NR, substr($0,1,120)
        next
      }
      if (match(L, /[0-9]+\.[0-9]+(\.[0-9]+)?/)) {
        v = substr(L, RSTART, RLENGTH)
        # only treat as a Keycloak-family version when the line names the product and a tag/version token
        if (L ~ /(keycloak|rhbk|rh-sso|redhat-sso|jboss-sso|sso76|sso7)/) {
          c = classify(v)
          if (c ~ /^vuln/) printf "WARN|kc.version_vulnerable|%s:%d: version %s (%s) — %s\n", rel, NR, v, c, substr($0,1,100)
          else if (c == "fixed") printf "INFO|kc.version_fixed|%s:%d: version %s\n", rel, NR, v
          else printf "INFO|kc.version_unrecognized|%s:%d: version %s — verify manually\n", rel, NR, v
        }
      }
    }
  ' "$f" 2>/dev/null | head -20 || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (3) external identity providers (identity brokering) configured — precondition
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*|--|\/\/)/ { next }
    { L = tolower($0) }
    L ~ /"providerid"[[:space:]]*:[[:space:]]*"/ {
      if (++c <= 4) printf "WARN|kc.idp_provider_configured|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
    L ~ /"identityproviders"[[:space:]]*:[[:space:]]*\[[[:space:]]*[^][:space:]]/ {
      if (++c2 <= 2) printf "WARN|kc.idp_brokering_list|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (4) 'Forgot password' (reset credentials) enabled — PoC precondition
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*|--)/ { next }
    { L = tolower($0) }
    L ~ /"resetpasswordallowed"[[:space:]]*:[[:space:]]*true/ {
      printf "WARN|kc.reset_password_enabled|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  # (5) login events disabled — harder to trace abuse afterwards
  out="$(awk -v rel="$rel" '
    /^[[:space:]]*(#|\/\/|\*|--)/ { next }
    { L = tolower($0) }
    L ~ /"eventsenabled"[[:space:]]*:[[:space:]]*false/ {
      printf "WARN|kc.events_disabled|%s:%d: %s\n", rel, NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true)"
  [ -n "$out" ] && printf '%s\n' "$out"

  return 0
}

scan_log() {
  local f="$1"
  [ -n "$f" ] || return 0
  [ -f "$f" ] || return 0
  grep -Iq . "$f" 2>/dev/null || return 0
  awk '
    { L = tolower($0) }
    L ~ /after-post-broker-login/ {
      if (++c1 <= 3) printf "WARN|kc.log_post_broker_endpoint|%d: %s\n", NR, substr($0,1,120)
    }
    L ~ /reset_password/ {
      if (++c2 <= 3) printf "WARN|kc.log_reset_password_event|%d: %s\n", NR, substr($0,1,120)
    }
    L ~ /\/reset-credentials/ {
      if (++c3 <= 3) printf "WARN|kc.log_reset_credentials|%d: %s\n", NR, substr($0,1,120)
    }
  ' "$f" 2>/dev/null || true
}

scan_one_path() {
  local p="$1" f sz rel
  if [ -f "$p" ]; then
    sz="$(stat -c %s "$p" 2>/dev/null || echo 0)"
    if [ "$sz" -le 524288 ] && grep -Iq . "$p" 2>/dev/null; then
      scan_file "$p" "$(basename "$p")"
    fi
    return 0
  fi
  [ -d "$p" ] || return 0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    sz="$(stat -c %s "$f" 2>/dev/null || echo 0)"
    [ "$sz" -le 524288 ] || continue
    grep -Iq . "$f" 2>/dev/null || continue
    rel="${f#"$p"/}"
    scan_file "$f" "$rel"
  done <<< "$(find "$p" -type f -not -path '*/.git/*' 2>/dev/null | sort)"
}

count_text_files() {
  local p f sz n=0
  for p in "${DIRS[@]}"; do
    if [ -f "$p" ]; then
      n=$((n + 1))
    elif [ -d "$p" ]; then
      while IFS= read -r f; do
        [ -n "$f" ] || continue
        sz="$(stat -c %s "$f" 2>/dev/null || echo 0)"
        [ "$sz" -le 524288 ] || continue
        grep -Iq . "$f" 2>/dev/null || continue
        n=$((n + 1))
      done <<< "$(find "$p" -type f -not -path '*/.git/*' 2>/dev/null | sort)"
    fi
  done
  echo "$n"
}

scan_all() {
  local p
  for p in "${DIRS[@]}"; do
    scan_one_path "$p"
  done
  scan_log "$LOG"
}

# ------------------------------------------------------------------ self-test
assert_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in
    *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;;
    *) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: missing [%s]\n' "$name" "$needle" ;;
  esac
}

assert_not_contains() {
  local name="$1" hay="$2" needle="$3"
  case "$hay" in
    *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); printf 'FAIL %s: unexpected [%s]\n' "$name" "$needle" ;;
    *) TEST_PASS=$((TEST_PASS + 1)) ;;
  esac
}

assert_eq() {
  local name="$1" got="$2" want="$3"
  if [ "$got" = "$want" ]; then
    TEST_PASS=$((TEST_PASS + 1))
  else
    TEST_FAIL=$((TEST_FAIL + 1))
    printf 'FAIL %s: got [%s] want [%s]\n' "$name" "$got" "$want"
  fi
}

run_self_test() {
  local tmp out rc
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/vuln" "$tmp/fixed" "$tmp/rh" "$tmp/rh26" "$tmp/rhfix" "$tmp/unpinned" "$tmp/logs"

  cat > "$tmp/vuln/compose.yml" <<'YML'
services:
  keycloak:
    image: quay.io/keycloak/keycloak:26.8.2
    environment:
      KC_HOSTNAME: sso.example.com
YML
  cat > "$tmp/vuln/realm.json" <<'JSON'
{"realm":"demo","resetPasswordAllowed":true,"eventsEnabled":false,"identityProviders":[{"alias":"google","providerId":"google","enabled":true},{"alias":"github","providerId":"github","enabled":true}]}
JSON
  cat > "$tmp/unpinned/compose.yml" <<'YML'
services:
  keycloak:
    image: quay.io/keycloak/keycloak:latest
YML
  cat > "$tmp/fixed/compose.yml" <<'YML'
services:
  keycloak:
    image: quay.io/keycloak/keycloak:26.8.3
YML
  cat > "$tmp/fixed/realm.json" <<'JSON'
{"realm":"demo","resetPasswordAllowed":false,"eventsEnabled":true,"identityProviders":[]}
JSON
  cat > "$tmp/rh/compose.yml" <<'YML'
services:
  sso:
    image: registry.redhat.io/rh-sso-7/sso76-openshift-rhel8:7.6.14
YML
  cat > "$tmp/rh26/compose.yml" <<'YML'
services:
  keycloak:
    image: registry.redhat.io/rhbk/keycloak-rhel9:26.6.9
YML
  cat > "$tmp/rhfix/compose.yml" <<'YML'
services:
  keycloak:
    image: registry.redhat.io/rhbk/keycloak-rhel9:26.6.10
YML
  cat > "$tmp/logs/access.log" <<'LOG'
2026-12-20 10:00:01 10.0.0.9 GET /realms/demo/broker/after-post-broker-login?session_code=abc 302
2026-12-20 10:00:02 10.0.0.9 GET /realms/demo/login-actions/reset-credentials 200
{"type":"RESET_PASSWORD","realmId":"demo","userId":"unknown-123"}
LOG

  # --- vulnerable deployment + log
  out="$(bash "$0" --dir "$tmp/vuln" --log "$tmp/logs/access.log" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-1-on-warn" "$rc" "1"
  assert_contains "json-ok-false" "$out" '"ok":false'
  assert_contains "version_vulnerable" "$out" "kc.version_vulnerable"
  assert_contains "idp_provider" "$out" "kc.idp_provider_configured"
  assert_contains "idp_list" "$out" "kc.idp_brokering_list"
  assert_contains "reset_password" "$out" "kc.reset_password_enabled"
  assert_contains "events_disabled" "$out" "kc.events_disabled"
  assert_contains "log_post_broker" "$out" "kc.log_post_broker_endpoint"
  assert_contains "log_reset_event" "$out" "kc.log_reset_password_event"
  assert_contains "log_reset_creds" "$out" "kc.log_reset_credentials"

  # --- unpinned image
  out="$(bash "$0" --dir "$tmp/unpinned" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-1-unpinned" "$rc" "1"
  assert_contains "version_unpinned" "$out" "kc.version_unpinned"

  # --- fixed deployment is clean (INFO only)
  out="$(bash "$0" --dir "$tmp/fixed" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-0-fixed" "$rc" "0"
  assert_contains "json-ok-true" "$out" '"ok":true'
  assert_contains "version_fixed" "$out" "kc.version_fixed"
  assert_not_contains "fixed-no-warn" "$out" '"level":"WARN"'

  # --- Red Hat variants
  out="$(bash "$0" --dir "$tmp/rh" --json 2>/dev/null)"
  assert_contains "rhsso_7_6_14" "$out" "kc.version_vulnerable"
  assert_contains "rhsso_vuln_mark" "$out" "vuln-rhsso"
  out="$(bash "$0" --dir "$tmp/rh26" --json 2>/dev/null)"
  assert_contains "rhbk_26_6_9" "$out" "kc.version_vulnerable"
  out="$(bash "$0" --dir "$tmp/rhfix" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-0-rhfix" "$rc" "0"
  assert_contains "rhbk_26_6_10_fixed" "$out" "kc.version_fixed"
  assert_not_contains "rhfix-no-warn" "$out" '"level":"WARN"'

  # --- quiet non-existent log is harmless
  out="$(bash "$0" --dir "$tmp/fixed" --log "$tmp/logs/missing.log" --json 2>/dev/null)"
  rc=$?
  assert_eq "exit-0-missing-log" "$rc" "0"

  rm -rf "$tmp"
  printf 'self-test: %d/%d passed\n' "$TEST_PASS" "$((TEST_PASS + TEST_FAIL))"
  [ "$TEST_FAIL" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

# ------------------------------------------------------------------ live checks
for p in "${DIRS[@]}"; do
  if [ ! -d "$p" ] && [ ! -f "$p" ]; then
    echo "not a directory or file: $p" >&2
    exit 2
  fi
done

HITS="$(scan_all)"
emit_hits "$HITS"
SCANNED="$(count_text_files)"
record INFO "scan.files" "$SCANNED text file(s) scanned under: ${DIRS[*]}"

if [ "$JSON" -eq 1 ]; then
  if [ "$FINDINGS" -gt 0 ]; then OK=false; else OK=true; fi
  printf '{"ok":%s,"findings":%d,"infos":%d,"scanned":%d,"items":[%s]}\n' "$OK" "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf 'summary: %d warning(s), %d info, %d file(s) scanned\n' "$FINDINGS" "$INFOS" "$SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
