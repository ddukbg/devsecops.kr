#!/usr/bin/env bash
# check_react2keys.sh — React2Keys(React2Shell CVE-2025-55182) 노출·흔적 읽기 전용 점검
#
# 하는 일 (모두 읽기 전용, 파일을 고치지 않습니다)
#   1) 로컬 저장소의 react-server-dom-* / next 버전 인벤토리 (package.json, lockfile)
#   2) authorized_keys 의 bluelocale-foothold SSH 키(코멘트·키 본문) 검색
#   3) 앱 디렉터리의 .env* 파일 목록 (값은 출력하지 않음)
#   4) 컨테이너/K8s 서비스 계정 토큰 마운트 여부
#
# 사용법
#   bash check_react2keys.sh                     # 현재 디렉터리 점검
#   bash check_react2keys.sh --path /srv/app ... # 여러 경로
#   bash check_react2keys.sh --path /srv --csv   # CSV 요약
#   bash check_react2keys.sh --ssh-dir /opt/test/.ssh   # authorized_keys 위치 지정(기본: /root/.ssh, /home/*/.ssh)
#
# 종료 코드: 0 = 점검 완료(발견 여부와 무관), 2 = 사용법 오류
set -uo pipefail

PATHS=()
SSH_DIRS=()
CSV=0
FOUND=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --path) shift; [ "$#" -gt 0 ] || { echo "usage error: --path 뒤에 디렉터리가 필요합니다" >&2; exit 2; }; PATHS+=("$1") ;;
    --ssh-dir) shift; [ "$#" -gt 0 ] || { echo "usage error: --ssh-dir 뒤에 디렉터리가 필요합니다" >&2; exit 2; }; SSH_DIRS+=("$1") ;;
    --csv) CSV=1 ;;
    -h|--help) sed -n '2,20p' "$0"; exit 0 ;;
    *) echo "usage error: 알 수 없는 인자 $1" >&2; exit 2 ;;
  esac
  shift
done

if [ "${#PATHS[@]}" -eq 0 ]; then
  PATHS=(".")
fi

KEY_BLOB="AAAAC3NzaC1lZDI1NTE5AAAAINiNfAw552VRo"
KEY_COMMENT="bluelocale-foothold"
VULN_REACT='19\.0\.0|19\.1\.0|19\.1\.1|19\.2\.0'
FIX_REACT='19\.0\.1|19\.1\.2|19\.2\.1'

say() { printf '%s\n' "$*"; }
row() { # severity, topic, detail
  FOUND=$((FOUND + 1))
  if [ "$CSV" -eq 1 ]; then
    local d="${3//\"/\"\"}"
    printf '%s,%s,"%s"\n' "$1" "$2" "$d"
  else
    printf '[%-9s] %-26s %s\n' "$1" "$2" "$3"
  fi
}

if [ "$CSV" -eq 0 ]; then
  say "check_react2keys.sh — 읽기 전용 점검"
  say "대상 경로: ${PATHS[*]}"
  say "기준: CloudSEK React2Keys(2026-11-30), react.dev 보안 공지(2025-12-03 / 2026-01-26 갱신)"
  say "----------------------------------------------------------------"
else
  printf 'severity,check,detail\n'
fi

# ---------------------------------------------------------------- 1) 버전 인벤토리
for base in "${PATHS[@]}"; do
  [ -d "$base" ] || { row "SKIP" "path" "$base 디렉터리 없음"; continue; }
  while IFS= read -r pkg; do
    react_hit=$(grep -Eo "react-server-dom-(webpack|parcel|turbopack)[\"']?[[:space:]]*:[[:space:]]*[\"'][^\"']+" "$pkg" 2>/dev/null | grep -E "$VULN_REACT" | head -3)
    react_fix=$(grep -Eo "react-server-dom-(webpack|parcel|turbopack)[\"']?[[:space:]]*:[[:space:]]*[\"'][^\"']+" "$pkg" 2>/dev/null | grep -E "$FIX_REACT" | head -3)
    next_ver=$(grep -Eo '"next"[[:space:]]*:[[:space:]]*"[^"]+"' "$pkg" 2>/dev/null | head -1)
    if [ -n "$react_hit" ]; then
      row "VULNERABLE" "react-server-dom" "$pkg :: $(printf '%s' "$react_hit" | tr '\n' ' ')"
    elif [ -n "$react_fix" ]; then
      row "OK" "react-server-dom" "$pkg :: 수정 버전 표기 확인"
    fi
    if [ -n "$next_ver" ]; then
      case "$next_ver" in
        *14.2.35*|*15.0.8*|*15.1.12*|*15.2.9*|*15.3.9*|*15.4.11*|*15.5.10*|*16.0.11*|*16.1.5*)
          row "OK" "next" "$pkg :: $next_ver" ;;
        *) row "CHECK" "next" "$pkg :: $next_ver — 브랜치별 수정 버전과 대조 필요" ;;
      esac
    fi
  done < <(find "$base" -maxdepth 6 -name package.json -not -path '*/node_modules/*' 2>/dev/null | head -400)

  while IFS= read -r lock; do
    if grep -Eq "react-server-dom-(webpack|parcel|turbopack)" "$lock" 2>/dev/null; then
      if grep -E "react-server-dom-(webpack|parcel|turbopack)" "$lock" 2>/dev/null | grep -Eq "$VULN_REACT"; then
        row "VULNERABLE" "lockfile" "$lock :: 취약 react-server-dom 버전 문자열 발견"
      fi
    fi
  done < <(find "$base" -maxdepth 6 \( -name package-lock.json -o -name yarn.lock -o -name pnpm-lock.yaml \) 2>/dev/null | head -200)
done

# ---------------------------------------------------------------- 2) SSH 지속성
ssh_files=""
if [ "${#SSH_DIRS[@]}" -gt 0 ]; then
  for d in "${SSH_DIRS[@]}"; do
    [ -f "$d/authorized_keys" ] && ssh_files="$ssh_files $d/authorized_keys"
  done
else
  ssh_files=$(ls -1 /root/.ssh/authorized_keys /home/*/.ssh/authorized_keys 2>/dev/null)
fi
if [ -n "$ssh_files" ]; then
  for f in $ssh_files; do
    if grep -q "$KEY_BLOB" "$f" 2>/dev/null || grep -q "$KEY_COMMENT" "$f" 2>/dev/null; then
      row "COMPROMISED" "authorized_keys" "$f :: bluelocale-foothold 키 발견 — 즉시 제거·로테이션"
    else
      row "OK" "authorized_keys" "$f :: 알려진 키 없음(다른 키는 직접 확인)"
    fi
  done
else
  row "SKIP" "authorized_keys" "/root/.ssh, /home/*/.ssh 없음 또는 권한 부족 — sudo로 재실행"
fi

# ---------------------------------------------------------------- 3) .env 인벤토리
for base in "${PATHS[@]}"; do
  [ -d "$base" ] || continue
  env_count=$(find "$base" -maxdepth 5 -name '.env*' -not -path '*/node_modules/*' 2>/dev/null | head -50 | wc -l | tr -d ' ')
  if [ "$env_count" != "0" ]; then
    row "CHECK" ".env files" "$base :: ${env_count}개 발견(값 미출력) — 이 호스트가 노출됐다면 전부 교체 대상"
  fi
done

# ---------------------------------------------------------------- 4) K8s / 컨테이너
if [ -f /var/run/secrets/kubernetes.io/serviceaccount/token ]; then
  row "CHECK" "k8s service account" "토큰 마운트됨 — SA 권한·사용 이력(EKS Pod Identity·IRSA)을 확인"
fi
if [ -n "${AWS_CONTAINER_CREDENTIALS_RELATIVE_URI:-}" ] || [ -n "${AWS_CONTAINER_CREDENTIALS_FULL_URI:-}" ]; then
  row "CHECK" "aws container creds" "컨테이너 메타데이터 자격증명 사용 중 — CloudTrail에서 세션 활동 확인"
fi

# ---------------------------------------------------------------- 다음 단계 안내
if [ "$CSV" -eq 0 ]; then
  say "----------------------------------------------------------------"
  say "다음 단계(이 스크립트는 아무것도 바꾸지 않습니다)"
  say "  1. VULNERABLE 항목: react-server-dom-* 19.0.1 / 19.1.2 / 19.2.1 이상으로, Next.js는 브랜치별 수정본으로"
  say "  2. 이 호스트가 한 번이라도 노출됐다면: 클라우드·AI·DB·GitHub·Slack·Telegram 키 전수 로테이션"
  say "  3. COMPROMISED: authorized_keys에서 해당 줄 제거, cron·SSH 로그인·새 IAM 사용자 확인"
  say "  4. '정적 키 없음'은 안전이 아님 — EKS Pod Identity·IRSA·IMDS·K8s SA 토큰 사용 이력 확인"
  say "  (${FOUND}개 항목 보고)"
fi
exit 0
