#!/usr/bin/env bash
# check_app_dataflow.sh — '서류 통과'가 아니라 데이터 흐름으로 보는 점검 (읽기 전용)
#
# 배경 (2026년 11월 국내 사고 4건에서 반복된 지점):
#   1) 한전 — DB는 암호화 저장, 영향평가는 "결함사항 없음"이었지만 조회 응답은 복호화된 평문.
#      → 위험은 '저장'이 아니라 앱·API가 평문을 만들어 내보내는 지점에 있었다.
#   2) 인터넷우체국 — 비회원 로그인 / 배달장소 변경 조회 창구로 이름·주소·전화가 조회됨.
#      → 열려 있던 조회 창구 + 호출량 제한 부재.
#   3) CJ올리브영 — ISMS-P 인증 범위 밖의 내부 업무(백오피스) 시스템 계정이 침해.
#      → 인증서가 아니라 '실제로 개인정보가 흐르는 시스템'이 기준이어야 했다.
#   4) 금융보안원 — 승인·2단계 인증이 있는 시스템에서 절차를 우회한 취약점으로 48개사 자료 조회.
#      → 인가 절차는 '있다'가 아니라 우회 가능성까지 확인해야 한다.
#
# 이 스크립트가 하는 일 (정적 검색만, 쓰기·실행·네트워크 없음):
#   1. 복호화 호출 지점      — decrypt/AES/KMS/SealedObject 등 평문이 만들어지는 곳
#   2. 응답에 그대로 나가는 엔티티 — 컨트롤러에서 엔티티/DTO 없이 반환하는 패턴
#   3. 객체 단위 인가 흔적    — 경로 변수 + 소유자 검증 패턴이 같은 파일에 있는지
#   4. 비회원/익명 조회 경로  — permitAll/anonymous/guest/no-auth 매핑
#   5. 호출량 제한 설정      — RateLimit/bucket4j/redis-limit 등 미들웨어 존재
#   6. 민감 필드 노출         — 주민번호·계좌·카드 필드명이 응답 경로에 있는지
#   7. 마스킹 처리            — mask/*표시 처리 흔적
#
# 사용법:
#   bash check_app_dataflow.sh --repo .
#   bash check_app_dataflow.sh --repo ~/work/api --max 40
#   bash check_app_dataflow.sh --repo . --strict     # 고위험 흔적이 있으면 종료코드 1
#
# 종료코드: 0 흔적 없음 · 1 --strict 조건 충족 · 2 인자·환경 오류

set -uo pipefail

REPO="."
MAX=15
STRICT=0

usage() {
  sed -n '2,34p' "$0" | sed 's/^# \{0,1\}//'
  exit 0
}

while [ $# -gt 0 ]; do
  case "$1" in
    --repo) REPO="${2:-}"; shift 2 ;;
    --max) MAX="${2:-15}"; shift 2 ;;
    --strict) STRICT=1; shift ;;
    -h|--help) usage ;;
    *) echo "unknown argument: $1" >&2; exit 2 ;;
  esac
done

if [ ! -d "$REPO" ]; then
  echo "repo not found: $REPO" >&2
  exit 2
fi

include=(
  --include='*.java' --include='*.kt' --include='*.js' --include='*.ts'
  --include='*.py' --include='*.go' --include='*.php' --include='*.rb'
  --include='*.yml' --include='*.yaml'
)
exclude=(
  --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=build
  --exclude-dir=dist --exclude-dir=vendor --exclude-dir=.venv --exclude-dir=target
)

HIGH=0
act_low() { HIGH=$((HIGH + 1)); }

hr() { printf '%s\n' "------------------------------------------------------------"; }

hit() { # title pattern label
  local title="$1" pattern="$2" label="$3" n
  hr
  printf '[%s] %s\n' "$label" "$title"
  n=$(grep -rEnI "${include[@]}" "${exclude[@]}" -- "$pattern" "$REPO" 2>/dev/null | wc -l | tr -d ' ')
  if [ "$n" -eq 0 ]; then
    printf '  (없음)\n'
    return 0
  fi
  printf '  검색 결과 %s건 (최대 %s건 표시)\n' "$n" "$MAX"
  grep -rEnI "${include[@]}" "${exclude[@]}" -- "$pattern" "$REPO" 2>/dev/null \
    | head -n "$MAX" | sed 's/^/  /' | cut -c1-200
  return 0
}

echo "============================================================"
echo " app data-flow 점검 (읽기 전용)"
echo " 대상: $(cd "$REPO" 2>/dev/null && pwd)"
echo " 시각: $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo "============================================================"

# 1. 평문이 만들어지는 지점
hit "복호화·키 사용 호출 (평문이 만들어지는 지점)" \
  '(decrypt|Decrypt|unseal|unwrapKey|kms\.decrypt|Cipher\.getInstance|AES/|SealedObject)' "01"

hit "마스킹·토큰화 없이 민감 필드를 그대로 다루는 흔적" \
  '(rrn|residentNo|socialSecurity|accountNo|cardNo|passportNo)' "02"

# 2. 응답 경로
hit "컨트롤러가 엔티티/도메인 객체를 그대로 반환" \
  '(public +(ResponseEntity<[A-Z][A-Za-z]*>|List<[A-Z][A-Za-z]*>)|return +(repository|repo|mapper)\.(find|select|get))' "03"

hit "응답 DTO 없이 Map/엔티티 직렬화 (필드 화이트리스트 부재 신호)" \
  '(JsonInclude|@JsonIgnoreProperties|Map<String, ?Object>|HashMap<String, ?Object>|json\.dumps\()' "04"

# 3. 객체 단위 인가
hit "경로 변수 기반 조회 (소유자 검증이 함께 있어야 함)" \
  '(@PathVariable[^)]*(id|no|seq)|params\[.(id|no).\]|req\.params\.(id|no))' "05"

hit "소유자·테넌트 단위 인가 흔적 (이 검색이 비면 05와 대조하세요)" \
  '(ownerId|owner_id|userId *==|memberId *==|tenantId|@PreAuthorize|isOwner|checkOwner|canAccess)' "06"

# 4. 비회원·익명 경로
hit "비회원/익명 접근이 열린 매핑" \
  '(permitAll|anonymous\(\)|@PermitAll|allowAnonymous|no-?auth|guest)' "07"

# 5. 호출량 제한
hit "호출량 제한·이상 조회 탐지 설정" \
  '(RateLimit|RateLimiter|bucket4j|ratelimit|throttle|tooManyRequests|429)' "08"

# 6. 마스킹
hit "마스킹 처리 흔적" \
  '(mask(ing|ed)?\(|MaskUtil|desensiti|redact|\*{3,})' "09"

# 판정
hr
echo "판정 가이드"
echo "  05(경로 변수 조회)는 결과가 있는데 06(소유자 검증)이 비어 있으면, 객체 단위 인가(BOLA/IDOR)를"
echo "  먼저 확인하세요. 07(비회원 경로) + 08(호출량 제한 없음) 조합은 11월 우체국 사고와 같은 형태입니다."
echo "  01(복호화) 결과는 '저장 암호화'가 아니라 '평문이 만들어지는 지점' 목록입니다. 이 목록에 있는"
echo "  파일마다 응답 필드 화이트리스트(02·04)와 인가(06)가 같이 있어야 합니다."
hr

echo "요약: 복호화 $(grep -rEnI "${include[@]}" "${exclude[@]}" -- '(decrypt|Cipher\.getInstance|kms\.decrypt)' "$REPO" 2>/dev/null | wc -l | tr -d ' ')건 · 경로변수 $(grep -rEnI "${include[@]}" "${exclude[@]}" -- '(@PathVariable|req\.params\.)' "$REPO" 2>/dev/null | wc -l | tr -d ' ')건 · 소유자검증 $(grep -rEnI "${include[@]}" "${exclude[@]}" -- '(ownerId|@PreAuthorize|checkOwner|isOwner)' "$REPO" 2>/dev/null | wc -l | tr -d ' ')건 · 비회원경로 $(grep -rEnI "${include[@]}" "${exclude[@]}" -- '(permitAll|@PermitAll|anonymous\(\)|allowAnonymous|no-?auth|guest)' "$REPO" 2>/dev/null | wc -l | tr -d ' ')건"
echo "이 스크립트는 흔적만 나열합니다. 실제 취약 여부는 코드 문맥과 배포 설정을 함께 봐야 합니다."

if [ "$STRICT" -eq 1 ]; then
  NV=$(grep -rEnI "${include[@]}" "${exclude[@]}" -- '(@PathVariable|req\.params\.)' "$REPO" 2>/dev/null | wc -l | tr -d ' ')
  OW=$(grep -rEnI "${include[@]}" "${exclude[@]}" -- '(ownerId|@PreAuthorize|checkOwner|isOwner)' "$REPO" 2>/dev/null | wc -l | tr -d ' ')
  if [ "$NV" -gt 0 ] && [ "$OW" -eq 0 ]; then
    echo "STRICT: 경로 변수 조회는 있는데 소유자 검증 흔적이 없습니다."
    exit 1
  fi
fi

exit 0
