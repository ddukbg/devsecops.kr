#!/usr/bin/env bash
# check_powershell_cve.sh — Microsoft PowerShell 취약점 로컬 점검 (읽기 전용)
#
# 2026-12-27 115편 「마이크로소프트 파워쉘 취약점 — 지금 확인할 버전은 따로」
# 참고용 읽기 전용 점검 스크립트. 로컬에 설치된 PowerShell 7 바이너리와 Windows
# 빌드 번호만 읽고, 네트워크 호출·도구 설치·파일 수정을 하지 않는다.
#
# Checks
#   A. PowerShell 7 (pwsh) 버전 — CVE-2026-142658 (RCE) · 142659 (EoP) · 141674 (우회)
#       PWSH-VULN-142658      HIGH  7.6.x < 7.6.11 또는 7.7.x < 7.7.1 (12/8 고정 버전 미만)
#       PWSH-OK               INFO  7.6.11+ · 7.7.1+ (영향 버전 아님)
#       PWSH-OTHER-BRANCH     INFO  7.4·7.5 등 — 이번 CVE 영향 버전 목록에 없음
#       PWSH-VERSION-UNKNOWN  INFO  pwsh 파일은 찾았지만 버전을 읽지 못함 (--no-exec 등)
#   B. Windows PowerShell 5.1 — CVE-2026-125567 · 125558 (힙 버퍼 오버플로) / 83578 (10월)
#       WINPS-VULN-83578      HIGH  Windows 빌드가 10월 13일 고정 빌드 미만 (UI:N · 9.8)
#       WINPS-VULN-125567     HIGH  Windows 빌드가 12월 8일 고정 빌드 미만 (UI:R · 8.8)
#       WINPS-HOTPATCH-RANGE  INFO  hotpatch 적용으로 보이는 빌드 — 확인 필요
#       WINPS-SERVER-RANGE    INFO  26100 빌드: 클라이언트는 수정, Server 2025는 34029 필요
#       WINPS-OK              INFO  빌드가 12월 고정 빌드 이상
#       WINPS-UNKNOWN         INFO  Windows 빌드를 읽지 못함 (WSL cmd.exe 없음 / --win-build 없음)
#   C. 확인 방법 안내
#       --print-kb            KB 표(12월 누적 업데이트 · 10월 누적 업데이트)를 출력
#
# Exit codes: 0 = HIGH 없음, 1 = HIGH 발견, 2 = 잘못된 옵션 / 없는 경로 / 잘못된 빌드
#
# Usage
#   bash check_powershell_cve.sh
#   bash check_powershell_cve.sh --root ~ --json
#   bash check_powershell_cve.sh --win-build 10.0.26100.10000
#   bash check_powershell_cve.sh --print-kb
#   bash check_powershell_cve.sh --self-test
#
# References (확인 2026-12-27 KST)
#   MSRC CVE-2026-142658 https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-142658
#   MSRC CVE-2026-125567 https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125567
#   MSRC CVE-2026-125558 https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-125558
#   MSRC CVE-2026-83578  https://msrc.microsoft.com/update-guide/vulnerability/CVE-2026-83578
#   PowerShell Advisory  https://github.com/PowerShell/Announcements/blob/main/pwsh/2026/12/CVE-2026-142658.md
#   NVD                  https://nvd.nist.gov/vuln/detail/CVE-2026-142658 (NVD 9.8 · CNA 8.8)
#   CISA KEV 2026.12.23  https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json (4개 CVE 미등재)

set -u

SCRIPT_VERSION="1.0.0"

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
MODE_PRINT_KB=0
NO_EXEC=0
NO_PATH=0
NO_WIN=0
OPT_ROOT="."
OPT_WIN_BUILD=""

FINDINGS=()   # "ID|SEVERITY|ITEM|DETAIL"
EXIT_CODE=0
CHECKED=0

# ---------------------------------------------------------------- helpers
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | tr -d '\r' | tr '\n' ' '
}

add_finding() { # id severity item detail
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

# 버전 비교: ver_lt "7.6.10" "7.6.11" → 0 이면 왼쪽이 작음
ver_lt() { # a b
  local IFS=.
  local a=($1) b=($2) i x y
  for i in 0 1 2; do
    x=${a[$i]:-0}; y=${b[$i]:-0}
    if [ "$x" -lt "$y" ] 2>/dev/null; then return 0; fi
    if [ "$x" -gt "$y" ] 2>/dev/null; then return 1; fi
  done
  return 1
}

parse_ver() { # 문자열에서 x.y.z 만 뽑는다
  printf '%s' "$1" | grep -Eo '[0-9]+\.[0-9]+\.[0-9]+(\.[0-9]+)?' | head -1
}

# ---------------------------------------------------------------- A. PowerShell 7
check_pwsh_ver() { # path version
  local p="$1" v="$2" maj min pat
  CHECKED=$((CHECKED + 1))
  if [ -z "$v" ]; then
    add_finding "PWSH-VERSION-UNKNOWN" "INFO" "$p" "pwsh 파일은 찾았지만 버전을 읽지 못했습니다 (수동: pwsh -v)"
    return 0
  fi
  maj=$(printf '%s' "$v" | cut -d. -f1)
  min=$(printf '%s' "$v" | cut -d. -f2)
  pat=$(printf '%s' "$v" | cut -d. -f3)
  if [ "$maj" = "7" ] && [ "$min" = "6" ] && [ "$pat" -lt 11 ] 2>/dev/null; then
    add_finding "PWSH-VULN-142658" "HIGH" "$p" "PowerShell $v — 7.6.11 이상으로 업데이트 (CVE-2026-142658 · 142659 · 141674)"
  elif [ "$maj" = "7" ] && [ "$min" = "7" ] && [ "$pat" -lt 1 ] 2>/dev/null; then
    add_finding "PWSH-VULN-142658" "HIGH" "$p" "PowerShell $v — 7.7.1 이상으로 업데이트 (CVE-2026-142658 · 142659 · 141674)"
  elif [ "$maj" = "7" ] && [ "$min" -le 5 ] 2>/dev/null; then
    add_finding "PWSH-OTHER-BRANCH" "INFO" "$p" "PowerShell $v — 이번 CVE 영향 버전 목록(7.6·7.7)에 없음 · 지원 상태 확인"
  else
    add_finding "PWSH-OK" "INFO" "$p" "PowerShell $v — 영향 버전 아님 (7.6.11+ · 7.7.1+)"
  fi
}

pwsh_version_of() { # path → stdout version
  local p="$1" out
  [ "$NO_EXEC" -eq 1 ] && return 0
  if command -v timeout >/dev/null 2>&1; then
    out=$(timeout 10 "$p" -NoProfile -NonInteractive -NoLogo -Command '$PSVersionTable.PSVersion.ToString()' 2>/dev/null | tr -d '\r')
  else
    out=$("$p" -NoProfile -NonInteractive -NoLogo -Command '$PSVersionTable.PSVersion.ToString()' 2>/dev/null | tr -d '\r')
  fi
  out=$(parse_ver "$out")
  if [ -z "$out" ]; then
    if command -v timeout >/dev/null 2>&1; then
      out=$(timeout 10 "$p" --version 2>/dev/null | tr -d '\r')
    else
      out=$("$p" --version 2>/dev/null | tr -d '\r')
    fi
    out=$(parse_ver "$out")
  fi
  printf '%s' "$out"
}

find_pwsh() { # → newline 목록
  local root="$1" d base
  if [ "$NO_PATH" -eq 0 ] && command -v pwsh >/dev/null 2>&1; then
    command -v pwsh
  fi
  for d in "$root/usr/bin/pwsh" "$root/usr/local/bin/pwsh" "$root/bin/pwsh" \
           "$root/snap/bin/pwsh" "$root/Program Files/PowerShell/7/pwsh.exe" \
           "$root/Program Files (x86)/PowerShell/7/pwsh.exe"; do
    [ -f "$d" ] && printf '%s\n' "$d"
  done
  [ -d "$root/opt/microsoft/powershell" ] && \
    find "$root/opt/microsoft/powershell" -maxdepth 3 -type f -name 'pwsh' 2>/dev/null
  [ -d "$root/Program Files/PowerShell" ] && \
    find "$root/Program Files/PowerShell" -maxdepth 2 -type f -name 'pwsh.exe' 2>/dev/null
  return 0
}

# ---------------------------------------------------------------- B. Windows PowerShell
# OS 빌드 → 12월 8일 고정 빌드 (CVE-2026-125567 · 125558). "client server hotpatch"
KB_DEC_LOOKUP="14393:9782:9782:0 17763:9623:9623:0 19044:7940:7940:0 19045:7940:7940:0 20348:6016:6016:0 26100:10248:34029:10185 26200:10248:10248:10185 26300:10248:10248:10185 28000:3779:3779:0"
KB_DEC_TEXT="14393:KB5134786 17763:KB5134640 19044:KB5134642 19045:KB5134642 20348:KB5133464 26100:KB5135566 26200:KB5135566 26300:KB5135566 28000:KB5135564"
# OS 빌드 → 10월 13일 고정 빌드 (CVE-2026-83578)
KB_OCT_LOOKUP="9200:26434:26434:0 9600:23470:23470:0 14393:9612:9612:0 17763:9376:9376:0 19044:7807:7807:0 19045:7807:7807:0 20348:5761:5761:0 22631:7652:7652:0 26100:9711:33650:0 26200:9711:9711:0 26300:9711:9711:0 28000:3231:3231:0"
KB_OCT_TEXT="14393:KB5126868 17763:KB5126651 19044:KB5126657 19045:KB5126657 20348:KB5126655 22631:KB5126653 26100:KB5127648 26200:KB5127648 26300:KB5127648 28000:KB5127646"

lookup_row() { # "table" build → "client server hotpatch"
  local e
  for e in $1; do
    [ "${e%%:*}" = "$2" ] && printf '%s' "$e" && return 0
  done
  return 1
}

lookup_text() { # "text-table" build → KBxxxx
  local e
  for e in $1; do
    [ "${e%%:*}" = "$2" ] && printf '%s' "${e#*:}" && return 0
  done
  return 1
}

detect_win_build() {
  if [ -n "$OPT_WIN_BUILD" ]; then printf '%s' "$OPT_WIN_BUILD"; return 0; fi
  [ "$NO_WIN" -eq 1 ] && return 1
  if command -v cmd.exe >/dev/null 2>&1; then
    local out
    if command -v timeout >/dev/null 2>&1; then
      out=$(timeout 10 cmd.exe /c ver 2>/dev/null | tr -d '\r')
    else
      out=$(cmd.exe /c ver 2>/dev/null | tr -d '\r')
    fi
    local v
    v=$(printf '%s' "$out" | grep -Eo '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' | head -1)
    [ -n "$v" ] && printf '%s' "$v" && return 0
  fi
  return 1
}

check_win_build() { # build (4 parts)
  local b="$1" base rev row_dec c_dec s_dec h_dec row_oct c_oct s_oct
  local kb_dec kb_oct minfix
  CHECKED=$((CHECKED + 1))
  base=$(printf '%s' "$b" | cut -d. -f3)
  rev=$(printf '%s' "$b" | cut -d. -f4)

  if ! row_oct=$(lookup_row "$KB_OCT_LOOKUP" "$base"); then
    add_finding "WINPS-UNKNOWN" "INFO" "Windows $b" "이 스크립트 표에 없는 빌드 — Windows 업데이트에서 설치된 KB를 직접 확인하세요 (--print-kb)"
    return 0
  fi
  row_dec=$(lookup_row "$KB_DEC_LOOKUP" "$base" || true)
  c_oct=$(printf '%s' "$row_oct" | cut -d: -f2); s_oct=$(printf '%s' "$row_oct" | cut -d: -f3)
  kb_oct=$(lookup_text "$KB_OCT_TEXT" "$base" || true)

  if [ -n "$row_dec" ]; then
    c_dec=$(printf '%s' "$row_dec" | cut -d: -f2); s_dec=$(printf '%s' "$row_dec" | cut -d: -f3); h_dec=$(printf '%s' "$row_dec" | cut -d: -f4)
    kb_dec=$(lookup_text "$KB_DEC_TEXT" "$base" || true)
  else
    c_dec=""; s_dec=""; h_dec="0"; kb_dec=""
  fi

  # 10월(83578)보다 낮으면 10월·12월 모두 미적용
  if [ "$rev" -lt "$c_oct" ] 2>/dev/null; then
    add_finding "WINPS-VULN-83578" "HIGH" "Windows $b" "10월 고정 빌드 10.0.$base.$c_oct 미만 — 10월 누적 업데이트 $kb_oct 필요 (CVE-2026-83578 · 9.8 · UI:N)"
    return 0
  fi

  if [ -z "$row_dec" ]; then
    # 12월 고정 빌드 목록에 없는 빌드 (예: Windows 11 23H2 22631) — 10월은 통과
    add_finding "WINPS-OTHER-BRANCH" "INFO" "Windows $b" "12월 고정 빌드 목록(125567·125558)에 없는 빌드 — 지원 종료 여부와 보안 업데이트를 직접 확인하세요"
    return 0
  fi

  # 빌드 26100: 클라이언트(10248)와 Server 2025(34029) 고정 빌드가 다르다
  if [ "$base" = "26100" ]; then
    if [ "$rev" -lt "$h_dec" ] 2>/dev/null; then
      add_finding "WINPS-VULN-125567" "HIGH" "Windows $b" "12월 고정 빌드 10.0.26100.10248 미만 — KB5135566 (Server 2025: KB5134635 · 34029) 필요"
    elif [ "$rev" -lt "$c_dec" ] 2>/dev/null; then
      add_finding "WINPS-HOTPATCH-RANGE" "INFO" "Windows $b" "hotpatch KB5135659(10185) 적용으로 보이는 빌드 — 누적 업데이트 KB5135566/5134635 적용 여부를 확인하세요"
    elif [ "$rev" -lt "$s_dec" ] 2>/dev/null; then
      if [ "$rev" -ge 33917 ] 2>/dev/null; then
        add_finding "WINPS-HOTPATCH-RANGE" "INFO" "Windows $b" "Server 2025 hotpatch KB5134633(33917) 적용으로 보이는 빌드 — 확인 필요"
      else
        add_finding "WINPS-SERVER-RANGE" "INFO" "Windows $b" "Windows 11 24H2·25H2·26H2는 수정(10248) · Server 2025는 10.0.26100.34029 (KB5134635) 이상 필요"
      fi
    else
      add_finding "WINPS-OK" "INFO" "Windows $b" "12월 고정 빌드 이상 — 영향 버전 아님"
    fi
    return 0
  fi

  if [ "$rev" -lt "$c_dec" ] 2>/dev/null; then
    add_finding "WINPS-VULN-125567" "HIGH" "Windows $b" "12월 고정 빌드 10.0.$base.$c_dec 미만 — $kb_dec 필요 (CVE-2026-125567 · 125558 · 8.8 · UI:R)"
  else
    add_finding "WINPS-OK" "INFO" "Windows $b" "12월 고정 빌드 이상 — 영향 버전 아님"
  fi
}

# ---------------------------------------------------------------- output
print_kb_table() {
  cat <<'EOF'
Windows PowerShell 5.1 — 누적 업데이트 KB (MSRC affected products, 2026-12-27 확인)
  2026-12-08  CVE-2026-125567 · CVE-2026-125558 (힙 버퍼 오버플로, 8.8, UI:R)
    Windows 11 24H2 · 25H2 · 26H2   KB5135566   10.0.26100.10248 / 10.0.26200.10248 / 10.0.26300.10248
      (hotpatch)                     KB5135659   10.0.26100.10185 / 10.0.26200.10185 / 10.0.26300.10185
    Windows 11 26H1                 KB5135564   10.0.28000.3779
    Windows Server 2025             KB5134635   10.0.26100.34029   (hotpatch KB5134633 · 33917)
    Windows Server 2022             KB5133464   10.0.20348.6016
    Windows 10 21H2 · 22H2          KB5134642   10.0.19044.7940 / 10.0.19045.7940
    Windows 10 1809 · Server 2019   KB5134640   10.0.17763.9623
    Windows 10 1607 · Server 2016   KB5134786   10.0.14393.9782
  2026-10-13  CVE-2026-83578 (정수 언더플로, 9.8, UI:N)
    Windows 11 24H2 · 25H2 · 26H2   KB5127648   10.0.26100.9711 / 26200.9711 / 26300.9711
    Windows 11 26H1                 KB5127646   10.0.28000.3231
    Windows 11 23H2                 KB5126653   10.0.22631.7652
    Windows Server 2025             KB5126646   10.0.26100.33650
    Windows Server 2022             KB5126655   10.0.20348.5761
    Windows 10 21H2 · 22H2          KB5126657   10.0.19044.7807 / 10.0.19045.7807
    Windows 10 1809 · Server 2019   KB5126651   10.0.17763.9376
    Windows 10 1607 · Server 2016   KB5126868   10.0.14393.9612
    Windows Server 2012 R2          KB5126836   6.3.9600.23470
    Windows Server 2012             KB5126835   6.2.9200.26434

PowerShell 7 (pwsh) — CVE-2026-142658 (RCE, MS 8.8 / NVD 9.8, UI:R) · 142659 (EoP) · 141674 (우회)
    7.6.x  →  7.6.11 이상   (GitHub PowerShell/PowerShell v7.6.11, 2026-12-08)
    7.7.x  →  7.7.1 이상    (GitHub PowerShell/PowerShell v7.7.1, 2026-12-08)
  확인: pwsh -v   /   $PSVersionTable.PSVersion

Windows에서 직접 확인:
  pwsh -v
  $PSVersionTable.PSVersion
  Get-HotFix -Id KB5135566
  winver
EOF
}

print_report() {
  local f id sev item detail
  if [ "$MODE_JSON" -eq 1 ]; then
    printf '{"script":"check_powershell_cve.sh","version":"%s","checked":%s,"findings":[' "$SCRIPT_VERSION" "$CHECKED"
    local first=1
    for f in "${FINDINGS[@]:-}"; do
      [ -z "$f" ] && continue
      IFS='|' read -r id sev item detail <<< "$f"
      if [ "$first" -eq 1 ]; then first=0; else printf ','; fi
      printf '{"id":"%s","severity":"%s","item":"%s","detail":"%s"}' \
        "$(json_escape "$id")" "$(json_escape "$sev")" "$(json_escape "$item")" "$(json_escape "$detail")"
    done
    printf '],"summary":{"high":%s,"warn":%s,"info":%s}}\n' \
      "$(count_sev HIGH)" "$(count_sev WARN)" "$(count_sev INFO)"
    return 0
  fi
  if [ "$MODE_QUIET" -eq 1 ]; then return 0; fi
  printf 'check_powershell_cve.sh v%s — checked %s item(s)\n' "$SCRIPT_VERSION" "$CHECKED"
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    IFS='|' read -r id sev item detail <<< "$f"
    printf '[%-4s] %-24s %s — %s\n' "$sev" "$id" "$item" "$detail"
  done
  printf 'summary: HIGH %s · WARN %s · INFO %s\n' "$(count_sev HIGH)" "$(count_sev WARN)" "$(count_sev INFO)"
  if [ "$EXIT_CODE" -eq 0 ]; then
    printf 'result: no HIGH finding\n'
  else
    printf 'result: HIGH finding present (exit 1)\n'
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

make_pwsh_stub() { # path version
  local p="$1" v="$2"
  mkdir -p "$(dirname "$p")"
  cat > "$p" <<EOF
#!/usr/bin/env bash
# self-test stub
if [ "\$1" = "--version" ]; then echo "PowerShell $v"; exit 0; fi
echo "$v"
EOF
  chmod +x "$p"
}

run_st_json() { # args...
  ST_OUT=$("${BASH:-bash}" "$SELF" --no-path --no-win --json "$@" 2>/dev/null)
  ST_RC=$?
}

st_has() { printf '%s' "$ST_OUT" | grep -q "\"id\":\"$1\""; }
st_not() { if printf '%s' "$ST_OUT" | grep -q "\"id\":\"$1\""; then return 1; fi; return 0; }

self_test() {
  SELF="$0"
  local tmp rc out
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' RETURN

  # 1) 빈 디렉터리 — Windows 빌드 미확인(INFO)만, exit 0
  mkdir -p "$tmp/empty"
  run_st_json --root "$tmp/empty"
  st_check "empty: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"
  st_check "empty: WINPS-UNKNOWN" "$(st_has WINPS-UNKNOWN && echo 0 || echo 1)"
  st_check "empty: no PWSH finding" "$(st_not PWSH-VULN-142658 && echo 0 || echo 1)"

  # 2) pwsh 7.6.10 → HIGH
  make_pwsh_stub "$tmp/pwsh7610/usr/bin/pwsh" "7.6.10"
  run_st_json --root "$tmp/pwsh7610"
  st_check "7.6.10: exit 1" "$([ "$ST_RC" -eq 1 ] && echo 0 || echo 1)"
  st_check "7.6.10: PWSH-VULN-142658" "$(st_has PWSH-VULN-142658 && echo 0 || echo 1)"

  # 3) pwsh 7.6.11 → OK
  make_pwsh_stub "$tmp/pwsh7611/usr/bin/pwsh" "7.6.11"
  run_st_json --root "$tmp/pwsh7611"
  st_check "7.6.11: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"
  st_check "7.6.11: PWSH-OK" "$(st_has PWSH-OK && echo 0 || echo 1)"

  # 4) pwsh 7.7.0 → HIGH
  make_pwsh_stub "$tmp/pwsh770/usr/bin/pwsh" "7.7.0"
  run_st_json --root "$tmp/pwsh770"
  st_check "7.7.0: PWSH-VULN-142658" "$(st_has PWSH-VULN-142658 && echo 0 || echo 1)"

  # 5) pwsh 7.7.1 → OK
  make_pwsh_stub "$tmp/pwsh771/usr/bin/pwsh" "7.7.1"
  run_st_json --root "$tmp/pwsh771"
  st_check "7.7.1: PWSH-OK" "$(st_has PWSH-OK && echo 0 || echo 1)"
  st_check "7.7.1: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"

  # 6) pwsh 7.5.4 → 이번 CVE 영향 목록 아님 (INFO, exit 0)
  make_pwsh_stub "$tmp/pwsh754/usr/bin/pwsh" "7.5.4"
  run_st_json --root "$tmp/pwsh754"
  st_check "7.5.4: PWSH-OTHER-BRANCH" "$(st_has PWSH-OTHER-BRANCH && echo 0 || echo 1)"
  st_check "7.5.4: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"

  # 7) /opt/microsoft/powershell/7/pwsh 경로 탐지
  make_pwsh_stub "$tmp/optroot/opt/microsoft/powershell/7/pwsh" "7.6.3"
  run_st_json --root "$tmp/optroot"
  st_check "opt path: PWSH-VULN-142658" "$(st_has PWSH-VULN-142658 && echo 0 || echo 1)"

  # 8) --no-exec → 버전 미확인 INFO
  out=$("${BASH:-bash}" "$SELF" --no-path --no-win --no-exec --root "$tmp/pwsh7610" --json 2>/dev/null)
  if printf '%s' "$out" | grep -q '"id":"PWSH-VERSION-UNKNOWN"' && ! printf '%s' "$out" | grep -q '"id":"PWSH-VULN-142658"'; then
    st_check "--no-exec: PWSH-VERSION-UNKNOWN only" 0
  else
    st_check "--no-exec: PWSH-VERSION-UNKNOWN only" 1
  fi

  # 9) Windows 빌드: 26100.10000 → 12월 미적용 HIGH (10월은 통과)
  run_st_json --root "$tmp/empty" --win-build 10.0.26100.10000
  st_check "26100.10000: WINPS-VULN-125567" "$(st_has WINPS-VULN-125567 && echo 0 || echo 1)"
  st_check "26100.10000: not 83578" "$(st_not WINPS-VULN-83578 && echo 0 || echo 1)"

  # 10) 26100.9000 → 10월·12월 모두 미적용 → 83578 HIGH
  run_st_json --root "$tmp/empty" --win-build 10.0.26100.9000
  st_check "26100.9000: WINPS-VULN-83578" "$(st_has WINPS-VULN-83578 && echo 0 || echo 1)"

  # 11) 26100.10185 (hotpatch) → INFO, exit 0
  run_st_json --root "$tmp/empty" --win-build 10.0.26100.10185
  st_check "26100.10185: WINPS-HOTPATCH-RANGE" "$(st_has WINPS-HOTPATCH-RANGE && echo 0 || echo 1)"
  st_check "26100.10185: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"

  # 12) 26100.10248 → 클라이언트 수정, Server 2025 범위 INFO
  run_st_json --root "$tmp/empty" --win-build 10.0.26100.10248
  st_check "26100.10248: WINPS-SERVER-RANGE" "$(st_has WINPS-SERVER-RANGE && echo 0 || echo 1)"
  st_check "26100.10248: exit 0" "$([ "$ST_RC" -eq 0 ] && echo 0 || echo 1)"

  # 13) 26100.34029 → OK
  run_st_json --root "$tmp/empty" --win-build 10.0.26100.34029
  st_check "26100.34029: WINPS-OK" "$(st_has WINPS-OK && echo 0 || echo 1)"

  # 14) 19045.7900 → 12월만 미적용 HIGH (10월은 통과)
  run_st_json --root "$tmp/empty" --win-build 10.0.19045.7900
  st_check "19045.7900: WINPS-VULN-125567" "$(st_has WINPS-VULN-125567 && echo 0 || echo 1)"
  st_check "19045.7900: not 83578" "$(st_not WINPS-VULN-83578 && echo 0 || echo 1)"

  # 15) 19045.7807 → OK
  run_st_json --root "$tmp/empty" --win-build 10.0.19045.7940
  st_check "19045.7940: WINPS-OK" "$(st_has WINPS-OK && echo 0 || echo 1)"

  # 16) 22631.7652 → 10월 통과, 12월 목록 없음 → OTHER-BRANCH INFO
  run_st_json --root "$tmp/empty" --win-build 10.0.22631.7652
  st_check "22631.7652: WINPS-OTHER-BRANCH" "$(st_has WINPS-OTHER-BRANCH && echo 0 || echo 1)"

  # 17) 28000.3779 → OK
  run_st_json --root "$tmp/empty" --win-build 10.0.28000.3779
  st_check "28000.3779: WINPS-OK" "$(st_has WINPS-OK && echo 0 || echo 1)"

  # 18) 20348.6016 → OK / 20348.6000 → HIGH
  run_st_json --root "$tmp/empty" --win-build 10.0.20348.6016
  st_check "20348.6016: WINPS-OK" "$(st_has WINPS-OK && echo 0 || echo 1)"
  run_st_json --root "$tmp/empty" --win-build 10.0.20348.6000
  st_check "20348.6000: WINPS-VULN-125567" "$(st_has WINPS-VULN-125567 && echo 0 || echo 1)"

  # 19) 14393.9612 → 10월 통과·12월 미적용 HIGH
  run_st_json --root "$tmp/empty" --win-build 10.0.14393.9612
  st_check "14393.9612: WINPS-VULN-125567" "$(st_has WINPS-VULN-125567 && echo 0 || echo 1)"

  # 20) json 유효성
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

  # 23) 잘못된 --win-build → exit 2
  "${BASH:-bash}" "$SELF" --root "$tmp/empty" --win-build abc >/dev/null 2>&1; rc=$?
  st_check "bad win-build: exit 2" "$([ "$rc" -eq 2 ] && echo 0 || echo 1)"

  # 24) --quiet 무출력, exit 유지
  out=$("${BASH:-bash}" "$SELF" --no-path --no-win --root "$tmp/pwsh7610" --quiet 2>/dev/null); rc=$?
  st_check "quiet: no output" "$([ -z "$out" ] && echo 0 || echo 1)"
  st_check "quiet: exit 1 preserved" "$([ "$rc" -eq 1 ] && echo 0 || echo 1)"

  # 25) 사람용 텍스트 출력
  out=$("${BASH:-bash}" "$SELF" --no-path --no-win --root "$tmp/pwsh7610" 2>/dev/null)
  if printf '%s' "$out" | grep -q 'summary: HIGH' && printf '%s' "$out" | grep -q 'checked'; then
    st_check "text: summary line" 0
  else
    st_check "text: summary line" 1
  fi

  # 26) --print-kb
  out=$("${BASH:-bash}" "$SELF" --print-kb 2>/dev/null); rc=$?
  if printf '%s' "$out" | grep -q 'KB5135566' && printf '%s' "$out" | grep -q 'KB5127648' && [ "$rc" -eq 0 ]; then
    st_check "--print-kb: table shown" 0
  else
    st_check "--print-kb: table shown" 1
  fi

  # 27) PATH 의 pwsh 탐지 (stub 디렉터리를 PATH 앞에)
  mkdir -p "$tmp/pathbin"; make_pwsh_stub "$tmp/pathbin/pwsh" "7.6.9"
  out=$(PATH="$tmp/pathbin:$PATH" "${BASH:-bash}" "$SELF" --no-win --root "$tmp/empty" --json 2>/dev/null)
  if printf '%s' "$out" | grep -q '"id":"PWSH-VULN-142658"'; then
    st_check "PATH: pwsh detected" 0
  else
    st_check "PATH: pwsh detected" 1
  fi

  # 28) 검사 건수 (pwsh 1 + win build 1)
  run_st_json --root "$tmp/pwsh7610" --win-build 10.0.26100.34029
  if printf '%s' "$ST_OUT" | grep -q '"checked":2'; then st_check "checked count" 0; else st_check "checked count" 1; fi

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
    --win-build) [ $# -ge 2 ] || { echo "error: --win-build needs a version like 10.0.26100.10248" >&2; exit 2; }
            OPT_WIN_BUILD="$2"; shift 2 ;;
    --json) MODE_JSON=1; shift ;;
    --quiet) MODE_QUIET=1; shift ;;
    --print-kb) MODE_PRINT_KB=1; shift ;;
    --no-exec) NO_EXEC=1; shift ;;
    --no-path) NO_PATH=1; shift ;;
    --no-win) NO_WIN=1; shift ;;
    --self-test) MODE_SELFTEST=1; shift ;;
    -h|--help) sed -n '2,46p' "$0"; exit 0 ;;
    *) echo "error: unknown option: $1 (try --help)" >&2; exit 2 ;;
  esac
done

if [ "$MODE_SELFTEST" -eq 1 ]; then
  self_test
  exit $?
fi

if [ "$MODE_PRINT_KB" -eq 1 ]; then
  print_kb_table
  exit 0
fi

if [ ! -d "$OPT_ROOT" ]; then
  echo "error: not a directory: $OPT_ROOT" >&2
  exit 2
fi

if [ -n "$OPT_WIN_BUILD" ]; then
  if ! printf '%s' "$OPT_WIN_BUILD" | grep -Eq '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$'; then
    echo "error: --win-build must look like 10.0.26100.10248" >&2
    exit 2
  fi
fi

# A. PowerShell 7
SEEN=""
while IFS= read -r p; do
  [ -z "$p" ] && continue
  real=$(readlink -f "$p" 2>/dev/null || printf '%s' "$p")
  case " $SEEN " in *" $real "*) continue ;; esac
  SEEN="$SEEN $real"
  v=$(pwsh_version_of "$p")
  check_pwsh_ver "$p" "$v"
done < <(find_pwsh "$OPT_ROOT")

# B. Windows PowerShell (OS 빌드)
if wb=$(detect_win_build); then
  check_win_build "$wb"
else
  CHECKED=$((CHECKED + 1))
  add_finding "WINPS-UNKNOWN" "INFO" "Windows build" "Windows 빌드를 읽지 못했습니다 — Windows에서 Get-HotFix -Id KB5135566 · winver 로 직접 확인 (--win-build 로 지정 가능)"
fi

if [ "${#FINDINGS[@]}" -eq 0 ]; then
  :
fi

print_report
exit "$EXIT_CODE"
