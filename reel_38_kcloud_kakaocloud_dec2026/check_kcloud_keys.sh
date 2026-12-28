#!/usr/bin/env bash
# check_kcloud_keys.sh — 읽기 전용 클라우드 인증키 점검 스크립트 (K-클라우드 3사 연쇄 침해 · 카카오클라우드 속보 대응)
#
# 목적: 카카오클라우드(카카오엔터프라이즈) 사고처럼 관리자 계정·AccessKey·SecretKey가 노출될 수 있는
#       상황에서, 우리 팀 장비·저장소에 장기 인증키가 어떻게 흩어져 있는지 "읽기만 하고" 목록화한다.
#       아무것도 바꾸지 않는다 — 폐기·교체는 각자 콘솔/시크릿 매니저에서 직접 한다.
#
# 사용:
#   bash check_kcloud_keys.sh                 # 현재 디렉터리 + 환경변수 스캔
#   bash check_kcloud_keys.sh ~/work ~/ops    # 경로 지정
#   bash check_kcloud_keys.sh --no-env        # 환경변수 스캔 제외
#   bash check_kcloud_keys.sh --json          # JSON 라인 출력
#   bash check_kcloud_keys.sh --max-age 30    # 오래된 키 회전 경고 기준(일, 기본 90)
#   bash check_kcloud_keys.sh --self-test     # 규칙 자가검증
#
# 종료 코드: 0 = 발견 없음, 1 = 발견 있음, 2 = 사용법 오류
#
# 탐지 규칙:
#   ENV-KEY          환경변수 이름이 *ACCESS_KEY*/*SECRET_KEY*/*API_KEY* 등이고 값이 12자 이상
#   FILE-KEY         파일(.env, yaml, json, ini, conf, tf, sh 등)에 인증키 할당 리터럴
#   KNOWN-KEY-FORMAT AWS AKIA/ASIA, GitHub ghp_/github_pat_, Google AIza, Slack xox*, sk- 형태 리터럴
#   CRED-PERM        자격증명 파일(.env*, credentials, id_rsa, *.pem, *.key) 권한이 600보다 넓음
#   GIT-TRACKED      git 저장소에 .env/키 파일이 추적 중
#   STALE-KEY        인증키 할당이 들어 있는 파일의 수정 시각이 --max-age(기본 90일)보다 오래됨
#   KUBECONFIG-TOKEN kubeconfig에 평문 token / client-key-data
#
# 출력에는 값 전체를 절대 찍지 않는다(가장자리 2~4글자만 마스킹).

set -u

MAX_AGE=90
JSON=0
SCAN_ENV=1
SELF_TEST=0
PATHS=()

usage() { sed -n '2,30p' "$0" | sed 's/^# \{0,1\}//'; }

while [ $# -gt 0 ]; do
  case "$1" in
    --env) SCAN_ENV=1 ;;
    --no-env) SCAN_ENV=0 ;;
    --json) JSON=1 ;;
    --max-age) shift; [ $# -gt 0 ] || { echo "missing value for --max-age" >&2; exit 2; }; MAX_AGE="$1" ;;
    --self-test) SELF_TEST=1 ;;
    -h|--help) usage; exit 0 ;;
    --*) echo "unknown option: $1" >&2; exit 2 ;;
    *) PATHS+=("$1") ;;
  esac
  shift
done

if [ ${#PATHS[@]} -eq 0 ]; then PATHS=("."); fi

KEYNAME='(access[_-]?key|secret[_-]?key|accesskey|secretkey|api[_-]?key|apikey|client[_-]?secret|private[_-]?key|credential)'
KNOWN_RE='AKIA[0-9A-Z]{16}|ASIA[0-9A-Z]{16}|ghp_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{20,}|AIza[0-9A-Za-z_-]{35}|xox[baprs]-[A-Za-z0-9-]{10,}|sk-[A-Za-z0-9_-]{20,}'

TMPDIR_RUN="$(mktemp -d 2>/dev/null || mktemp -d -t kcloudkeys)"
trap 'rm -rf "$TMPDIR_RUN"' EXIT
FINDINGS="$TMPDIR_RUN/findings.tsv"
: > "$FINDINGS"

mask() { # $1 = value
  local v="$1" n=${#1}
  if [ "$n" -le 4 ]; then printf '****(len %d)' "$n"; else printf '****(len %d, …%s)' "$n" "${v:$((n-2)):2}"; fi
}

emit() { # rule, where, detail
  printf '%s\t%s\t%s\n' "$1" "$2" "$3" >> "$FINDINGS"
}

is_placeholder() { # $1 = value
  case "$1" in
    ''|\$*|\<*|\{*|%*|*'${'*|*'<'*'}'*) return 0 ;;
    your*|YOUR*|example*|EXAMPLE*|sample*|SAMPLE*|changeme*|CHANGEME*|placeholder*|xxx*|XXX*|'***'*|dummy*|DUMMY*|test*|TEST*|none|None|null|NULL|true|false|redacted|REDACTED) return 0 ;;
  esac
  [ "${#1}" -lt 12 ] && return 0
  return 1
}

file_mode() { # $1 = file -> octal like 644
  if stat -c '%a' "$1" >/dev/null 2>&1; then stat -c '%a' "$1"; else stat -f '%Lp' "$1"; fi
}

file_mtime() { stat -c '%Y' "$1" 2>/dev/null || stat -f '%m' "$1"; }

now_epoch() { date +%s; }

list_candidates() { # echoes candidate text files under a path
  local p="$1"
  if [ -f "$p" ]; then printf '%s\n' "$p"; return; fi
  [ -d "$p" ] || return 0
  find "$p" \
    \( -name .git -o -name node_modules -o -name vendor -o -name .venv -o -name venv -o -name dist -o -name build -o -name .terraform \) -prune -o \
    -type f \( \( -name '*.env' -o -name '.env' -o -name '.env.*' -o -name 'env.*' \) -o \
              -name '*.yaml' -o -name '*.yml' -o -name '*.json' -o -name '*.ini' -o -name '*.conf' -o \
              -name '*.cfg' -o -name '*.toml' -o -name '*.properties' -o -name '*.tf' -o -name '*.tfvars' -o \
              -name '*.sh' -o -name '*.bash' -o -name '*.py' -o -name '*.js' -o -name '*.ts' -o -name '*.go' -o \
              -name '*.tpl' -o -name '*.txt' -o -name '*.xml' -o -name 'credentials' -o -name '.npmrc' -o \
              -name '.pypirc' -o -name 'config' -o -name 'kubeconfig' -o -name '*.kubeconfig' -o -name '*.pem' -o -name '*.key' \) \
    -print 2>/dev/null
}

scan_env() {
  env | while IFS='=' read -r name value; do
    echo "$name" | grep -qiE "$KEYNAME" || continue
    case "$name" in PWD|OLDPWD|LS_COLORS|*_PATH|*_DIR|*_FILE|*_FILE_PATH|SSH_AUTH_SOCK) continue ;; esac
    is_placeholder "$value" && continue
    emit "ENV-KEY" "env:\$$name" "$(mask "$value")"
  done
}

scan_file() {
  local f="$1"
  # --- FILE-KEY / KUBECONFIG-TOKEN: line-based, literal assignments only
  local hits
  hits="$(grep -nEIi "^[[:space:]]*(export[[:space:]]+)?['\"]?[A-Za-z0-9_.-]*${KEYNAME}[A-Za-z0-9_.-]*['\"]?[[:space:]]*([:=])[[:space:]]*['\"]?[^'\"[:space:]]{12,}" "$f" 2>/dev/null || true)"
  if [ -n "$hits" ]; then
    local first=1
    while IFS= read -r line; do
      [ -n "$line" ] || continue
      local ln="${line%%:*}"
      local val
      val="$(printf '%s\n' "$line" | sed -E 's/^[0-9]+://' | sed -E "s/^[^:=]*[:=][[:space:]]*['\"]?//" | sed -E "s/['\"].*$//" | awk '{print $1}')"
      is_placeholder "$val" && continue
      if [ -f "$f" ] && [ "$first" -eq 1 ]; then
        local age=$(( ( $(now_epoch) - $(file_mtime "$f") ) / 86400 ))
        if [ "$age" -gt "$MAX_AGE" ]; then
          emit "STALE-KEY" "$f" "파일 수정 ${age}일 경과(기준 ${MAX_AGE}일) — 회전 여부 확인"
        fi
        first=0
      fi
      emit "FILE-KEY" "$f:$ln" "$(mask "$val")"
    done <<EOF
$hits
EOF
  fi

  # --- KNOWN-KEY-FORMAT
  local known
  known="$(grep -nEIo "$KNOWN_RE" "$f" 2>/dev/null | head -5 || true)"
  if [ -n "$known" ]; then
    while IFS= read -r k; do
      [ -n "$k" ] || continue
      local ln="${k%%:*}" tok="${k#*:}"
      emit "KNOWN-KEY-FORMAT" "$f:$ln" "$(mask "$tok")"
    done <<EOF
$known
EOF
  fi

  # --- KUBECONFIG-TOKEN
  case "$f" in
    *kubeconfig*|*config|*.yaml|*.yml)
      if grep -qE '^[[:space:]]*(token|client-key-data):[[:space:]]*[A-Za-z0-9+/=_-]{16,}' "$f" 2>/dev/null; then
        emit "KUBECONFIG-TOKEN" "$f" "평문 token 또는 client-key-data 포함"
      fi ;;
  esac

  # --- CRED-PERM (자격증명 성격 파일이 group/other에 열려 있음)
  local base; base="$(basename "$f")"
  case "$base" in
    .env|.env.*|env.*|*.env|credentials|id_rsa|*.pem|*.key|kubeconfig|*.kubeconfig|*secret*|*credential*)
      local mode; mode="$(file_mode "$f" 2>/dev/null || echo '')"
      if [ -n "$mode" ]; then
        local other=$(( 8#$mode & 8#077 )) 2>/dev/null || other=0
        if [ "$other" -ne 0 ]; then
          emit "CRED-PERM" "$f" "권한 ${mode} (600 권장)"
        fi
      fi ;;
  esac
}

scan_git_tracked() {
  local f="$1"
  local dir; dir="$(dirname "$f")"
  local top
  top="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || return 0
  local rel="${f#./}"
  local absf; absf="$(cd "$dir" 2>/dev/null && pwd)/$(basename "$f")"
  case "$absf" in "$top"/*) rel="${absf#"$top"/}" ;; *) return 0 ;; esac
  if git -C "$top" ls-files --error-unmatch -- "$rel" >/dev/null 2>&1; then
    emit "GIT-TRACKED" "$f" "git 저장소에 추적 중(${rel}) — 히스토리에도 남아 있음"
  fi
}

run_scan() {
  if [ "$SCAN_ENV" -eq 1 ]; then scan_env; fi
  local p f
  for p in "${PATHS[@]}"; do
    [ -e "$p" ] || { echo "path not found: $p" >&2; continue; }
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      [ -r "$f" ] || continue
      # skip binary/large files quickly
      if [ "$(wc -c < "$f" 2>/dev/null || echo 0)" -gt 1048576 ]; then continue; fi
      scan_file "$f"
      scan_git_tracked "$f"
    done < <(list_candidates "$p")
  done
}

print_results() {
  local total; total=$(wc -l < "$FINDINGS" | tr -d ' ')
  if [ "$JSON" -eq 1 ]; then
    awk -F'\t' '{gsub(/\\/,"\\\\"); gsub(/"/,"\\\""); printf "{\"rule\":\"%s\",\"where\":\"%s\",\"detail\":\"%s\"}\n",$1,$2,$3}' "$FINDINGS"
  else
    echo "── check_kcloud_keys.sh 결과: 발견 ${total}건 ──"
    if [ "$total" -gt 0 ]; then
      awk -F'\t' '{printf "[%-16s] %s — %s\n",$1,$2,$3}' "$FINDINGS"
      echo
      echo "다음 순서 권장: ① 콘솔에서 해당 키 폐기(revoke) ② 새 키 발급 ③ 시크릿 매니저·환경변수 주입으로 교체"
      echo "④ 새 비밀번호는 카카오클라우드와 같은 비밀번호를 쓰던 다른 서비스도 함께 변경 ⑤ 조회·다운로드·자원 생성 기록 확인"
    fi
  fi
  if [ "$total" -gt 0 ]; then return 1; else return 0; fi
}

self_test() {
  local d; d="$(mktemp -d 2>/dev/null || mktemp -d -t kcloudselftest)"
  local pass=0; local fail=0
  # fixture (all fake values)
  mkdir -p "$d/proj" "$d/proj2"
  printf 'KAKAOCLOUD_ACCESS_KEY=FakeAccessKey1234567890abcd\nKAKAOCLOUD_SECRET_KEY="FakeSecretKey1234567890wxyz"\nDB_HOST=localhost\n' > "$d/proj/.env"
  chmod 600 "$d/proj/.env"
  printf 'aws:\n  aws_access_key_id: %s%s\n  secret_key: FakeSecretValue1234567890\n' "AKIA" "FAKEFAKEFAKE1234" > "$d/proj/config.yaml"
  printf '#!/bin/sh\nexport API_KEY="FakeApiKeyValue1234567890"\n' > "$d/proj/setup.sh"
  printf '{"client-key-data": "RmFrZUtleURhdGExMjM0NTY3ODkw"}\n' > "$d/proj/kubeconfig"
  printf 'token: FakeTokenValue1234567890abcd\n' >> "$d/proj/kubeconfig"
  # 644 credential file -> CRED-PERM
  printf 'password=not-a-key\n' > "$d/proj/credentials"
  chmod 644 "$d/proj/credentials"
  # stale key file -> STALE-KEY (mtime 2000-01-01)
  printf 'SECRET_KEY=FakeStaleSecret1234567890\n' > "$d/proj/old.env"
  touch -t 200001010000 "$d/proj/old.env" 2>/dev/null || touch -d '2000-01-01' "$d/proj/old.env"
  chmod 600 "$d/proj/old.env"
  # git tracked .env -> GIT-TRACKED
  ( cd "$d/proj2" && git init -q . && git config user.email t@t && git config user.name t && \
    printf 'ACCESS_KEY=FakeTrackedAccess1234567890\n' > .env && git add -f .env && git commit -qm x ) >/dev/null 2>&1
  # env var -> ENV-KEY
  : > "$FINDINGS"
  ( export MY_CLOUD_SECRET_KEY="FakeEnvSecretValue1234567890"; scan_env )
  PATHS=("$d/proj" "$d/proj2"); SCAN_ENV=0; run_scan
  local rules="ENV-KEY FILE-KEY KNOWN-KEY-FORMAT CRED-PERM GIT-TRACKED STALE-KEY KUBECONFIG-TOKEN"
  for r in $rules; do
    if cut -f1 "$FINDINGS" | grep -qx "$r"; then pass=$((pass+1)); echo "PASS $r"; else fail=$((fail+1)); echo "FAIL $r"; fi
  done
  # negative check: 600-perm .env must not raise CRED-PERM
  local badperm; badperm=$(awk -F'\t' '$1=="CRED-PERM" && $2 ~ /proj\/\.env$/' "$FINDINGS" | wc -l | tr -d ' ')
  if [ "$badperm" -eq 0 ] && awk -F'\t' '$1=="FILE-KEY" && $2 ~ /proj\/\.env:/' "$FINDINGS" | grep -q .; then
    pass=$((pass+1)); echo "PASS NEG-CRED-PERM-600"
  else fail=$((fail+1)); echo "FAIL NEG-CRED-PERM-600"; fi
  # negative check: placeholders must not trigger FILE-KEY / KNOWN-KEY-FORMAT
  printf 'API_KEY=${MY_API_KEY}\nSECRET_KEY=<your-secret-key>\n' > "$d/proj/placeholders.env"
  chmod 600 "$d/proj/placeholders.env"
  : > "$FINDINGS"; PATHS=("$d/proj/placeholders.env"); SCAN_ENV=0; run_scan
  local after; after=$(awk -F'\t' '$1=="FILE-KEY" || $1=="KNOWN-KEY-FORMAT"' "$FINDINGS" | wc -l | tr -d ' ')
  if [ "$after" -eq 0 ]; then pass=$((pass+1)); echo "PASS NEG-PLACEHOLDER"; else fail=$((fail+1)); echo "FAIL NEG-PLACEHOLDER ($after)"; fi
  echo "self-test: ${pass}/$((pass+fail))"
  rm -rf "$d"
  [ "$fail" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  self_test
  exit $?
fi

run_scan
print_results
exit $?
