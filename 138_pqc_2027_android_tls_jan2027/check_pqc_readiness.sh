#!/usr/bin/env bash
# check_pqc_readiness.sh — Post 138 (PQC27) read-only post-quantum TLS readiness check
#
# READ-ONLY. It opens TLS connections to the hosts you pass (openssl s_client) and greps
# a local Android repository when --path is given. It never writes or changes any file.
#
# What it checks per host
#   1. TLS version and negotiated TLS 1.3 group  (looks for X25519MLKEM768)
#   2. Presented certificate chain: leaf / intermediate public-key curves
#      (ECDSA P-256 leaf is still accepted; a P-256 intermediate is flagged WARN because
#       Android/Chrome distrust public ECDSA P-256 root & intermediate certs shortly after
#       Chrome's 2027-03-15 transition)
# What it checks with --path (string scan of an Android repo)
#   hardcoded pins (<pin-set, CertificatePinner), custom X509TrustManager / SSLSocketFactory,
#   BoringSSL / OpenSSL dependency, OkHttp < 3.12, ProviderInstaller, minSdk
#
# Exit codes: 0 = no warnings, 1 = at least one WARN/FAIL, 2 = usage or tool error
#
# Sources: Android Developers' Blog 2026-12-29 · NIST CSRC 2026-12-30 · CISA 2026-12-30
# Ref: https://developer.android.com/blog/posts/securing-androids-network-connections-for-the-quantum-era

set -u

VERSION="1.0.0"
TIMEOUT=8
JSON=0
SELFTEST=0
DO_CHAIN=1
SCAN_PATH=""
HOSTS_FILE=""
HOSTS=()

usage() {
  cat <<'EOF'
check_pqc_readiness.sh — read-only post-quantum TLS readiness check (Post 138 / PQC27)

Usage:
  bash check_pqc_readiness.sh [options] [host[:port] ...]

Options:
  --hosts-file FILE   read hosts from FILE (one per line, '#' comments allowed)
  --path DIR          also scan an Android repository (read-only string scan)
  --json              print JSON
  --timeout N         per-host connection timeout in seconds (default 8)
  --no-chain          skip certificate-chain inspection (faster)
  --self-test         run built-in tests without network and exit (0 pass, 1 fail)
  -h, --help          show this help

Checks per host:
  - Protocol version (TLSv1.3 expected), Ciphersuite, negotiated TLS 1.3 group
  - Hybrid group detected when the group contains MLKEM (e.g. X25519MLKEM768)
  - Presented chain curves: leaf P-256 = INFO, intermediate/CA P-256 = WARN
  - No hybrid group negotiated = WARN (server does not yet deploy X25519MLKEM768)

Checks with --path DIR (pattern scan; may have false positives/negatives):
  - hardcoded certificate pins: <pin-set, CertificatePinner
  - custom TLS: X509TrustManager, SSLSocketFactory overrides, BoringSSL / OpenSSL deps
  - OkHttp < 3.12 (TLS 1.2 only), ProviderInstaller, minSdk

Exit codes: 0 no warnings · 1 warnings/failures · 2 usage or tool error
Requires: bash, openssl (3.5+ for X25519MLKEM768 negotiation), timeout, grep, sed, awk
EOF
}

# ----------------------------------------------------------------------------- helpers
parse_proto()  { printf '%s\n' "$1" | sed -n 's/^Protocol version: //p' | head -n1; }
parse_group()  { printf '%s\n' "$1" | sed -n 's/^Negotiated TLS1\.3 group: //p' | head -n1; }
parse_cipher() { printf '%s\n' "$1" | sed -n 's/^Ciphersuite: //p' | head -n1; }
parse_sigtype(){ printf '%s\n' "$1" | sed -n 's/^Signature type: //p' | head -n1; }
parse_tempkey(){ printf '%s\n' "$1" | sed -n 's/^Peer Temp Key: //p' | head -n1 | sed 's/,.*$//'; }

# is_hybrid_group GROUP  -> 0 when GROUP contains MLKEM / ML-KEM
is_hybrid_group() {
  case "$1" in
    *MLKEM*|*ML-KEM*|*mlkem*) return 0 ;;
    *) return 1 ;;
  esac
}

# version_lt A B -> 0 when A < B (sort -V ordering; "3.10" < "3.12")
version_lt() {
  [ "$1" = "$2" ] && return 1
  [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -n1)" = "$1" ]
}

# cert_curve  (stdin: openssl x509 -noout -text) -> P-256 | P-384 | P-521 | RSA | Ed25519 | unknown
cert_curve() {
  local t
  t=$(cat)
  if printf '%s\n' "$t" | grep -Eq 'NIST CURVE: P-256|ASN1 OID: prime256v1'; then echo "P-256"; return; fi
  if printf '%s\n' "$t" | grep -Eq 'NIST CURVE: P-384|ASN1 OID: secp384r1'; then echo "P-384"; return; fi
  if printf '%s\n' "$t" | grep -Eq 'NIST CURVE: P-521|ASN1 OID: secp521r1'; then echo "P-521"; return; fi
  if printf '%s\n' "$t" | grep -Eq 'Public Key Algorithm: rsaEncryption|Public Key Algorithm: RSA'; then echo "RSA"; return; fi
  if printf '%s\n' "$t" | grep -Eq 'Public Key Algorithm: ED25519|Public Key Algorithm: Ed25519'; then echo "Ed25519"; return; fi
  echo "unknown"
}

# evaluate_chain "leaf=P-256 intermediate=P-256 intermediate=RSA"
# echoes 0+ lines: "WARN: ..." / "INFO: ..." / "OK: ..."
evaluate_chain() {
  local spec="$1" idx=0 item curve
  local leaf="" has_inter_p256=0 edges=""
  for item in $spec; do
    curve="${item#*=}"
    if [ "$idx" -eq 0 ]; then leaf="$curve"; else
      edges="${edges:+$edges, }$curve"
      [ "$curve" = "P-256" ] && has_inter_p256=1
    fi
    idx=$((idx + 1))
  done
  if [ -z "$leaf" ]; then
    echo "INFO: no certificate chain presented"
    return
  fi
  if [ "$leaf" = "P-256" ]; then
    echo "INFO: leaf certificate uses P-256 (still accepted; migrating to P-384 is recommended)"
  elif [ "$leaf" = "Ed25519" ]; then
    echo "WARN: leaf certificate uses Ed25519 (deprecated for new signatures by NIST; plan migration)"
  fi
  if [ "$has_inter_p256" -eq 1 ]; then
    echo "WARN: an intermediate certificate in the presented chain uses P-256 — Android/Chrome distrust public ECDSA P-256 root & intermediate certs shortly after Chrome's 2027-03-15 transition; move to P-384 ECDSA or RSA chain"
  fi
  if [ -n "$edges" ]; then
    echo "INFO: presented intermediate/chain curves: $edges (root not sent by server)"
  fi
}

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr '\n' ' '
}

# extract_first_okhttp_version FILE_CONTENT
extract_okhttp_versions() {
  printf '%s\n' "$1" | grep -Eo 'com\.squareup\.okhttp3:okhttp[^0-9]{0,6}([0-9]+\.[0-9]+(\.[0-9]+)?)' \
    | grep -Eo '[0-9]+\.[0-9]+(\.[0-9]+)?' | sort -u
  printf '%s\n' "$1" | grep -Eo 'okhttp[^0-9]{0,8}=[^0-9]{0,4}"[0-9]+\.[0-9]+(\.[0-9]+)?"' \
    | grep -Eo '[0-9]+\.[0-9]+(\.[0-9]+)?' | sort -u
}

# scan_repo DIR  -> echoes one line per finding: "WARN: ..." / "INFO: ..."
scan_repo() {
  local dir="$1"
  local gbase
  gbase=(grep -rnI --exclude-dir=.git --exclude-dir=build --exclude-dir=.gradle
         --exclude-dir=node_modules --exclude-dir=.idea --exclude-dir=Pods)

  # 1. hardcoded pins
  if "${gbase[@]}" -E '<pin-set|CertificatePinner' "$dir" 2>/dev/null | head -n 5 | grep -q .; then
    "${gbase[@]}" -E '<pin-set|CertificatePinner' "$dir" 2>/dev/null | head -n 3 \
      | sed 's/^/WARN: hardcoded certificate pin: /'
  fi
  # 2. custom X509TrustManager / SSLSocketFactory
  if "${gbase[@]}" -E 'X509TrustManager' "$dir" 2>/dev/null | head -n 1 | grep -q .; then
    "${gbase[@]}" -E 'X509TrustManager' "$dir" 2>/dev/null | head -n 3 \
      | sed 's/^/WARN: custom X509TrustManager: /'
  fi
  if "${gbase[@]}" -E 'SSLSocketFactory' "$dir" 2>/dev/null | head -n 1 | grep -q .; then
    "${gbase[@]}" -E 'SSLSocketFactory' "$dir" 2>/dev/null | head -n 3 \
      | sed 's/^/WARN: custom SSLSocketFactory: /'
  fi
  # 3. bundled TLS libraries in dependency files
  if "${gbase[@]}" --include='*.gradle' --include='*.gradle.kts' --include='*.toml' \
       -E 'BoringSSL|boringssl|OpenSSL|openssl|conscrypt' "$dir" 2>/dev/null | head -n 1 | grep -q .; then
    "${gbase[@]}" --include='*.gradle' --include='*.gradle.kts' --include='*.toml' \
       -E 'BoringSSL|boringssl|OpenSSL|openssl|conscrypt' "$dir" 2>/dev/null | head -n 3 \
      | sed 's|^|WARN: bundled/custom TLS dependency (no automatic platform updates): |'
  fi
  # 4. OkHttp version
  local gr_files vers v
  gr_files=$(grep -rlI --exclude-dir=.git --exclude-dir=build --exclude-dir=.gradle --exclude-dir=node_modules \
    --include='*.gradle' --include='*.gradle.kts' --include='*.toml' 'okhttp' "$dir" 2>/dev/null | head -n 10)
  if [ -n "$gr_files" ]; then
    while IFS= read -r f; do
      [ -f "$f" ] || continue
      vers=$(extract_okhttp_versions "$(cat "$f")")
      for v in $vers; do
        if version_lt "$v" "3.12"; then
          echo "WARN: OkHttp $v < 3.12 (TLS 1.2 only; no automatic PQC update): ${f#"$dir"/}"
        else
          echo "INFO: OkHttp $v found: ${f#"$dir"/}"
        fi
      done
    done <<< "$gr_files"
  fi
  # 5. ProviderInstaller / minSdk notes
  if "${gbase[@]}" -E 'ProviderInstaller' "$dir" 2>/dev/null | head -n 1 | grep -q .; then
    echo "INFO: ProviderInstaller referenced (needed on Android 7-11 where Play system updates are missing)"
  fi
  local minsdk
  minsdk=$("${gbase[@]}" -Eo 'minSdk(Version)?[^0-9]{0,8}[0-9]+' "$dir" 2>/dev/null | head -n 1)
  if [ -n "$minsdk" ]; then
    echo "INFO: minSdk: ${minsdk##*:}"
  fi
}

# ----------------------------------------------------------------------------- host check
host_check_text() { # $1 host  $2 port ; fills globals H_STATUS H_LINES[]
  local host="$1" port="$2" out rc proto group cipher sig chain_out tmpdir certf i curve spec
  H_STATUS="OK"
  H_LINES=()

  if ! command -v openssl >/dev/null 2>&1; then
    H_STATUS="FAIL"; H_LINES+=("FAIL: openssl not found"); return
  fi

  out=$(printf '\n' | timeout "$TIMEOUT" openssl s_client -connect "${host}:${port}" -servername "$host" -brief 2>&1)
  rc=$?
  if [ "$rc" -ne 0 ] || ! printf '%s\n' "$out" | grep -q '^Protocol version:'; then
    H_STATUS="FAIL"
    H_LINES+=("FAIL: could not establish a TLS connection to ${host}:${port} (timeout ${TIMEOUT}s or refused)")
    H_TLS="-"; H_CIPHER="-"; H_GROUP="-"; H_SIGTYPE="-"; H_CHAIN="-"; H_HYBRID="no"
    return
  fi
  proto=$(parse_proto "$out"); group=$(parse_group "$out"); cipher=$(parse_cipher "$out"); sig=$(parse_sigtype "$out")
  if [ -z "$group" ]; then group=$(parse_tempkey "$out"); fi
  H_TLS="$proto"; H_CIPHER="$cipher"; H_GROUP="$group"; H_SIGTYPE="$sig"

  if is_hybrid_group "$group"; then
    H_HYBRID="yes"; H_LINES+=("OK: negotiated hybrid post-quantum group: $group")
  else
    H_HYBRID="no"
    H_LINES+=("WARN: server did not negotiate a hybrid ML-KEM group (got '${group:-none}') — deploy X25519MLKEM768 on servers/CDN/LB")
  fi
  case "$proto" in
    TLSv1.3) ;;
    *) H_STATUS="WARN"; H_LINES+=("WARN: protocol is ${proto:-unknown}; TLS 1.3 (RFC 9846 compliant handling) expected for PQC key exchange") ;;
  esac

  if [ "$DO_CHAIN" -eq 1 ]; then
    chain_out=$(printf '\n' | timeout "$TIMEOUT" openssl s_client -connect "${host}:${port}" -servername "$host" -showcerts 2>/dev/null)
    tmpdir=$(mktemp -d 2>/dev/null || true)
    if [ -n "$tmpdir" ]; then
      printf '%s\n' "$chain_out" | awk -v d="$tmpdir" '
        /-----BEGIN CERTIFICATE-----/ {n++; f=d"/cert_"n".pem"}
        f != "" {print > f}
        /-----END CERTIFICATE-----/ {f=""}'
      spec=""
      i=1
      while [ -f "$tmpdir/cert_$i.pem" ]; do
        curve=$(openssl x509 -in "$tmpdir/cert_$i.pem" -noout -text 2>/dev/null | cert_curve)
        spec="${spec:+$spec }cert$i=$curve"
        i=$((i + 1))
      done
      rm -rf "$tmpdir"
      H_CHAIN="$spec"
      if [ -n "$spec" ]; then
        while IFS= read -r line; do
          [ -z "$line" ] && continue
          case "$line" in
            WARN:*) H_STATUS="WARN" ;;
          esac
          H_LINES+=("$line")
        done <<< "$(evaluate_chain "$spec")"
      fi
    else
      H_CHAIN="(chain check skipped: mktemp unavailable)"
    fi
  else
    H_CHAIN="(chain check skipped)"
  fi
  local ln
  for ln in "${H_LINES[@]:-}"; do
    case "$ln" in
      FAIL:*) H_STATUS="FAIL" ;;
      WARN:*) [ "$H_STATUS" = "OK" ] && H_STATUS="WARN" ;;
    esac
  done
}

# ----------------------------------------------------------------------------- self-test
ST_PASS=0; ST_FAIL=0
st() { # st "name" actual expected
  if [ "$2" = "$3" ]; then ST_PASS=$((ST_PASS + 1));
  else ST_FAIL=$((ST_FAIL + 1)); printf '  FAIL %s: got [%s] expected [%s]\n' "$1" "$2" "$3"; fi
}
st_rc() { # st_rc "name" actual_rc expected_rc
  if [ "$2" -eq "$3" ]; then ST_PASS=$((ST_PASS + 1));
  else ST_FAIL=$((ST_FAIL + 1)); printf '  FAIL %s: rc=%s expected=%s\n' "$1" "$2" "$3"; fi
}

self_test() {
  local sample out v spec
  sample=$'CONNECTED\nProtocol version: TLSv1.3\nCiphersuite: TLS_AES_256_GCM_SHA384\nPeer certificate: CN=example\nHash used: SHA256\nSignature type: ecdsa_secp256r1_sha256\nVerification: OK\nNegotiated TLS1.3 group: X25519MLKEM768\nDONE'

  st "parse_proto" "$(parse_proto "$sample")" "TLSv1.3"
  st "parse_cipher" "$(parse_cipher "$sample")" "TLS_AES_256_GCM_SHA384"
  st "parse_sigtype" "$(parse_sigtype "$sample")" "ecdsa_secp256r1_sha256"
  st "parse_group hybrid" "$(parse_group "$sample")" "X25519MLKEM768"
  st "parse_group classic" "$(parse_group "$(printf 'Negotiated TLS1.3 group: X25519')")" "X25519"
  st "parse_group none" "$(parse_group "Protocol version: TLSv1.2")" ""
  st "parse_tempkey X25519" "$(parse_tempkey "Peer Temp Key: X25519, 253 bits")" "X25519"
  st "parse_tempkey none" "$(parse_tempkey "Protocol version: TLSv1.2")" ""

  is_hybrid_group "X25519MLKEM768"; st_rc "is_hybrid X25519MLKEM768" $? 0
  is_hybrid_group "SecP256r1MLKEM768"; st_rc "is_hybrid SecP256r1MLKEM768" $? 0
  is_hybrid_group "X25519"; st_rc "is_hybrid X25519" $? 1
  is_hybrid_group ""; st_rc "is_hybrid empty" $? 1

  st "curve P-256" "$(printf '    Public Key Algorithm: id-ecPublicKey\n                ASN1 OID: prime256v1\n                NIST CURVE: P-256\n' | cert_curve)" "P-256"
  st "curve P-384" "$(printf '                NIST CURVE: P-384\n' | cert_curve)" "P-384"
  st "curve P-521" "$(printf '                ASN1 OID: secp521r1\n' | cert_curve)" "P-521"
  st "curve RSA" "$(printf '        Public Key Algorithm: rsaEncryption\n' | cert_curve)" "RSA"
  st "curve Ed25519" "$(printf '        Public Key Algorithm: ED25519\n' | cert_curve)" "Ed25519"
  st "curve unknown" "$(printf '        Public Key Algorithm: X25519\n' | cert_curve)" "unknown"

  version_lt "3.10.0" "3.12"; st_rc "ver 3.10.0 < 3.12" $? 0
  version_lt "3.12" "3.12"; st_rc "ver 3.12 < 3.12" $? 1
  version_lt "3.12.0" "3.12"; st_rc "ver 3.12.0 < 3.12" $? 1
  version_lt "4.12.0" "3.12"; st_rc "ver 4.12.0 < 3.12" $? 1
  version_lt "3.9" "3.12"; st_rc "ver 3.9 < 3.12" $? 0

  st "okhttp gradle ver" "$(extract_okhttp_versions 'implementation("com.squareup.okhttp3:okhttp:3.10.0")')" "3.10.0"
  st "okhttp toml ver" "$(extract_okhttp_versions 'okhttp = "4.12.0"')" "4.12.0"
  st "okhttp raw ver" "$(extract_okhttp_versions 'com.squareup.okhttp3:okhttp:4.9.3')" "4.9.3"

  spec="cert1=P-256 cert2=P-256"
  out=$(evaluate_chain "$spec")
  printf '%s' "$out" | grep -q 'WARN: an intermediate'; st_rc "chain inter P-256 warns" $? 0
  printf '%s' "$out" | grep -q 'INFO: leaf certificate uses P-256'; st_rc "chain leaf P-256 info" $? 0

  spec="cert1=P-256 cert2=RSA cert3=RSA"
  out=$(evaluate_chain "$spec")
  printf '%s' "$out" | grep -q 'WARN:'; st_rc "chain leaf P-256 + RSA inter no warn" $? 1

  spec="cert1=P-384 cert2=RSA"
  out=$(evaluate_chain "$spec")
  printf '%s' "$out" | grep -q 'WARN:'; st_rc "chain P-384 + RSA no warn" $? 1

  spec="cert1=Ed25519 cert2=RSA"
  out=$(evaluate_chain "$spec")
  printf '%s' "$out" | grep -q 'WARN: leaf certificate uses Ed25519'; st_rc "chain leaf Ed25519 warns" $? 0

  # repo scan fixtures
  local tmpd dirty clean
  tmpd=$(mktemp -d)
  dirty="$tmpd/dirty"; clean="$tmpd/clean"
  mkdir -p "$dirty/app/src/main/res/xml" "$clean/app"
  cat > "$dirty/app/src/main/res/xml/network_security_config.xml" <<'XML'
<network-security-config>
  <domain-config>
    <pin-set expiration="2027-12-31">
      <pin digest="SHA-256">AAAA</pin>
    </pin-set>
  </domain-config>
</network-security-config>
XML
  cat > "$dirty/app/build.gradle" <<'GR'
dependencies {
  implementation("com.squareup.okhttp3:okhttp:3.10.0")
  implementation("com.bornssl:boringssl:1.0")
}
GR
  cat > "$dirty/app/Tls.java" <<'JV'
class MyTrust extends X509TrustManager { }
class MySock extends SSLSocketFactory { }
JV
  cat > "$dirty/app/Init.kt" <<'KT'
fun init() { ProviderInstaller.installIfNeeded(ctx) }
KT
  cat > "$clean/app/build.gradle" <<'GR'
dependencies {
  implementation("com.squareup.okhttp3:okhttp:4.12.0")
}
GR
  cat > "$clean/app/Tls.kt" <<'KT'
val client = OkHttpClient.Builder().build()
KT

  out=$(scan_repo "$dirty")
  printf '%s' "$out" | grep -q 'WARN: hardcoded certificate pin'; st_rc "scan pin" $? 0
  printf '%s' "$out" | grep -q 'WARN: custom X509TrustManager'; st_rc "scan trustmanager" $? 0
  printf '%s' "$out" | grep -q 'WARN: custom SSLSocketFactory'; st_rc "scan sslsocketfactory" $? 0
  printf '%s' "$out" | grep -q 'WARN: OkHttp 3.10.0 < 3.12'; st_rc "scan old okhttp" $? 0
  printf '%s' "$out" | grep -q 'WARN: bundled/custom TLS dependency'; st_rc "scan boringssl" $? 0
  printf '%s' "$out" | grep -q 'INFO: ProviderInstaller referenced'; st_rc "scan providerinstaller" $? 0

  out=$(scan_repo "$clean")
  printf '%s' "$out" | grep -q 'WARN:'; st_rc "scan clean has no warn" $? 1
  printf '%s' "$out" | grep -q 'INFO: OkHttp 4.12.0 found'; st_rc "scan clean okhttp info" $? 0

  rm -rf "$tmpd"

  printf 'self-test: %d/%d passed\n' "$ST_PASS" "$((ST_PASS + ST_FAIL))"
  [ "$ST_FAIL" -eq 0 ]
}

# ----------------------------------------------------------------------------- main
while [ $# -gt 0 ]; do
  case "$1" in
    --hosts-file) HOSTS_FILE="${2:-}"; shift 2 ;;
    --path) SCAN_PATH="${2:-}"; shift 2 ;;
    --json) JSON=1; shift ;;
    --timeout) TIMEOUT="${2:-8}"; shift 2 ;;
    --no-chain) DO_CHAIN=0; shift ;;
    --self-test) SELFTEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    --*) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
    *) HOSTS+=("$1"); shift ;;
  esac
done

if [ "$SELFTEST" -eq 1 ]; then
  if self_test; then exit 0; else exit 1; fi
fi

if [ -n "$HOSTS_FILE" ]; then
  if [ ! -r "$HOSTS_FILE" ]; then echo "error: cannot read hosts file: $HOSTS_FILE" >&2; exit 2; fi
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%%#*}"
    line="$(printf '%s' "$line" | tr -d ' \t\r')"
    [ -n "$line" ] && HOSTS+=("$line")
  done < "$HOSTS_FILE"
fi

if [ "${#HOSTS[@]}" -eq 0 ] && [ -z "$SCAN_PATH" ]; then
  usage >&2
  exit 2
fi
if [ -n "$SCAN_PATH" ] && [ ! -d "$SCAN_PATH" ]; then
  echo "error: --path is not a directory: $SCAN_PATH" >&2
  exit 2
fi
if [ "${#HOSTS[@]}" -gt 0 ] && ! command -v openssl >/dev/null 2>&1; then
  echo "error: openssl not found (needed for host checks; --self-test and --path work without it)" >&2
  exit 2
fi

EXIT_CODE=0
JSON_HOSTS=""
JSON_SCAN=""
TEXT_OUT=""

for h in "${HOSTS[@]}"; do
  case "$h" in
    *:*) host="${h%:*}"; port="${h##*:}" ;;
    *)   host="$h"; port="443" ;;
  esac
  # bracket IPv6 literals when given as [::1]:443 -> strip brackets for -servername
  host="${host#[}"; host="${host%]}"
  H_STATUS="OK"; H_LINES=(); H_TLS="-"; H_CIPHER="-"; H_GROUP="-"; H_SIGTYPE="-"; H_CHAIN="-"; H_HYBRID="no"
  host_check_text "$host" "$port"
  [ "$H_STATUS" != "OK" ] && EXIT_CODE=1

  TEXT_OUT+="== ${host}:${port} ==\n"
  TEXT_OUT+="  status   : ${H_STATUS}\n"
  TEXT_OUT+="  tls      : ${H_TLS} · ${H_CIPHER}\n"
  TEXT_OUT+="  group    : ${H_GROUP} (hybrid: ${H_HYBRID})\n"
  TEXT_OUT+="  sig type : ${H_SIGTYPE}\n"
  TEXT_OUT+="  chain    : ${H_CHAIN}\n"
  for ln in "${H_LINES[@]:-}"; do [ -n "$ln" ] && TEXT_OUT+="  [${ln}]\n"; done
  TEXT_OUT+="\n"

  if [ "$JSON" -eq 1 ]; then
    issues_json=""
    for ln in "${H_LINES[@]:-}"; do
      [ -z "$ln" ] && continue
      issues_json="${issues_json:+$issues_json, }\"$(json_escape "$ln")\""
    done
    JSON_HOSTS+="${JSON_HOSTS:+, }{\"host\":\"$(json_escape "$host")\",\"port\":$(printf '%s' "$port" | grep -Eoq '^[0-9]+$' && echo "$port" || echo 443),\"status\":\"${H_STATUS}\",\"tls\":\"$(json_escape "$H_TLS")\",\"cipher\":\"$(json_escape "$H_CIPHER")\",\"group\":\"$(json_escape "$H_GROUP")\",\"hybrid\":\"${H_HYBRID}\",\"sig_type\":\"$(json_escape "$H_SIGTYPE")\",\"chain\":\"$(json_escape "$H_CHAIN")\",\"issues\":[${issues_json}]}"
  fi
done

if [ -n "$SCAN_PATH" ]; then
  SCAN_OUT=$(scan_repo "$SCAN_PATH")
  TEXT_OUT+="== repo: ${SCAN_PATH} ==\n"
  if [ -z "$SCAN_OUT" ]; then
    TEXT_OUT+="  [OK: no pin / custom TLS / old OkHttp patterns found by string scan]\n\n"
  else
    while IFS= read -r ln; do
      [ -z "$ln" ] && continue
      TEXT_OUT+="  [${ln}]\n"
      case "$ln" in WARN:*) EXIT_CODE=1 ;; esac
    done <<< "$SCAN_OUT"
    TEXT_OUT+="\n"
  fi
  if [ "$JSON" -eq 1 ]; then
    sj=""
    while IFS= read -r ln; do
      [ -z "$ln" ] && continue
      sj="${sj:+$sj, }\"$(json_escape "$ln")\""
    done <<< "$SCAN_OUT"
    JSON_SCAN="\"repo\":\"$(json_escape "$SCAN_PATH")\",\"findings\":[${sj}]"
  fi
fi

if [ "$JSON" -eq 1 ]; then
  printf '{"tool":"%s","version":"%s","openssl":"%s","exit_code":%d,"hosts":[%s],"scan":{%s}}\n' \
    "$(basename "$0")" "$VERSION" "$(openssl version 2>/dev/null | awk '{print $2}')" "$EXIT_CODE" "$JSON_HOSTS" "$JSON_SCAN"
else
  printf '%b' "$TEXT_OUT"
  printf 'exit %d — read-only: nothing was changed.\n' "$EXIT_CODE"
fi
exit "$EXIT_CODE"
