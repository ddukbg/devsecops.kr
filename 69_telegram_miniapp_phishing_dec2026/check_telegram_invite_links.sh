#!/usr/bin/env bash
# check_telegram_invite_links.sh — 텔레그램 '채팅방 이전' 초대 링크 판별 (읽기 전용)
#
# 2026-12-12 KISA 보호나라 「텔레그램 Mini App 악용 계정탈취 피싱 주의 권고」 대응용.
# 업무방에 올라온 링크가 실제 텔레그램 도메인인지, 미니앱 실행 파라미터가 붙었는지,
# 짧은 주소·유사 도메인·IP·userinfo 우회가 섞였는지 오프라인에서 판정한다.
# 네트워크 요청을 보내지 않고, 파일을 수정하지 않는다.
#
# 사용법
#   bash check_telegram_invite_links.sh --guide
#   bash check_telegram_invite_links.sh --url "https://t.me/example_bot/app"
#   bash check_telegram_invite_links.sh --file links.txt --json
#   bash check_telegram_invite_links.sh --self-test
#
# 종료 코드: 0 = 공식 도메인만 있음, 1 = 의심(HIGH) 또는 확인 필요(MEDIUM), 2 = 사용법 오류/입력 없음

set -u

VERSION="1.0.0 (2026-12-14)"

ALLOWED="t.me telegram.org telegram.me telegram.dog telesco.pe"
SHORTENERS="bit.ly t.co tinyurl.com goo.gl han.gl buly.kr url.kr vo.la me2.do ow.ly is.gd cutt.ly"
# 관측된 사칭 계열에서 흔한 유사 표기 (KISA 안내문은 도메인을 공개하지 않음)
LOOKALIKE_HINTS="telegrm telegam telegramm telegrarn telegrom telegraem t-telegram telegram-app telegramapp"

json=0
file=""
urls=()
mode="scan"

usage() {
  sed -n '2,18p' "$0" | sed 's/^# \{0,1\}//'
}

guide() {
  cat <<'EOF'
[KISA 보호나라 대응조치 4단계 · 2026-12-12]
  1) 채팅방 이전 메시지를 받고 클릭하지 않음      -> 클릭 금지
  2) 클릭만 함                                  -> 5자리 코드·전화번호·QR 입력 중단
  3) 클릭하고 5자리 코드를 입력함               -> 비밀번호 변경 + 인증 강화 설정
  4) 내 계정으로 이전 메시지가 발송됨           -> 비밀번호 변경 + 인증 강화 + 기기 점검·의심 세션 종료
  * 중요한 자료·메시지는 백업 후 해당 방 탈퇴 또는 폭파

[인증 강화 설정 경로]
  2단계 인증      설정 -> 개인정보 및 보안 -> 2단계 인증
  패스키          설정 -> 개인정보 및 보안 -> 패스키 -> 패스키 추가 -> Face ID·지문·PIN
  접속 기기 점검  설정 -> 개인정보 및 보안 -> 기기 -> 모르는 기기·해외 접속 -> 세션 종료

[IOC] KISA 안내문 공개 의심 봇: @psychoplus_bot

[판정 규칙]
  HIGH    텔레그램 공식 도메인 아님 / 유사 도메인 / 유니코드·퓨니코드 / IP / userinfo(@) 우회
  MEDIUM  단축 URL — 최종 목적지를 확인해야 함
  INFO    미니앱 실행 파라미터(startapp·start), 초대 링크(joinchat), 웹 미리보기
EOF
}

# --- helpers ---------------------------------------------------------------
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

in_list() { # in_list <needle> <space separated list>
  local n="$1" list="$2" w
  for w in $list; do [ "$n" = "$w" ] && return 0; done
  return 1
}

lev() { # levenshtein distance, small strings only
  awk -v a="$1" -v b="$2" 'BEGIN{
    la=length(a); lb=length(b);
    for(i=0;i<=la;i++) d[i,0]=i;
    for(j=0;j<=lb;j++) d[0,j]=j;
    for(i=1;i<=la;i++) for(j=1;j<=lb;j++){
      c=(substr(a,i,1)==substr(b,j,1))?0:1;
      m=d[i-1,j]+1; if(d[i,j-1]+1<m) m=d[i,j-1]+1; if(d[i-1,j-1]+c<m) m=d[i-1,j-1]+c;
      d[i,j]=m;
    }
    print d[la,lb];
  }'
}

verdict="OK"
reasons=""

flag() { # flag <LEVEL> <reason>
  case "$1" in
    HIGH) verdict="HIGH" ;;
    MEDIUM) if [ "$verdict" = "OK" ] || [ "$verdict" = "INFO" ]; then verdict="MEDIUM"; fi ;;
    INFO) if [ "$verdict" = "OK" ]; then verdict="INFO"; fi ;;
  esac
  if [ -z "$reasons" ]; then reasons="$1:$2"; else reasons="$reasons | $1:$2"; fi
}

analyse() {
  local raw="$1"
  verdict="OK"; reasons=""
  local url; url="$(printf '%s' "$raw" | sed 's/^[[:space:]]*//; s/[[:space:]]*$//')"

  if [ -z "$url" ]; then flag HIGH "empty"; return; fi
  case "$url" in
    http://*|https://*) : ;;
    *) if printf '%s' "$url" | grep -qE '^[A-Za-z0-9.-]+\.(me|org|com|net|kr|ly|io|to|gl)(/|$|\?)'; then
         url="https://$url"
       else
         flag HIGH "not http(s)"; return
       fi ;;
  esac

  local rest host path
  rest="${url#*://}"
  host="${rest%%/*}"
  path="${rest#"$host"}"

  if printf '%s' "$host" | LC_ALL=C grep -q '[^ -~]'; then
    flag HIGH "non-ascii host"
  fi
  case "$host" in
    *@*) flag HIGH "userinfo '@' before host" ;;
  esac
  host="$(printf '%s' "$host" | sed 's/^.*@//')"
  host="$(lower "$host")"
  host="${host%.}"
  host="${host%%:*}"

  if printf '%s' "$host" | grep -q '^[0-9.]\+$'; then flag HIGH "ip literal"; fi
  case "$host" in
    xn--*|*.xn--*|*xn--*) flag HIGH "punycode host" ;;
    *[!\ -~]*) flag HIGH "non-ascii host" ;;
  esac
  case "$host" in
    *．*|*。*) flag HIGH "unicode dot" ;;
  esac

  local short=0
  if in_list "$host" "$SHORTENERS"; then
    flag MEDIUM "shortener — resolve final destination"
    short=1
  fi

  local h2="${host#www.}"
  local match=0
  for w in $ALLOWED; do
    [ "$h2" = "$w" ] && match=1
    case "$h2" in
      *".$w") match=1 ;;
    esac
  done
  if [ "$match" -eq 0 ] && [ "$short" -eq 0 ]; then
    flag HIGH "not a telegram domain"
    for w in $LOOKALIKE_HINTS; do
      case "$h2" in
        *"$w"*) flag HIGH "lookalike token '$w'" ;;
      esac
    done
    for w in telegram t.me; do
      d="$(lev "$h2" "$w")"
      if [ -n "$d" ] && [ "$d" -le 2 ] && [ "$h2" != "$w" ]; then
        flag HIGH "typosquat of $w (distance $d)"
      fi
    done
  fi

  case "$path" in
    *startapp=*|*startgroup=*) flag INFO "mini app / group launch parameter" ;;
    *joinchat*|/+*) flag INFO "invite link" ;;
    */s/*|*/a/*) flag INFO "telegram web preview" ;;
  esac
}

# --- self-test -------------------------------------------------------------
self_test() {
  local cases=(
    "OK|https://t.me/telegram"
    "OK|https://telegram.org/faq"
    "OK|t.me/devsecops_kr"
    "INFO|https://t.me/example_bot/app?startapp=abc"
    "INFO|https://t.me/+AbCdEfGhIjK"
    "HIGH|https://telegrm.org/login"
    "HIGH|https://telegram-app.example.com/verify"
    "HIGH|http://169.254.169.254/latest/meta-data/"
    "HIGH|https://t.me@evil.example.com/chat"
    "HIGH|https://tеlegram.org/x"
    "HIGH|ftp://t.me/x"
    "MEDIUM|https://bit.ly/3xYzAbC"
  )
  local pass=0 total=0 line want got
  for line in "${cases[@]}"; do
    want="${line%%|*}"
    got="$(printf '%s' "${line#*|}" | cut -d'|' -f1)"
    analyse "${line#*|}"
    total=$((total+1))
    if [ "$verdict" = "$want" ]; then
      pass=$((pass+1))
      printf '  PASS  %-6s %s\n' "$want" "$got"
    else
      printf '  FAIL  want %-6s got %-6s %s\n' "$want" "$verdict" "$got"
    fi
  done
  printf 'self-test %d/%d\n' "$pass" "$total"
  [ "$pass" -eq "$total" ]
}

# --- arg parse -------------------------------------------------------------
while [ $# -gt 0 ]; do
  case "$1" in
    --url)
      [ $# -ge 2 ] || { echo "missing value for --url" >&2; exit 2; }
      urls+=("$2"); shift 2 ;;
    --file)
      [ $# -ge 2 ] || { echo "missing value for --file" >&2; exit 2; }
      file="$2"; shift 2 ;;
    --json) json=1; shift ;;
    --guide) mode="guide"; shift ;;
    --self-test) mode="selftest"; shift ;;
    -h|--help) usage; exit 0 ;;
    --version) echo "$VERSION"; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ "$mode" = "guide" ]; then guide; exit 0; fi
if [ "$mode" = "selftest" ]; then self_test; exit $?; fi

if [ -n "$file" ]; then
  [ -r "$file" ] || { echo "cannot read: $file" >&2; exit 2; }
  while IFS= read -r line; do
    case "$line" in ''|\#*) continue ;; esac
    urls+=("$line")
  done < "$file"
fi

if [ ${#urls[@]} -eq 0 ]; then
  usage
  echo
  echo "입력한 링크가 없습니다. --url 또는 --file 을 지정하세요." >&2
  exit 2
fi

worst=0
if [ "$json" -eq 1 ]; then
  printf '{"version":"%s","results":[' "$VERSION"
  first=1
else
  printf 'check_telegram_invite_links %s\n\n' "$VERSION"
fi

for u in "${urls[@]}"; do
  analyse "$u"
  case "$verdict" in
    HIGH|MEDIUM) worst=1 ;;
  esac
  if [ "$json" -eq 1 ]; then
    [ $first -eq 1 ] || printf ','
    first=0
    printf '{"url":"%s","verdict":"%s","reasons":"%s"}' \
      "$(printf '%s' "$u" | sed 's/\\/\\\\/g; s/"/\\"/g')" "$verdict" "$reasons"
  else
    printf '%-6s  %s\n' "$verdict" "$u"
    [ -n "$reasons" ] && printf '        %s\n' "$reasons"
  fi
done

if [ "$json" -eq 1 ]; then
  printf ']}\n'
else
  printf '\n판정 기준: telegram.org·t.me 등 공식 도메인만 OK. 텔레그램 앱에서 미니앱을 열었더라도\n'
  printf '전화번호·5자리 코드·QR 입력 화면이 뜨면 즉시 중단하세요(정상 텔레그램은 앱 안에서 인증).\n'
fi

exit "$worst"
