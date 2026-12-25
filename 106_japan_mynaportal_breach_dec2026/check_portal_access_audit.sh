#!/usr/bin/env bash
# check_portal_access_audit.sh — public portal access-log audit (2026-12-25 Japan Digital Agency MynaPortal incident)
#
# Read-only. Reads one access log (nginx combined / common format) and, optionally, an nginx config
# snippet. Makes NO network calls, changes NO files, writes NO files.
#
# What it checks (mapped to the 2026-12-25 MynaPortal 電子申請システム / 法人設立等ワンストップサービス incident)
#   A. 비정상 조회 (access anomaly)
#       PORTAL-ERR-BURST     >= 8 responses with 5xx in one minute (the "複数のエラー" signal Digital Agency detected on 12-19)
#       PORTAL-404-SCAN      one client IP hit >= 20 distinct 404 paths (path enumeration)
#       PORTAL-RATE-ABUSE    one client IP >= 120 requests/min, or >= 40 requests/min to apply/lookup/search/export paths
#   B. 세션 (session)
#       PORTAL-SESSION-URL   session token in the URL query (jsessionid / phpsessid / sessionid / session / sid)
#       PORTAL-SESSION-REUSE the same session token seen from >= 3 distinct client IPs
#   C. 민감필드 마스킹 (PII masking in logs)
#       PORTAL-PII-MYNA      a 12-digit My Number-like number in the log (4-4-4 with optional space/hyphen also matched)
#       PORTAL-PII-RRN       a Korean RRN-like number (6 digits - 7 digits) in the log
#       PORTAL-PII-ACCOUNT   an account-number-like number next to account / 계좌 / 口座
#   D. 설정 (optional, --nginx-conf)
#       PORTAL-CONF-NO-RATE  the config has no limit_req / limit_conn directive
#       PORTAL-CONF-LOG-BODY the config logs $request_body, $args, $arg_*, $http_cookie or $http_authorization
#
# Exit codes: 0 = no finding, 1 = finding (WARN/HIGH), 2 = cannot determine (no readable log, no parseable line, bad option)
#
# Usage
#   bash check_portal_access_audit.sh --log /var/log/nginx/access.log
#   bash check_portal_access_audit.sh --log access.log --nginx-conf /etc/nginx/conf.d/portal.conf --json
#   bash check_portal_access_audit.sh --log access.log --quiet
#   bash check_portal_access_audit.sh --self-test
#
# References (verified 2026-12-25 KST)
#   デジタル庁 2026-12-25 報道発表 https://www.digital.go.jp/press/20261225_01
#   デジタル庁 FAQ            https://www.digital.go.jp/press/20261225_01/FAQ

set -u

SCRIPT_VERSION="1.0.0"
ERR_BURST_THRESHOLD=8
SCAN_404_THRESHOLD=20
RATE_TOTAL_THRESHOLD=120
RATE_TARGET_THRESHOLD=40
SESS_REUSE_IPS=3

MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0

OPT_LOG=""
OPT_CONF=""

FINDINGS=()
EXIT_CODE=0
LINES_TOTAL=0
LINES_PARSED=0
LINES_BAD=0
MINUTES_SEEN=0
IPS_SEEN=0
TARGET=""

# ---------------------------------------------------------------- helpers
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/\\t/g' | tr -d '\r' | tr '\n' ' '
}

add_finding() { # id severity title detail
  local f="$1|$2|$3|$4" e
  for e in "${FINDINGS[@]:-}"; do [ "$e" = "$f" ] && return 0; done
  FINDINGS+=("$f")
  case "$2" in
    HIGH|WARN) if [ "$EXIT_CODE" -lt 1 ]; then EXIT_CODE=1; fi ;;
    INFO) : ;;
  esac
}

has_finding() { # id
  local f
  for f in "${FINDINGS[@]:-}"; do
    case "$f" in "$1|"*) return 0 ;; esac
  done
  return 1
}

die_usage() {
  echo "usage: $0 [--log FILE] [--nginx-conf FILE] [--json] [--quiet] [--self-test] [--help]" >&2
  exit 2
}

# ---------------------------------------------------------------- access log analysis (single awk pass)
# Emits TSV rows:
#   META  <lines_total> <lines_parsed> <lines_bad> <minutes> <ips>
#   ERR   <minute> <count> <sample_ip>
#   SCAN  <ip> <distinct_404_paths>
#   RATE  <ip> <minute> <count> <target_count> <sample_path>
#   SURL  <token> <count> <sample_path>
#   SREUSE <token> <distinct_ips>
analyze_log() { # file
  awk \
    -v err_th="$ERR_BURST_THRESHOLD" \
    -v scan_th="$SCAN_404_THRESHOLD" \
    -v rate_th="$RATE_TOTAL_THRESHOLD" \
    -v rtgt_th="$RATE_TARGET_THRESHOLD" \
    -v reuse_th="$SESS_REUSE_IPS" \
    '
    function is_session_name(nm) {
      return (nm == "jsessionid" || nm == "phpsessid" || nm == "sessionid" || nm == "session" || nm == "sid")
    }
    function note_session(val, ip, path,   key) {
      if (val == "") return
      key = val SUBSEP ip
      sid_ip[key] = 1
      if (!(val in sid_seen)) { sid_seen[val] = 1; sid_sample[val] = path }
    }
    function parse_query(q, ip, path,   parts, n, i, kv, nm, val) {
      # q is the part after "?" (without the "?")
      n = split(q, parts, /[&;]/)
      for (i = 1; i <= n; i++) {
        if (parts[i] == "") continue
        nm = parts[i]; val = ""
        if (index(parts[i], "=") > 0) {
          nm = substr(parts[i], 1, index(parts[i], "=") - 1)
          val = substr(parts[i], index(parts[i], "=") + 1)
        }
        nm = tolower(nm)
        val = tolower(val)
        if (is_session_name(nm)) {
          surl_cnt[val]++
          if (!(val in surl_sample)) surl_sample[val] = path
          note_session(val, ip, path)
        }
      }
    }
    {
      total++
      line = $0
      # nginx combined: <ip> <ident> <user> [<time_local>] "<request>" <status> <bytes> "<ref>" "<ua>"
      p1 = index(line, "["); p2 = index(line, "]")
      if (p1 < 2 || p2 <= p1) { bad++; next }
      q1 = index(substr(line, p2 + 1), "\"")
      if (q1 < 1) { bad++; next }
      rest = substr(line, p2 + 1)
      rest2 = substr(rest, q1 + 1)
      q2 = index(rest2, "\"")
      if (q2 < 1) { bad++; next }
      req = substr(rest2, 1, q2 - 1)
      after = substr(rest2, q2 + 1)
      sub(/^ +/, "", after)
      nf = split(after, af, / +/)
      if (nf < 1) { bad++; next }
      status = af[1] + 0
      if (status < 100 || status > 599) { bad++; next }
      ip = $1
      ts = substr(line, p1 + 1, p2 - p1 - 1)
      if (length(ts) < 17) { bad++; next }
      minute = substr(ts, 1, 17)      # dd/Mon/yyyy:HH:MM
      parsed++
      minset[minute] = 1
      ipset[ip] = 1

      # request line: METHOD path HTTP/x.y
      rn = split(req, rq, / +/)
      rawpath = (rn >= 2 ? rq[2] : req)
      path = rawpath
      query = ""
      qi = index(rawpath, "?")
      if (qi > 0) { path = substr(rawpath, 1, qi - 1); query = substr(rawpath, qi + 1) }

      if (status >= 500) {
        ek = minute
        err_cnt[ek]++
        if (!(ek in err_ip)) err_ip[ek] = ip
      }
      rk = ip SUBSEP minute
      req_cnt[rk]++
      if (!(rk in req_sample)) req_sample[rk] = path
      if (path ~ /(^|\/)(apply|search|lookup|mypage|export|api)(\/|$)/) {
        tgt_cnt[rk]++
        if (!(rk in tgt_sample)) tgt_sample[rk] = path
      }
      if (status == 404) {
        p404[ip SUBSEP path] = 1
      }
      if (query != "") parse_query(query, ip, path)

      # tokens in the path itself — path parameters such as ;jsessionid=<value>
      tmp = path
      while (match(tmp, /[?&; ](jsessionid|phpsessid|sessionid|session|sid)=[A-Za-z0-9._-]+/)) {
        tok = substr(tmp, RSTART, RLENGTH)
        sub(/^[?&; ]/, "", tok)
        nm = tolower(substr(tok, 1, index(tok, "=") - 1))
        val = tolower(substr(tok, index(tok, "=") + 1))
        if (is_session_name(nm) && val != "" && val !~ /^[0-9]+$/) {
          surl_cnt[val]++
          if (!(val in surl_sample)) surl_sample[val] = path
          note_session(val, ip, path)
        }
        tmp = substr(tmp, RSTART + RLENGTH)
      }
    }
    END {
      # ERR bursts
      for (k in err_cnt) {
        if (err_cnt[k] >= err_th) printf "ERR\t%s\t%d\t%s\n", k, err_cnt[k], err_ip[k]
      }
      # distinct 404 per IP
      for (k in p404) {
        split(k, a, SUBSEP)
        p404cnt[a[1]]++
      }
      for (ip in p404cnt) {
        if (p404cnt[ip] >= scan_th) printf "SCAN\t%s\t%d\n", ip, p404cnt[ip]
      }
      # rate
      for (rk in req_cnt) {
        split(rk, a, SUBSEP)
        if (req_cnt[rk] >= rate_th) printf "RATE\t%s\t%s\t%d\t%d\t%s\n", a[1], a[2], req_cnt[rk], tgt_cnt[rk] + 0, req_sample[rk]
        else if (tgt_cnt[rk] >= rtgt_th) printf "RATE\t%s\t%s\t%d\t%d\t%s\n", a[1], a[2], req_cnt[rk], tgt_cnt[rk] + 0, tgt_sample[rk]
      }
      # session in URL
      for (v in surl_cnt) printf "SURL\t%s\t%d\t%s\n", v, surl_cnt[v], surl_sample[v]
      # session reuse across IPs
      for (k in sid_ip) {
        split(k, a, SUBSEP)
        sipc[a[1]]++
      }
      for (v in sipc) {
        if (sipc[v] >= reuse_th) printf "SREUSE\t%s\t%d\n", v, sipc[v]
      }
      printf "META\t%d\t%d\t%d\t%d\t%d\n", total, parsed, bad, length(minset), length(ipset)
    }
    ' "$1"
}

# ---------------------------------------------------------------- PII masking scan (grep)
scan_pii() { # file
  local myna rrn acct
  myna=$(grep -Ec '(^|[^0-9])[0-9]{4}([ -]?[0-9]{4}){2}([^0-9]|$)' "$1" 2>/dev/null || true)
  rrn=$(grep -Ec '(^|[^0-9])[0-9]{6}-[0-9]{7}([^0-9]|$)' "$1" 2>/dev/null || true)
  acct=$(grep -Eic '(account|계좌|口座)[^0-9]{0,24}[0-9][0-9-]{5,18}[0-9]' "$1" 2>/dev/null || true)
  printf '%s\t%s\t%s\n' "${myna:-0}" "${rrn:-0}" "${acct:-0}"
}

first_match() { # file pattern
  local s
  s=$(grep -Eim1 "$2" "$1" 2>/dev/null | cut -c1-170 || true)
  printf '%s' "$s"
}

# ---------------------------------------------------------------- config checks
check_conf() { # file
  local conf="$1" txt
  txt=$(cat "$conf" 2>/dev/null) || return 1
  if ! printf '%s' "$txt" | grep -Eq 'limit_req|limit_conn'; then
    add_finding "PORTAL-CONF-NO-RATE" "WARN" "nginx 설정에 호출량 제한이 없어요" \
      "limit_req / limit_conn 지시자가 없음 — 공개 신청·조회 경로에 rate limit·connection limit를 지정하세요"
  fi
  if printf '%s' "$txt" | grep -Eq '\$(request_body|args|arg_[A-Za-z_]+|http_cookie|http_authorization)' ; then
    add_finding "PORTAL-CONF-LOG-BODY" "WARN" "nginx 로그 형식에 요청 본문·인증 헤더·쿠키가 포함돼요" \
      "log_format에 \$request_body / \$args / \$arg_* / \$http_cookie / \$http_authorization 사용 — 마이넘버·계좌번호가 로그에 남을 수 있음"
  fi
  return 0
}

# ---------------------------------------------------------------- main analysis
run_audit() { # logfile [conffile]
  local log="$1" conf="${2:-}"
  local -a out
  local line tag a b c d e f
  local meta_total=0 meta_parsed=0 meta_bad=0 meta_minutes=0 meta_ips=0
  local myna=0 rrn=0 acct=0

  LINES_TOTAL=0; LINES_PARSED=0; LINES_BAD=0; MINUTES_SEEN=0; IPS_SEEN=0

  if [ ! -r "$log" ]; then
    add_finding "PORTAL-NO-LOG" "WARN" "접근 로그를 읽을 수 없어요" "로그 파일을 열 수 없음: $log (--log FILE 경로 확인)"
    EXIT_CODE=2
    return 2
  fi

  local raw
  raw=$(analyze_log "$log" 2>/dev/null) || { EXIT_CODE=2; return 2; }

  while IFS=$'\t' read -r tag a b c d e f; do
    [ -z "${tag:-}" ] && continue
    case "$tag" in
      META)
        meta_total="$a"; meta_parsed="$b"; meta_bad="$c"; meta_minutes="$d"; meta_ips="$e"
        ;;
      ERR)
        add_finding "PORTAL-ERR-BURST" "WARN" "1분 안에 5xx 응답이 폭주했어요" \
          "$a 분에 5xx ${b}건 (기준 ${ERR_BURST_THRESHOLD}건) · 첫 IP $c — 12-19 디지털청이 탐지한 '복수의 오류' 신호와 같은 패턴"
        ;;
      SCAN)
        add_finding "PORTAL-404-SCAN" "WARN" "한 IP가 없는 경로를 대량으로 열거했어요" \
          "$a 가 서로 다른 404 경로 ${b}개 (기준 ${SCAN_404_THRESHOLD}개) — 등록되지 않은 경로·파일 추측 탐색"
        ;;
      RATE)
        if [ "$d" -ge "$RATE_TARGET_THRESHOLD" ] 2>/dev/null; then
          add_finding "PORTAL-RATE-ABUSE" "WARN" "신청·조회 경로 호출량이 비정상적으로 많아요" \
            "$a 가 $b 분에 총 ${c}건, 그중 신청·조회 경로 ${d}건 (기준 분당 ${RATE_TARGET_THRESHOLD}건) · 예: $e"
        else
          add_finding "PORTAL-RATE-ABUSE" "WARN" "한 IP의 분당 호출량이 비정상적으로 많아요" \
            "$a 가 $b 분에 ${c}건 (기준 분당 ${RATE_TOTAL_THRESHOLD}건) · 예: $e"
        fi
        ;;
      SURL)
        add_finding "PORTAL-SESSION-URL" "WARN" "세션 토큰이 URL에 붙어 있어요" \
          "토큰 ${a:0:12}… 가 쿼리스트링에 ${b}건 · 예: $c — Referer·로그·브라우저 기록으로 세션이 샐 수 있음"
        ;;
      SREUSE)
        add_finding "PORTAL-SESSION-REUSE" "WARN" "같은 세션 토큰이 여러 IP에서 쓰였어요" \
          "토큰 ${a:0:12}… 가 서로 다른 IP ${b}곳에서 조회됨 (기준 ${SESS_REUSE_IPS}곳) — 세션 탈취·공유 의심"
        ;;
    esac
  done <<< "$raw"

  LINES_TOTAL="$meta_total"; LINES_PARSED="$meta_parsed"; LINES_BAD="$meta_bad"
  MINUTES_SEEN="$meta_minutes"; IPS_SEEN="$meta_ips"

  if [ "$meta_parsed" -eq 0 ] 2>/dev/null; then
    add_finding "PORTAL-UNPARSEABLE" "WARN" "로그에서 해석할 수 있는 줄이 없어요" \
      "총 ${meta_total}줄을 nginx combined 형식으로 해석하지 못함 — 형식 확인 필요"
    EXIT_CODE=2
    return 2
  fi

  # PII masking scan via grep (GNU grep -E interval expressions)
  local pii
  pii=$(scan_pii "$log")
  IFS=$'\t' read -r myna rrn acct <<< "$pii"
  [ -z "${myna:-}" ] && myna=0
  [ -z "${rrn:-}" ] && rrn=0
  [ -z "${acct:-}" ] && acct=0

  if [ "$myna" -gt 0 ] 2>/dev/null; then
    add_finding "PORTAL-PII-MYNA" "HIGH" "로그에 마스킹하지 않은 마이넘버(12자리)가 보여요" \
      "${myna}줄에서 12자리 번호 발견 · 예: $(first_match "$log" '(^|[^0-9])[0-9]{4}([ -]?[0-9]{4}){2}([^0-9]|$)')"
  fi
  if [ "$rrn" -gt 0 ] 2>/dev/null; then
    add_finding "PORTAL-PII-RRN" "HIGH" "로그에 마스킹하지 않은 주민등록번호 형태가 보여요" \
      "${rrn}줄에서 6-7자리 번호 발견 · 예: $(first_match "$log" '(^|[^0-9])[0-9]{6}-[0-9]{7}([^0-9]|$)')"
  fi
  if [ "$acct" -gt 0 ] 2>/dev/null; then
    add_finding "PORTAL-PII-ACCOUNT" "WARN" "로그에 마스킹하지 않은 계좌번호 형태가 보여요" \
      "${acct}줄에서 account/계좌/口座 옆 번호 발견 · 예: $(first_match "$log" '(account|계좌|口座)[^0-9]{0,24}[0-9][0-9-]{5,18}[0-9]')"
  fi

  if [ -n "$conf" ]; then
    if [ ! -r "$conf" ]; then
      add_finding "PORTAL-CONF-UNREADABLE" "WARN" "nginx 설정을 읽을 수 없어요" "파일을 열 수 없음: $conf"
      EXIT_CODE=2
      return 2
    fi
    check_conf "$conf" || { EXIT_CODE=2; return 2; }
  fi

  if [ "$EXIT_CODE" -eq 0 ] && has_finding "PORTAL-UNPARSEABLE"; then EXIT_CODE=2; fi
  return "$EXIT_CODE"
}

# ---------------------------------------------------------------- output
print_human() {
  local f id sev title detail
  echo "portal access audit — check_portal_access_audit.sh v${SCRIPT_VERSION}"
  echo "log: ${TARGET:-$OPT_LOG}"
  echo "lines: total=${LINES_TOTAL} parsed=${LINES_PARSED} bad=${LINES_BAD} | minutes=${MINUTES_SEEN} | ips=${IPS_SEEN}"
  if [ "${#FINDINGS[@]}" -eq 0 ]; then
    echo "findings: none"
  else
    echo "findings: ${#FINDINGS[@]}"
    for f in "${FINDINGS[@]}"; do
      IFS='|' read -r id sev title detail <<< "$f"
      printf '  [%s] %s — %s\n        %s\n' "$sev" "$id" "$title" "$detail"
    done
  fi
  case "$EXIT_CODE" in
    0) echo "RESULT: ok (exit 0)" ;;
    1) echo "RESULT: action needed (exit 1)" ;;
    *) echo "RESULT: cannot determine (exit 2)" ;;
  esac
}

print_json() {
  local f id sev title detail first=1
  printf '{'
  printf '"script":"check_portal_access_audit.sh","version":"%s",' "$SCRIPT_VERSION"
  printf '"generated":"%s",' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  printf '"log":"%s","lines_total":%s,"lines_parsed":%s,"lines_bad":%s,"minutes":%s,"ips":%s,' \
    "$(json_escape "${TARGET:-$OPT_LOG}")" "$LINES_TOTAL" "$LINES_PARSED" "$LINES_BAD" "$MINUTES_SEEN" "$IPS_SEEN"
  printf '"findings":['
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    IFS='|' read -r id sev title detail <<< "$f"
    [ "$first" -eq 0 ] && printf ','
    first=0
    printf '{"id":"%s","severity":"%s","title":"%s","detail":"%s"}' \
      "$id" "$sev" "$(json_escape "$title")" "$(json_escape "$detail")"
  done
  printf '],'
  case "$EXIT_CODE" in
    0) printf '"status":"ok","exit_code":0' ;;
    1) printf '"status":"action","exit_code":1' ;;
    *) printf '"status":"undetermined","exit_code":2' ;;
  esac
  printf '}\n'
}

print_quiet() {
  local f id sev title detail
  for f in "${FINDINGS[@]:-}"; do
    [ -z "$f" ] && continue
    IFS='|' read -r id sev title detail <<< "$f"
    printf '%s %s %s\n' "$sev" "$id" "$title"
  done
}

# ---------------------------------------------------------------- self-test
selftest() {
  local self="$0"
  local tmp pass=0 fail=0 checks=0
  tmp=$(mktemp -d "${TMPDIR:-/tmp}/portal_audit_selftest.XXXXXX") || { echo "mktemp failed"; return 2; }
  trap 'rm -rf "$tmp"' RETURN

  _ck() { # rc desc
    checks=$((checks + 1))
    if [ "$1" -eq 0 ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "  FAIL: $2"; fi
  }
  _has() { printf '%s' "$1" | grep -q "$2"; }

  # ---------- normal log: 6 requests over 2 minutes, one 404, 200/304 ----------
  {
    echo '203.0.113.10 - - [25/Dec/2026:14:00:01 +0900] "GET /mynaportal/apply/top HTTP/1.1" 200 5120 "-" "Mozilla/5.0"'
    echo '203.0.113.10 - - [25/Dec/2026:14:00:05 +0900] "GET /mynaportal/static/app.js HTTP/1.1" 304 0 "-" "Mozilla/5.0"'
    echo '203.0.113.11 - - [25/Dec/2026:14:00:09 +0900] "GET /mynaportal/help HTTP/1.1" 404 190 "-" "Mozilla/5.0"'
    echo '203.0.113.12 - - [25/Dec/2026:14:01:02 +0900] "GET /mynaportal/apply/step1 HTTP/1.1" 200 6100 "-" "Mozilla/5.0"'
    echo '203.0.113.12 - - [25/Dec/2026:14:01:11 +0900] "POST /mynaportal/apply/confirm HTTP/1.1" 303 0 "-" "Mozilla/5.0"'
    echo '203.0.113.13 - - [25/Dec/2026:14:01:45 +0900] "GET /mynaportal/ HTTP/1.1" 200 9000 "-" "Mozilla/5.0"'
  } > "$tmp/normal.log"

  local out rc
  out=$(bash "$self" --log "$tmp/normal.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 0 ] && echo 0 || echo 1) "normal log should exit 0 (got $rc: $out)"
  _ck $(_has "$out" "findings: none" && echo 0 || echo 1) "normal log should report findings: none"
  _ck $(_has "$out" "parsed=6" && echo 0 || echo 1) "normal log parsed=6"

  out=$(bash "$self" --log "$tmp/normal.log" --json 2>&1); rc=$?
  _ck $([ "$rc" -eq 0 ] && echo 0 || echo 1) "normal log --json exit 0"
  _ck $(_has "$out" '"status":"ok"' && echo 0 || echo 1) "normal json status ok"
  _ck $(_has "$out" '"lines_parsed":6' && echo 0 || echo 1) "normal json lines_parsed 6"
  _ck $(_has "$out" '"findings":\[\]' && echo 0 || echo 1) "normal json empty findings"

  # ---------- err burst: 8 x 502 in 14:03 ----------
  {
    for i in 1 2 3 4 5 6 7 8; do
      echo "203.0.113.20 - - [25/Dec/2026:14:03:0${i} +0900] \"GET /mynaportal/apply/step2 HTTP/1.1\" 502 157 \"-\" \"Mozilla/5.0\""
    done
    echo '203.0.113.21 - - [25/Dec/2026:14:03:30 +0900] "GET /mynaportal/ HTTP/1.1" 200 9000 "-" "Mozilla/5.0"'
  } > "$tmp/errburst.log"
  out=$(bash "$self" --log "$tmp/errburst.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "err burst exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-ERR-BURST" && echo 0 || echo 1) "err burst finding present"
  _ck $(_has "$out" "5xx 8건" && echo 0 || echo 1) "err burst count 8 in detail"

  # 7 x 500 should stay below threshold
  {
    for i in 1 2 3 4 5 6 7; do
      echo "203.0.113.22 - - [25/Dec/2026:14:04:0${i} +0900] \"GET /mynaportal/ HTTP/1.1\" 500 0 \"-\" \"Mozilla/5.0\""
    done
    echo '203.0.113.22 - - [25/Dec/2026:14:05:01 +0900] "GET /mynaportal/ HTTP/1.1" 200 10 "-" "Mozilla/5.0"'
  } > "$tmp/errburst7.log"
  out=$(bash "$self" --log "$tmp/errburst7.log" --quiet 2>&1); rc=$?
  _ck $([ "$rc" -eq 0 ] && echo 0 || echo 1) "7 x 500 is below threshold → exit 0 (got $rc: $out)"

  # ---------- 404 scan: 20 distinct paths from one IP ----------
  : > "$tmp/scan.log"
  for i in $(seq 1 20); do
    echo "203.0.113.30 - - [25/Dec/2026:14:06:$(printf '%02d' $i) +0900] \"GET /mynaportal/wp-admin/x${i}.php HTTP/1.1\" 404 153 \"-\" \"Mozilla/5.0\"" >> "$tmp/scan.log"
  done
  echo '203.0.113.30 - - [25/Dec/2026:14:06:59 +0900] "GET /mynaportal/ HTTP/1.1" 200 9000 "-" "Mozilla/5.0"' >> "$tmp/scan.log"
  out=$(bash "$self" --log "$tmp/scan.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "404 scan exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-404-SCAN" && echo 0 || echo 1) "404 scan finding present"
  _ck $(_has "$out" "404 경로 20개" && echo 0 || echo 1) "404 scan count 20"

  # 19 distinct paths stays below threshold
  : > "$tmp/scan19.log"
  for i in $(seq 1 19); do
    echo "203.0.113.31 - - [25/Dec/2026:14:06:$(printf '%02d' $i) +0900] \"GET /mynaportal/n${i}.html HTTP/1.1\" 404 153 \"-\" \"Mozilla/5.0\"" >> "$tmp/scan19.log"
  done
  echo '203.0.113.31 - - [25/Dec/2026:14:06:59 +0900] "GET /mynaportal/ HTTP/1.1" 200 9000 "-" "Mozilla/5.0"' >> "$tmp/scan19.log"
  out=$(bash "$self" --log "$tmp/scan19.log" --quiet 2>&1); rc=$?
  _ck $([ "$rc" -eq 0 ] && echo 0 || echo 1) "19 distinct 404 below threshold → exit 0 (got $rc: $out)"

  # ---------- rate abuse: 120 requests/min from one IP (targeted path) ----------
  : > "$tmp/rate.log"
  for i in $(seq 1 120); do
    echo "203.0.113.40 - - [25/Dec/2026:14:07:$(printf '%02d' $((i % 60))) +0900] \"GET /mynaportal/lookup/result?id=${i} HTTP/1.1\" 200 512 \"-\" \"Mozilla/5.0\"" >> "$tmp/rate.log"
  done
  out=$(bash "$self" --log "$tmp/rate.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "rate abuse exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-RATE-ABUSE" && echo 0 || echo 1) "rate abuse finding present"
  _ck $(_has "$out" "120건" && echo 0 || echo 1) "rate abuse count 120"

  # targeted path threshold: 40 /apply calls in one minute (total < 120)
  : > "$tmp/tgt.log"
  for i in $(seq 1 40); do
    echo "203.0.113.41 - - [25/Dec/2026:14:08:$(printf '%02d' $((i % 60))) +0900] \"POST /mynaportal/apply/submit HTTP/1.1\" 200 64 \"-\" \"Mozilla/5.0\"" >> "$tmp/tgt.log"
  done
  out=$(bash "$self" --log "$tmp/tgt.log" --json 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "targeted 40/min exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-RATE-ABUSE" && echo 0 || echo 1) "targeted 40/min finding present"

  # 119 requests below threshold -> 0
  : > "$tmp/rate119.log"
  for i in $(seq 1 119); do
    echo "203.0.113.42 - - [25/Dec/2026:14:09:$(printf '%02d' $((i % 60))) +0900] \"GET /mynaportal/info HTTP/1.1\" 200 512 \"-\" \"Mozilla/5.0\"" >> "$tmp/rate119.log"
  done
  out=$(bash "$self" --log "$tmp/rate119.log" --quiet 2>&1); rc=$?
  _ck $([ "$rc" -eq 0 ] && echo 0 || echo 1) "119 requests below threshold → exit 0 (got $rc: $out)"

  # ---------- session in URL ----------
  echo '203.0.113.50 - - [25/Dec/2026:14:10:01 +0900] "GET /mynaportal/apply/step1;jsessionid=AB12CD34EF HTTP/1.1" 200 300 "-" "Mozilla/5.0"' > "$tmp/surl2.log"
  echo '203.0.113.50 - - [25/Dec/2026:14:10:05 +0900] "GET /mynaportal/apply?session=AB12CD34EF HTTP/1.1" 200 300 "-" "Mozilla/5.0"' > "$tmp/surl.log"
  out=$(bash "$self" --log "$tmp/surl.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "session in URL exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-SESSION-URL" && echo 0 || echo 1) "session in URL finding present"
  out=$(bash "$self" --log "$tmp/surl2.log" --quiet 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) ";jsessionid path parameter exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-SESSION-URL" && echo 0 || echo 1) ";jsessionid finding present"

  # ---------- session reuse across 3 IPs ----------
  cat > "$tmp/reuse.log" <<'EOT'
203.0.113.51 - - [25/Dec/2026:14:11:01 +0900] "GET /mynaportal/mypage?sid=REUSE12345 HTTP/1.1" 200 300 "-" "Mozilla/5.0"
203.0.113.52 - - [25/Dec/2026:14:11:05 +0900] "GET /mynaportal/mypage?sid=REUSE12345 HTTP/1.1" 200 300 "-" "Mozilla/5.0"
203.0.113.53 - - [25/Dec/2026:14:11:09 +0900] "GET /mynaportal/mypage?sid=REUSE12345 HTTP/1.1" 200 300 "-" "Mozilla/5.0"
EOT
  out=$(bash "$self" --log "$tmp/reuse.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "session reuse exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-SESSION-REUSE" && echo 0 || echo 1) "session reuse finding present"
  _ck $(_has "$out" "IP 3곳" && echo 0 || echo 1) "session reuse IP count 3"

  # same session from 2 IPs only -> reuse rule not flagged (URL token rule still applies)
  head -2 "$tmp/reuse.log" > "$tmp/reuse2.log"
  out=$(bash "$self" --log "$tmp/reuse2.log" --quiet 2>&1); rc=$?
  _ck $(_has "$out" "PORTAL-SESSION-REUSE" && echo 1 || echo 0) "session reuse from 2 IPs is not flagged"
  _ck $(_has "$out" "PORTAL-SESSION-URL" && echo 0 || echo 1) "2-IP session still flagged by URL token rule"

  # ---------- PII masking ----------
  echo '203.0.113.60 - - [25/Dec/2026:14:12:01 +0900] "POST /mynaportal/apply?mynumber=123456789012 HTTP/1.1" 200 64 "-" "Mozilla/5.0"' > "$tmp/pii_myna.log"
  out=$(bash "$self" --log "$tmp/pii_myna.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "unmasked My Number exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-PII-MYNA" && echo 0 || echo 1) "unmasked My Number finding present"
  _ck $(_has "$out" "HIGH" && echo 0 || echo 1) "unmasked My Number severity HIGH"

  echo '203.0.113.61 - - [25/Dec/2026:14:12:05 +0900] "POST /mynaportal/apply?mynumber=1234-5678-9012 HTTP/1.1" 200 64 "-" "Mozilla/5.0"' > "$tmp/pii_myna_h.log"
  out=$(bash "$self" --log "$tmp/pii_myna_h.log" --quiet 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "hyphenated My Number also caught (got $rc)"
  _ck $(_has "$out" "PORTAL-PII-MYNA" && echo 0 || echo 1) "hyphenated My Number finding present"

  echo '203.0.113.62 - - [25/Dec/2026:14:12:09 +0900] "POST /mynaportal/apply?rrn=900101-1234567 HTTP/1.1" 200 64 "-" "Mozilla/5.0"' > "$tmp/pii_rrn.log"
  out=$(bash "$self" --log "$tmp/pii_rrn.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "unmasked RRN exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-PII-RRN" && echo 0 || echo 1) "unmasked RRN finding present"

  echo '203.0.113.63 - - [25/Dec/2026:14:12:11 +0900] "POST /mynaportal/apply?account=110-123-456789 HTTP/1.1" 200 64 "-" "Mozilla/5.0"' > "$tmp/pii_acct.log"
  out=$(bash "$self" --log "$tmp/pii_acct.log" --json 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "unmasked account exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-PII-ACCOUNT" && echo 0 || echo 1) "unmasked account finding present"

  # masked lines should not trigger PII
  {
    echo '203.0.113.64 - - [25/Dec/2026:14:12:15 +0900] "POST /mynaportal/apply?mynumber=****-****-9012&account=***-***-456789 HTTP/1.1" 200 64 "-" "Mozilla/5.0"'
  } > "$tmp/masked.log"
  out=$(bash "$self" --log "$tmp/masked.log" --quiet 2>&1); rc=$?
  _ck $([ "$rc" -eq 0 ] && echo 0 || echo 1) "masked PII stays clean (got $rc: $out)"

  # timestamps and byte counts must not trigger PII
  out=$(bash "$self" --log "$tmp/normal.log" --quiet 2>&1); rc=$?
  _ck $([ "$rc" -eq 0 ] && echo 0 || echo 1) "normal log timestamps do not trigger PII (got $rc: $out)"

  # ---------- nginx conf ----------
  printf 'server {\n  listen 443 ssl;\n  location /mynaportal/ { proxy_pass http://app; }\n}\n' > "$tmp/portal_no_rate.conf"
  out=$(bash "$self" --log "$tmp/normal.log" --nginx-conf "$tmp/portal_no_rate.conf" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "conf without rate limit exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-CONF-NO-RATE" && echo 0 || echo 1) "conf without rate limit finding present"

  printf 'limit_req_zone $binary_remote_addr zone=portal:10m rate=10r/s;\nserver {\n  location /mynaportal/ { limit_req zone=portal burst=20 nodelay; limit_conn portal 10; }\n}\n' > "$tmp/portal_ok.conf"
  out=$(bash "$self" --log "$tmp/normal.log" --nginx-conf "$tmp/portal_ok.conf" --quiet 2>&1); rc=$?
  _ck $([ "$rc" -eq 0 ] && echo 0 || echo 1) "conf with limit_req/limit_conn clean (got $rc: $out)"

  printf 'log_format portal "$remote_addr "$request" $status $request_body";\nserver { limit_req zone=portal; }\n' > "$tmp/portal_logbody.conf"
  out=$(bash "$self" --log "$tmp/normal.log" --nginx-conf "$tmp/portal_logbody.conf" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "conf logging request_body exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-CONF-LOG-BODY" && echo 0 || echo 1) "conf logging request_body finding present"

  # ---------- unreadable / unparseable / bad args ----------
  out=$(bash "$self" --log "$tmp/does_not_exist.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 2 ] && echo 0 || echo 1) "missing log exit 2 (got $rc)"
  _ck $(_has "$out" "PORTAL-NO-LOG" && echo 0 || echo 1) "missing log finding present"

  echo "this is not an access log line" > "$tmp/garbage.log"
  echo "another garbage line" >> "$tmp/garbage.log"
  out=$(bash "$self" --log "$tmp/garbage.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 2 ] && echo 0 || echo 1) "unparseable log exit 2 (got $rc)"
  _ck $(_has "$out" "PORTAL-UNPARSEABLE" && echo 0 || echo 1) "unparseable finding present"

  out=$(bash "$self" --bogus-option 2>&1); rc=$?
  _ck $([ "$rc" -eq 2 ] && echo 0 || echo 1) "unknown option exit 2 (got $rc)"

  # ---------- mixed log: one bad line among good ones still parses ----------
  { cat "$tmp/normal.log"; echo "broken line here"; } > "$tmp/mixed.log"
  out=$(bash "$self" --log "$tmp/mixed.log" --json 2>&1); rc=$?
  _ck $([ "$rc" -eq 0 ] && echo 0 || echo 1) "mixed log (1 bad line) still exit 0 (got $rc: $out)"
  _ck $(_has "$out" '"lines_bad":1' && echo 0 || echo 1) "mixed log reports lines_bad 1"
  _ck $(_has "$out" '"lines_parsed":6' && echo 0 || echo 1) "mixed log reports lines_parsed 6"

  # ---------- quiet output on finding ----------
  out=$(bash "$self" --log "$tmp/errburst.log" --quiet 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "quiet finding exit 1"
  _ck $(_has "$out" "WARN PORTAL-ERR-BURST" && echo 0 || echo 1) "quiet prints severity id title"

  # ---------- combined findings: all 3 axes at once ----------
  {
    for i in 1 2 3 4 5 6 7 8; do
      echo "203.0.113.70 - - [25/Dec/2026:14:13:0${i} +0900] \"GET /mynaportal/apply?mynumber=123456789012&session=AAA111222 HTTP/1.1\" 503 100 \"-\" \"Mozilla/5.0\""
    done
  } > "$tmp/all3.log"
  out=$(bash "$self" --log "$tmp/all3.log" 2>&1); rc=$?
  _ck $([ "$rc" -eq 1 ] && echo 0 || echo 1) "combined log exit 1 (got $rc)"
  _ck $(_has "$out" "PORTAL-ERR-BURST" && echo 0 || echo 1) "combined: err burst"
  _ck $(_has "$out" "PORTAL-SESSION-URL" && echo 0 || echo 1) "combined: session url"
  _ck $(_has "$out" "PORTAL-PII-MYNA" && echo 0 || echo 1) "combined: myna pii"

  # high/critical presence in combined json
  out=$(bash "$self" --log "$tmp/all3.log" --json 2>&1); rc=$?
  _ck $(_has "$out" '"status":"action"' && echo 0 || echo 1) "combined json status action"
  _ck $(_has "$out" '"severity":"HIGH"' && echo 0 || echo 1) "combined json HIGH severity"

  rm -rf "$tmp"
  trap - RETURN
  echo "SELFTEST: ${pass} passed, ${fail} failed (${checks} checks)"
  [ "$fail" -eq 0 ]
}

# ---------------------------------------------------------------- main
main() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --log) [ $# -ge 2 ] || die_usage; OPT_LOG="$2"; shift 2 ;;
      --nginx-conf) [ $# -ge 2 ] || die_usage; OPT_CONF="$2"; shift 2 ;;
      --json) MODE_JSON=1; shift ;;
      --quiet) MODE_QUIET=1; shift ;;
      --self-test) MODE_SELFTEST=1; shift ;;
      --help|-h) sed -n '2,36p' "$0" 2>/dev/null || echo "usage: $0 [--log FILE] [--nginx-conf FILE] [--json] [--quiet] [--self-test]"; exit 0 ;;
      *) die_usage ;;
    esac
  done

  if [ "$MODE_SELFTEST" -eq 1 ]; then selftest; exit $?; fi

  if [ -z "$OPT_LOG" ]; then
    if [ -r /var/log/nginx/access.log ]; then
      OPT_LOG="/var/log/nginx/access.log"
    else
      echo "no access log: pass --log FILE (or --self-test)" >&2
      exit 2
    fi
  fi
  TARGET="$OPT_LOG"

  run_audit "$OPT_LOG" "$OPT_CONF"
  local rc=$?

  if [ "$MODE_JSON" -eq 1 ]; then
    print_json
  elif [ "$MODE_QUIET" -eq 1 ]; then
    print_quiet
  else
    print_human
  fi
  exit "$rc"
}

main "$@"
