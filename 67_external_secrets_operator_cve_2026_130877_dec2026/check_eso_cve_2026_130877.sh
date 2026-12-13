#!/usr/bin/env bash
# check_eso_cve_2026_130877.sh — External Secrets Operator(CVE-2026-130877) 읽기 전용 점검
#
# 확인하는 것
#   1) External Secrets Operator가 설치되어 있는지 (OLM CSV)
#   2) OLMv0 roleAggregation이 켜져 있는지 (OLMConfig)
#   3) Kubernetes 인증에서 secretRef·serviceAccountRef를 비운 store/generator (ambient identity)
#   4) 컨트롤러 ClusterRole에 secrets / serviceaccounts/token 권한이 있는지
#   5) 완화용 ValidatingAdmissionPolicy가 설치되어 있는지
#
# 바꾸는 것은 없습니다. get/list만 하고 종료 코드로 결과를 알립니다.
#   0 = 대상 아님(또는 조치 완료)   1 = 조치 필요   2 = 판별 불가(도구 없음·권한 없음)
#
# 사용법
#   bash check_eso_cve_2026_130877.sh              # oc가 있으면 oc, 없으면 kubectl
#   bash check_eso_cve_2026_130877.sh --kubectl    # kubectl 강제
#   bash check_eso_cve_2026_130877.sh --oc         # oc 강제
#   bash check_eso_cve_2026_130877.sh --self-test  # 판별 로직 자체 점검(클러스터 불필요)
#
# 기준: Red Hat CVE-2026-130877 (CVSS 3.1 9.9), RHSB-2026-022, KCS 7151145, Bugzilla 2582108.
#       확인 기준일 2026-12-13. 고정 ESO 버전은 발표되지 않았습니다.
#
# 주의: 이 스크립트는 진단만 합니다. 감사 로그 보존·자격 증명 교체는 사내 IR 절차를 따르세요.

set -u

NEED=0
UNKNOWN=0
CLI=""
LINES=""

say() { LINES="${LINES}$1
"; }
need() { NEED=1; say "[조치] $1"; }
unk() { UNKNOWN=1; say "[미확인] $1"; }
ok() { say "[확인] $1"; }

PY=""
for c in python3 python; do
  if command -v "$c" >/dev/null 2>&1; then PY="$c"; break; fi
done

# --- ambient identity 판별 (JSON stdin -> 한 줄씩 출력) -----------------------
# kubectl/oc get -o json 의 items 배열을 읽어, Vault/Akeyless kubernetes 인증에서
# secretRef와 serviceAccountRef를 모두 생략한 객체를 찾습니다.
AMBIENT_PY='
import json, sys
try:
    data = json.load(sys.stdin)
except Exception:
    sys.exit(3)
items = data.get("items", [])
found = 0
def k8s_auth(obj):
    spec = obj.get("spec") or {}
    prov = spec.get("provider") or {}
    paths = []
    v = prov.get("vault")
    if isinstance(v, dict):
        paths.append(((v.get("auth") or {}).get("kubernetes")))
    a = prov.get("akeyless")
    if isinstance(a, dict):
        paths.append(((a.get("authSecretRef") or {}).get("kubernetesAuth")))
    g = (spec.get("generator") or {}).get("vaultDynamicSecretSpec")
    if isinstance(g, dict):
        p = (g.get("provider") or {})
        paths.append(((p.get("auth") or {}).get("kubernetes")))
    return paths
for it in items:
    for auth in k8s_auth(it):
        if isinstance(auth, dict) and "secretRef" not in auth and "serviceAccountRef" not in auth:
            md = it.get("metadata") or {}
            print("AMBIENT\t%s\t%s\t%s" % (it.get("kind","?"),
                                            md.get("namespace","-"), md.get("name","?")))
            found += 1
            break
print("COUNT\t%d" % found)
'

classify() {
  [ -n "$PY" ] || { echo "NO_PYTHON"; return 2; }
  "$PY" -c "$AMBIENT_PY"
}

selftest() {
  local fails=0 out want
  run_case() {
    local name="$1" json="$2" want="$3"
    out=$(printf '%s' "$json" | classify 2>/dev/null | grep -c '^AMBIENT' || true)
    if [ "$out" = "$want" ]; then
      printf '  ok   %-46s AMBIENT=%s\n' "$name" "$out"
    else
      printf '  FAIL %-46s AMBIENT=%s (기대 %s)\n' "$name" "$out" "$want"
      fails=$((fails + 1))
    fi
  }
  echo "self-test: ambient identity 판별 8건"
  run_case "vault kubernetes, 두 참조 없음" \
    '{"items":[{"kind":"SecretStore","metadata":{"namespace":"t1","name":"a"},"spec":{"provider":{"vault":{"auth":{"kubernetes":{"mountPath":"kubernetes","role":"r"}}}}}}]}' 1
  run_case "vault kubernetes, serviceAccountRef 있음" \
    '{"items":[{"kind":"SecretStore","metadata":{"namespace":"t1","name":"a"},"spec":{"provider":{"vault":{"auth":{"kubernetes":{"mountPath":"kubernetes","role":"r","serviceAccountRef":{"name":"sa"}}}}}}}}]}' 0
  run_case "vault kubernetes, secretRef 있음" \
    '{"items":[{"kind":"SecretStore","metadata":{"namespace":"t1","name":"a"},"spec":{"provider":{"vault":{"auth":{"kubernetes":{"mountPath":"kubernetes","role":"r","secretRef":{"name":"s","key":"token"}}}}}}}}]}' 0
  run_case "akeyless kubernetesAuth, 두 참조 없음" \
    '{"items":[{"kind":"ClusterSecretStore","metadata":{"name":"c"},"spec":{"provider":{"akeyless":{"authSecretRef":{"kubernetesAuth":{"accessType":"k8s"}}}}}}]}' 1
  run_case "akeyless kubernetesAuth, secretRef 있음" \
    '{"items":[{"kind":"ClusterSecretStore","metadata":{"name":"c"},"spec":{"provider":{"akeyless":{"authSecretRef":{"kubernetesAuth":{"accessType":"k8s","secretRef":{"name":"s"}}}}}}}}]}' 0
  run_case "aws provider 전용 (kubernetes 인증 없음)" \
    '{"items":[{"kind":"SecretStore","metadata":{"namespace":"t2","name":"b"},"spec":{"provider":{"aws":{"service":"SecretsManager","region":"ap-northeast-2"}}}}}]}' 0
  run_case "VaultDynamicSecret generator, 두 참조 없음" \
    '{"items":[{"kind":"VaultDynamicSecret","metadata":{"namespace":"t3","name":"g"},"spec":{"generator":{"vaultDynamicSecretSpec":{"provider":{"server":"https://x","auth":{"kubernetes":{"mountPath":"k","role":"r"}}}}}}}]}' 1
  run_case "items 비어 있음" '{"items":[]}' 0
  echo "실패 $fails 건"
  [ "$fails" -eq 0 ]
}

# --- 인자 처리 --------------------------------------------------------------
case "${1:-}" in
  --self-test) selftest; exit $? ;;
  --kubectl) CLI="kubectl" ;;
  --oc) CLI="oc" ;;
  "" ) if command -v oc >/dev/null 2>&1; then CLI="oc";
        elif command -v kubectl >/dev/null 2>&1; then CLI="kubectl"; fi ;;
  *) echo "알 수 없는 옵션: $1 (--kubectl | --oc | --self-test)" >&2; exit 2 ;;
esac

if [ -n "$CLI" ] && ! command -v "$CLI" >/dev/null 2>&1; then
  echo "$CLI 를 찾을 수 없습니다." >&2
  exit 2
fi

run() { "$CLI" "$@" 2>/dev/null; }

main() {
  if [ -z "$CLI" ]; then
    unk "oc/kubectl 이 없어 클러스터를 조회하지 못했습니다. --kubectl 또는 --oc 로 지정하세요."
    return
  fi

  echo "cluster: $("$CLI" config current-context 2>/dev/null || echo '알 수 없음')"

  # 1) ESO 설치 여부 (OLM CSV)
  csvs=$(run get csv -A -o 'custom-columns=NS:.metadata.namespace,NAME:.metadata.name,VER:.spec.version' 2>/dev/null)
  if [ -z "$csvs" ]; then
    unk "CSV 목록을 읽지 못했습니다(OLM 미설치이거나 권한 없음). OLMv0로 설치한 ESO인지 직접 확인하세요."
  else
    eso=$(printf '%s\n' "$csvs" | grep -i 'external-secrets' || true)
    if [ -n "$eso" ]; then
      say "[확인] ESO CSV: $(printf '%s' "$eso" | tr '\n' ' ')"
      case "$eso" in
        *1.2.1*) say "  Bugzilla 2582108 재현 환경(1.2.1, stable-v1.2)과 같은 버전입니다." ;;
      esac
      need "ESO가 설치되어 있습니다. OLMv0 설치인지, 아래 roleAggregation·ambient 항목을 확인하세요."
    else
      ok "external-secrets CSV가 없습니다(OLMv0 미설치 또는 Helm 설치). Helm 설치라면 아래 ambient 점검만 하세요."
    fi
  fi

  # 2) OLMv0 role aggregation
  if run get crd olmconfigs.operators.coreos.com >/dev/null 2>&1; then
    dis=$(run get olmconfig cluster -o jsonpath='{.spec.features.roleAggregation.disable}' 2>/dev/null)
    if [ "$dis" = "true" ]; then
      ok "OLMConfig cluster: roleAggregation.disable=true"
    else
      need "OLMConfig cluster에 roleAggregation.disable=true 가 없습니다(RHSB-2026-022). 기존 RoleBinding을 먼저 정리한 뒤 적용하세요."
    fi
  else
    unk "OLMConfig CRD가 없습니다. OLMv0가 아니거나 API를 읽지 못했습니다."
  fi

  # 3) ambient identity store/generator
  if [ -n "$PY" ]; then
    amb=""
    for res in secretstores.external-secrets.io clustersecretstores.external-secrets.io \
               vaultdynamicsecrets.generators.external-secrets.io clustergenerators.generators.external-secrets.io; do
      json=$(run get "$res" -A -o json 2>/dev/null)
      [ -z "$json" ] && continue
      part=$(printf '%s' "$json" | classify 2>/dev/null | grep '^AMBIENT' || true)
      [ -n "$part" ] && amb="${amb}${part}
"
    done
    if [ -n "$amb" ]; then
      listing=""
      while IFS=$'\t' read -r tag kind ns name; do
        [ -z "$kind" ] && continue
        listing="${listing}  - ${kind} ${ns}/${name}
"
      done <<EOF
$amb
EOF
      say "[조치] Kubernetes 인증에 secretRef·serviceAccountRef가 없는 객체:
${listing}"
      need "위 store는 컨트롤러 자신의 ServiceAccount 토큰으로 인증합니다. 소유자·server 주소를 확인하고 전용 SA로 바꾸세요."
    else
      ok "ambient identity를 쓰는 store/generator를 찾지 못했습니다(조회된 범위)."
    fi
  else
    unk "python3가 없어 ambient identity 판별을 건너뛰었습니다."
  fi

  # 4) 컨트롤러 ClusterRole 권한
  rules=$(run get clusterrole external-secrets-controller -o jsonpath='{range .rules[*]}{.resources}{"\n"}{end}' 2>/dev/null)
  if [ -z "$rules" ]; then
    unk "clusterrole/external-secrets-controller 를 읽지 못했습니다(이름이 다르거나 권한 없음)."
  else
    if printf '%s' "$rules" | grep -q 'serviceaccounts/token'; then
      need "컨트롤러 ClusterRole에 serviceaccounts/token create 가 있습니다. Secret 노출이 cluster-admin으로 이어지는 경로입니다(직접 수정은 재조정으로 되돌아감)."
    else
      ok "컨트롤러 ClusterRole에서 serviceaccounts/token 을 찾지 못했습니다."
    fi
    printf '%s' "$rules" | grep -q 'secrets' && say "[확인] 컨트롤러 ClusterRole에 secrets 권한이 있습니다(정상 동작에 필요)."
  fi

  # 5) 완화 정책
  if run get validatingadmissionpolicy eso-require-explicit-auth-identity >/dev/null 2>&1; then
    acts=$(run get validatingadmissionpolicybinding eso-require-explicit-auth-identity -o jsonpath='{.spec.validationActions}' 2>/dev/null)
    ok "ValidatingAdmissionPolicy eso-require-explicit-auth-identity 설치됨 (binding: ${acts:-?})"
    case "$acts" in
      *Deny*) ok "  Deny가 켜져 있습니다." ;;
      *Audit*) unk "  Audit/Warn 관찰 모드입니다. 비운영 검증 뒤 Deny로 올리세요." ;;
    esac
  else
    unk "완화용 ValidatingAdmissionPolicy가 없습니다(KCS 7151145 Step 3)."
  fi

  say ""
  if [ "$NEED" -eq 1 ]; then
    say "결과: 조치 필요 — serviceAccountRef 명시, ValidatingAdmissionPolicy(Audit→Deny), OLMv0 roleAggregation 중지"
  elif [ "$UNKNOWN" -eq 1 ]; then
    say "결과: 일부 판별 불가 — 위 [미확인] 항목을 직접 확인하세요."
  else
    say "결과: 이 클러스터에서 확인한 범위에서는 대상 아님."
  fi
  say "고정 ESO 버전은 아직 없습니다(2026-12-13). Red Hat 업데이트가 나오면 적용하세요."
}

main

printf '%s' "$LINES"

if [ "$NEED" -eq 1 ]; then exit 1; fi
if [ "$UNKNOWN" -eq 1 ]; then exit 2; fi
exit 0
