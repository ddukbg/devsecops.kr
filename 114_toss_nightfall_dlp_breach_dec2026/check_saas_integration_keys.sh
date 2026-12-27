#!/usr/bin/env bash
# check_saas_integration_keys.sh — SaaS 연동 키 · OAuth 스코프 위생 점검 (읽기 전용)
#
# 2026-12-27 114편 「토스 임직원 4,507명 유출 — 미국 DLP 나이트폴(Nightfall) 연동 키 탈취」
# 참고용 읽기 전용 점검 스크립트. --root / --dir 아래의 설정 파일만 읽고, 네트워크 호출·
# 도구 설치·파일 수정을 하지 않는다. 출력에 토큰 원문은 마스킹해서 보여준다.
#
# Checks
#   A. 노출된 연동 자격 증명 (HIGH)
#       SAAS-GOOGLE-OAUTH-TOKEN   Google OAuth access token (ya29.) / refresh token (1//0...)
#       SAAS-SLACK-TOKEN          Slack 토큰 (xoxb- · xoxp- · xoxa- · xoxr- · xapp-)
#       SAAS-GOOGLE-SA-KEY        Google 서비스 계정 JSON ("type": "service_account" + private_key)
#       SAAS-GITHUB-TOKEN         GitHub 토큰 (ghp_ · gho_ · ghu_ · ghs_ · ghr_ · github_pat_)
#   B. 평문 키·비밀번호와 파일 위생 (WARN)
#       SAAS-PLAINTEXT-SECRET     api_key/token/secret/password 에 16자 이상 리터럴 값
#       SAAS-SECRET-FILE-PERM     비밀값이 든 파일이 그룹/기타에 읽기 허용 (그대로 600 아님)
#       SAAS-SECRET-TRACKED       비밀값이 든 파일이 git 저장소 안인데 .gitignore에 없음
#   C. 과도한 OAuth 스코프 (WARN, slack 범위는 INFO)
#       SCOPE-DRIVE-FULL          auth/drive 또는 auth/drive.readonly (전체 드라이브)
#       SCOPE-GMAIL-READ          gmail.readonly · gmail.modify · mail.google.com
#       SCOPE-ADMIN-DIRECTORY     admin.directory.* (관리자 디렉터리)
#       SCOPE-WILDCARD            scope 값에 * 와일드카드
#       SCOPE-SLACK-WIDE          users:read · users:read.email · channels:read · groups:read (INFO)
#
# Exit codes: 0 = HIGH/WARN 없음, 1 = HIGH/WARN 발견, 2 = 잘못된 옵션 / 없는 경로
#
# Usage
#   bash check_saas_integration_keys.sh --root ~
#   bash check_saas_integration_keys.sh --root . --dir ./deploy --json
#   bash check_saas_integration_keys.sh --root . --quiet
#   bash check_saas_integration_keys.sh --self-test
#
# References (확인 2026-12-27 KST)
#   토스 공지 https://toss.im/notices/26426 (2026.12.27 「임직원/제휴임직원 개인정보 유출 안내」)
#   한국경제TV https://www.wowtv.co.kr/NewsCenter/News/Read?articleId=202612273869i (13:36)
#   한국신용신문 https://www.creditnews.kr/news/articleView.html?idxno=34043 (13:19)
#   Nightfall Status https://status.nightfall.ai/incidents/gvjpvl7nwg8l
#   Google Workspace 앱 액세스 관리 https://knowledge.workspace.google.com/admin/apps/control-which-apps-access-google-workspace-data?hl=ko
#   Slack 앱 관리 https://slack.com/intl/ko-kr/help/articles/1500009181142

set -u

SCRIPT_VERSION="1.0.0"

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
OPT_ROOT="."
EXTRA_DIRS=()

FINDINGS=()   # "ID|SEVERITY|FILE|DETAIL"
EXIT_CODE=0
FILES_SCANNED=0

# ---------------------------------------------------------------- helpers
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr -d '\r' | tr '\n' ' '
}

add_finding() { # id severity file detail
  local f="$1|$2|$3|$4" e
  for e in "${FINDINGS[@]:-}"; do [ "$e" = "$f" ] && return 0; done
  FINDINGS+=("$f")
  case "$2" in
    HIGH|WARN) if [ "$EXIT_CODE" -lt 1 ]; then EXIT_CODE=1; fi ;;
  esac
}

has_finding() { # id
  local f
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    [ "${f%%|*}" = "$1" ] && return 0
  done
  return 1
}

count_sev() { # HIGH|WARN|INFO
  local f n=0 sev
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    sev="${f#*|}"; sev="${sev%%|*}"
    [ "$sev" = "$1" ] && n=$((n + 1))
  done
  printf '%s' "$n"
}

mask() { # 문자열 → 앞 4자 + … (원문 노출 방지)
  local s="$1"
  if [ "${#s}" -le 8 ]; then printf '****'; else printf '%s…' "${s:0:4}"; fi
}

# 파일에서 정규식 첫 매치를 뽑아 마스킹한 조각 반환
first_match() { # file regex
  local m
  m=$(grep -Eo -m1 -- "$2" "$1" 2>/dev/null | head -1)
  [ -n "$m" ] && mask "$m"
}

is_ignored() { # repo_root rel_path
  local root="$1" rel="$2" gi="$1/.gitignore"
  [ -f "$gi" ] || return 1
  grep -qE "(^|/)$(printf '%s' "$rel" | sed 's/[.[\*^$]/\\&/g')(\$|/)|$(basename "$rel")" "$gi" 2>/dev/null
}

git_root_of() { # dir → 저장소 루트 (상위 5단계까지)
  local d="$1" i=0
  while [ "$i" -lt 6 ]; do
    if [ -e "$d/.git" ]; then printf '%s' "$d"; return 0; fi
    d=$(dirname "$d")
    i=$((i + 1))
  done
  return 1
}

# ---------------------------------------------------------------- per-file scan
scan_file() { # path
  local f="$1" base m mode repo rel
  base=$(basename "$f")
  [ "$base" = "check_saas_integration_keys.sh" ] && return 0
  [ -r "$f" ] || return 0
  FILES_SCANNED=$((FILES_SCANNED + 1))

  local secret_hit=0

  # --- HIGH: 토큰 패턴
  m=$(first_match "$f" 'ya29\.[A-Za-z0-9_-]{10,}')
  if [ -z "$m" ]; then m=$(first_match "$f" '1//0[A-Za-z0-9_-]{12,}'); fi
  if [ -n "$m" ]; then
    add_finding "SAAS-GOOGLE-OAUTH-TOKEN" "HIGH" "$f" "Google OAuth 토큰 $m"
    secret_hit=1
  fi

  m=$(first_match "$f" 'xox[bpars]-[A-Za-z0-9-]{10,}|xapp-[A-Za-z0-9-]{10,}')
  if [ -n "$m" ]; then
    add_finding "SAAS-SLACK-TOKEN" "HIGH" "$f" "Slack 토큰 $m"
    secret_hit=1
  fi

  if grep -Eq '"type"[[:space:]]*:[[:space:]]*"service_account"' "$f" 2>/dev/null && \
     grep -Eq '"private_key"' "$f" 2>/dev/null; then
    add_finding "SAAS-GOOGLE-SA-KEY" "HIGH" "$f" "Google 서비스 계정 키(JSON) private_key 포함"
    secret_hit=1
  fi

  m=$(first_match "$f" 'gh[pousr]_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}')
  if [ -n "$m" ]; then
    add_finding "SAAS-GITHUB-TOKEN" "HIGH" "$f" "GitHub 토큰 $m"
    secret_hit=1
  fi

  # --- WARN: 평문 시크릿 할당 (플레이스홀더 제외)
  local pl
  pl=$(grep -Eni '^[[:space:]]*(export[[:space:]]+)?[A-Za-z0-9_.-]*(api[_-]?key|apikey|client[_-]?secret|secret|token|password|passwd)[A-Za-z0-9_.-]*[[:space:]]*[:=][[:space:]]*["'\'']?[A-Za-z0-9_./+=-]{16,}' "$f" 2>/dev/null \
       | grep -Evi '(\$\{|\$\(|xxxx|<[a-z_]+>|example|changeme|placeholder|your[_ -]|replace|dummy|sample|\*\*\*|\.\.\.)' | head -1)
  if [ -n "$pl" ]; then
    local key
    key=$(printf '%s' "$pl" | sed -E 's/^([0-9]+:)?[[:space:]]*(export[[:space:]]+)?//' | sed -E 's/[[:space:]]*[:=].*$//')
    add_finding "SAAS-PLAINTEXT-SECRET" "WARN" "$f" "평문 할당: ${key:-<key>}"
    secret_hit=1
  fi

  # --- WARN: 비밀값 파일 권한 · git 추적
  if [ "$secret_hit" -eq 1 ]; then
    mode=$(stat -c '%a' "$f" 2>/dev/null || echo "")
    if [ -n "$mode" ] && [ $(( 8#$mode & 077 )) -ne 0 ]; then
      add_finding "SAAS-SECRET-FILE-PERM" "WARN" "$f" "권한 $mode (그룹/기타 읽기 허용, 600 권장)"
    fi
    if repo=$(git_root_of "$(dirname "$f")"); then
      rel="${f#"$repo"/}"
      if ! is_ignored "$repo" "$rel"; then
        add_finding "SAAS-SECRET-TRACKED" "WARN" "$f" "git 저장소 안 · .gitignore 미등록"
      fi
    fi
  fi

  # --- 스코프 폭
  m=$(grep -Eo -m1 'auth/drive(\.readonly)?([^a-z.]|$)' "$f" 2>/dev/null | head -1 | sed -E 's/[^a-z.]*$//')
  if [ -n "$m" ]; then
    add_finding "SCOPE-DRIVE-FULL" "WARN" "$f" "전체 드라이브 스코프 ($m)"
  fi
  if grep -Eq 'gmail\.(readonly|modify)|mail\.google\.com' "$f" 2>/dev/null; then
    add_finding "SCOPE-GMAIL-READ" "WARN" "$f" "Gmail 읽기/수정 스코프"
  fi
  if grep -Eq 'admin\.directory' "$f" 2>/dev/null; then
    add_finding "SCOPE-ADMIN-DIRECTORY" "WARN" "$f" "관리자 디렉터리 스코프 (admin.directory)"
  fi
  if grep -Eni 'scope.*\*' "$f" 2>/dev/null | grep -qv '^\s*#'; then
    if grep -Eni 'scope.*\*' "$f" 2>/dev/null | grep -qE 'scope[^#]*["'\'']?[^"'\'' ]*\*'; then
      add_finding "SCOPE-WILDCARD" "WARN" "$f" "scope 값에 * 와일드카드"
    fi
  fi
  if grep -Eq 'users:read|channels:read|groups:read|im:read' "$f" 2>/dev/null; then
    add_finding "SCOPE-SLACK-WIDE" "INFO" "$f" "Slack 읽기 범위 포함 (users/channels/groups/im)"
  fi
}

scan_tree() { # dir
  local d="$1"
  if [ ! -d "$d" ]; then
    printf 'error: not a directory: %s\n' "$d" >&2
    exit 2
  fi
  while IFS= read -r -d '' f; do
    scan_file "$f"
  done < <(find "$d" \
      \( -name node_modules -o -name .git -o -name vendor -o -name dist -o -name build \
         -o -name .venv -o -name venv -o -name .cache -o -name __pycache__ \) -prune -o \
      -type f -size -256k \( \
         -name '.env' -o -name '.env.*' -o -name '*.env' \
         -o -name '*.yaml' -o -name '*.yml' -o -name '*.json' -o -name '*.ini' \
         -o -name '*.conf' -o -name '*.cfg' -o -name '*.toml' -o -name '*.properties' \
         -o -name '*.py' -o -name '*.js' -o -name '*.ts' -o -name '*.sh' \
      \) -print0 2>/dev/null)
}

# ---------------------------------------------------------------- output
print_report() {
  local f id sev file detail
  if [ "$MODE_JSON" -eq 1 ]; then
    printf '{"script":"check_saas_integration_keys.sh","version":"%s","scanned":%s,"findings":[' "$SCRIPT_VERSION" "$FILES_SCANNED"
    local first=1
    for f in "${FINDINGS[@]:-}"; do
      [ -z "$f" ] && continue
      IFS='|' read -r id sev file detail <<< "$f"
      if [ "$first" -eq 1 ]; then first=0; else printf ','; fi
      printf '{"id":"%s","severity":"%s","file":"%s","detail":"%s"}' \
        "$(json_escape "$id")" "$(json_escape "$sev")" "$(json_escape "$file")" "$(json_escape "$detail")"
    done
    printf '],"summary":{"high":%s,"warn":%s,"info":%s}}\n' \
      "$(count_sev HIGH)" "$(count_sev WARN)" "$(count_sev INFO)"
    return 0
  fi
  if [ "$MODE_QUIET" -eq 1 ]; then return 0; fi
  printf 'check_saas_integration_keys.sh v%s — scanned %s files\n' "$SCRIPT_VERSION" "$FILES_SCANNED"
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    IFS='|' read -r id sev file detail <<< "$f"
    printf '[%-4s] %-26s %s — %s\n' "$sev" "$id" "$file" "$detail"
  done
  printf 'summary: HIGH %s · WARN %s · INFO %s\n' "$(count_sev HIGH)" "$(count_sev WARN)" "$(count_sev INFO)"
  if [ "$EXIT_CODE" -eq 0 ]; then
    printf 'result: no HIGH/WARN finding\n'
  else
    printf 'result: findings present (exit 1)\n'
  fi
}

# ---------------------------------------------------------------- self-test
ST_TOTAL=0
ST_PASS=0

st_check() { # desc condition(0/1)
  ST_TOTAL=$((ST_TOTAL + 1))
  if [ "$2" -eq 0 ]; then
    ST_PASS=$((ST_PASS + 1))
  else
    printf '  FAIL: %s\n' "$1"
  fi
}

run_st() { # root → sets ST_OUT, ST_RC
  ST_OUT=$("${BASH:-bash}" "$SELF" --root "$1" --json 2>/dev/null)
  ST_RC=$?
}

st_has() { # id
  printf '%s' "$ST_OUT" | grep -q "\"id\":\"$1\""
}

st_not() { # id
  if printf '%s' "$ST_OUT" | grep -q "\"id\":\"$1\""; then return 1; fi
  return 0
}

self_test() {
  SELF="$0"
  local tmp rc out
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' RETURN

  # 1) 깨끗한 디렉터리
  mkdir -p "$tmp/clean"
  printf '{"name":"demo"}\n' > "$tmp/clean/config.json"
  run_st "$tmp/clean"
  st_check "clean: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"
  st_check "clean: no findings" "$(printf '%s' "$ST_OUT" | grep -q '"findings":\[\]' && echo 0 || echo 1)"

  # 2) Slack 토큰
  mkdir -p "$tmp/slack"; chmod 700 "$tmp/slack"
  printf 'SLACK_BOT_TOKEN=xoxb-1234567890-abcdefghij\n' > "$tmp/slack/.env"; chmod 600 "$tmp/slack/.env"
  run_st "$tmp/slack"
  st_check "slack: exit 1" "$([ "$ST_RC" -eq 1 ] && echo 0 || echo 1)"
  st_check "slack: SAAS-SLACK-TOKEN" "$(st_has SAAS-SLACK-TOKEN && echo 0 || echo 1)"
  st_check "slack: token masked" "$(printf '%s' "$ST_OUT" | grep -q 'xoxb-1234567890-abcdefghij' && echo 1 || echo 0)"

  # 3) Google OAuth access token
  mkdir -p "$tmp/goauth"
  printf 'ACCESS_TOKEN=ya29.a0AfH6SMBexampletokenvalue123\n' > "$tmp/goauth/.env"; chmod 600 "$tmp/goauth/.env"
  run_st "$tmp/goauth"
  st_check "goauth: SAAS-GOOGLE-OAUTH-TOKEN" "$(st_has SAAS-GOOGLE-OAUTH-TOKEN && echo 0 || echo 1)"

  # 4) Google OAuth refresh token
  mkdir -p "$tmp/grefresh"
  printf 'REFRESH_TOKEN=1//0gAbCdEfGhIjKlMnOpQrStUvWxYz12345\n' > "$tmp/grefresh/.env"; chmod 600 "$tmp/grefresh/.env"
  run_st "$tmp/grefresh"
  st_check "grefresh: SAAS-GOOGLE-OAUTH-TOKEN" "$(st_has SAAS-GOOGLE-OAUTH-TOKEN && echo 0 || echo 1)"

  # 5) 서비스 계정 JSON
  mkdir -p "$tmp/sa"
  printf '{\n  "type": "service_account",\n  "project_id": "demo",\n  "private_key": "-----BEGIN PRIVATE KEY-----\\nabc\\n-----END PRIVATE KEY-----\\n",\n  "client_email": "x@demo.iam.gserviceaccount.com"\n}\n' > "$tmp/sa/sa.json"; chmod 600 "$tmp/sa/sa.json"
  run_st "$tmp/sa"
  st_check "sa: SAAS-GOOGLE-SA-KEY" "$(st_has SAAS-GOOGLE-SA-KEY && echo 0 || echo 1)"

  # 6) GitHub 토큰
  mkdir -p "$tmp/gh"
  printf 'GITHUB_TOKEN=ghp_aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\n' > "$tmp/gh/.env"; chmod 600 "$tmp/gh/.env"
  run_st "$tmp/gh"
  st_check "gh: SAAS-GITHUB-TOKEN" "$(st_has SAAS-GITHUB-TOKEN && echo 0 || echo 1)"

  # 7) 평문 시크릿 할당
  mkdir -p "$tmp/plain"
  printf 'API_KEY=abcdefghijklmnop123456\n' > "$tmp/plain/app.conf"; chmod 600 "$tmp/plain/app.conf"
  run_st "$tmp/plain"
  st_check "plain: SAAS-PLAINTEXT-SECRET" "$(st_has SAAS-PLAINTEXT-SECRET && echo 0 || echo 1)"

  # 8) 플레이스홀더는 제외
  mkdir -p "$tmp/placeholder"
  printf 'API_KEY=your_api_key_here\nSECRET=changeme_please_now\n' > "$tmp/placeholder/app.conf"; chmod 600 "$tmp/placeholder/app.conf"
  run_st "$tmp/placeholder"
  st_check "placeholder: no plaintext finding" "$(st_not SAAS-PLAINTEXT-SECRET && echo 0 || echo 1)"
  st_check "placeholder: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"

  # 9) 파일 권한 644
  mkdir -p "$tmp/perm"
  printf 'API_KEY=abcdefghijklmnop123456\n' > "$tmp/perm/.env"; chmod 644 "$tmp/perm/.env"
  run_st "$tmp/perm"
  st_check "perm644: SAAS-SECRET-FILE-PERM" "$(st_has SAAS-SECRET-FILE-PERM && echo 0 || echo 1)"

  # 10) 파일 권한 600
  mkdir -p "$tmp/perm600"
  printf 'API_KEY=abcdefghijklmnop123456\n' > "$tmp/perm600/.env"; chmod 600 "$tmp/perm600/.env"
  run_st "$tmp/perm600"
  st_check "perm600: no SECRET-FILE-PERM" "$(st_not SAAS-SECRET-FILE-PERM && echo 0 || echo 1)"

  # 11) git 저장소 + .gitignore 없음
  mkdir -p "$tmp/gitrepo/.git"
  printf 'API_KEY=abcdefghijklmnop123456\n' > "$tmp/gitrepo/.env"; chmod 600 "$tmp/gitrepo/.env"
  run_st "$tmp/gitrepo"
  st_check "git: SAAS-SECRET-TRACKED" "$(st_has SAAS-SECRET-TRACKED && echo 0 || echo 1)"

  # 12) git 저장소 + .gitignore 에 .env
  mkdir -p "$tmp/gitignored/.git"
  printf '.env\n' > "$tmp/gitignored/.gitignore"
  printf 'API_KEY=abcdefghijklmnop123456\n' > "$tmp/gitignored/.env"; chmod 600 "$tmp/gitignored/.env"
  run_st "$tmp/gitignored"
  st_check "gitignored: no SECRET-TRACKED" "$(st_not SAAS-SECRET-TRACKED && echo 0 || echo 1)"

  # 13) 스코프: auth/drive
  mkdir -p "$tmp/scopedrive"
  printf 'SCOPES="https://www.googleapis.com/auth/drive"\n' > "$tmp/scopedrive/oauth.py"; chmod 600 "$tmp/scopedrive/oauth.py"
  run_st "$tmp/scopedrive"
  st_check "scope: SCOPE-DRIVE-FULL" "$(st_has SCOPE-DRIVE-FULL && echo 0 || echo 1)"

  # 14) 스코프: drive.file 은 정상
  mkdir -p "$tmp/scopefile"
  printf 'SCOPES="https://www.googleapis.com/auth/drive.file"\n' > "$tmp/scopefile/oauth.py"; chmod 600 "$tmp/scopefile/oauth.py"
  run_st "$tmp/scopefile"
  st_check "scope: drive.file not flagged" "$(st_not SCOPE-DRIVE-FULL && echo 0 || echo 1)"

  # 15) 스코프: drive.readonly 도 전체 읽기
  mkdir -p "$tmp/scopero"
  printf 'SCOPES="https://www.googleapis.com/auth/drive.readonly"\n' > "$tmp/scopero/oauth.py"; chmod 600 "$tmp/scopero/oauth.py"
  run_st "$tmp/scopero"
  st_check "scope: drive.readonly flagged" "$(st_has SCOPE-DRIVE-FULL && echo 0 || echo 1)"

  # 16) 스코프: gmail
  mkdir -p "$tmp/scopegmail"
  printf 'SCOPES="https://www.googleapis.com/auth/gmail.readonly"\n' > "$tmp/scopegmail/oauth.py"; chmod 600 "$tmp/scopegmail/oauth.py"
  run_st "$tmp/scopegmail"
  st_check "scope: SCOPE-GMAIL-READ" "$(st_has SCOPE-GMAIL-READ && echo 0 || echo 1)"

  # 17) 스코프: admin.directory
  mkdir -p "$tmp/scopedir"
  printf 'SCOPES="https://www.googleapis.com/auth/admin.directory.user.readonly"\n' > "$tmp/scopedir/oauth.py"; chmod 600 "$tmp/scopedir/oauth.py"
  run_st "$tmp/scopedir"
  st_check "scope: SCOPE-ADMIN-DIRECTORY" "$(st_has SCOPE-ADMIN-DIRECTORY && echo 0 || echo 1)"

  # 18) 스코프: 와일드카드
  mkdir -p "$tmp/scopestar"
  printf 'scope: "*"\n' > "$tmp/scopestar/app.yaml"; chmod 600 "$tmp/scopestar/app.yaml"
  run_st "$tmp/scopestar"
  st_check "scope: SCOPE-WILDCARD" "$(st_has SCOPE-WILDCARD && echo 0 || echo 1)"

  # 19) Slack 읽기 범위 (INFO, exit 0)
  mkdir -p "$tmp/slackscope"
  printf 'bot_scopes:\n  - users:read\n  - users:read.email\n' > "$tmp/slackscope/manifest.yml"; chmod 600 "$tmp/slackscope/manifest.yml"
  run_st "$tmp/slackscope"
  st_check "slack scope: SCOPE-SLACK-WIDE" "$(st_has SCOPE-SLACK-WIDE && echo 0 || echo 1)"
  st_check "slack scope: INFO only exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"

  # 20) JSON 유효성
  if printf '%s' "$ST_OUT" | python3 -c 'import json,sys; d=json.load(sys.stdin); assert "findings" in d and "summary" in d' 2>/dev/null; then
    st_check "json: valid" 0
  else
    st_check "json: valid" 1
  fi

  # 21) 잘못된 옵션 → exit 2
  "${BASH:-bash}" "$SELF" --bogus-option >/dev/null 2>&1; rc=$?
  st_check "bad option: exit 2" "$([ "$rc" -eq 2 ] && echo 0 || echo 1)"

  # 22) 없는 경로 → exit 2
  "${BASH:-bash}" "$SELF" --root "$tmp/does-not-exist" >/dev/null 2>&1; rc=$?
  st_check "missing root: exit 2" "$([ "$rc" -eq 2 ] && echo 0 || echo 1)"

  # 23) --quiet 는 아무것도 출력하지 않음
  out=$("${BASH:-bash}" "$SELF" --root "$tmp/slack" --quiet 2>/dev/null); rc=$?
  st_check "quiet: no output" "$([ -z "$out" ] && echo 0 || echo 1)"
  st_check "quiet: exit 1 preserved" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"

  # 24) --dir 추가 스캔
  mkdir -p "$tmp/extra"
  printf 'SLACK_TOKEN=xoxp-1234567890-abcdefghijkl\n' > "$tmp/extra/.env"; chmod 600 "$tmp/extra/.env"
  out=$("${BASH:-bash}" "$SELF" --root "$tmp/clean" --dir "$tmp/extra" --json 2>/dev/null)
  if printf '%s' "$out" | grep -q '"id":"SAAS-SLACK-TOKEN"' && printf '%s' "$out" | grep -q '"scanned":2'; then
    st_check "--dir: additional dir scanned" 0
  else
    st_check "--dir: additional dir scanned" 1
  fi

  # 25) 사람용 텍스트 출력에 요약 줄
  out=$("${BASH:-bash}" "$SELF" --root "$tmp/slack" 2>/dev/null)
  if printf '%s' "$out" | grep -q 'summary: HIGH' && printf '%s' "$out" | grep -q 'scanned'; then
    st_check "text: summary line" 0
  else
    st_check "text: summary line" 1
  fi

  # 26) 스캔 건수 집계
  run_st "$tmp/slack"
  if printf '%s' "$ST_OUT" | grep -q '"scanned":1'; then st_check "scanned count" 0; else st_check "scanned count" 1; fi

  printf 'self-test: %s/%s\n' "$ST_PASS" "$ST_TOTAL"
  [ "$ST_PASS" -eq "$ST_TOTAL" ]
}

# ---------------------------------------------------------------- args
if [ $# -eq 0 ]; then
  set -- --root .
fi
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] || { echo "error: --root needs a directory" >&2; exit 2; }
            OPT_ROOT="$2"; shift 2 ;;
    --dir)  [ $# -ge 2 ] || { echo "error: --dir needs a directory" >&2; exit 2; }
            EXTRA_DIRS+=("$2"); shift 2 ;;
    --json) MODE_JSON=1; shift ;;
    --quiet) MODE_QUIET=1; shift ;;
    --self-test) MODE_SELFTEST=1; shift ;;
    -h|--help) sed -n '2,40p' "$0"; exit 0 ;;
    *) echo "error: unknown option: $1 (try --help)" >&2; exit 2 ;;
  esac
done

if [ "$MODE_SELFTEST" -eq 1 ]; then
  self_test
  exit $?
fi

if [ ! -d "$OPT_ROOT" ]; then
  echo "error: not a directory: $OPT_ROOT" >&2
  exit 2
fi

scan_tree "$OPT_ROOT"
for d in "${EXTRA_DIRS[@]:-}"; do
  [ -z "$d" ] && continue
  scan_tree "$d"
done

if [ "${#FINDINGS[@]}" -eq 0 ]; then
  : # HIGH/WARN 없음 — findings 는 빈 배열로 둔다
fi

print_report
exit "$EXIT_CODE"
