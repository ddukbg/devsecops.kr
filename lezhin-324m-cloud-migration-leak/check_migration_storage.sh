#!/usr/bin/env bash
# check_migration_storage.sh — 마이그레이션 후 잔여 스토리지 읽기 전용 점검
#
# 목적: 클라우드 이전이 끝난 뒤에도 남아 있는 사본(구 볼륨·스냅샷·AMI·백업·이관용 버킷)과
#       그것이 공개로 열려 있는지를 조회한다. 삭제·수정 명령은 없다.
# 원칙: describe/list/get 계열만 호출한다. 리소스를 만들거나 지우지 않는다.
#
# 사용 예:
#   ./check_migration_storage.sh --region ap-northeast-2 --profile prod-readonly
#   ./check_migration_storage.sh --all-regions --days 365 | tee migration-audit.txt
#   ./check_migration_storage.sh --local /backup --local /var/lib/migrated
#
# 옵션:
#   --region R        조회할 리전 (기본: 프로파일 리전, 없으면 ap-northeast-2)
#   --all-regions     사용 가능한 모든 리전 순회 (시간이 더 걸린다)
#   --profile P       AWS 프로파일
#   --days N          이 일수보다 오래된 리소스를 "오래된 사본"으로 표시 (기본 180)
#   --local PATH      로컬 백업 경로 나열 (여러 번 지정 가능)
#   --max-items N     버킷·스냅샷 목록 출력 상한 (기본 40)
#   -h, --help        도움말
#
# 종료 코드: 0 정상 실행(결과와 무관), 2 사용법 오류, 3 aws CLI 없음, 4 자격증명 없음

set -u

REGION=""
ALL_REGIONS=0
PROFILE=""
DAYS=180
LOCAL_PATHS=""
MAX_ITEMS=40

usage() {
  sed -n '2,26p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --region) REGION="${2:-}"; shift 2 ;;
    --all-regions) ALL_REGIONS=1; shift ;;
    --profile) PROFILE="${2:-}"; shift 2 ;;
    --days) DAYS="${2:-}"; shift 2 ;;
    --local) LOCAL_PATHS="${LOCAL_PATHS}${2:-}"$'\n'; shift 2 ;;
    --max-items) MAX_ITEMS="${2:-}"; shift 2 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage; exit 2 ;;
  esac
done

case "$DAYS" in ''|*[!0-9]*) echo "--days 는 숫자여야 합니다." >&2; exit 2 ;; esac
case "$MAX_ITEMS" in ''|*[!0-9]*) echo "--max-items 는 숫자여야 합니다." >&2; exit 2 ;; esac

AWS_ARGS=""
[ -n "$PROFILE" ] && AWS_ARGS="--profile $PROFILE"

# GNU date -d 를 쓸 수 있는지 한 번만 확인 (BSD/macOS 는 지원하지 않는다)
EPOCH_OK=0
if date -d "2020-01-01T00:00:00.000Z" +%s >/dev/null 2>&1; then EPOCH_OK=1; fi
NOW=$(date +%s)

FINDINGS=0
note()  { printf '%s\n' "$*"; }
alert() { FINDINGS=$((FINDINGS + 1)); printf '  [!] %s\n' "$*"; }
ok()    { printf '  [ok] %s\n' "$*"; }
warn()  { printf '  [-] %s\n' "$*"; }

# ISO8601 시각 → epoch. 실패하면 0
epoch_of() {
  [ "$EPOCH_OK" -eq 1 ] || { echo 0; return; }
  local t
  t=$(date -d "$1" +%s 2>/dev/null) || t=0
  echo "${t:-0}"
}

days_old() {
  local e
  e=$(epoch_of "$1")
  if [ "$e" -le 0 ]; then echo -1; return; fi
  echo $(( (NOW - e) / 86400 ))
}

awsq() { aws $AWS_ARGS "$@" --output json 2>/dev/null; }
awst() { aws $AWS_ARGS "$@" --output text 2>/dev/null; }

# ── 로컬 경로 ───────────────────────────────────────────────
check_local() {
  local path="$1" total oldest oldest_epoch
  note ""
  note "== LOCAL  $path"
  if [ ! -d "$path" ]; then
    alert "디렉터리가 없습니다: $path"
    return
  fi

  total=$(du -sm "$path" 2>/dev/null | cut -f1)
  note "  용량 합계: ${total:-?} MB"
  note "  하위 디렉터리 (최근 수정순 10개):"
  find "$path" -mindepth 1 -maxdepth 1 -type d -printf '%TY-%Tm-%Td %p\n' 2>/dev/null | sort -r | head -10 | sed 's/^/    /'

  oldest=$(find "$path" -type f -printf '%TY-%Tm-%Td %p\n' 2>/dev/null | sort | head -1)
  [ -n "$oldest" ] && note "  가장 오래된 파일: $oldest"

  oldest_epoch=$(find "$path" -type f -printf '%T@\n' 2>/dev/null | sort -n | head -1 | cut -d. -f1)
  if [ -n "$oldest_epoch" ] && [ /"$oldest_epoch" -gt 0 ] 2>/dev/null; then
    if [ $(( (NOW - oldest_epoch) / 86400 )) -gt "$DAYS" ]; then
      alert "$DAYS 일보다 오래된 파일이 있습니다. 보존기간·파기 대상인지 확인하세요."
    fi
  fi

  note "  권한이 넓은 항목(others 쓰기):"
  local wide
  wide=$(find "$path" -maxdepth 2 -perm -o+w -printf '    %M %p\n' 2>/dev/null | head -10)
  if [ -n "$wide" ]; then
    printf '%s\n' "$wide"
    alert "others-write 권한이 있는 항목이 있습니다."
  else
    ok "others-write 항목 없음"
  fi
}

if [ -n "$LOCAL_PATHS" ]; then
  while IFS= read -r p; do
    [ -n "$p" ] && check_local "$p"
  done <<EOF
$LOCAL_PATHS
EOF
fi

if ! command -v aws >/dev/null 2>&1; then
  note ""
  note "[!] aws CLI가 없어 AWS 조회는 건너뜁니다. (로컬 점검만 수행)"
  exit 3
fi

if ! aws $AWS_ARGS sts get-caller-identity --output text >/dev/null 2>&1; then
  note ""
  note "[!] AWS 자격증명을 확인할 수 없습니다. --profile 로 읽기 전용 프로파일을 지정하세요."
  exit 4
fi

note ""
note "== AWS  identity: $(awst sts get-caller-identity --query Arn)"

if [ "$ALL_REGIONS" -eq 1 ]; then
  REGIONS=$(awst ec2 describe-regions --query 'Regions[].RegionName')
else
  if [ -z "$REGION" ]; then
    REGION=$(aws $AWS_ARGS configure get region 2>/dev/null)
    [ -z "$REGION" ] && REGION="ap-northeast-2"
  fi
  REGIONS="$REGION"
fi

# ── S3 ─────────────────────────────────────────────────────
note ""
note "== S3  퍼블릭 노출과 이관용 버킷"
BUCKET_LIST=$(awst s3api list-buckets --query 'Buckets[].Name')
if [ -z "$BUCKET_LIST" ]; then
  warn "버킷을 조회하지 못했거나 없습니다."
else
  NB=0
  for b in $BUCKET_LIST; do
    [ -z "$b" ] && continue
    NB=$((NB + 1))
    if [ "$NB" -gt "$MAX_ITEMS" ]; then
      warn "버킷 ${MAX_ITEMS}개까지만 상세 조회했습니다. 전체 목록은 list-buckets 로 확인하세요."
      break
    fi

    case "$b" in
      *migrat*|*temp*|*stage*|*legacy*|*old*|*backup*|*bak*)
        note "  · $b   (이관·임시·백업으로 보이는 이름)" ;;
      *) note "  · $b" ;;
    esac

    IS_PUBLIC=$(awst s3api get-bucket-policy-status --bucket "$b" --query 'PolicyStatus.IsPublic' 2>/dev/null)
    [ "$IS_PUBLIC" = "True" ] && alert "$b 버킷 정책이 퍼블릭입니다."

    PAB=$(awst s3api get-public-access-block --bucket "$b" \
      --query 'PublicAccessBlockConfiguration.[BlockPublicAcls,BlockPublicPolicy,IgnorePublicAcls,RestrictPublicBuckets]' 2>/dev/null)
    if [ -z "$PAB" ]; then
      alert "$b 퍼블릭 액세스 차단 설정이 없습니다."
    elif printf '%s' "$PAB" | grep -q "False"; then
      alert "$b 퍼블릭 액세스 차단 항목 중 꺼진 것이 있습니다: $(printf '%s' "$PAB" | tr '\t' ' ')"
    else
      ok "$b 퍼블릭 액세스 차단 4개 항목 모두 켜짐"
    fi

    ACL_OPEN=$(awst s3api get-bucket-acl --bucket "$b" \
      --query 'Grants[?Grantee.URI!=null].Grantee.URI' 2>/dev/null)
    [ -n "$ACL_OPEN" ] && alert "$b ACL에 AllUsers/AuthenticatedUsers 그랜트가 있습니다: $ACL_OPEN"
  done
fi

# ── 리전별 EC2 / 스냅샷 / AMI ───────────────────────────────
for R in $REGIONS; do
  [ -z "$R" ] && continue
  note ""
  note "== REGION  $R"

  VOLS=$(awst ec2 describe-volumes --region "$R" --filters Name=status,Values=available \
    --query 'Volumes[].[VolumeId,Size,CreateTime,Encrypted]')
  if [ -z "$VOLS" ]; then
    ok "미연결(available) 볼륨 없음"
  else
    alert "미연결 볼륨이 있습니다 (이전 후 회수하지 않은 디스크 후보):"
    printf '%s\n' "$VOLS" | head -"$MAX_ITEMS" | while IFS=$'\t' read -r vid sz ct enc; do
      printf '      %s  %sGB  %s  encrypted=%s\n' "$vid" "$sz" "$ct" "$enc"
    done
  fi

  SNAPS=$(awst ec2 describe-snapshots --region "$R" --owner-ids self \
    --query 'Snapshots[].[SnapshotId,VolumeSize,StartTime,Encrypted]')
  if [ -z "$SNAPS" ]; then
    ok "자체 소유 스냅샷 없음"
  else
    CNT=$(printf '%s\n' "$SNAPS" | grep -c . )
    note "  자체 스냅샷 ${CNT}개"
    OLDN=0; SHOWN=0
    while IFS=$'\t' read -r sid sz st enc; do
      [ -z "$sid" ] && continue
      d=$(days_old "$st")
      if [ "$d" -ge 0 ] && [ "$d" -gt "$DAYS" ]; then
        OLDN=$((OLDN + 1))
        if [ "$SHOWN" -lt 5 ]; then
          printf '      오래됨 %s일  %s  %sGB  %s\n' "$d" "$sid" "$sz" "$st"
          SHOWN=$((SHOWN + 1))
        fi
      fi
    done <<EOF2
$SNAPS
EOF2
    if [ "$OLDN" -gt 0 ]; then
      alert "$DAYS 일이 지난 스냅샷 ${OLDN}개. 보존기간과 삭제 계획을 확인하세요."
    else
      ok "$DAYS 일 초과 스냅샷 없음"
    fi
    if [ "$EPOCH_OK" -eq 0 ]; then
      warn "이 시스템의 date 는 ISO8601 해석(-d)을 지원하지 않아 스냅샷 나이는 계산하지 못했습니다."
    fi

    FIRST_SNAP=$(printf '%s\n' "$SNAPS" | head -1 | cut -f1)
    if [ -n "$FIRST_SNAP" ]; then
      OPEN=$(awst ec2 describe-snapshot-attribute --region "$R" --attribute createVolumePermission \
        --snapshot-id "$FIRST_SNAP" --query 'CreateVolumePermissions[?Group==`all`].[Group]' 2>/dev/null)
      [ -n "$OPEN" ] && alert "스냅샷 $FIRST_SNAP 에 전체 공유(all) 권한이 있습니다."
    fi
  fi

  AMIS=$(awst ec2 describe-images --region "$R" --owners self \
    --query 'Images[].[ImageId,Public,CreationDate,Name]')
  if [ -z "$AMIS" ]; then
    ok "자체 AMI 없음"
  else
    note "  자체 AMI:"
    printf '%s\n' "$AMIS" | head -"$MAX_ITEMS" | awk -F'\t' '{printf "    %s  public=%s  %s  %s\n", $1, $2, $3, $4}' 2>/dev/null || printf '%s\n' "$AMIS" | head -"$MAX_ITEMS" | sed 's/\t/  /g; s/^/    /'
    if printf '%s\n' "$AMIS" | grep -q $'\tTrue\t'; then
      alert "퍼블릭 AMI가 있습니다."
    fi
  fi
done

# ── RDS 수동 스냅샷 ────────────────────────────────────────
for R in $REGIONS; do
  [ -z "$R" ] && continue
  RSNAP=$(awst rds describe-db-snapshots --region "$R" --snapshot-type manual \
    --query 'DBSnapshots[].[DBSnapshotIdentifier,SnapshotCreateTime,Engine,AllocatedStorage]')
  [ -z "$RSNAP" ] && continue
  note ""
  note "== RDS  $R  수동 스냅샷"
  printf '%s\n' "$RSNAP" | head -"$MAX_ITEMS" | sed 's/\t/  /g; s/^/    /'
  alert "수동 DB 스냅샷이 있습니다. 보존기간과 공유 설정(describe-db-snapshot-attributes)을 확인하세요."
done

# ── 요약 ───────────────────────────────────────────────────
note ""
note "== 요약"
if [ "$FINDINGS" -eq 0 ]; then
  note "  [!] 표시된 항목 없음. 이 스크립트는 공개 노출과 미연결 리소스만 본다."
else
  note "  확인 필요 ${FINDINGS}건. 각 항목의 소유자·용도·삭제 계획을 확인하세요."
fi
note ""
note "판단 기준"
note "  - 이관이 끝난 뒤 남은 볼륨·스냅샷·AMI·버킷은 사본이다. 새 시스템이 정상이어도 사본은 별개다."
note "  - 퍼블릭 액세스 차단이 없는 버킷은 정책·ACL이 퍼블릭이 아니어도 먼저 막는다."
note "  - 스냅샷·AMI 공유는 계정 단위 권한이라 삭제 전까지 복원 경로가 된다."
note "  - 암호화 여부만 보지 않는다. 키 접근 권한(KMS)과 복호화 경로를 함께 본다."
