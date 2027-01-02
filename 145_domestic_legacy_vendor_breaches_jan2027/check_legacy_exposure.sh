#!/usr/bin/env bash
# check_legacy_exposure.sh — 방치된 옛 시스템·메일·백업·자격증명 노출 흔적 점검 (읽기 전용)
# Post 145 OLDDOOR · ddukbg/devsecops.kr · 145_domestic_legacy_vendor_breaches_jan2027
#
# 읽기 전용 · 네트워크 없음 · 파일 수정 없음.
# 이 스크립트는 휴리스틱입니다. "파일 없음"이 안전을 보장하지 않습니다.
#
# 종료 코드: 0 = FAIL 없음(WARN/OK만) · 1 = FAIL 발견 · 2 = 사용법/입력 오류
set -u

VERSION="1.0.0"

usage() {
  cat <<'EOF'
check_legacy_exposure.sh v1.0.0 — 방치된 옛 시스템·메일·백업·자격증명 흔적 점검 (읽기 전용)

사용법:
  bash check_legacy_exposure.sh [옵션] [--path <디렉터리>]...

옵션:
  --path <디렉터리>   점검할 경로 (여러 번 지정 가능, 기본값: 현재 디렉터리)
  --json              결과를 JSON으로 출력 (stdout은 JSON만)
  --self-test         내장 테스트 실행 (임시 디렉터리에서만 동작, 실제 파일 수정 없음)
  --version           버전 출력
  --help              이 도움말 출력

검사 항목:
  LEG-001 (WARN) 방치된 메일·백업·내보내기 아카이브 (.eml .mbox .pst .csv .xlsx .sql .bak)
  LEG-002 (FAIL) 평문 SMTP/메일/API 자격증명·액세스 키·Bearer 토큰 패턴
  LEG-003 (FAIL) 그룹/타인 읽기 가능한 자격증명·개인 키 파일 (.env, id_rsa, *.pem, *.key 등)
  LEG-004 (WARN) 자격증명·개인 키 파일 존재 (.env, id_rsa, *.pem, *.key, credentials.json 등)
  LEG-005 (WARN) 탈퇴·휴면·임시 데이터 장기 보관 흔적 (withdrawn, 탈퇴, dormant, deleted_at 등)

읽기 전용 · 네트워크 없음 · 파일 수정 없음.
이 스크립트는 휴리스틱입니다. 파일이 없다고 안전이 보장되지 않습니다.
EOF
}

# ---------------- 인자 파싱 ----------------
PATHS=()
JSON=0
SELF_TEST=0
while [ "$#" -gt 0 ]; do
  case "$1" in
    --help|-h) usage; exit 0 ;;
    --version|-V) echo "check_legacy_exposure.sh $VERSION"; exit 0 ;;
    --json) JSON=1 ;;
    --self-test) SELF_TEST=1 ;;
    --path)
      if [ "$#" -lt 2 ]; then
        echo "오류: --path 뒤에 디렉터리 경로가 필요합니다." >&2
        exit 2
      fi
      PATHS+=("$2"); shift ;;
    --path=*) PATHS+=("${1#--path=}") ;;
    -*)
      echo "오류: 알 수 없는 옵션: $1" >&2
      usage >&2; exit 2 ;;
    *)
      echo "오류: 알 수 없는 인자: $1 (경로는 --path 로 지정하세요)" >&2; exit 2 ;;
  esac
  shift
done
if [ "${#PATHS[@]}" -eq 0 ]; then PATHS=("."); fi

# ---------------- 유틸 ----------------
EXAMPLES_MAX=6
FAILS=0
WARNS=0
OKS=0
SCANNED=0
declare -a FINDINGS=()   # "SEV|CODE|FILE|LINE|MESSAGE|EVIDENCE"

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/ /g' | tr -d '\r\n'
}

add_finding() { # sev code file line msg evidence
  local sev="$1" code="$2" file="$3" line="$4" msg="$5" ev="${6:-}"
  FINDINGS+=("${sev}|${code}|${file}|${line}|${msg}|${ev}")
  case "$sev" in
    FAIL) FAILS=$((FAILS+1)) ;;
    WARN) WARNS=$((WARNS+1)) ;;
    OK)   OKS=$((OKS+1)) ;;
  esac
}

is_placeholder() {
  local v="$1"
  case "$v" in
    ''|\$*|\$\{*|\<*\>|\**|'***'|*changeme*|*CHANGEME*|*example*|*EXAMPLE*|*your_*|*YOUR_*|*xxx*|*XXX*|*placeholder*|*PLACEHOLDER*|*redacted*|*REDACTED*|*dummy*|*DUMMY*|*sample*|*SAMPLE*|*test*|*TEST*|*none*|*NULL*|*null*) return 0 ;;
  esac
  return 1
}

# ---------------- 검사 ----------------
scan_root() {
  local root="$1"
  if [ ! -d "$root" ]; then
    echo "오류: 경로가 디렉터리가 아닙니다: $root" >&2
    exit 2
  fi
  local abs
  abs="$(cd "$root" 2>/dev/null && pwd)" || { echo "오류: 경로를 읽을 수 없습니다: $root" >&2; exit 2; }

  local f base
  local -a files=()
  while IFS= read -r -d '' f; do files+=("$f"); done < <(
    find "$abs" -type f \
      -not -path '*/.git/*' -not -path '*/node_modules/*' -not -path '*/.venv/*' \
      -not -path '*/venv/*' -not -path '*/__pycache__/*' -print0 2>/dev/null
  )

  local arch_count=0
  local -a arch_ex=()
  local cred_found=0
  local perm_found=0
  local keyfile_found=0
  local ret_found=0

  for f in "${files[@]}"; do
    SCANNED=$((SCANNED+1))
    base="$(basename "$f")"

    # LEG-001 방치된 메일/백업/내보내기 아카이브
    case "${base,,}" in
      *.eml|*.mbox|*.pst|*.sql|*.bak|*.csv|*.xlsx)
        arch_count=$((arch_count+1))
        if [ "${#arch_ex[@]}" -lt "$EXAMPLES_MAX" ]; then arch_ex+=("${f#$abs/}"); fi
        ;;
    esac

    # LEG-004 / LEG-003 자격증명·키 파일 존재 및 과도한 권한
    local is_cred=0
    case "$base" in
      .env.sample|.env.example|.env.template|*.sample|*.example|*.template) is_cred=0 ;;
      .env|.env.*|id_rsa|id_dsa|id_ecdsa|id_ed25519|*.pem|*.key|*.p12|*.pfx|credentials.json|secrets.json|secrets.yaml|secrets.yml)
        is_cred=1 ;;
    esac
    if [ "$is_cred" = "1" ]; then
      keyfile_found=$((keyfile_found+1))
      local mode
      mode="$(stat -c '%a' "$f" 2>/dev/null || echo '')"
      if [ -n "$mode" ]; then
        local mo=$((8#$mode))
        local others=$(( mo & 8#004 ))
        local grp=$(( mo & 8#040 ))
        local grpx=$(( mo & 8#020 ))
        if [ "$others" -ne 0 ] || [ "$grp" -ne 0 ] || [ "$grpx" -ne 0 ]; then
          perm_found=$((perm_found+1))
          add_finding "FAIL" "LEG-003" "${f#$abs/}" "-" \
            "자격증명·개인 키 파일 권한이 과도합니다 (mode $mode). 600으로 제한하고 저장소에서 제거·회수하세요." "mode=$mode"
        fi
      fi
    fi

    # 내용 검사 (텍스트, 2MB 이하)
    local size
    size="$(stat -c '%s' "$f" 2>/dev/null || echo 0)"
    if [ "$size" -gt 2097152 ]; then continue; fi
    if ! grep -Iq . "$f" 2>/dev/null; then continue; fi

    # LEG-002 평문 자격증명 패턴
    if [ "$cred_found" -lt 12 ]; then
      while IFS= read -r hit; do
        [ -z "$hit" ] && continue
        local lineno="${hit%%:*}"
        local text="${hit#*:}"
        local val=""
        if printf '%s\n' "$text" | grep -Eiq 'authorization[[:space:]]*:[[:space:]]*bearer'; then
          val="$(printf '%s\n' "$text" | sed -E 's/.*[Bb]earer[[:space:]]+([^"'"'"'[:space:]]+).*/\1/')"
        else
          val="$(printf '%s\n' "$text" | sed -E 's/^[^:=]*[:=][[:space:]]*["'"'"']?([^"'"'"'[:space:],;]+).*/\1/')"
        fi
        if is_placeholder "$val"; then continue; fi
        cred_found=$((cred_found+1))
        local masked=""
        if [ "${#val}" -gt 6 ]; then masked="${val:0:3}***${val: -2}"; else masked="***"; fi
        add_finding "FAIL" "LEG-002" "${f#$abs/}" "$lineno" \
          "평문 자격증명·접근 키로 보이는 값이 있습니다. 키를 회수·교체하고 환경변수·시크릿 저장소로 옮기세요." "value=$masked"
        [ "$cred_found" -ge 12 ] && break
      done < <(grep -Ein '(smtp_pass(word)?|mail_pass(word)?|email_pass(word)?|smtp_token|api[_-]?key|secret[_-]?key|access[_-]?key|auth[_-]?token|client[_-]?secret|authorization[[:space:]]*:[[:space:]]*bearer)' "$f" 2>/dev/null | head -40)
    fi

    # LEG-005 탈퇴·휴면·임시 데이터 장기 보관 흔적
    if [ "$ret_found" -lt 8 ]; then
      local rhit
      rhit="$(grep -Ein '(withdrawn|탈퇴|dormant|휴면|deleted_at|retention_until|purge_due)' "$f" 2>/dev/null | head -1)"
      if [ -n "$rhit" ]; then
        ret_found=$((ret_found+1))
        add_finding "WARN" "LEG-005" "${f#$abs/}" "${rhit%%:*}" \
          "탈퇴·휴면·임시 데이터 보관 흔적이 있습니다. 보관 근거와 파기 절차, 실제 삭제 여부를 확인하세요." "match=$(printf '%s' "${rhit#*:}" | cut -c1-60)"
      fi
    fi
  done

  if [ "$arch_count" -gt 0 ]; then
    add_finding "WARN" "LEG-001" "-" "-" \
      "메일·백업·내보내기 아카이브 파일 ${arch_count}개를 찾았습니다. 퇴역·백업 데이터에 개인정보가 남았는지 확인하고 파기·암호화하세요." "files=${arch_ex[*]}"
  fi
  if [ "$keyfile_found" -gt 0 ] && [ "$perm_found" -eq 0 ]; then
    add_finding "WARN" "LEG-004" "-" "-" \
      "자격증명·개인 키 파일 ${keyfile_found}개가 점검 경로 안에 있습니다. 저장소·공유 폴더에 두지 말고 회수·교체하세요." "count=${keyfile_found}"
  elif [ "$keyfile_found" -gt 0 ]; then
    add_finding "WARN" "LEG-004" "-" "-" \
      "자격증명·개인 키 파일 ${keyfile_found}개가 점검 경로 안에 있습니다. 권한 조치와 별개로 저장소에서 제거·회수하세요." "count=${keyfile_found}"
  fi
  if [ "$cred_found" -eq 0 ] && [ "$perm_found" -eq 0 ]; then
    OKS=$((OKS+1))
  fi
  if [ "$arch_count" -eq 0 ]; then OKS=$((OKS+1)); fi
  if [ "$ret_found" -eq 0 ]; then OKS=$((OKS+1)); fi
}

# ---------------- 출력 ----------------
emit_text() {
  echo "check_legacy_exposure.sh v$VERSION — 방치된 옛 시스템·메일·백업·자격증명 점검 (읽기 전용 · 네트워크 없음)"
  echo "대상: ${PATHS[*]}"
  echo "--------------------------------------------------------------------"
  if [ "${#FINDINGS[@]}" -eq 0 ]; then
    echo "[OK] 발견된 흔적이 없습니다."
  else
    local item sev code file line msg ev
    for item in "${FINDINGS[@]}"; do
      IFS='|' read -r sev code file line msg ev <<< "$item"
      if [ "$sev" = "FAIL" ]; then
        echo "[FAIL] $code  $msg"
      elif [ "$sev" = "WARN" ]; then
        echo "[WARN] $code  $msg"
      else
        echo "[OK]   $code  $msg"
      fi
      if [ "$file" != "-" ]; then
        if [ "$line" = "-" ]; then echo "       위치: $file"; else echo "       위치: $file:$line"; fi
      fi
      if [ -n "$ev" ]; then echo "       근거: $ev"; fi
    done
  fi
  echo "--------------------------------------------------------------------"
  echo "요약: FAIL $FAILS · WARN $WARNS · OK $OKS · 검사 파일 $SCANNED"
  echo "주의: 이 스크립트는 휴리스틱입니다. 파일이 없다고 안전이 보장되지 않습니다."
  echo "      옛 계정·키는 별도로 회수·교체하고, 탈퇴 정보는 파기 절차까지 확인하세요."
  if [ "$FAILS" -gt 0 ]; then echo "종료 코드 1 (FAIL $FAILS)"; else echo "종료 코드 0"; fi
}

emit_json() {
  printf '{\n'
  printf '  "tool": "check_legacy_exposure.sh",\n'
  printf '  "version": "%s",\n' "$VERSION"
  printf '  "paths": ['
  local first=1 p
  for p in "${PATHS[@]}"; do
    if [ "$first" -eq 1 ]; then first=0; else printf ', '; fi
    printf '"%s"' "$(json_escape "$p")"
  done
  printf '],\n'
  printf '  "scanned_files": %s,\n' "$SCANNED"
  printf '  "summary": {"FAIL": %s, "WARN": %s, "OK": %s},\n' "$FAILS" "$WARNS" "$OKS"
  printf '  "findings": [\n'
  local n=0 item sev code file line msg ev line_j
  for item in "${FINDINGS[@]}"; do
    IFS='|' read -r sev code file line msg ev <<< "$item"
    if [ "$n" -gt 0 ]; then printf ',\n'; fi
    n=$((n+1))
    line_j="$line"; case "$line_j" in ''|-) line_j=-1 ;; esac
    printf '    {"severity": "%s", "code": "%s", "file": "%s", "line": %s, "message": "%s", "evidence": "%s"}' \
      "$sev" "$code" "$(json_escape "$file")" "$line_j" "$(json_escape "$msg")" "$(json_escape "$ev")"
  done
  printf '\n  ],\n'
  printf '  "exit_code": %s,\n' "$([ "$FAILS" -gt 0 ] && echo 1 || echo 0)"
  printf '  "note": "휴리스틱 점검입니다. 파일이 없다고 안전이 보장되지 않습니다."\n'
  printf '}\n'
}

# ---------------- self-test ----------------
self_test() {
  local pass=0 total=0 tmp rc
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t legacycheck)"
  trap 'rm -rf "$tmp"' RETURN

  local SELF="$0"
  # $0 may be relative; make absolute
  case "$SELF" in /*) ;; *) SELF="$(cd "$(dirname "$0")" && pwd)/$(basename "$0")" ;; esac

  check() { # name expected_rc condition_cmd...
    total=$((total+1))
    :
  }

  # Case 1: clean dir → exit 0, no findings
  mkdir -p "$tmp/clean"
  printf 'hello\n' > "$tmp/clean/README.txt"
  out="$(bash "$SELF" --path "$tmp/clean" 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q 'FAIL 0 · WARN 0'; then pass=$((pass+1)); else echo "FAIL clean-dir rc=$rc"; fi

  # Case 2: archive files → WARN LEG-001, exit 0
  mkdir -p "$tmp/arch"
  printf 'From: a@b.c\n' > "$tmp/arch/old.mbox"
  printf 'a,b\n1,2\n' > "$tmp/arch/export.csv"
  printf 'SELECT 1;\n' > "$tmp/arch/backup.sql"
  out="$(bash "$SELF" --path "$tmp/arch" 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q 'LEG-001' && printf '%s' "$out" | grep -q '아카이브 파일 3개'; then pass=$((pass+1)); else echo "FAIL archive-detect rc=$rc"; fi

  # Case 3: plaintext credentials → FAIL LEG-002, exit 1
  mkdir -p "$tmp/cred"
  printf 'SMTP_HOST=smtp.example.org\nSMTP_PASSWORD=Sup3rS3cretValue99\n' > "$tmp/cred/mail.conf"
  out="$(bash "$SELF" --path "$tmp/cred" 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'LEG-002'; then pass=$((pass+1)); else echo "FAIL plaintext-cred rc=$rc"; fi

  # Case 4: bearer token → FAIL LEG-002
  mkdir -p "$tmp/cred2"
  printf 'Authorization: Bearer eyJhbGciOiJIUzI1NiJ9.payload.sig123456\n' > "$tmp/cred2/app.log"
  out="$(bash "$SELF" --path "$tmp/cred2" 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'LEG-002'; then pass=$((pass+1)); else echo "FAIL bearer-cred rc=$rc"; fi

  # Case 5: placeholder password → not FAIL
  mkdir -p "$tmp/ph"
  printf 'SMTP_PASSWORD=${SMTP_PASS}\napi_key = "your_api_key_here"\n' > "$tmp/ph/.env.sample"
  out="$(bash "$SELF" --path "$tmp/ph" 2>&1)"; rc=$?
  total=$((total+1))
  if ! printf '%s' "$out" | grep -q 'LEG-002'; then pass=$((pass+1)); else echo "FAIL placeholder-skip rc=$rc"; fi

  # Case 6: world-readable private key → FAIL LEG-003
  mkdir -p "$tmp/perm"
  printf -- '-----BEGIN PRIVATE KEY-----\nabc\n' > "$tmp/perm/id_rsa"
  chmod 644 "$tmp/perm/id_rsa"
  out="$(bash "$SELF" --path "$tmp/perm" 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q 'LEG-003'; then pass=$((pass+1)); else echo "FAIL perm-check rc=$rc"; fi

  # Case 7: strict-permission key file → WARN LEG-004 only, exit 0
  mkdir -p "$tmp/perm2"
  printf -- '-----BEGIN PRIVATE KEY-----\nabc\n' > "$tmp/perm2/id_rsa"
  chmod 600 "$tmp/perm2/id_rsa"
  out="$(bash "$SELF" --path "$tmp/perm2" 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q 'LEG-004' && ! printf '%s' "$out" | grep -q 'LEG-003'; then pass=$((pass+1)); else echo "FAIL keyfile-warn rc=$rc"; fi

  # Case 8: withdrawn data traces → WARN LEG-005, exit 0
  mkdir -p "$tmp/ret"
  printf 'id,status,withdrawn_at\n1,withdrawn,2024-03-01\n' > "$tmp/ret/members.csv"
  out="$(bash "$SELF" --path "$tmp/ret" 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q 'LEG-005'; then pass=$((pass+1)); else echo "FAIL retention-warn rc=$rc"; fi

  # Case 9: JSON mode is valid JSON and contains fields (archive + cred: line may be -1)
  out="$(bash "$SELF" --json --path "$tmp/cred" --path "$tmp/arch" 2>/dev/null)"; rc=$?
  total=$((total+1))
  if printf '%s' "$out" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert d["version"] and d["summary"]["FAIL"]>=1 and d["exit_code"]==1 and d["findings"] and any(f["line"]==-1 for f in d["findings"])' 2>/dev/null; then pass=$((pass+1)); else echo "FAIL json-mode rc=$rc"; fi

  # Case 10: multiple --path repeatable
  out="$(bash "$SELF" --path "$tmp/clean" --path "$tmp/arch" 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q 'LEG-001'; then pass=$((pass+1)); else echo "FAIL multi-path rc=$rc"; fi

  # Case 11: --version
  out="$(bash "$SELF" --version 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q "$VERSION"; then pass=$((pass+1)); else echo "FAIL version rc=$rc"; fi

  # Case 12: --help
  out="$(bash "$SELF" --help 2>&1)"; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -q '사용법'; then pass=$((pass+1)); else echo "FAIL help rc=$rc"; fi

  # Case 13: nonexistent path → exit 2
  bash "$SELF" --path "$tmp/nope-$$" >/dev/null 2>&1; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 2 ]; then pass=$((pass+1)); else echo "FAIL missing-path rc=$rc"; fi

  # Case 14: unknown option → exit 2
  bash "$SELF" --bogus >/dev/null 2>&1; rc=$?
  total=$((total+1))
  if [ "$rc" -eq 2 ]; then pass=$((pass+1)); else echo "FAIL bad-option rc=$rc"; fi

  echo "self-test: $pass/$total 통과"
  if [ "$pass" -eq "$total" ]; then return 0; else return 1; fi
}

# ---------------- main ----------------
if [ "$SELF_TEST" = "1" ]; then
  self_test
  exit $?
fi

for p in "${PATHS[@]}"; do
  scan_root "$p"
done

if [ "$JSON" = "1" ]; then
  emit_json
else
  emit_text
fi

if [ "$FAILS" -gt 0 ]; then exit 1; fi
exit 0
