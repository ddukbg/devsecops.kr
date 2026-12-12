#!/usr/bin/env bash
# check_docker_buildkit_2026_12.sh — 읽기 전용 점검 (Docker Engine 29.10.2 / BuildKit v0.35.2)
#
# 확인하는 것
#   1) docker CLI·데몬 버전 (29.10.2 미만이면 대상)
#   2) buildx 빌더와 BuildKit 버전 (v0.35.2 미만이면 대상)
#   3) 독립 buildkitd·buildctl 버전
#   4) BuildKit API가 네트워크에 열려 있는지 (tcp 1234, --addr tcp://)
#   5) rootless 여부 (피해 범위 축소 여부 판단용)
#   6) 배포판 패키지(docker.io / docker-ce) 설치 경로
#
# 바꾸는 것은 없습니다. 조회만 하고 종료 코드로 결과를 알립니다.
#   0 = 해당 없음 또는 최신   1 = 조치 필요   2 = 판별 불가(도구 없음·데몬 미응답)
#
# 사용법
#   bash check_docker_buildkit_2026_12.sh            # 사람이 읽는 출력
#   bash check_docker_buildkit_2026_12.sh --json     # JSON 한 줄
#   bash check_docker_buildkit_2026_12.sh --self-test # 버전 비교 로직 자체 점검
#
# 기준: moby/moby docker-v29.10.2(2026-12-10), moby/buildkit v0.35.2(2026-12-10),
#       GHSA-vwjg-v86h-w7hx 외 8건. 확인 기준일 2026-12-13.

set -u

NEED=0
UNKNOWN=0
JSON=0
SELFTEST=0
LINES=""

say() { LINES="${LINES}$1
"; }
need() { NEED=1; say "[조치] $1"; }
unk() { UNKNOWN=1; say "[미확인] $1"; }
ok() { say "[확인] $1"; }

ver_ge() {
  # ver_ge A B : A >= B 이면 0. 숫자 3개 비교, 없으면 1.
  local a b i
  a="$1"; b="$2"
  case "$a" in *[!0-9.]*|"") return 1 ;; esac
  case "$b" in *[!0-9.]*|"") return 1 ;; esac
  local IFS=.
  set -- $a
  local x1=${1:-0} x2=${2:-0} x3=${3:-0}
  set -- $b
  local y1=${1:-0} y2=${2:-0} y3=${3:-0}
  unset IFS
  for i in 1 2 3; do :; done
  if [ "$x1" -ne "$y1" ]; then [ "$x1" -gt "$y1" ]; return $?; fi
  if [ "$x2" -ne "$y2" ]; then [ "$x2" -gt "$y2" ]; return $?; fi
  if [ "$x3" -ne "$y3" ]; then [ "$x3" -gt "$y3" ]; return $?; fi
  return 0
}

ver_state() {
  # ver_state VERSION FLOOR  -> ok | old | unknown
  local v f
  v="$1"; f="$2"
  if [ -z "$v" ]; then echo "unknown"; return; fi
  if ver_ge "$v" "$f"; then echo "ok"; else
    case "$v" in *[!0-9.]*) echo "unknown" ;; *) echo "old" ;; esac
  fi
}

selftest() {
  local fails=0 got
  check() {
    local v f want out
    v="$1"; f="$2"; want="$3"
    out=$(ver_state "$v" "$f")
    if [ "$out" = "$want" ]; then
      printf '  ok   %-12s >= %-10s -> %s\n' "$v" "$f" "$out"
    else
      printf '  FAIL %-12s >= %-10s -> %s (기대 %s)\n' "$v" "$f" "$out" "$want"
      fails=$((fails + 1))
    fi
  }
  echo "self-test: 버전 비교 10건"
  check 29.10.1 29.10.2 old
  check 29.10.2 29.10.2 ok
  check 29.10.10 29.10.2 ok
  check 29.9.3 29.10.2 old
  check 29.11.0 29.10.2 ok
  check 28.3.4 29.10.2 old
  check 0.35.1 0.35.2 old
  check 0.35.2 0.35.2 ok
  check 0.36.0 0.35.2 ok
  check "abc" 0.35.2 unknown
  if [ "$fails" -eq 0 ]; then
    echo "self-test: 10/10 통과"
    return 0
  fi
  echo "self-test: $fails건 실패"
  return 1
}

issue() {
  # 버전 문자열 다듬기: "29.10.2" / "v0.35.2" / "v0.35.1+..." 등
  printf '%s' "$1" | sed -e 's/^v//' -e 's/[^0-9.].*$//'
}

main() {
  say "Docker / BuildKit 보안 릴리스 점검 (기준 2026-12-13)"
  say "릴리스: Docker Engine 29.10.2 · BuildKit v0.35.2"

  # 1) docker CLI + 데몬
  if command -v docker >/dev/null 2>&1; then
    local cli sv
    cli=$(docker version --format '{{.Client.Version}}' 2>/dev/null || true)
    sv=$(docker version --format '{{.Server.Version}}' 2>/dev/null || true)
    if [ -z "$sv" ]; then
      unk "데몬 응답 없음 (docker version 서버 부분 비어 있음). DOCKER_HOST·권한을 확인하세요."
    else
      local st
      st=$(ver_state "$(issue "$sv")" 29.10.2)
      case "$st" in
        old) need "Docker Engine $sv → 29.10.2 이상으로 올려야 합니다 (내장 BuildKit 0.35.1 이하)." ;;
        ok)  ok "Docker Engine $sv — 29.10.2 이상." ;;
        *)   unk "Docker Engine 버전 '$sv' 해석 불가." ;;
      esac
    fi
    [ -n "$cli" ] && ok "docker CLI $cli"
  else
    unk "docker CLI 없음 — 이 호스트는 엔진 빌드를 돌리지 않는 것으로 보입니다."
  fi

  # 2) buildx — 원격/도커 컨테이너 드라이버의 BuildKit 버전
  if command -v docker >/dev/null 2>&1 && docker buildx version >/dev/null 2>&1; then
    local bx out bv
    bx=$(docker buildx version 2>/dev/null | head -n1)
    ok "buildx: $bx"
    out=$(docker buildx inspect --bootstrap 2>/dev/null || true)
    bv=$(printf '%s' "$out" | sed -n 's/.*[Bb]uild[Kk]it version:[[:space:]]*\(v\{0,1\}[0-9][0-9.]*\).*/\1/p' | head -n1)
    if [ -n "$bv" ]; then
      local st
      st=$(ver_state "$(issue "$bv")" 0.35.2)
      case "$st" in
        old) need "현재 buildx 빌더의 BuildKit $bv → v0.35.2 이상 필요." ;;
        ok)  ok "buildx 빌더 BuildKit $bv — v0.35.2 이상." ;;
        *)   unk "빌더 BuildKit 버전 '$bv' 해석 불가." ;;
      esac
    else
      unk "buildx inspect에서 BuildKit version 줄을 찾지 못했습니다(드라이버·권한에 따라 없음)."
    fi
    local builders
    builders=$(docker buildx ls 2>/dev/null | sed -n '2,$p' | awk '{print $1}' | tr '\n' ' ')
    [ -n "$builders" ] && say "  빌더 목록: $builders"
  fi

  # 3) 독립 buildkitd / buildctl
  if command -v buildkitd >/dev/null 2>&1; then
    local bd
    bd=$(buildkitd --version 2>/dev/null | head -n1)
    local bdv st
    bdv=$(printf '%s' "$bd" | sed -n 's/.*v\{0,1\}\([0-9][0-9.]*\).*/\1/p' | head -n1)
    st=$(ver_state "$bdv" 0.35.2)
    case "$st" in
      old) need "독립 buildkitd $bd → v0.35.2 이상 필요 (엔진 업그레이드와 별개)." ;;
      ok)  ok "buildkitd $bd — v0.35.2 이상." ;;
      *)   unk "buildkitd 버전 확인 불가: $bd" ;;
    esac
  else
    say "  독립 buildkitd 없음 (엔진 내장 또는 미설치)."
  fi
  if command -v buildctl >/dev/null 2>&1; then
    ok "buildctl: $(buildctl --version 2>/dev/null | head -n1)"
  fi

  # 4) BuildKit API 노출
  if command -v ss >/dev/null 2>&1; then
    local listen
    listen=$(ss -lntp 2>/dev/null | grep -E ':(1234|1235)[[:space:]]' || true)
    if [ -n "$listen" ]; then
      need "BuildKit API가 TCP로 열려 있습니다 — 악성 클라이언트가 붙을 수 있는 구성입니다(147368)."
      say "  $listen"
    else
      ok "tcp 1234/1235 리스닝 없음 (unix 소켓 사용으로 보임)."
    fi
  else
    unk "ss 명령이 없어 리스닝 포트를 확인하지 못했습니다."
  fi
  if command -v ps >/dev/null 2>&1; then
    local tcpaddr
    tcpaddr=$(ps -eo args= 2>/dev/null | grep -E 'buildkitd.*--addr[= ]+tcp://' | grep -v grep || true)
    [ -n "$tcpaddr" ] && need "buildkitd가 tcp addr로 실행 중입니다: $tcpaddr"
  fi

  # 5) rootless
  if command -v docker >/dev/null 2>&1; then
    local sec
    sec=$(docker info --format '{{.SecurityOptions}}' 2>/dev/null || true)
    case "$sec" in
      *rootless*) ok "rootless 데몬 — 147368·147367 피해가 데몬 사용자 권한 파일로 한정됩니다." ;;
      "") : ;;
      *) say "  데몬 SecurityOptions: $sec" ;;
    esac
  fi

  # 6) 배포판 패키지 경로
  if command -v apt >/dev/null 2>&1 && command -v dpkg >/dev/null 2>&1; then
    local pk
    pk=$(dpkg -l 2>/dev/null | awk '$2 ~ /^(docker\.io|docker-ce|docker-ce-cli|containerd)$/ {print $2"="$3}' | tr '\n' ' ')
    [ -n "$pk" ] && say "  apt 패키지: $pk"
    if printf '%s' "$pk" | grep -q 'docker\.io'; then
      say "  docker.io는 배포판 백포트를 따릅니다 — 29.10.2 반영 시점을 배포판 트래커에서 확인하세요."
    fi
  elif command -v rpm >/dev/null 2>&1; then
    local pk
    pk=$(rpm -q docker-ce docker-ce-cli containerd.io 2>/dev/null | tr '\n' ' ')
    [ -n "$pk" ] && say "  rpm 패키지: $pk"
  fi

  # 7) Windows 여부
  case "$(uname -s 2>/dev/null)" in
    MINGW*|MSYS*|CYGWIN*) say "  Windows 환경 — CVE-2026-115540(정션)은 29.10.2에서 수정, docker/cli#7599로 정션 빌드 컨텍스트도 복구." ;;
  esac

  say ""
  if [ "$NEED" -eq 1 ]; then
    say "결과: 조치 필요 (예: 엔진 29.10.2, 독립 빌더 v0.35.2, BuildKit API 외부 노출 제거)"
  elif [ "$UNKNOWN" -eq 1 ]; then
    say "결과: 일부 판별 불가 — 위 [미확인] 항목을 직접 확인하세요."
  else
    say "결과: 이 호스트에서 확인한 범위에서는 대상 아님."
  fi
}

if [ "${1:-}" = "--self-test" ]; then
  selftest
  exit $?
fi
if [ "${1:-}" = "--json" ]; then
  JSON=1
fi

main

if [ "$JSON" -eq 1 ]; then
  esc=$(printf '%s' "$LINES" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' | awk 'BEGIN{ORS="\\n"}{print}')
  printf '{"need_action":%s,"unknown":%s,"output":"%s"}\n' \
    "$([ "$NEED" -eq 1 ] && echo true || echo false)" \
    "$([ "$UNKNOWN" -eq 1 ] && echo true || echo false)" \
    "$esc"
else
  printf '%s' "$LINES"
fi

if [ "$NEED" -eq 1 ]; then exit 1; fi
if [ "$UNKNOWN" -eq 1 ]; then exit 2; fi
exit 0
