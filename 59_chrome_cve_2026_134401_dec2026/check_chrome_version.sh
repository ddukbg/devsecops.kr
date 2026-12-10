#!/usr/bin/env bash
# check_chrome_version.sh
# CVE-2026-134401 (Chrome Variations 입력 검증 · 샌드박스 밖 코드 실행) 대응
# 설치된 Chrome 계열 바이너리 버전을 읽어 패치 기준과 비교한다. 읽기 전용.
#   - 브라우저를 실행해 페이지를 열지 않는다. 설정을 바꾸지 않는다. 파일을 만들지 않는다.
#   - --self-test 는 시스템을 건드리지 않고 판정 로직만 12케이스로 확인한다.
#
# 사용법
#   bash check_chrome_version.sh [--browser PATH[,PATH...]] [--version-string VERSION] [--csv]
#   bash check_chrome_version.sh --self-test
#
# 종료 코드: 0 = 전부 패치됨, 1 = 확인 필요(취약/채널 확인), 2 = 사용법 오류/판정 불가

set -u
LC_ALL=C

FIXED_STABLE="158.0.8127.88"
FIXED_EXTENDED="156.0.8078.114"

BROWSERS=""
VSTR=""
CSV=0
SELF_TEST=0
FINDINGS=0

usage() {
  sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --browser) BROWSERS="${BROWSERS}${BROWSERS:+,}${2:-}"; shift 2 ;;
    --version-string) VSTR="${2:-}"; shift 2 ;;
    --csv) CSV=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

# ---------- version helpers ----------
norm_ver() { # "Google Chrome 158.0.8127.88" -> 158.0.8127.88 / 3-part padded
  printf '%s' "$1" | grep -oE '[0-9]+\.[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1 |
    awk -F. '{printf "%s.%s.%s.%s\n", $1, $2, $3, ($4==""?"0":$4)}'
}

ver_cmp() { # a b -> -1 / 0 / 1
  awk -v a="$1" -v b="$2" 'BEGIN{
    n=split(a,x,"."); m=split(b,y,".");
    for(i=1;i<=4;i++){
      xi=(i<=n? x[i]+0 : 0); yi=(i<=m? y[i]+0 : 0);
      if(xi>yi){print 1; exit} if(xi<yi){print -1; exit}
    }
    print 0
  }'
}

# verdict_for VERSION -> sets V_CODE (OK|VULN|WARN|UNKNOWN) and V_MSG
verdict_for() {
  local raw="$1" v
  v="$(norm_ver "$raw")"
  if [ -z "$v" ]; then
    V_CODE="UNKNOWN"
    V_MSG="버전 문자열에서 숫자를 찾지 못했습니다"
    return
  fi
  V_VER="$v"
  if [ "$(ver_cmp "$v" "$FIXED_STABLE")" -ge 0 ]; then
    V_CODE="OK"
    V_MSG="패치 버전 이상 (기준 $FIXED_STABLE)"
  elif [ "$(ver_cmp "$v" "158.0.0.0")" -lt 0 ] && [ "$(ver_cmp "$v" "$FIXED_EXTENDED")" -ge 0 ]; then
    # 156~157 계열: Extended Stable(기업 채널)이면 이미 패치, Stable이면 취약
    V_CODE="WARN"
    V_MSG="Extended Stable 기준($FIXED_EXTENDED) 충족 · Stable 채널이면 취약"
  else
    V_CODE="VULN"
    V_MSG="취약 ($FIXED_STABLE 미만)"
  fi
}

family_of() { # path or label -> chrome|chromium-family
  local s
  s="$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')"
  case "$s" in
    *"google chrome"*|*google-chrome*|*"/chrome"*|*chrome.exe*) echo "chrome" ;;
    *) echo "other" ;;
  esac
}

report() { # code label version msg
  if [ "$CSV" -eq 1 ]; then
    printf '%s,%s,%s,%s\n' "$1" "$2" "$3" "$4"
  else
    printf '[%-7s] %-28s %-16s %s\n' "$1" "$2" "${3:--}" "$4"
  fi
}

# ---------- self test ----------
self_test() {
  local pass=0 fail=0 rc=0
  t() { # input expected
    verdict_for "$1"
    if [ "$V_CODE" = "$2" ]; then
      pass=$((pass + 1))
    else
      fail=$((fail + 1)); rc=1
      printf 'FAIL  %-28s expected %-7s got %-7s (%s)\n' "'$1'" "$2" "$V_CODE" "${V_MSG:-}"
    fi
  }
  t "158.0.8127.88" "OK"
  t "158.0.8127.89" "OK"
  t "158.0.8127.107" "OK"
  t "159.0.8154.33" "OK"
  t "Google Chrome 158.0.8127.88" "OK"
  t "158.0.8127.86" "VULN"
  t "158.0.8127.8" "VULN"
  t "156.0.8078.113" "VULN"
  t "150.0.7871.100" "VULN"
  t "156.0.8078.114" "WARN"
  t "" "UNKNOWN"
  t "not-a-version" "UNKNOWN"

  printf '\nself-test: %d passed, %d failed\n' "$pass" "$fail"
  exit $rc
}

[ "$SELF_TEST" -eq 1 ] && self_test

# ---------- collection ----------
CANDIDATES=""
add_candidate() { [ -x "$1" ] && CANDIDATES="${CANDIDATES}${CANDIDATES:+
}$1"; }

if [ "$(uname -s 2>/dev/null)" = "Darwin" ]; then
  add_candidate "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
  add_candidate "/Applications/Chromium.app/Contents/MacOS/Chromium"
  add_candidate "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge"
  add_candidate "/Applications/Naver Whale.app/Contents/MacOS/Naver Whale"
  add_candidate "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser"
fi

for b in google-chrome google-chrome-stable chromium chromium-browser microsoft-edge microsoft-edge-stable brave-browser naver-whale; do
  p="$(command -v "$b" 2>/dev/null || true)"
  [ -n "$p" ] && add_candidate "$p"
done

# --browser 사용자가 지정한 경로 (실행 권한 없어도 버전 문자열을 얻을 수 있으면 시도)
if [ -n "$BROWSERS" ]; then
  OLDIFS=$IFS; IFS=','
  for b in $BROWSERS; do
    [ -z "$b" ] && continue
    if [ -x "$b" ]; then CANDIDATES="${CANDIDATES}${CANDIDATES:+
}$b"; else
      verdict_for ""
      report "UNKNOWN" "$b" "-" "실행 가능한 파일이 아님"
      FINDINGS=$((FINDINGS + 1))
    fi
  done
  IFS=$OLDIFS
fi

if [ "$CSV" -eq 0 ]; then
  echo "== Chrome 계열 버전 점검 (읽기 전용) =="
  echo "기준: Stable $FIXED_STABLE / Extended Stable $FIXED_EXTENDED"
  echo
fi

# ---------- explicit version string ----------
if [ -n "$VSTR" ]; then
  verdict_for "$VSTR"
  report "$V_CODE" "version-string" "${V_VER:--}" "$V_MSG"
  [ "$V_CODE" = "OK" ] || FINDINGS=$((FINDINGS + 1))
fi

# ---------- scan binaries ----------
if [ -n "$CANDIDATES" ]; then
  OLDIFS=$IFS; IFS='
'
  for bin in $CANDIDATES; do
    out=""
    if command -v timeout >/dev/null 2>&1; then
      out="$(timeout 5 "$bin" --version 2>/dev/null | head -n 1)"
    else
      out="$("$bin" --version 2>/dev/null | head -n 1)"
    fi
    label="$(basename "$bin")"
    fam="$(family_of "$bin")"
    if [ -z "$out" ]; then
      report "UNKNOWN" "$label" "-" "--version 출력 없음 · $bin"
      FINDINGS=$((FINDINGS + 1))
      continue
    fi
    verdict_for "$out"
    if [ "$fam" = "chrome" ]; then
      report "$V_CODE" "$label" "${V_VER:--}" "$V_MSG"
      [ "$V_CODE" = "OK" ] || FINDINGS=$((FINDINGS + 1))
    else
      # Edge·Whale·Brave·Chromium은 빌드 번호 체계가 달라 Chrome 기준으로 판정하지 않는다
      report "CHECK" "$label" "${V_VER:--}" "Chromium 계열 · 개발사 패치 기준 확인 필요"
      FINDINGS=$((FINDINGS + 1))
    fi
  done
  IFS=$OLDIFS
elif [ -z "$VSTR" ]; then
  echo "설치된 Chrome 바이너리를 찾지 못했습니다." >&2
  echo "  chrome://settings/help 값을 그대로 넣어 확인하세요:" >&2
  echo "  bash $0 --version-string \"158.0.8127.88\"" >&2
  exit 2
fi

if [ "$CSV" -eq 0 ]; then
  echo
  echo "주의: 설치된 바이너리 파일 기준입니다. 이미 실행 중인 브라우저는 재시작 전까지"
  echo "      이전 코드로 계속 동작합니다. 업데이트 후 반드시 [다시 시작]까지 확인하세요."
  echo
  if [ "$FINDINGS" -eq 0 ]; then
    echo "결과: 기준 충족 (0)"
  else
    echo "결과: 확인 필요 $FINDINGS 건 — Chrome을 $FIXED_STABLE 이상으로 올리고 재시작,"
    echo "      Chromium 계열은 각 개발사 공지의 고정 버전을 확인하세요."
  fi
fi

[ "$FINDINGS" -eq 0 ] && exit 0
exit 1
