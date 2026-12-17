#!/usr/bin/env bash
# php_critical_dec2026_check.sh — 읽기 전용 점검 스크립트
# 2026-12-17 PHP 보안 릴리즈(8.2.37 / 8.3.38 / 8.4.29 / 8.5.14 / 8.6.1) 대응 점검
#
# 확인하는 것
#   1) 설치된 PHP 버전이 브랜치별 패치 버전 이상인지
#   2) SAPI가 mod_php(apache2handler)인지 PHP-FPM/CGI인지
#   3) opcache.jit / opcache.jit_buffer_size 설정
#   4) 로캘(LC_CTYPE·LANG·LC_ALL)이 레거시 멀티바이트 문자셋인지
#   5) mail.force_extra_parameters 고정 여부
#   6) Apache 설정의 PHP 처리 ErrorDocument(있으면 경고)
#   7) PHP 8.2 지원 종료(2026-12-31) 해당 여부
#
# 이 스크립트는 아무것도 바꾸지 않습니다(읽기 전용). 파일을 수정·삭제하지 않고
# php.ini·설정 파일을 grep 으로 읽기만 합니다.
#
# 사용법
#   bash php_critical_dec2026_check.sh              # 이 호스트 점검
#   bash php_critical_dec2026_check.sh --json       # JSON 출력
#   bash php_critical_dec2026_check.sh --self-test  # 판정 규칙 자체 검사
#
# 종료 코드: 0 정상(FAIL 없음), 1 FAIL 있음, 2 사용법 오류

set -u

JSON=0
SELF=0
for arg in "$@"; do
  case "$arg" in
    --json) JSON=1 ;;
    --self-test) SELF=1 ;;
    -h|--help) sed -n '2,30p' "$0"; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

FAILS=0
WARNS=0
PASSES=0
INFOS=0
OUT_JSON=""

emit() { # level id message
  local level="$1" id="$2" msg="$3"
  case "$level" in
    PASS) PASSES=$((PASSES+1)) ;;
    WARN) WARNS=$((WARNS+1)) ;;
    FAIL) FAILS=$((FAILS+1)) ;;
    INFO) INFOS=$((INFOS+1)) ;;
  esac
  if [ "$JSON" -eq 0 ]; then
    printf '%-4s %-22s %s\n' "[$level]" "$id" "$msg"
  else
    local m
    m=$(printf '%s' "$msg" | sed 's/\\/\\\\/g; s/"/\\"/g')
    if [ -z "$OUT_JSON" ]; then
      OUT_JSON="{\"level\":\"$level\",\"id\":\"$id\",\"message\":\"$m\"}"
    else
      OUT_JSON="$OUT_JSON,{\"level\":\"$level\",\"id\":\"$id\",\"message\":\"$m\"}"
    fi
  fi
}

# ---------------------------------------------------------------- 판정 함수
# 브랜치별 고정 버전
fixed_for_branch() {
  case "$1" in
    8.2) echo "8.2.37" ;;
    8.3) echo "8.3.38" ;;
    8.4) echo "8.4.29" ;;
    8.5) echo "8.5.14" ;;
    8.6) echo "8.6.1" ;;
    *) echo "" ;;
  esac
}

# ver_lt A B → A < B 이면 0
ver_lt() {
  [ "$1" = "$2" ] && return 1
  local lower
  lower=$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -1)
  [ "$lower" = "$1" ]
}

# version_verdict 버전문자열 → ok|below|eol_unknown
version_verdict() {
  local full="$1" branch fixed
  branch=$(printf '%s' "$full" | awk -F. '{print $1"."$2}')
  fixed=$(fixed_for_branch "$branch")
  if [ -z "$fixed" ]; then
    echo "unknown_branch"
    return
  fi
  if ver_lt "$full" "$fixed"; then
    echo "below"
  else
    echo "ok"
  fi
}

# lang_verdict 로캘 문자열 → legacy|safe
lang_verdict() {
  local v
  v=$(printf '%s' "$1" | tr 'A-Z' 'a-z')
  case "$v" in
    ""|C|POSIX|c.*|*.utf-8|*.utf8) echo "safe" ;;
    *gbk*|*gb18030*|*gb2312*|*big5*|*shift*jis*|*sjis*|*euc*tw*|*euc*jp*|*euc*kr*|*euckr*|*cp949*|*uhc*|*949*) echo "legacy" ;;
    *) echo "safe" ;;
  esac
}

# sapi_verdict SAPI 문자열 → apache|other
sapi_verdict() {
  local v
  v=$(printf '%s' "$1" | tr 'A-Z' 'a-z')
  case "$v" in
    *apache*|*apache2handler*) echo "apache" ;;
    *) echo "other" ;;
  esac
}

# jit_verdict jit값 jit_buffer_size값 → on|off
# JIT가 실제로 도는 조건: opcache.jit 가 disable/0/off 가 아니고 opcache.jit_buffer_size 가 0보다 클 때
jit_verdict() {
  local jit="$1" buf="$2" b
  b=$(printf '%s' "$buf" | tr -d ' ')
  case "$jit" in
    disable|0|off) echo "off"; return ;;
  esac
  if [ -n "$b" ] && [ "$b" != "0" ]; then
    echo "on"
  else
    echo "off"
  fi
}

# mail_verdict 값 → pinned|empty
mail_verdict() {
  local v
  v=$(printf '%s' "$1" | tr -d ' ')
  if [ -z "$v" ]; then echo "empty"; else echo "pinned"; fi
}

# ---------------------------------------------------------------- self-test
if [ "$SELF" -eq 1 ]; then
  T=0
  F=0
  ck() { # label actual expected
    T=$((T+1))
    if [ "$2" = "$3" ]; then
      printf 'PASS %-46s %s\n' "$1" "$2"
    else
      printf 'FAIL %-46s got=%s want=%s\n' "$1" "$2" "$3"
      F=$((F+1))
    fi
  }
  ck "version_verdict 8.2.36" "$(version_verdict 8.2.36)" "below"
  ck "version_verdict 8.2.37" "$(version_verdict 8.2.37)" "ok"
  ck "version_verdict 8.3.37" "$(version_verdict 8.3.37)" "below"
  ck "version_verdict 8.3.38" "$(version_verdict 8.3.38)" "ok"
  ck "version_verdict 8.4.28" "$(version_verdict 8.4.28)" "below"
  ck "version_verdict 8.5.13" "$(version_verdict 8.5.13)" "below"
  ck "version_verdict 8.6.0"  "$(version_verdict 8.6.0)"  "below"
  ck "version_verdict 8.6.1"  "$(version_verdict 8.6.1)"  "ok"
  ck "version_verdict 8.1.34" "$(version_verdict 8.1.34)" "unknown_branch"
  ck "version_verdict 7.4.33" "$(version_verdict 7.4.33)" "unknown_branch"
  ck "ver_lt 8.2.9 8.2.37"    "$(ver_lt 8.2.9 8.2.37 && echo y || echo n)" "y"
  ck "ver_lt 8.10.0 8.9.0"    "$(ver_lt 8.10.0 8.9.0 && echo y || echo n)" "n"
  ck "lang_verdict C"         "$(lang_verdict C)"         "safe"
  ck "lang_verdict POSIX"     "$(lang_verdict POSIX)"     "safe"
  ck "lang_verdict C.UTF-8"   "$(lang_verdict C.UTF-8)"   "safe"
  ck "lang_verdict en_US.utf8" "$(lang_verdict en_US.utf8)" "safe"
  ck "lang_verdict ko_KR.UTF-8" "$(lang_verdict ko_KR.UTF-8)" "safe"
  ck "lang_verdict ko_KR.eucKR" "$(lang_verdict ko_KR.eucKR)" "legacy"
  ck "lang_verdict zh_CN.GBK"  "$(lang_verdict zh_CN.GBK)"  "legacy"
  ck "lang_verdict zh_TW.Big5" "$(lang_verdict zh_TW.Big5)" "legacy"
  ck "lang_verdict ja_JP.SJIS" "$(lang_verdict ja_JP.SJIS)" "legacy"
  ck "lang_verdict CP949"      "$(lang_verdict CP949)"      "legacy"
  ck "lang_verdict Korean_Korea.949" "$(lang_verdict Korean_Korea.949)" "legacy"
  ck "lang_verdict zh_TW.EUC-TW" "$(lang_verdict zh_TW.EUC-TW)" "legacy"
  ck "sapi_verdict apache2handler" "$(sapi_verdict apache2handler)" "apache"
  ck "sapi_verdict Apache"         "$(sapi_verdict 'Apache 2.0 Handler')" "apache"
  ck "sapi_verdict fpm-fcgi"       "$(sapi_verdict fpm-fcgi)" "other"
  ck "sapi_verdict cgi-fcgi"       "$(sapi_verdict cgi-fcgi)" "other"
  ck "sapi_verdict cli"            "$(sapi_verdict cli)" "other"
  ck "jit_verdict disable 0"       "$(jit_verdict disable 0)" "off"
  ck "jit_verdict disable 33554432" "$(jit_verdict disable 33554432)" "off"
  ck "jit_verdict off 33554432"     "$(jit_verdict off 33554432)" "off"
  ck "jit_verdict tracing 0"       "$(jit_verdict tracing 0)" "off"
  ck "jit_verdict 1255 0"          "$(jit_verdict 1255 0)" "off"
  ck "jit_verdict 1255 67108864"   "$(jit_verdict 1255 67108864)" "on"
  ck "jit_verdict tracing 33554432" "$(jit_verdict tracing 33554432)" "on"
  ck "jit_verdict '' ''"           "$(jit_verdict '' '')" "off"
  ck "mail_verdict ''"             "$(mail_verdict '')" "empty"
  ck "mail_verdict -fwebmaster"    "$(mail_verdict '-fwebmaster@example.com')" "pinned"
  echo "-----"
  echo "self-test: $T checks, $F failure(s)"
  [ "$F" -eq 0 ] && exit 0 || exit 1
fi

# ---------------------------------------------------------------- host checks
PHP_BIN=""
for c in php php8.6 php8.5 php8.4 php8.3 php8.2; do
  if command -v "$c" >/dev/null 2>&1; then PHP_BIN="$c"; break; fi
done

VER=""
SAPI=""
JIT=""
JITBUF=""
MAILP=""
if [ -n "$PHP_BIN" ]; then
  VER=$("$PHP_BIN" -r 'echo PHP_VERSION;' 2>/dev/null)
  SAPI=$("$PHP_BIN" -r 'echo PHP_SAPI;' 2>/dev/null)
  if "$PHP_BIN" -m 2>/dev/null | grep -qi '^Zend OPcache$'; then
    JIT=$("$PHP_BIN" -i 2>/dev/null | awk -F'=> ' '/^opcache.jit =>/{print $2}' | awk '{print $1}')
    JITBUF=$("$PHP_BIN" -i 2>/dev/null | awk -F'=> ' '/^opcache.jit_buffer_size =>/{print $2}' | awk '{print $1}')
  else
    JIT="(no opcache)"
  fi
  MAILP=$("$PHP_BIN" -i 2>/dev/null | awk -F'=> ' '/^mail.force_extra_parameters =>/{print $2}' | sed 's/^ *//; s/ *$//')
fi

# 1) 버전
if [ -z "$PHP_BIN" ]; then
  emit INFO "php-version" "php 실행 파일을 찾지 못했습니다(컨테이너·원격 서버는 이미지·호스트에서 직접 확인)"
elif [ -z "$VER" ]; then
  emit WARN "php-version" "PHP 버전을 읽지 못했습니다 ($PHP_BIN)"
else
  v=$(version_verdict "$VER")
  case "$v" in
    ok) emit PASS "php-version" "PHP $VER — 브랜치 고정 버전 이상" ;;
    below) emit FAIL "php-version" "PHP $VER — 이 브랜치 고정 버전 $(fixed_for_branch "$(echo "$VER" | awk -F. '{print $1"."$2}')") 미만, 업그레이드 필요" ;;
    unknown_branch) emit WARN "php-version" "PHP $VER — 지원 브랜치(8.2~8.6)가 아닙니다. 8.1 이하는 업스트림 지원 종료" ;;
  esac
  case "$VER" in
    8.2.*) emit WARN "php-eol-8.2" "PHP 8.2는 2026-12-31 보안 지원 종료 — 8.3 이상으로 이전 계획 필요" ;;
  esac
fi

# 2) SAPI
if [ -n "$SAPI" ]; then
  if [ "$(sapi_verdict "$SAPI")" = "apache" ]; then
    emit WARN "sapi-modphp" "SAPI=$SAPI — mod_php. CRITICAL 2건(151113·150630) 대상, PHP-FPM 전환 검토"
  else
    emit PASS "sapi-modphp" "SAPI=$SAPI — mod_php 아님"
  fi
fi

# 3) JIT
if [ -n "$JIT" ]; then
  if [ "$JIT" = "(no opcache)" ]; then
    emit PASS "opcache-jit" "OPcache 미적재 — JIT 취약점(150691) 경로 없음"
  elif [ "$(jit_verdict "$JIT" "$JITBUF")" = "on" ]; then
    emit WARN "opcache-jit" "opcache.jit=$JIT, jit_buffer_size=$JITBUF — JIT 켜짐(150691 대상). 끄려면 opcache.jit=disable"
  else
    emit PASS "opcache-jit" "opcache.jit=$JIT, jit_buffer_size=$JITBUF — JIT 꺼짐"
  fi
fi

# 4) 로캘
for var in LC_ALL LC_CTYPE LANG; do
  val=$(printenv "$var" 2>/dev/null || true)
  [ -z "$val" ] && continue
  if [ "$(lang_verdict "$val")" = "legacy" ]; then
    emit WARN "locale-$var" "$var=$val — 레거시 멀티바이트 문자셋. 셸 이스케이프 우회(128988) 경로"
  else
    emit PASS "locale-$var" "$var=$val"
  fi
done
if [ -z "${LC_ALL:-}${LC_CTYPE:-}${LANG:-}" ]; then
  emit PASS "locale" "LC_ALL·LC_CTYPE·LANG 모두 미설정 — 기본 C 로캘"
fi

# 5) mail.force_extra_parameters
if [ -n "$MAILP" ]; then
  if [ "$(mail_verdict "$MAILP")" = "pinned" ]; then
    emit PASS "mail-force-extra" "mail.force_extra_parameters=$MAILP — 5번째 인자 경로 고정됨"
  else
    emit INFO "mail-force-extra" "mail.force_extra_parameters 비어 있음 — 앱이 mail() 5번째 인자에 요청값을 넘기면 128988 경로"
  fi
fi

# 6) Apache ErrorDocument 에 PHP 경로가 물려 있는지 (설정 파일이 보일 때만)
CFG_HIT=""
for f in /etc/apache2/apache2.conf /etc/apache2/conf-enabled/*.conf /etc/httpd/conf/httpd.conf /etc/httpd/conf.d/*.conf; do
  [ -f "$f" ] || continue
  hit=$(grep -Eis '^[[:space:]]*ErrorDocument[[:space:]]+[45]0[0-9][[:space:]]+/.*\.php' "$f" 2>/dev/null | head -1)
  [ -n "$hit" ] && CFG_HIT="$f: $hit"
done
if [ -n "$CFG_HIT" ]; then
  emit WARN "apache-errordocument" "$CFG_HIT — PHP 처리 ErrorDocument는 151113 발동 조건. ErrorDocument 400 default 검토"
else
  emit INFO "apache-errordocument" "PHP 처리 ErrorDocument 4xx/5xx 설정을 찾지 못했습니다(설정 경로를 못 볼 수 있음)"
fi

# 7) 야생 악용 (참고)
emit INFO "wild" "2026-12-17 기준 공개 자료에서 야생 악용 보도는 확인되지 않았습니다. 국내 노출 규모도 미공개"

if [ "$JSON" -eq 1 ]; then
  printf '{"fails":%d,"warns":%d,"passes":%d,"infos":%d,"items":[%s]}\n' \
    "$FAILS" "$WARNS" "$PASSES" "$INFOS" "$OUT_JSON"
else
  echo "-----"
  echo "요약: FAIL $FAILS · WARN $WARNS · PASS $PASSES · INFO $INFOS"
  echo "완전한 수정은 브랜치 고정 버전(8.2.37·8.3.38·8.4.29·8.5.14·8.6.1) 이상으로 올리는 것입니다."
fi

[ "$FAILS" -eq 0 ] && exit 0 || exit 1
