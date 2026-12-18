#!/usr/bin/env bash
# check_cf_oidc_trust.sh — Cloudflare Workers federated_credentials (OIDC) 도입 점검 · 읽기 전용
#
# 확인하는 것
#   1) Worker 설정(wrangler.jsonc / wrangler.toml / wrangler.json / cloudflare.config.ts)에
#      federated_credentials · oidc_tokens 바인딩과 내장 프로바이더(aws·gcp·anthropic·openai) 선언
#   2) compatibility_date 값 (문서 예시는 배포 날짜. 릴리스일 2026-12-16 이전이면 경고)
#   3) oidc_tokens를 같은 애플리케이션 Worker에 두었는지(게이트웨이 분리 권장), workers_dev 공개 여부
#   4) Preview 바인딩(previews.federated_credentials) 선언 여부
#   5) .env / .dev.vars 에 정적 클라우드·AI 자격증명이 남아 있는지
#   6) AWS IAM 신뢰 정책(--trust-policy JSON)에서
#        - issuer가 /federated 인지(계정 루트 issuer를 신뢰하면 FAIL)
#        - sub 가 worker:<WORKER_ID> 정확 일치인지(와일드카드·Preview subject → FAIL/WARN)
#        - aud · Bool sts:RoleAuthorizedByIdp=true 조건
#
# 이 스크립트는 아무것도 바꾸지 않습니다(읽기 전용). 파일을 수정·삭제하지 않고 읽기만 합니다.
#
# 사용법
#   bash check_cf_oidc_trust.sh                          # 현재 디렉터리 점검
#   bash check_cf_oidc_trust.sh --dir ./app              # 설정 디렉터리 지정
#   bash check_cf_oidc_trust.sh --trust-policy trust-policy.json
#   bash check_cf_oidc_trust.sh --dir ./app --trust-policy a.json --trust-policy b.json --json
#   bash check_cf_oidc_trust.sh --self-test              # 판정 규칙 자체 검사
#
# 종료 코드: 0 FAIL 없음, 1 FAIL 있음, 2 사용법 오류
# (AWS IAM 신뢰 정책 JSON은 python3로 읽습니다. 없으면 그 항목만 건너뜁니다.)

set -u

JSON=0
SELF=0
DIR="."
TRUST_FILES=""
STRICT=0
while [ $# -gt 0 ]; do
  case "$1" in
    --json) JSON=1 ;;
    --self-test) SELF=1 ;;
    --strict) STRICT=1 ;;
    --dir) shift; DIR="${1:-}"; [ -n "$DIR" ] || { echo "--dir 경로가 필요합니다" >&2; exit 2; } ;;
    --trust-policy) shift; [ -n "${1:-}" ] || { echo "--trust-policy 경로가 필요합니다" >&2; exit 2; }
      if [ -z "$TRUST_FILES" ]; then TRUST_FILES="$1"; else TRUST_FILES="$TRUST_FILES
$1"; fi ;;
    -h|--help) sed -n '2,30p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
  shift
done

FAILS=0
WARNS=0
PASSES=0
INFOS=0
OUT_JSON=""

reset_counters() { FAILS=0; WARNS=0; PASSES=0; INFOS=0; OUT_JSON=""; }

emit_to() { # json_mode level id message
  local jmode="$1" level="$2" id="$3" msg="$4"
  if [ "$jmode" -eq 0 ]; then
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

emit() { # level id message
  local level="$1" id="$2" msg="$3"
  case "$level" in
    PASS) PASSES=$((PASSES+1)) ;;
    WARN) WARNS=$((WARNS+1)) ;;
    FAIL) FAILS=$((FAILS+1)) ;;
    INFO) INFOS=$((INFOS+1)) ;;
  esac
  emit_to "$JSON" "$level" "$id" "$msg"
}

# ---------------------------------------------------------------- 판정 함수
# issuer_verdict <Federated principal> → federated | root | other
issuer_verdict() {
  local v="$1"
  v="${v%\"}"; v="${v#\"}"
  case "$v" in
    *oidc.cloudflare.com/accounts/*/federated|*oidc.cloudflare.com/accounts/*/federated/)
      echo "federated" ;;
    *oidc.cloudflare.com/accounts/*)
      # /federated 로 끝나지 않으면 계정 루트 issuer
      if printf '%s' "$v" | grep -Eq 'oidc\.cloudflare\.com/accounts/[^/]+/?$'; then echo "root"; else echo "other"; fi ;;
    "") echo "empty" ;;
    *) echo "other" ;;
  esac
}

# sub_verdict <sub 값> → exact | preview | wildcard | empty | other
sub_verdict() {
  local v="$1"
  case "$v" in
    "") echo "empty"; return ;;
    *"*"*|*"?"*) echo "wildcard"; return ;;
    worker:*":preview:"*) echo "preview"; return ;;
  esac
  if printf '%s' "$v" | grep -Eq '^worker:[A-Za-z0-9_-]+$'; then echo "exact"; else echo "other"; fi
}

# compat_verdict <YYYY-MM-DD> → ok | old | missing | bad
compat_verdict() {
  local v="$1"
  v="${v//\"/}"; v="${v// /}"
  [ -z "$v" ] && { echo "missing"; return; }
  if ! printf '%s' "$v" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'; then echo "bad"; return; fi
  if [ "$v" \< "2026-12-16" ]; then echo "old"; else echo "ok"; fi
}

# provider_verdict <provider> → builtin | custom | empty
provider_verdict() {
  case "$(printf '%s' "$1" | tr 'A-Z' 'a-z' | tr -d '"' | tr -d "'" | tr -d ' ')" in
    aws|gcp|google|google-cloud|anthropic|openai) echo "builtin" ;;
    "") echo "empty" ;;
    *) echo "custom" ;;
  esac
}

# ---------------------------------------------------------------- 신뢰 정책 판정 (python3)
trust_policy_checks() { # file
  local file="$1"
  python3 - "$file" <<'PY'
import json, sys, re

def out(level, ident, msg):
    print(f"{level}\t{ident}\t{msg}")

path = sys.argv[1]
try:
    with open(path, "r", encoding="utf-8") as fh:
        doc = json.load(fh)
except Exception as exc:
    out("FAIL", "policy-json", f"{path}: JSON을 읽지 못했습니다 ({exc.__class__.__name__})")
    sys.exit(0)

stmts = doc.get("Statement", [])
if isinstance(stmts, dict):
    stmts = [stmts]

if not stmts:
    out("WARN", "policy-empty", f"{path}: Statement가 비어 있습니다")
    sys.exit(0)

for i, st in enumerate(stmts):
    if not isinstance(st, dict):
        continue
    act = st.get("Action", "")
    acts = act if isinstance(act, list) else [act]
    if "sts:AssumeRoleWithWebIdentity" not in acts and "*" not in acts:
        continue
    sid = str(st.get("Sid") or f"stmt{i+1}")
    tag = f"{path} [{sid}]"

    principal = st.get("Principal", {})
    fed = ""
    if isinstance(principal, dict):
        fed = principal.get("Federated", "")
        if isinstance(fed, list):
            fed = fed[0] if fed else ""
    fed = str(fed).strip()

    # 1) issuer
    if not fed:
        out("FAIL", "issuer", f"{tag}: Principal.Federated 가 없습니다")
    elif fed.rstrip("/").endswith("/federated"):
        if "oidc.cloudflare.com/accounts/" in fed:
            out("PASS", "issuer", f"{tag}: /federated issuer를 신뢰합니다")
        else:
            out("WARN", "issuer", f"{tag}: oidc.cloudflare.com이 아닌 Federated issuer: {fed}")
    elif "oidc.cloudflare.com/accounts/" in fed:
        out("FAIL", "issuer", f"{tag}: 계정 루트 issuer를 신뢰합니다 — 배포 권한자가 oidc_tokens 바인딩으로 getToken()을 꺼낼 수 있습니다")
    else:
        out("WARN", "issuer", f"{tag}: 예상 밖의 Federated issuer: {fed}")

    # 2) conditions
    cond = st.get("Condition", {})
    if not isinstance(cond, dict):
        cond = {}
    sub_entries = []   # (op, key, value)
    sublike = []
    aud_entries = []
    idp_val = None
    exec_entries = []
    for op, kv in cond.items():
        if not isinstance(kv, dict):
            continue
        for k, v in kv.items():
            vals = v if isinstance(v, list) else [v]
            k_s = str(k)
            for val in vals:
                sval = str(val).lower() if isinstance(val, bool) else str(val)
                if k_s.lower() == "sts:roleauthorizedbyidp":
                    idp_val = sval
                if k_s.endswith(":sub") or k_s.lower() == "sub":
                    sub_entries.append((op, k_s, str(val)))
                    if op == "StringLike":
                        sublike.append(str(val))
                if k_s.endswith(":aud") or k_s.lower() == "aud":
                    aud_entries.append((op, k_s, str(val)))
                if k_s.endswith(":execution") or k_s.lower() == "execution":
                    exec_entries.append((op, k_s, str(val)))

    # 2a) sub
    if not sub_entries:
        out("FAIL", "sub", f"{tag}: sub 조건이 없습니다 — worker:<WORKER_ID> StringEquals가 필요합니다")
    else:
        bad_wild = sorted(set(v for _, _, v in sub_entries if "*" in v or "?" in v))
        preview = [v for _, _, v in sub_entries if ":preview:" in v]
        exact = [v for op, _, v in sub_entries
                 if op == "StringEquals" and re.match(r"^worker:[A-Za-z0-9_-]+$", v)]
        if sublike or bad_wild:
            out("FAIL", "sub", f"{tag}: sub에 와일드카드가 있습니다 ({'; '.join(bad_wild)[:80]}) — exact StringEquals worker:<WORKER_ID>")
        elif preview:
            out("WARN", "sub", f"{tag}: Preview subject(:preview:)를 허용합니다 — 프로덕션 역할은 정확 일치여야 합니다")
        elif exact and len(exact) == len([1 for _, _, v in sub_entries if re.match(r"^worker:[A-Za-z0-9_-]+$", v)]):
            out("PASS", "sub", f"{tag}: sub가 worker:<WORKER_ID> 정확 일치(StringEquals)입니다")
        else:
            out("WARN", "sub", f"{tag}: sub 조건 값을 확인하세요 ({'; '.join(v for _, _, v in sub_entries)[:80]})")

    # 2b) aud
    if not aud_entries:
        out("WARN", "aud", f"{tag}: aud 조건이 없습니다 — StringEquals ...:aud = sts.amazonaws.com 권장")
    else:
        vals = [v for _, _, v in aud_entries]
        if any(v == "sts.amazonaws.com" for v in vals):
            out("PASS", "aud", f"{tag}: aud=sts.amazonaws.com")
        else:
            out("INFO", "aud", f"{tag}: aud={', '.join(vals)[:80]}")

    # 2c) sts:RoleAuthorizedByIdp
    if idp_val == "true":
        out("PASS", "idp", f"{tag}: Bool sts:RoleAuthorizedByIdp=true")
    else:
        out("WARN", "idp", f"{tag}: Bool sts:RoleAuthorizedByIdp=true 조건이 없습니다 — 바인딩 토큰만 받도록 추가 권장")

    # 2d) execution claim note
    if exec_entries:
        out("INFO", "execution", f"{tag}: execution 조건 있음 ({'; '.join(v for _, _, v in exec_entries)[:60]})")
    else:
        out("INFO", "execution", f"{tag}: execution=deployed 조건 없음(Provider가 지원하면 Preview 차단에 함께 사용)")
PY
}

# ---------------------------------------------------------------- self-test
if [ "$SELF" -eq 1 ]; then
  JSON=0
  T=0
  F=0
  ck() { # label actual expected
    T=$((T+1))
    if [ "$2" = "$3" ]; then
      printf 'PASS %-52s %s\n' "$1" "$2"
    else
      printf 'FAIL %-52s got=%s want=%s\n' "$1" "$2" "$3"
      F=$((F+1))
    fi
  }
  ck "issuer_verdict ARN /federated" "$(issuer_verdict 'arn:aws:iam::123456789012:oidc-provider/oidc.cloudflare.com/accounts/abc/federated')" "federated"
  ck "issuer_verdict URL /federated" "$(issuer_verdict 'https://oidc.cloudflare.com/accounts/abc/federated')" "federated"
  ck "issuer_verdict URL /federated/" "$(issuer_verdict 'https://oidc.cloudflare.com/accounts/abc/federated/')" "federated"
  ck "issuer_verdict ARN root" "$(issuer_verdict 'arn:aws:iam::123456789012:oidc-provider/oidc.cloudflare.com/accounts/abc')" "root"
  ck "issuer_verdict URL root" "$(issuer_verdict 'https://oidc.cloudflare.com/accounts/abc')" "root"
  ck "issuer_verdict other" "$(issuer_verdict 'https://token.actions.githubusercontent.com')" "other"
  ck "issuer_verdict empty" "$(issuer_verdict '')" "empty"
  ck "sub_verdict exact" "$(sub_verdict 'worker:0123abcd')" "exact"
  ck "sub_verdict preview" "$(sub_verdict 'worker:0123abcd:preview:p-1')" "preview"
  ck "sub_verdict wildcard" "$(sub_verdict 'worker:0123abcd*')" "wildcard"
  ck "sub_verdict qmark" "$(sub_verdict 'worker:0123abc?')" "wildcard"
  ck "sub_verdict empty" "$(sub_verdict '')" "empty"
  ck "sub_verdict other" "$(sub_verdict 'system:serviceaccount:x')" "other"
  ck "compat_verdict 2026-12-18" "$(compat_verdict '2026-12-18')" "ok"
  ck "compat_verdict 2026-12-16" "$(compat_verdict '2026-12-16')" "ok"
  ck "compat_verdict 2026-12-15" "$(compat_verdict '2026-12-15')" "old"
  QV='"2026-12-18"'
  ck "compat_verdict quoted" "$(compat_verdict "$QV")" "ok"
  ck "compat_verdict empty" "$(compat_verdict '')" "missing"
  ck "compat_verdict bad" "$(compat_verdict 'today')" "bad"
  ck "provider_verdict aws" "$(provider_verdict aws)" "builtin"
  ck "provider_verdict gcp" "$(provider_verdict gcp)" "builtin"
  ck "provider_verdict anthropic" "$(provider_verdict anthropic)" "builtin"
  ck "provider_verdict openai" "$(provider_verdict openai)" "builtin"
  ck "provider_verdict azure" "$(provider_verdict azure)" "custom"
  ck "provider_verdict empty" "$(provider_verdict '')" "empty"

  if command -v python3 >/dev/null 2>&1; then
    TD=$(mktemp -d)
    trap 'rm -rf "$TD"' EXIT
    cat > "$TD/ok.json" <<'JSON'
{"Version":"2012-10-17","Statement":[{"Sid":"Ok","Effect":"Allow","Principal":{"Federated":"arn:aws:iam::123456789012:oidc-provider/oidc.cloudflare.com/accounts/abc/federated"},"Action":"sts:AssumeRoleWithWebIdentity","Condition":{"StringEquals":{"oidc.cloudflare.com/accounts/abc/federated:aud":"sts.amazonaws.com","oidc.cloudflare.com/accounts/abc/federated:sub":"worker:w123"},"Bool":{"sts:RoleAuthorizedByIdp":"true"}}}]}
JSON
    cat > "$TD/root.json" <<'JSON'
{"Version":"2012-10-17","Statement":[{"Sid":"Root","Effect":"Allow","Principal":{"Federated":"arn:aws:iam::123456789012:oidc-provider/oidc.cloudflare.com/accounts/abc"},"Action":"sts:AssumeRoleWithWebIdentity","Condition":{"StringEquals":{"oidc.cloudflare.com/accounts/abc:aud":"sts.amazonaws.com","oidc.cloudflare.com/accounts/abc:sub":"worker:w123"},"Bool":{"sts:RoleAuthorizedByIdp":"true"}}}]}
JSON
    cat > "$TD/star.json" <<'JSON'
{"Version":"2012-10-17","Statement":[{"Sid":"Star","Effect":"Allow","Principal":{"Federated":"arn:aws:iam::123456789012:oidc-provider/oidc.cloudflare.com/accounts/abc/federated"},"Action":"sts:AssumeRoleWithWebIdentity","Condition":{"StringEquals":{"oidc.cloudflare.com/accounts/abc/federated:aud":"sts.amazonaws.com"},"StringLike":{"oidc.cloudflare.com/accounts/abc/federated:sub":"worker:*"}}}]}
JSON
    cat > "$TD/preview.json" <<'JSON'
{"Version":"2012-10-17","Statement":[{"Sid":"Prev","Effect":"Allow","Principal":{"Federated":"https://oidc.cloudflare.com/accounts/abc/federated"},"Action":"sts:AssumeRoleWithWebIdentity","Condition":{"StringEquals":{"oidc.cloudflare.com/accounts/abc/federated:aud":"sts.amazonaws.com","oidc.cloudflare.com/accounts/abc/federated:sub":"worker:w123:preview:p9"},"Bool":{"sts:RoleAuthorizedByIdp":"true"}}}]}
JSON
    cat > "$TD/nosub.json" <<'JSON'
{"Version":"2012-10-17","Statement":[{"Sid":"NoSub","Effect":"Allow","Principal":{"Federated":"https://oidc.cloudflare.com/accounts/abc/federated"},"Action":"sts:AssumeRoleWithWebIdentity","Condition":{"StringEquals":{"oidc.cloudflare.com/accounts/abc/federated:aud":"sts.amazonaws.com"}}}]}
JSON
    cat > "$TD/noidp.json" <<'JSON'
{"Version":"2012-10-17","Statement":[{"Sid":"NoIdp","Effect":"Allow","Principal":{"Federated":"https://oidc.cloudflare.com/accounts/abc/federated"},"Action":"sts:AssumeRoleWithWebIdentity","Condition":{"StringEquals":{"oidc.cloudflare.com/accounts/abc/federated:aud":"sts.amazonaws.com","oidc.cloudflare.com/accounts/abc/federated:sub":"worker:w123"}}}]}
JSON
    has() { # file level id
      trust_policy_checks "$1" 2>/dev/null | grep -q "^$2	$3	"
    }
    ck "policy ok issuer PASS"  "$(has "$TD/ok.json" PASS issuer && echo y || echo n)" "y"
    ck "policy ok sub PASS"     "$(has "$TD/ok.json" PASS sub && echo y || echo n)" "y"
    ck "policy ok aud PASS"     "$(has "$TD/ok.json" PASS aud && echo y || echo n)" "y"
    ck "policy ok idp PASS"     "$(has "$TD/ok.json" PASS idp && echo y || echo n)" "y"
    ck "policy root issuer FAIL" "$(has "$TD/root.json" FAIL issuer && echo y || echo n)" "y"
    ck "policy root sub still exact PASS" "$(has "$TD/root.json" PASS sub && echo y || echo n)" "y"
    ck "policy star sub FAIL"   "$(has "$TD/star.json" FAIL sub && echo y || echo n)" "y"
    ck "policy star idp WARN"   "$(has "$TD/star.json" WARN idp && echo y || echo n)" "y"
    ck "policy preview sub WARN" "$(has "$TD/preview.json" WARN sub && echo y || echo n)" "y"
    ck "policy preview issuer PASS" "$(has "$TD/preview.json" PASS issuer && echo y || echo n)" "y"
    ck "policy nosub sub FAIL"  "$(has "$TD/nosub.json" FAIL sub && echo y || echo n)" "y"
    ck "policy noidp idp WARN"  "$(has "$TD/noidp.json" WARN idp && echo y || echo n)" "y"
    out=$(trust_policy_checks "$TD/missing.json" 2>/dev/null)
    ck "policy missing FAIL" "$(printf '%s' "$out" | grep -q '^FAIL	policy-json	' && echo y || echo n)" "y"
  else
    echo "SKIP trust-policy self-test (python3 없음)"
  fi
  echo "-----"
  echo "self-test: $T checks, $F failure(s)"
  [ "$F" -eq 0 ] && exit 0 || exit 1
fi

# ---------------------------------------------------------------- host checks
if [ ! -d "$DIR" ]; then
  echo "디렉터리가 없습니다: $DIR" >&2
  exit 2
fi

CONFIGS=""
for f in "$DIR"/wrangler.jsonc "$DIR"/wrangler.json "$DIR"/wrangler.toml "$DIR"/cloudflare.config.ts; do
  [ -f "$f" ] && CONFIGS="$CONFIGS
$f"
done
CONFIGS=$(printf '%s' "$CONFIGS" | sed '/^$/d')

HAS_FED=0
HAS_OIDC=0
if [ -z "$CONFIGS" ]; then
  emit INFO "config" "Worker 설정 파일(wrangler.jsonc·wrangler.toml·wrangler.json·cloudflare.config.ts)을 $DIR 에서 찾지 못했습니다"
else
  while IFS= read -r cfg; do
    [ -z "$cfg" ] && continue
    if grep -Eq 'federated_credentials|federatedCredential' "$cfg" 2>/dev/null; then
      HAS_FED=1
      emit PASS "binding" "$(basename "$cfg"): federated_credentials 선언을 찾았습니다"
    fi
    if grep -Eq 'oidc_tokens|oidcToken' "$cfg" 2>/dev/null; then
      HAS_OIDC=1
      emit PASS "binding" "$(basename "$cfg"): oidc_tokens 선언을 찾았습니다"
    fi

    # providers
    provs=$(grep -Eo '"?provider"?[[:space:]]*[:=][[:space:]]*"?[A-Za-z0-9_-]+"?' "$cfg" 2>/dev/null \
            | sed -E 's/.*[:=][[:space:]]*"?//; s/"$//' | sort -u)
    if [ -n "$provs" ]; then
      while IFS= read -r p; do
        [ -z "$p" ] && continue
        case "$(provider_verdict "$p")" in
          builtin) emit PASS "provider" "$(basename "$cfg"): provider=$p (내장 어댑터)" ;;
          custom) emit WARN "provider" "$(basename "$cfg"): provider=$p — 내장 어댑터는 aws·gcp·anthropic·openai 4곳입니다. 게이트웨이 Worker + oidc_tokens 조합을 검토하세요" ;;
        esac
      done <<EOF_P
$provs
EOF_P
    fi

    # compatibility_date
    cdate=$(grep -Eo 'compatibility_date"?[[:space:]]*[:=][[:space:]]*"?[0-9]{4}-[0-9]{2}-[0-9]{2}' "$cfg" 2>/dev/null | head -1 | grep -Eo '[0-9]{4}-[0-9]{2}-[0-9]{2}')
    if [ -z "$cdate" ]; then
      cdate=$(grep -Eo 'compatibilityDate[[:space:]]*:[[:space:]]*"[0-9]{4}-[0-9]{2}-[0-9]{2}"' "$cfg" 2>/dev/null | head -1 | grep -Eo '[0-9]{4}-[0-9]{2}-[0-9]{2}')
      [ -z "$cdate" ] && cdate=$(grep -Eo 'compatibilityDate[[:space:]]*:[[:space:]]*isPreview[^,]*' "$cfg" 2>/dev/null | grep -Eo '[0-9]{4}-[0-9]{2}-[0-9]{2}' | head -1)
    fi
    case "$(compat_verdict "$cdate")" in
      ok) emit PASS "compat-date" "$(basename "$cfg"): compatibility_date=$cdate" ;;
      old) emit WARN "compat-date" "$(basename "$cfg"): compatibility_date=$cdate — 릴리스(2026-12-16) 이전 날짜입니다. 문서는 배포 날짜로 설정하라고 안내합니다" ;;
      missing) emit INFO "compat-date" "$(basename "$cfg"): compatibility_date를 찾지 못했습니다(변수·조건식일 수 있음)" ;;
      bad) emit WARN "compat-date" "$(basename "$cfg"): compatibility_date 형식을 확인하세요" ;;
    esac

    # preview / workers_dev
    if [ "$HAS_FED" -eq 1 ] || [ "$HAS_OIDC" -eq 1 ]; then
      if ! grep -Eq 'previews|isPreview' "$cfg" 2>/dev/null; then
        emit INFO "previews" "$(basename "$cfg"): Preview 바인딩(previews.federated_credentials / isPreview 분기) 선언을 찾지 못했습니다 — Preview는 프로덕션 바인딩을 상속하지 않습니다"
      else
        emit PASS "previews" "$(basename "$cfg"): Preview 바인딩 분기를 찾았습니다"
      fi
    fi
    if [ "$HAS_OIDC" -eq 1 ]; then
      if grep -Eq 'workers_dev"?[[:space:]]*[:=][[:space:]]*false|workersDev[[:space:]]*:[[:space:]]*false' "$cfg" 2>/dev/null; then
        emit PASS "gateway-public" "$(basename "$cfg"): oidc_tokens Worker의 공개 URL을 막았습니다(workers_dev=false)"
      else
        emit WARN "gateway-public" "$(basename "$cfg"): oidc_tokens 바인딩이 있는데 workers_dev=false 표시가 없습니다 — 게이트웨이 Worker는 공개 URL 없이 서비스 바인딩으로만 부르도록 문서가 권장합니다"
      fi
    fi
  done <<EOF_C
$CONFIGS
EOF_C

  if [ "$HAS_FED" -eq 1 ] && [ "$HAS_OIDC" -eq 1 ]; then
    emit WARN "issuer-boundary" "같은 설정에 federated_credentials와 oidc_tokens가 함께 있습니다 — getToken()이 Worker 메모리로 JWT를 넣습니다. oidc_tokens는 별도 게이트웨이 Worker로 분리하고 애플리케이션 Worker는 서비스 바인딩으로 부르세요"
  fi
  if [ "$HAS_FED" -eq 0 ] && [ "$HAS_OIDC" -eq 0 ]; then
    emit INFO "binding" "설정에서 federated_credentials · oidc_tokens 선언을 찾지 못했습니다"
  fi
fi

# 정적 자격증명이 .env / .dev.vars 에 남아 있는지 (이름만 보고 값은 출력하지 않습니다)
for ef in "$DIR"/.env "$DIR"/.dev.vars "$DIR"/.env.local; do
  [ -f "$ef" ] || continue
  hits=$(grep -Eo '^[[:space:]]*(AWS_ACCESS_KEY_ID|AWS_SECRET_ACCESS_KEY|AWS_SESSION_TOKEN|OPENAI_API_KEY|ANTHROPIC_API_KEY|GOOGLE_APPLICATION_CREDENTIALS)[[:space:]]*=' "$ef" 2>/dev/null | sed -E 's/[[:space:]]*=//; s/^[[:space:]]*//' | sort -u | tr '\n' ' ')
  if [ -n "$hits" ]; then
    if [ "$HAS_FED" -eq 1 ]; then
      emit WARN "static-keys" "$(basename "$ef"): 정적 자격증명 이름이 남아 있습니다: $hits — 연동한 뒤에는 지우고 회전하세요"
    else
      emit INFO "static-keys" "$(basename "$ef"): 정적 자격증명 이름이 있습니다: $hits"
    fi
  fi
done

# ---------------------------------------------------------------- trust policies
if [ -z "$TRUST_FILES" ]; then
  emit INFO "trust-policy" "IAM 신뢰 정책 파일은 --trust-policy PATH 로 지정하면 /federated issuer·정확 sub·aud·sts:RoleAuthorizedByIdp 조건을 검사합니다"
else
  if ! command -v python3 >/dev/null 2>&1; then
    emit WARN "trust-policy" "python3가 없어 신뢰 정책 JSON 검사를 건너뜁니다"
  else
    while IFS= read -r tf; do
      [ -z "$tf" ] && continue
      if [ ! -f "$tf" ]; then
        emit FAIL "policy-file" "신뢰 정책 파일이 없습니다: $tf"
        continue
      fi
      emit INFO "policy-file" "신뢰 정책 검사: $tf"
      while IFS=$'\t' read -r lvl ident msg; do
        [ -z "${lvl:-}" ] && continue
        emit "$lvl" "$ident" "$msg"
      done <<EOF_P
$(trust_policy_checks "$tf" 2>/dev/null)
EOF_P
    done <<EOF_T
$TRUST_FILES
EOF_T
  fi
fi

emit INFO "unverified" "가격·플랜 한도는 2026-12-18 문서에 공개되지 않았습니다. AWS STS 호스트·리다이렉트 차단 등 런타임 가드는 플랫폼이 강제하므로 이 스크립트가 따로 지울 것이 없습니다"

if [ "$JSON" -eq 1 ]; then
  printf '{"fails":%d,"warns":%d,"passes":%d,"infos":%d,"items":[%s]}\n' \
    "$FAILS" "$WARNS" "$PASSES" "$INFOS" "$OUT_JSON"
else
  echo "-----"
  echo "요약: FAIL $FAILS · WARN $WARNS · PASS $PASSES · INFO $INFOS"
  echo "클라우드 IAM 신뢰 정책은 /federated issuer만 신뢰하고 sub를 worker:<WORKER_ID>에 StringEquals로 고정하세요."
fi

if [ "$FAILS" -gt 0 ]; then exit 1; fi
if [ "$STRICT" -eq 1 ] && [ "$WARNS" -gt 0 ]; then exit 1; fi
exit 0
