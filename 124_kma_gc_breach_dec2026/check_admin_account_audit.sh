#!/usr/bin/env bash
# check_admin_account_audit.sh — 관리자 계정(UID 0·빈 비밀번호·NOPASSWD·root SSH)과
# 위탁사 사고 통지 SLA(계약 문서)를 읽기 전용으로 점검한다.
#
# 2026-12-29 124편 v2 「연말에 의료계가 줄줄이 뚫렸다」 참고용 점검 스크립트.
#   - 2026-12-23~24 의료계 온라인 서비스 세 곳이 한꺼번에 털렸다:
#       의협 홈페이지(12-24 오후 관리자 계정 무단 생성·회원정보 내려받기 → 12-27 구축업체 연락으로 인지, 사흘),
#       미소몰닷컴(GC메디아이, 12-23~24 침입·악성 프로그램·회원/주문 DB 조회 → 12-27 이메일 통지),
#       메디스태프(12-23 02:44~12-24 07:43 취약점 조회, 23일 오전 인지 후 24일 다른 취약점으로 추가 유출 → 앱 서버 중단).
#     12-28 GC녹십자 내부 문서 유출 확인(인크랜섬 1.72TB 주장 vs 회사 일반 업무 문서). 세 곳 동일 공격자 여부는 미확인.
#   - 이 스크립트는 호스트의 /etc 파일과 지정한 문서 폴더만 읽는다. 네트워크 호출, 패키지 설치,
#     파일·계정·권한 변경, 서비스 재시작을 하지 않는다.
#
# Checks
#   A. 로컬 계정 위생 (읽기 전용, --root 아래)
#       ADM-UID0           passwd에 root 외 UID 0 계정이 있음 (HIGH)
#       ADM-EMPTYPASS      shadow 비밀번호 필드가 빈 계정이 있음 (HIGH)
#       ADM-NOPASSWD       sudoers/sudoers.d에 NOPASSWD 항목 (HIGH)
#       ADM-ROOTSSH        sshd_config PermitRootLogin yes (HIGH)
#       ADM-RECENT-USER    최근 --days일 안에 비밀번호를 바꾼 UID 0·UID>=1000 계정 (WARN)
#       ADM-NOAUDIT        /etc/passwd·shadow·sudoers 변경 감사 규칙 없음 (WARN)
#       ADM-NOAUTHLOG      로그인 감사 로그 파일(auth.log/secure) 없음 (INFO)
#   B. 위탁사 사고 통지 SLA (--docs-dir를 준 경우에만)
#       SLA-NOCLAUSE       위탁·침해 통지 조항이 있는 문서가 없음 (WARN)
#       SLA-NONUMBER       통지 조항은 있지만 'N시간/N일' 숫자 기한이 없음 (WARN)
#       SLA-OVER72         통지 기한이 72시간(인지 후 피해자 통지 기준)보다 김 (WARN)
#
# Exit codes: 0 = HIGH/WARN 없음, 1 = HIGH/WARN 발견, 2 = 잘못된 옵션 / 없는 경로
#
# Usage
#   bash check_admin_account_audit.sh
#   bash check_admin_account_audit.sh --root / --docs-dir ./contracts
#   bash check_admin_account_audit.sh --docs-dir ./contracts --json
#   bash check_admin_account_audit.sh --quiet
#   bash check_admin_account_audit.sh --self-test
#
# References (확인 2026-12-29 KST)
#   한국경제 https://www.hankyung.com/article/202612286992i
#   뉴밍 https://newming.io/news-block/3012e3b3cf285c3fae195daa684b41d8
#   한길타임즈 https://www.hangiltimes.com/news/view.php?idx=152853
#   한국일보 https://www.hankookilbo.com/news/article/A2026122821080000623
#   중앙일보 https://www.joongang.co.kr/article/25491388
#   뉴스핌 https://www.newspim.com/news/view/20261228001140
#   연합뉴스 https://www.yna.co.kr/view/AKR20261228105700017
#   신아일보 https://www.shinailbo.co.kr/news/articleView.html?idxno=5100142
#   EBN https://www.ebn.co.kr/news/articleView.html?idxno=1735325
#   ChekRisk 제23호 https://chekrisk.stibee.com/p/25

set -u

SCRIPT_VERSION="1.1.0"

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
OPT_ROOT="/"
OPT_DOCS=""
OPT_DAYS=30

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

count_sev() { # HIGH|WARN|INFO
  local f n=0 sev
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    sev="${f#*|}"; sev="${sev%%|*}"
    [ "$sev" = "$1" ] && n=$((n + 1))
  done
  printf '%s' "$n"
}

today_days() { echo $(( $(date +%s) / 86400 )); }

# ---------------------------------------------------------------- A. host identity checks
check_host() {
  local root="${1%/}" passwd shadow sshd sudoers audit_dirs authlogs
  passwd="$root/etc/passwd"
  shadow="$root/etc/shadow"
  sshd="$root/etc/ssh/sshd_config"

  # ADM-UID0
  if [ -f "$passwd" ]; then
    FILES_SCANNED=$((FILES_SCANNED + 1))
    local line name uid
    while IFS=: read -r name _ uid _; do
      case "$name" in ""|\#*) continue ;; esac
      if [ "$uid" = "0" ] && [ "$name" != "root" ]; then
        add_finding ADM-UID0 HIGH "$passwd" "root 외 UID 0 계정: $name"
      fi
    done < "$passwd"
  fi

  # ADM-EMPTYPASS + ADM-RECENT-USER
  if [ -f "$shadow" ]; then
    FILES_SCANNED=$((FILES_SCANNED + 1))
    local td line name pw last
    td=$(today_days)
    while IFS=: read -r name pw last _; do
      case "$name" in ""|\#*) continue ;; esac
      if [ -z "$pw" ]; then
        add_finding ADM-EMPTYPASS HIGH "$shadow" "비밀번호 필드가 빈 계정: $name"
      fi
      # recent password change on privileged / normal login accounts (skip locked '!' or '*')
      if [ -n "$pw" ] && [ "${pw#!}" = "$pw" ] && [ "${pw#\*}" = "$pw" ]; then
        case "$last" in
          ''|*[!0-9]*) ;;
          *)
            local age=$(( td - last ))
            if [ "$age" -ge 0 ] && [ "$age" -le "$OPT_DAYS" ]; then
              local uid="" sh=""
              if [ -f "$passwd" ]; then
                IFS=: read -r _ _ uid _ _ _ sh _ < <(grep -E "^${name}:" "$passwd" | head -1) || true
              fi
              if [ "$uid" = "0" ] || { [ -n "$uid" ] && [ "$uid" -ge 1000 ] 2>/dev/null && [ "${sh##*/}" != "nologin" ] && [ "${sh##*/}" != "false" ]; }; then
                add_finding ADM-RECENT-USER WARN "$shadow" "${name}: 최근 ${age}일 안에 비밀번호 변경 (UID ${uid:-?})"
              fi
            fi
            ;;
        esac
      fi
    done < "$shadow"
  fi

  # ADM-NOPASSWD (sudoers + sudoers.d/*)
  local hit=0 sf
  for sf in "$root/etc/sudoers" "$root"/etc/sudoers.d/*; do
    [ -f "$sf" ] || continue
    FILES_SCANNED=$((FILES_SCANNED + 1))
    if grep -Eq '^[[:space:]]*[^#].*NOPASSWD' "$sf" 2>/dev/null; then
      add_finding ADM-NOPASSWD HIGH "$sf" "NOPASSWD 항목이 있음 (비밀번호 없이 sudo 가능)"
      hit=1
    fi
  done
  : "$hit"

  # ADM-ROOTSSH (last effective PermitRootLogin)
  if [ -f "$sshd" ]; then
    FILES_SCANNED=$((FILES_SCANNED + 1))
    local prl
    prl=$(grep -Ei '^[[:space:]]*PermitRootLogin[[:space:]]+' "$sshd" 2>/dev/null | tail -1 | awk '{print tolower($2)}')
    if [ "$prl" = "yes" ]; then
      add_finding ADM-ROOTSSH HIGH "$sshd" "PermitRootLogin yes (root 원격 로그인 허용)"
    fi
  fi

  # ADM-NOAUDIT (identity files covered by an audit rule?)
  local audit_hit=0 ar
  for ar in "$root/etc/audit/audit.rules" "$root"/etc/audit/rules.d/*.rules; do
    [ -f "$ar" ] || continue
    FILES_SCANNED=$((FILES_SCANNED + 1))
    if grep -Eq '^[[:space:]]*-w[[:space:]]+/etc/(passwd|shadow|group|gshadow|sudoers)' "$ar" 2>/dev/null \
       || grep -Eq '/etc/(passwd|shadow|sudoers)' "$ar" 2>/dev/null; then
      audit_hit=1
    fi
  done
  if [ "$audit_hit" -eq 0 ]; then
    add_finding ADM-NOAUDIT WARN "$root/etc/audit" "/etc/passwd·shadow·sudoers 변경 감사 규칙이 없음"
  fi

  # ADM-NOAUTHLOG (INFO)
  if ! ls "$root"/var/log/auth.log "$root"/var/log/auth.log.1 "$root"/var/log/secure "$root"/var/log/secure.1 >/dev/null 2>&1; then
    add_finding ADM-NOAUTHLOG INFO "$root/var/log" "로그인 감사 로그 파일(auth.log/secure) 없음"
  fi
}

# ---------------------------------------------------------------- B. vendor incident SLA docs
time_to_hours() { # number unit -> hours (echo empty if unknown)
  local n="$1" u="$2"
  case "$u" in
    시간|시간이내|시간내) echo "$n" ;;
    일|일이내|일내) echo $(( n * 24 )) ;;
    hour|hours|hr|hrs) echo "$n" ;;
    day|days) echo $(( n * 24 )) ;;
    *) echo "" ;;
  esac
}

check_docs() {
  local dir="$1" f any_clause=0
  local clause_re='(통지|통보|알림|알려|notify|notification|SLA)'
  local incident_re='(유출|침해|사고|breach|incident|개인정보)'
  local time_re='([0-9]+)[[:space:]]*(시간|일|hours?|hrs?|days?)'

  if [ ! -d "$dir" ]; then
    printf 'error: not a directory: %s\n' "$dir" >&2
    exit 2
  fi

  while IFS= read -r -d '' f; do
    FILES_SCANNED=$((FILES_SCANNED + 1))
    grep -qiE "$incident_re" "$f" 2>/dev/null || continue

    local doc_has_clause=0 max_h=0 max_txt="" line m n u h
    while IFS= read -r line; do
      [ -z "$line" ] && continue
      printf '%s' "$line" | grep -qiE "$clause_re" || continue
      doc_has_clause=1
      any_clause=1
      # every number+unit on a notification line counts as a deadline candidate
      while IFS= read -r m; do
        [ -z "$m" ] && continue
        n=$(printf '%s' "$m" | grep -oE '[0-9]+' | head -1)
        u=$(printf '%s' "$m" | sed -E 's/^[0-9]+[[:space:]]*//')
        h=$(time_to_hours "$n" "$u")
        [ -z "$h" ] && continue
        if [ "$h" -gt "$max_h" ]; then max_h="$h"; max_txt="$m"; fi
      done < <(printf '%s' "$line" | grep -oE "$time_re" 2>/dev/null || true)
    done < "$f"

    if [ "$doc_has_clause" -eq 1 ]; then
      if [ "$max_h" -eq 0 ]; then
        add_finding SLA-NONUMBER WARN "$f" "통지 조항은 있지만 'N시간/N일' 숫자 기한이 없음 ('지체 없이' 등)"
      elif [ "$max_h" -gt 72 ]; then
        add_finding SLA-OVER72 WARN "$f" "통지 기한 ${max_h}시간(${max_txt}) — 인지 후 피해자 통지 72시간보다 김"
      fi
    fi
  done < <(find "$dir" -type f \( -name '*.md' -o -name '*.txt' -o -name '*.rst' \) -size -512k -print0 2>/dev/null)

  if [ "$any_clause" -eq 0 ]; then
    add_finding SLA-NOCLAUSE WARN "$dir" "위탁·침해 사고 통지 조항이 있는 문서를 찾지 못함"
  fi
}

# ---------------------------------------------------------------- output
print_report() {
  local f id sev file detail
  if [ "$MODE_JSON" -eq 1 ]; then
    printf '{"script":"check_admin_account_audit.sh","version":"%s","scanned":%s,"findings":[' "$SCRIPT_VERSION" "$FILES_SCANNED"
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
  printf 'check_admin_account_audit.sh v%s — scanned %s files\n' "$SCRIPT_VERSION" "$FILES_SCANNED"
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    IFS='|' read -r id sev file detail <<< "$f"
    printf '[%-4s] %-16s %s — %s\n' "$sev" "$id" "$file" "$detail"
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

run_st() { # root [docs_dir] → sets ST_OUT, ST_RC
  local r="$1" d="${2:-}"
  if [ -n "$d" ]; then
    ST_OUT=$("${BASH:-bash}" "$SELF" --root "$r" --docs-dir "$d" --json 2>/dev/null)
  else
    ST_OUT=$("${BASH:-bash}" "$SELF" --root "$r" --json 2>/dev/null)
  fi
  ST_RC=$?
}

st_has() { printf '%s' "$ST_OUT" | grep -q "\"id\":\"$1\""; }
st_not() { if printf '%s' "$ST_OUT" | grep -q "\"id\":\"$1\""; then return 1; fi; return 0; }

mk_clean_root() { # root
  local r="$1" td
  td=$(today_days)
  mkdir -p "$r/etc/ssh" "$r/etc/sudoers.d" "$r/etc/audit/rules.d" "$r/var/log"
  printf 'root:x:0:0:root:/root:/bin/bash\nalice:x:1000:1000::/home/alice:/bin/bash\nnobody:x:65534:65534::/nonexistent:/usr/sbin/nologin\n' > "$r/etc/passwd"
  printf 'root:*:%s:0:99999:7:::\nalice:$6$abc$def:%s:0:99999:7:::\nnobody:*:19000:0:99999:7:::\n' "$td" "$((td - 400))" > "$r/etc/shadow"
  printf '# local\nDefaults env_reset\n%%sudo ALL=(ALL:ALL) ALL\n' > "$r/etc/sudoers"
  printf 'PermitRootLogin no\nPasswordAuthentication yes\n' > "$r/etc/ssh/sshd_config"
  printf -- '-w /etc/passwd -p wa -k identity\n' > "$r/etc/audit/rules.d/identity.rules"
  : > "$r/var/log/auth.log"
}

self_test() {
  SELF="$0"
  local tmp td
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' RETURN
  td=$(today_days)

  # 1) clean host, no docs
  mk_clean_root "$tmp/clean"
  run_st "$tmp/clean"
  st_check "clean: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"
  st_check "clean: no HIGH/WARN (only INFO allowed)" "$(printf '%s' "$ST_OUT" | grep -q '"summary":{"high":0,"warn":0' && echo 0 || echo 1)"

  # 2) extra UID 0 account
  mk_clean_root "$tmp/uid0"
  printf 'toor:x:0:0::/tmp:/bin/bash\n' >> "$tmp/uid0/etc/passwd"
  run_st "$tmp/uid0"
  st_check "uid0: exit 1" "$([ "$ST_RC" -eq 1 ] && echo 0 || echo 1)"
  st_check "uid0: ADM-UID0" "$(st_has ADM-UID0 && echo 0 || echo 1)"

  # 3) NOPASSWD in sudoers.d
  mk_clean_root "$tmp/nopass"
  printf 'deploy ALL=(ALL) NOPASSWD: /bin/systemctl restart nginx\n' > "$tmp/nopass/etc/sudoers.d/deploy"
  run_st "$tmp/nopass"
  st_check "nopasswd: ADM-NOPASSWD" "$(st_has ADM-NOPASSWD && echo 0 || echo 1)"
  # comment-only NOPASSWD must not flag
  mk_clean_root "$tmp/nopass_comment"
  printf '# deploy NOPASSWD: example\n' > "$tmp/nopass_comment/etc/sudoers.d/deploy"
  run_st "$tmp/nopass_comment"
  st_check "nopasswd comment: not flagged" "$(st_not ADM-NOPASSWD && echo 0 || echo 1)"

  # 4) PermitRootLogin yes / prohibit-password
  mk_clean_root "$tmp/rootssh"
  printf 'PermitRootLogin yes\n' > "$tmp/rootssh/etc/ssh/sshd_config"
  run_st "$tmp/rootssh"
  st_check "rootssh: ADM-ROOTSSH" "$(st_has ADM-ROOTSSH && echo 0 || echo 1)"
  mk_clean_root "$tmp/rootssh2"
  printf 'PermitRootLogin yes\nPermitRootLogin prohibit-password\n' > "$tmp/rootssh2/etc/ssh/sshd_config"
  run_st "$tmp/rootssh2"
  st_check "rootssh last-wins: not flagged" "$(st_not ADM-ROOTSSH && echo 0 || echo 1)"

  # 5) empty password field vs locked
  mk_clean_root "$tmp/emptypass"
  printf 'ghost::19000:0:99999:7:::\n' >> "$tmp/emptypass/etc/shadow"
  run_st "$tmp/emptypass"
  st_check "emptypass: ADM-EMPTYPASS" "$(st_has ADM-EMPTYPASS && echo 0 || echo 1)"
  mk_clean_root "$tmp/locked"
  printf 'locked:!:%s:0:99999:7:::\n' "$td" >> "$tmp/locked/etc/shadow"
  printf 'locked:x:1001:1001::/home/locked:/bin/bash\n' >> "$tmp/locked/etc/passwd"
  run_st "$tmp/locked"
  st_check "locked account: no EMPTYPASS/RECENT-USER" "$(st_not ADM-EMPTYPASS && st_not ADM-RECENT-USER && echo 0 || echo 1)"

  # 6) recent password change on login account
  mk_clean_root "$tmp/recent"
  printf 'bob:x:0:0::/home/bob:/bin/bash\n' >> "$tmp/recent/etc/passwd"
  printf 'bob:$6$xyz$abc:%s:0:99999:7:::\n' "$((td - 5))" >> "$tmp/recent/etc/shadow"
  run_st "$tmp/recent"
  st_check "recent user: ADM-RECENT-USER" "$(st_has ADM-RECENT-USER && echo 0 || echo 1)"

  # 7) audit rule missing
  mk_clean_root "$tmp/noaudit"
  rm -f "$tmp/noaudit/etc/audit/rules.d/identity.rules"
  run_st "$tmp/noaudit"
  st_check "noaudit: ADM-NOAUDIT" "$(st_has ADM-NOAUDIT && echo 0 || echo 1)"

  # 8) no auth log -> INFO only, exit 0
  mk_clean_root "$tmp/noauthlog"
  rm -f "$tmp/noauthlog/var/log/auth.log"
  run_st "$tmp/noauthlog"
  st_check "noauthlog: ADM-NOAUTHLOG" "$(st_has ADM-NOAUTHLOG && echo 0 || echo 1)"
  st_check "noauthlog: exit 0 (INFO only)" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"

  # 9) docs: clause with numeric 24h deadline -> clean
  mk_clean_root "$tmp/d1"
  mkdir -p "$tmp/d1docs"
  printf '위탁사는 침해 사실을 인지한 시점부터 24시간 안에 회사에 통지한다.\n' > "$tmp/d1docs/contract.md"
  run_st "$tmp/d1" "$tmp/d1docs"
  st_check "docs 24h: no WARN" "$(st_not SLA-NONUMBER && st_not SLA-OVER72 && st_not SLA-NOCLAUSE && echo 0 || echo 1)"
  st_check "docs 24h: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"

  # 10) docs: clause '지체 없이' without number
  mk_clean_root "$tmp/d2"
  mkdir -p "$tmp/d2docs"
  printf '위탁사는 개인정보 유출을 알게 되면 지체 없이 회사에 통지한다.\n' > "$tmp/d2docs/contract.md"
  run_st "$tmp/d2" "$tmp/d2docs"
  st_check "docs 지체 없이: SLA-NONUMBER" "$(st_has SLA-NONUMBER && echo 0 || echo 1)"

  # 11) docs: 7일 deadline > 72h
  mk_clean_root "$tmp/d3"
  mkdir -p "$tmp/d3docs"
  printf '위탁사는 침해 사고를 인지한 뒤 7일 이내에 회사에 통보한다.\n' > "$tmp/d3docs/contract.md"
  run_st "$tmp/d3" "$tmp/d3docs"
  st_check "docs 7일: SLA-OVER72" "$(st_has SLA-OVER72 && echo 0 || echo 1)"

  # 12) docs: no clause at all
  mk_clean_root "$tmp/d4"
  mkdir -p "$tmp/d4docs"
  printf '이 계약서는 물품 공급에 관한 내용만 담고 있다.\n' > "$tmp/d4docs/contract.md"
  run_st "$tmp/d4" "$tmp/d4docs"
  st_check "docs no clause: SLA-NOCLAUSE" "$(st_has SLA-NOCLAUSE && echo 0 || echo 1)"

  # 13) bad docs path -> exit 2
  mk_clean_root "$tmp/d5"
  run_st "$tmp/d5" "$tmp/nope-does-not-exist"
  st_check "bad docs path: exit 2" "$([ "$ST_RC" -eq 2 ] && echo 0 || echo 1)"

  # 14) json shape
  run_st "$tmp/clean"
  st_check "json has summary keys" "$(printf '%s' "$ST_OUT" | grep -q '"summary":{"high":' && echo 0 || echo 1)"
  st_check "json has version" "$(printf '%s' "$ST_OUT" | grep -q '"version":"'"$SCRIPT_VERSION"'"' && echo 0 || echo 1)"

  printf 'self-test: %s/%s passed\n' "$ST_PASS" "$ST_TOTAL"
  if [ "$ST_PASS" -ne "$ST_TOTAL" ]; then exit 1; fi
  exit 0
}

# ---------------------------------------------------------------- main
main() {
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --root) [ "$#" -ge 2 ] || { echo "error: --root needs a path" >&2; exit 2; }; OPT_ROOT="$2"; shift 2 ;;
      --docs-dir) [ "$#" -ge 2 ] || { echo "error: --docs-dir needs a path" >&2; exit 2; }; OPT_DOCS="$2"; shift 2 ;;
      --days) [ "$#" -ge 2 ] || { echo "error: --days needs a number" >&2; exit 2; }; OPT_DAYS="$2"; shift 2 ;;
      --json) MODE_JSON=1; shift ;;
      --quiet) MODE_QUIET=1; shift ;;
      --self-test) MODE_SELFTEST=1; shift ;;
      -h|--help) sed -n '2,40p' "$0"; exit 0 ;;
      *) echo "error: unknown option: $1" >&2; exit 2 ;;
    esac
  done

  if [ "$MODE_SELFTEST" -eq 1 ]; then
    self_test
  fi

  if [ ! -d "$OPT_ROOT" ]; then
    echo "error: not a directory: $OPT_ROOT" >&2
    exit 2
  fi
  case "$OPT_DAYS" in ''|*[!0-9]*) echo "error: --days must be a number" >&2; exit 2 ;; esac

  check_host "$OPT_ROOT"
  if [ -n "$OPT_DOCS" ]; then
    check_docs "$OPT_DOCS"
  fi
  print_report
  exit "$EXIT_CODE"
}

main "$@"
