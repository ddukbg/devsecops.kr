#!/usr/bin/env bash
# check_public_surface.sh — 읽기 전용 웹 접점 점검
#
# 2026-12-01 국내 금융·공공 사고 5건에서 공통으로 지목된 접점 유형
# (비회원 조회·변경 화면, 첨부파일, 해외 IP 정책)을 서버에서 확인하기 위한 보조 도구입니다.
# 파일을 수정하지 않고 서비스를 재시작하지 않습니다. 모든 결과는 화면에만 출력합니다.
#
# 사용:
#   bash check_public_surface.sh --help
#   bash check_public_surface.sh --nginx            # 웹서버 location·프록시 경로 목록
#   bash check_public_surface.sh --logs [FILE]      # 열거 의심 패턴 (기본 /var/log/nginx/access.log)
#   bash check_public_surface.sh --ports            # 리스닝 포트
#   bash check_public_surface.sh --all
#
# 종료 코드: 0 정상, 1 사용법 오류, 2 확인 항목에서 주의 발견(스크립트 자체는 정상)

set -u

LOG="${2:-/var/log/nginx/access.log}"
FINDINGS=0

usage() {
  cat <<'USAGE'
check_public_surface.sh — 읽기 전용 웹 접점 점검

사용:
  bash check_public_surface.sh --help
  bash check_public_surface.sh --nginx            # 웹서버 location·프록시 경로 목록
  bash check_public_surface.sh --logs [FILE]      # 열거 의심 패턴 (기본 /var/log/nginx/access.log)
  bash check_public_surface.sh --ports            # 리스닝 포트
  bash check_public_surface.sh --all

파일을 수정하지 않고, 서비스를 재시작하지 않습니다. 결과는 화면에만 출력합니다.
종료 코드: 0 정상, 1 사용법 오류, 2 확인 항목에서 주의 발견(스크립트 자체는 정상)
USAGE
}

note() { printf '%s\n' "$*"; }
section() { printf '\n== %s ==\n' "$*"; }

check_nginx() {
  section "웹서버 location·프록시 경로"
  local dump=""
  if command -v nginx >/dev/null 2>&1; then
    dump="$(nginx -T 2>/dev/null || true)"
  fi
  if [ -z "$dump" ]; then
    note "nginx -T 를 실행할 수 없어 설정 파일을 직접 읽습니다(권한 필요)."
    if [ -d /etc/nginx ]; then
      dump="$(find /etc/nginx -type f \( -name '*.conf' -o -name 'nginx.conf' \) -exec cat {} + 2>/dev/null || true)"
    fi
  fi
  if [ -z "$dump" ]; then
    note "/etc/nginx 설정을 찾지 못했습니다. Apache라면 다음을 직접 확인하세요:"
    note "  grep -rn 'ProxyPass|<Location' /etc/apache2 /etc/httpd 2>/dev/null"
    return 1
  fi

  printf '%s\n' "$dump" | grep -E '^[[:space:]]*(server_name|location|proxy_pass|auth_basic|auth_request|allow|deny|limit_req)' \
    | sed -E 's/^[[:space:]]+//' | head -200

  section "location 블록 수"
  local nloc
  nloc=$(printf '%s\n' "$dump" | grep -cE '^[[:space:]]*location' || true)
  note "location 블록: ${nloc:-0}개 (목록은 위 출력)"
  note "확인: 인증(auth_basic·auth_request·allow/deny) 없이 proxy_pass 하는 location 중"
  note "     이름·전화번호·운송장번호 같은 키로 결과를 돌려주는 곳이 있는지."
  return 0
}

check_logs() {
  section "접근 로그 분석"
  if [ ! -r "$LOG" ]; then
    note "로그를 읽을 수 없습니다: $LOG"
    note "다른 경로를 지정하세요: bash $0 --logs /path/to/access.log"
    return 1
  fi
  local total
  total=$(wc -l < "$LOG" 2>/dev/null || echo 0)
  note "파일: $LOG (${total}줄)"
  note "형식 가정: combined log — 'IP ... \"METHOD PATH HTTP/1.1\" STATUS BYTES ...'"

  section "1) 403·404 상위 IP (탐색 신호)"
  grep -E '" (403|404) ' "$LOG" 2>/dev/null | cut -d' ' -f1 | sort | uniq -c | sort -rn | head -10
  local n404
  n404=$(grep -E '" (403|404) ' "$LOG" 2>/dev/null | cut -d' ' -f1 | sort | uniq -c | sort -rn \
         | sed -E 's/^ *([0-9]+) .*/\1/' | grep -cE '^[0-9]+$' || true)
  if [ "${n404:-0}" -gt 0 ]; then
    local over
    over=$(grep -E '" (403|404) ' "$LOG" 2>/dev/null | cut -d' ' -f1 | sort | uniq -c \
           | sed -E 's/^ *([0-9]+) .*/\1/' | grep -cE '^(2[0-9]|[3-9][0-9]|[0-9]{3,})$' || true)
    if [ "${over:-0}" -gt 0 ]; then
      note "→ 403·404가 20건 이상인 IP ${over}개. 열거 시도 여부를 확인하세요."
      FINDINGS=1
    fi
  fi

  section "2) 쿼리 붙은 200 응답 상위 (IP + 경로)"
  note "(같은 경로를 서로 다른 키로 반복 호출하면 열거입니다. 쿼리는 제거하고 셉니다)"
  grep -E '" 200 ' "$LOG" 2>/dev/null | grep -F '?' \
    | sed -E 's/^([^ ]+).*"[A-Z]+ ([^? ]*)\?.*/\1 \2/' \
    | sort | uniq -c | sort -rn | head -10
  local heavy
  heavy=$(grep -E '" 200 ' "$LOG" 2>/dev/null | grep -F '?' \
    | sed -E 's/^([^ ]+).*"[A-Z]+ ([^? ]*)\?.*/\1 \2/' | sort | uniq -c \
    | sed -E 's/^ *([0-9]+) .*/\1/' | grep -cE '^[0-9]{3,}$' || true)
  if [ "${heavy:-0}" -gt 0 ]; then
    note "→ 같은 IP·경로에서 쿼리 200이 100건 이상인 조합 ${heavy}개."
    note "  응답에 요청자 외 정보가 실리는지, 호출량 제한이 걸려 있는지 확인하세요."
    FINDINGS=1
  fi

  section "3) 한 IP가 건드린 서로 다른 경로 수 (상위 10)"
  sed -E 's/^([^ ]+).*"[A-Z]+ ([^? ]*).*/\1 \2/' "$LOG" 2>/dev/null \
    | sort -u | cut -d' ' -f1 | sort | uniq -c | sort -rn | head -10
  note "확인: 정상 사용자 대비 지나치게 많은 경로를 훑는 IP가 있는지."

  section "요약"
  note "위 수치는 휴리스틱입니다. 임계값(20건·100건)은 서비스 트래픽 규모에 맞춰 조정하세요."
  note "로그 보존 기간이 90일 미만이면 유출 기간을 산정할 수 없습니다."
  return 0
}

check_ports() {
  section "리스닝 포트"
  if command -v ss >/dev/null 2>&1; then
    ss -lnt 2>/dev/null | head -40
  elif command -v netstat >/dev/null 2>&1; then
    netstat -lnt 2>/dev/null | head -40
  else
    note "ss·netstat을 찾지 못했습니다."
    return 1
  fi
  note ""
  note "확인: 0.0.0.0·:: 로 열린 포트 중 외부에 공개할 필요가 없는 것(관리 콘솔·DB·내부 API)."
  note "     관리 화면이면 출발지 제한과 인증이 함께 있는지 봅니다."
  return 0
}

case "${1:-}" in
  --help|-h) usage; exit 0 ;;
  --nginx) check_nginx ;;
  --logs) check_logs ;;
  --ports) check_ports ;;
  --all) check_nginx; check_logs; check_ports ;;
  "") usage; exit 1 ;;
  *) usage; exit 1 ;;
esac

exit $(( FINDINGS == 1 ? 2 : 0 ))
