#!/usr/bin/env bash
# check_rsa_inventory.sh — RSA 사용처 인벤토리 점검 (읽기 전용)
#
# 2026-11 "머스크 RSA-2048 해독설" 해프닝 이후 정리한 점검 스크립트입니다.
# 소문의 증거는 없지만, 공개된 기록 중 실무에 쓸 만한 것은 하나 있습니다.
#   2026-09-19 앤트로픽 Stephen Weis가 GPU 2,048대로 RSA-896(270자리)을 소인수분해.
#   본인 설명: "알고리즘(GNFS)을 개선한 건 아니고 실사용 RSA-2048에는 영향 없음.
#              다만 RSA-1024 키는 데이터센터급 GPU 함대를 가진 조직에게 취약."
#   → 지금 필요한 건 공포가 아니라 '어디에 어떤 크기의 RSA가 있는지' 목록입니다.
#
# 이 스크립트는 아무것도 바꾸지 않습니다: 키를 만들지도, 옮기지도, 삭제하지도 않습니다.
# 파일 읽기와 공개 엔드포인트 조회(openssl s_client)만 합니다.
#
# 사용법
#   bash check_rsa_inventory.sh                    # 로컬 SSH 키 + 인증서 파일 점검
#   bash check_rsa_inventory.sh --hosts hosts.txt  # 파일의 host:port TLS 인증서까지
#   bash check_rsa_inventory.sh --csv              # CSV 출력
#   bash check_rsa_inventory.sh --json             # JSON 출력
#
# 종료 코드
#   0  점검 완료 (1024비트 RSA가 있어도 0 — 판단은 사람이 합니다)
#   2  사용법 오류
#   3  필수 도구 없음

set -u

CSV=0
JSON=0
HOSTS_FILE=""
MAX_CERT_SCAN=400
EXTRA_PATHS=""
DEFAULT_PATHS="/etc/nginx /etc/apache2 /etc/httpd /etc/kubernetes /etc/docker /etc/ssl/private /etc/pki/private /opt /srv"

usage() {
  sed -n '2,25p' "$0" | sed 's/^# \{0,1\}//'
  exit 2
}

while [ $# -gt 0 ]; do
  case "$1" in
    --csv) CSV=1 ;;
    --json) JSON=1 ;;
    --hosts) shift; HOSTS_FILE="${1:-}" ;;
    --max-certs) shift; MAX_CERT_SCAN="${1:-400}" ;;
    --path) shift; EXTRA_PATHS="${EXTRA_PATHS:+$EXTRA_PATHS }${1:-}" ;;
    --all-certs) DEFAULT_PATHS="/etc/ssl /etc/pki /etc/nginx /etc/apache2 /etc/httpd /etc/kubernetes /etc/docker /opt /srv" ;;
    -h|--help) usage ;;
    *) echo "unknown option: $1" >&2; usage ;;
  esac
  shift
done

for bin in openssl find; do
  command -v "$bin" >/dev/null 2>&1 || { echo "missing required tool: $bin" >&2; exit 3; }
done

HAS_SSHKEYGEN=0
command -v ssh-keygen >/dev/null 2>&1 && HAS_SSHKEYGEN=1

ROWS=""

add_row() {
  ROWS="${ROWS}$1|$2|$3|$4
"
}

# ---------------------------------------------------------------- 1) SSH 키
scan_ssh_keys() {
  local d f line type bits
  for d in "$HOME/.ssh" /etc/ssh; do
    [ -d "$d" ] || continue
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      line=""
      case "$f" in
        *.pub) line=$(head -c 2000 "$f" 2>/dev/null) ;;
        *)     [ "$HAS_SSHKEYGEN" -eq 1 ] && line=$(ssh-keygen -y -f "$f" 2>/dev/null) ;;
      esac
      type=""
      [ -n "$line" ] && type=$(printf '%s' "$line" | cut -d' ' -f1)
      bits=""
      if [ "$HAS_SSHKEYGEN" -eq 1 ]; then
        bits=$(ssh-keygen -l -f "$f" 2>/dev/null | cut -d' ' -f1)
      fi
      case "$type" in
        ssh-rsa)
          if [ -n "$bits" ] && [ "$bits" -le 1024 ] 2>/dev/null; then
            add_row "SSH" "$f" "ssh-rsa ${bits}bit" "HIGH"
          else
            add_row "SSH" "$f" "ssh-rsa ${bits:-?}bit" "CHECK"
          fi
          ;;
        ssh-ed25519|ecdsa-sha2-nistp256|ecdsa-sha2-nistp384|ecdsa-sha2-nistp521)
          add_row "SSH" "$f" "$type" "OK" ;;
        "") : ;;
        *)
          add_row "SSH" "$f" "$type" "CHECK" ;;
      esac
    done <<EOF
$(find "$d" -maxdepth 1 -type f \( -name '*.pub' -o -name 'ssh_host_*_key' \) 2>/dev/null)
EOF
  done

  if [ -f "$HOME/.ssh/known_hosts" ]; then
    local n
    n=$(grep -c ' ssh-rsa ' "$HOME/.ssh/known_hosts" 2>/dev/null || true)
    [ "${n:-0}" -gt 0 ] 2>/dev/null && add_row "SSH" "$HOME/.ssh/known_hosts" "ssh-rsa 호스트 ${n}개" "CHECK"
  fi
}

# ---------------------------------------------------------------- 2) 로컬 인증서·키 파일
cert_key_alg() {
  openssl x509 -in "$1" -noout -text 2>/dev/null | grep -m1 'Public Key Algorithm:' | sed 's/.*: //'
}
cert_key_bits() {
  openssl x509 -in "$1" -noout -text 2>/dev/null | grep -m1 'Public-Key:' | sed 's/.*(\([0-9]*\) bit).*/\1/'
}

scan_cert_files() {
  local f alg bits kind firstline ptext
  while IFS= read -r f; do
    [ -f "$f" ] || continue
    if openssl x509 -in "$f" -noout >/dev/null 2>&1; then
      alg=$(cert_key_alg "$f")
      bits=$(cert_key_bits "$f")
      case "$alg" in id-ecPublicKey) alg="EC" ;; rsaEncryption|rsa) alg="RSA" ;; esac
      case "$alg" in
        RSA|rsaEncryption|rsa|*rsa*)
          if [ "${bits:-0}" -le 1024 ] 2>/dev/null; then
            add_row "CERT" "$f" "RSA ${bits}bit" "HIGH"
          elif [ "${bits:-0}" -le 2048 ] 2>/dev/null; then
            add_row "CERT" "$f" "RSA ${bits}bit" "CHECK"
          else
            add_row "CERT" "$f" "RSA ${bits}bit" "OK"
          fi
          ;;
        *) add_row "CERT" "$f" "${alg:-unknown}" "OK" ;;
      esac
    elif openssl pkey -in "$f" -noout >/dev/null 2>&1; then
      ptext=$(openssl pkey -in "$f" -noout -text 2>/dev/null)
      firstline=$(printf '%s' "$ptext" | head -n 1)
      bits=$(printf '%s' "$firstline" | sed -n 's/.*(\([0-9]*\) bit.*/\1/p')
      if printf '%s' "$ptext" | grep -q '^modulus:'; then
        if [ "${bits:-0}" -le 1024 ] 2>/dev/null; then
          add_row "KEY" "$f" "RSA ${bits:-?}bit" "HIGH"
        else
          add_row "KEY" "$f" "RSA ${bits:-?}bit" "CHECK"
        fi
      elif printf '%s' "$ptext" | grep -q 'ASN1 OID'; then
        add_row "KEY" "$f" "EC ${bits:-?}bit" "OK"
      else
        add_row "KEY" "$f" "비 RSA ${bits:-?}bit" "OK"
      fi
    fi
  done <<EOF
$(find $DEFAULT_PATHS $EXTRA_PATHS 2>/dev/null \
        \( -name '*.crt' -o -name '*.pem' -o -name '*.cer' -o -name '*.key' \) 2>/dev/null | head -n "$MAX_CERT_SCAN")
EOF
}

# ---------------------------------------------------------------- 3) TLS 엔드포인트
scan_hosts() {
  [ -n "$HOSTS_FILE" ] || return 0
  [ -r "$HOSTS_FILE" ] || { echo "hosts file not readable: $HOSTS_FILE" >&2; return 0; }
  local line host port dump alg bits sig
  while IFS= read -r line; do
    case "$line" in ''|\#*) continue ;; esac
    host=${line%%:*}
    port=${line#*:}
    [ "$port" = "$host" ] && port=443
    dump=$(timeout 12 openssl s_client -connect "${host}:${port}" -servername "$host" </dev/null 2>/dev/null \
           | openssl x509 -noout -text 2>/dev/null)
    if [ -z "$dump" ]; then
      add_row "TLS" "${host}:${port}" "연결 실패 또는 인증서 없음" "UNKNOWN"
      continue
    fi
    alg=$(printf '%s' "$dump" | grep -m1 'Public Key Algorithm:' | sed 's/.*: //')
    bits=$(printf '%s' "$dump" | grep -m1 'Public-Key:' | sed 's/.*(\([0-9]*\) bit).*/\1/')
    sig=$(printf '%s' "$dump" | grep -m1 'Signature Algorithm:' | head -n1 | sed 's/.*: //')
    case "$alg" in id-ecPublicKey) alg="EC" ;; rsaEncryption|rsa) alg="RSA" ;; esac
    case "$alg" in
      rsaEncryption|rsa|*rsa*)
        if [ "${bits:-0}" -le 1024 ] 2>/dev/null; then
          add_row "TLS" "${host}:${port}" "${alg} ${bits}bit ${sig}" "HIGH"
        else
          add_row "TLS" "${host}:${port}" "${alg} ${bits}bit ${sig}" "CHECK"
        fi
        ;;
      *) add_row "TLS" "${host}:${port}" "${alg:-?} ${bits:-}bit ${sig}" "OK" ;;
    esac
  done < "$HOSTS_FILE"
}

scan_ssh_keys
scan_cert_files
scan_hosts

# ---------------------------------------------------------------- 집계·출력
high=0; check=0; oksum=0; total=0
while IFS='|' read -r kind where detail verdict; do
  [ -n "${kind:-}" ] || continue
  total=$((total + 1))
  case "$verdict" in
    HIGH)  high=$((high + 1)) ;;
    CHECK) check=$((check + 1)) ;;
    OK)    oksum=$((oksum + 1)) ;;
  esac
done <<EOF
$ROWS
EOF

json_escape() { printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g'; }

if [ "$JSON" -eq 1 ]; then
  printf '{"high":%s,"check":%s,"ok":%s,"total":%s,"items":[' "$high" "$check" "$oksum" "$total"
  first=1
  while IFS='|' read -r kind where detail verdict; do
    [ -n "${kind:-}" ] || continue
    [ "$first" -eq 1 ] && first=0 || printf ','
    printf '{"kind":"%s","where":"%s","detail":"%s","verdict":"%s"}' \
      "$(json_escape "$kind")" "$(json_escape "$where")" "$(json_escape "$detail")" "$verdict"
  done <<EOF
$ROWS
EOF
  printf ']}\n'
  exit 0
fi

if [ "$CSV" -eq 1 ]; then
  echo "kind,where,detail,verdict"
  while IFS='|' read -r kind where detail verdict; do
    [ -n "${kind:-}" ] || continue
    printf '%s,%s,%s,%s\n' "$kind" "$where" "$detail" "$verdict"
  done <<EOF
$ROWS
EOF
  exit 0
fi

echo "RSA 사용처 인벤토리 (읽기 전용)"
echo "=============================================================="
printf '%-5s %-56s %-30s %s\n' "종류" "위치" "내용" "판정"
shown=0
while IFS='|' read -r kind where detail verdict; do
  [ -n "${kind:-}" ] || continue
  shown=$((shown + 1))
  [ "$shown" -le 40 ] || continue
  printf '%-5s %-56s %-30s %s\n' "$kind" "$where" "$detail" "$verdict"
done <<EOF
$ROWS
EOF
[ "$total" -gt 40 ] && echo "… 외 $((total - 40))건 더 있습니다 (--csv 로 전체 출력)"
echo "--------------------------------------------------------------"
echo "1024bit 이하 RSA: ${high}  ·  확인 필요(2048 이하): ${check}  ·  유지 가능: ${oksum}  ·  합계: ${total}"
[ "$HAS_SSHKEYGEN" -eq 0 ] && echo "(ssh-keygen 이 없어 SSH 키 길이는 확인하지 못했습니다 — OpenSSH 클라이언트 설치 후 재실행)"
echo
echo "다음 단계 (사람이 판단):"
echo "  1) 1024bit RSA가 나오면 지금 교체합니다. Weis의 RSA-896 결과가 이미 이 크기를 위협합니다."
echo "  2) 2048bit RSA는 NIST IR 8547 일정으로 계획합니다 — 2030년 이후 deprecated, 2035년 이후 disallowed."
echo "  3) SSH는 ssh-ed25519로, TLS 인증서는 ECDSA P-256 이상으로 옮기면 이 이슈와 무관해집니다."
echo "  4) 이 스크립트는 아무것도 변경하지 않았습니다. 키 교체는 별도 승인 절차로 진행하세요."
