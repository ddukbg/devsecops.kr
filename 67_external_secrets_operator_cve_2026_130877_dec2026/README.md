# external-secrets-operator CVE-2026-130877 — 테넌트 edit 권한이 클러스터 admin으로

[English](README_en.md) · 한국어

2026-12-12 공개된 Red Hat 보안 권고 **RHSB-2026-022**에 External Secrets Operator(ESO) 경로가 포함됐습니다. CVE는 **CVE-2026-130877**, CVSS 3.1 기준 **9.9**(`AV:N/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:H`)입니다. Red Hat 영향도는 **Important**, CWE-200입니다.

핵심은 한 줄입니다. **네임스페이스에 `edit` 권한만 있는 사용자가 SecretStore 설정을 바꿔, ESO 컨트롤러의 ServiceAccount 토큰을 자기 서버로 받아낼 수 있습니다.** 그 토큰은 클러스터 전체 Secret을 읽고 `serviceaccounts/token`도 만들 수 있어 cluster-admin까지 이어집니다.

## 1. 영향 범위

| 항목 | 내용 |
| --- | --- |
| 제품 | External Secrets Operator for Red Hat OpenShift (`external-secrets-operator-rhel9`, `external-secrets-rhel9`) |
| 버전 | cve.org 레코드 기준 **All versions are affected** — 고정 ESO 버전은 2026-12-13 현재 발표되지 않음 |
| 설치 형태 | OLMv0(OLM Classic)로 설치. OLMv1로만 설치한 클러스터는 이 역할 집계 경로에 해당하지 않음 |
| 플랫폼 | RHSB-2026-022: OpenShift Container Platform 4·5. KCS 7151145: OCP 4.17+(K8s 1.30+), self-managed와 관리형(ROSA Classic/HCP, OSD, ARO Classic/HCP) |
| 재현 환경 | OpenShift 4.20.46, 4.21.10 + ESO for OCP 1.2.1(stable-v1.2), operand External Secrets 2.5.0 |

영향은 ESO만의 문제가 아닙니다. 근본 원인은 OLMv0의 **역할 집계(role aggregation)** 결함(**CVE-2026-133354**)이고, ESO는 그 결함이 실제 권한 상승으로 이어지는 operator별 경로(**CVE-2026-130877**)입니다. 같은 권고에 ACS, cert-manager, Kiali, Quay, Tempo 등 18개 operator 경로가 함께 올라 있습니다.

## 2. 원인 두 가지

1. **선택 필드의 암묵적 대체(implicit fallback).** Vault·Akeyless의 `auth.kubernetes`에서 필수 항목은 `mountPath`와 `role`뿐입니다. `secretRef`와 `serviceAccountRef`는 선택이고, **둘 다 비우면 컨트롤러가 자기 파드에 마운트된 토큰으로 인증합니다.** 인증 대상 `server`는 pattern·format·CEL 제약이 없는 문자열이고 `caBundle`도 테넌트가 넣을 수 있어 TLS는 방어가 되지 않습니다.
2. **operator가 스스로 만드는 역할 집계.** ESO는 `AllNamespaces` 모드(유일한 지원 모드)로 동작하며, 조정할 때마다 `external-secrets-edit`·`external-secrets-view` ClusterRole을 `aggregate-to-edit`, `aggregate-to-admin`, `aggregate-to-view` 라벨과 함께 다시 씁니다. Kubernetes가 이를 기본 `edit`·`admin` 역할에 접어 넣기 때문에, 네임스페이스 `edit` 보유자가 SecretStore 같은 CR을 쓸 수 있게 됩니다. **OLM의 `roleAggregation.disable`은 OLM이 만든 ClusterRole의 라벨만 지우므로 이 두 개에는 적용되지 않습니다**(직접 지워도 다음 조정에서 복구됩니다).

## 3. 공격 체인 (Bugzilla 2582108 재현)

1. 테넌트 사용자가 자기 네임스페이스에 SecretStore를 만든다.
2. `provider.server`를 공격자가 통제하는 Vault 주소로 지정한다.
3. `auth.kubernetes`에서 `secretRef`·`serviceAccountRef`를 생략한다.
4. 컨트롤러가 `system:serviceaccount:external-secrets:external-secrets` 토큰을 그 주소로 POST한다.
5. 토큰의 전 클러스터 Secret 권한으로 `openshift-kube-apiserver/node-kubeconfigs`를 읽는다.
6. 그 안의 `localhost-recovery.kubeconfig`가 `system:admin`으로 인증되어, 원래 사용자에게 cluster-admin을 부여한다.

토큰 자체가 cluster-admin은 아닙니다. **Secret 전역 열람이 두 번째 단계(cluster-admin)로 이어지는 구조**이고, 컨트롤러 역할에는 `serviceaccounts/token` create도 있어 같은 결과를 다른 길로 낼 수 있습니다(보고서는 이 경로를 실제로 행사하지 않았다고 적었습니다).

컨트롤러 identity가 가진 권한(KCS 7151145):

| Resource | Verbs | 결과 |
| --- | --- | --- |
| `secrets` (cluster-wide) | get, list, watch, create, update, delete, patch | 클러스터의 모든 Secret 열람 |
| `serviceaccounts/token` | create | cluster-admin 바인딩 SA 토큰까지 발급 |

## 4. 왜 DevOps 팀에 바로 문제인가

- ESO는 AWS Secrets Manager·Vault·GCP Secret Manager와 EKS/GKE/OpenShift를 잇는 **전사 시크릿 연동 허브**로 쓰입니다. 한 네임스페이스의 `edit` 권한이 클러스터 전체 시크릿으로 번집니다.
- 멀티테넌트 클러스터에서 개발자·서비스 계정에 네임스페이스 `edit`을 주는 것은 흔한 운영 방식입니다. OpenShift는 셀프서비스 프로젝트 생성 시 신청자에게 그 프로젝트 `admin`을 기본 부여합니다.
- Vault·Akeyless의 kubernetes 인증을 "그냥 mountPath와 role만 적어" 쓰던 store가 곧 위험 설정입니다. 바꿔야 할 대상이 문서가 아니라 **우리 클러스터의 매니페스트**입니다.

## 5. 확인

```bash
# 1) ESO가 OLM으로 설치돼 있는지, 버전
oc get csv -A | grep -i external-secrets

# 2) OLMv0 역할 집계 상태
oc get olmconfig cluster -o yaml | grep -A2 roleAggregation

# 3) 두 참조를 비운 store/generator 찾기
oc get secretstores.external-secrets.io,clustersecretstores.external-secrets.io -A -o json \
  | python3 -c '
import json,sys
for i in json.load(sys.stdin)["items"]:
    k=i.get("spec",{}).get("provider",{}).get("vault",{}).get("auth",{}).get("kubernetes")
    if k is not None and "secretRef" not in k and "serviceAccountRef" not in k:
        print("AMBIENT:", i["kind"], i["metadata"].get("namespace","-"), i["metadata"]["name"])'

# 4) 컨트롤러 권한
oc get clusterrole external-secrets-controller \
  -o jsonpath='{range .rules[*]}{.apiGroups}{" "}{.resources}{" "}{.verbs}{"\n"}{end}' \
  | grep -E 'secrets|serviceaccounts/token'
```

저장소의 `check_eso_cve_2026_130877.sh`가 위 항목을 한 번에 읽기 전용으로 확인합니다.

```bash
bash check_eso_cve_2026_130877.sh              # oc → kubectl 자동 선택
bash check_eso_cve_2026_130877.sh --kubectl
bash check_eso_cve_2026_130877.sh --self-test  # 판별 로직 8건 점검 (클러스터 불필요)
```

## 6. 완화 — 패치 전까지

고정 버전이 없으므로 설정으로 막습니다. Red Hat KCS 7151145의 순서입니다.

**① store의 신원을 명시합니다.** `auth.kubernetes`에 `serviceAccountRef`(권장) 또는 `secretRef`를 넣습니다. store 전용 SA와 짧은 토큰을 쓰고, 그 SA에는 해당 provider에 필요한 권한만 줍니다.

```yaml
spec:
  provider:
    vault:
      server: "https://vault.internal.example.com:8200"
      auth:
        kubernetes:
          mountPath: kubernetes
          role: my-app-role
          serviceAccountRef:
            name: my-app-vault-sa   # 컨트롤러 토큰이 아니라 이 SA로 인증
```

**② ValidatingAdmissionPolicy로 참조 없는 생성을 막습니다.** 두 참조가 모두 없는 store·generator 생성/수정을 거부하는 필드 단위 정책입니다. SecretStore·ClusterSecretStore·VaultDynamicSecret·ClusterGenerator를 대상으로 하고, 처음에는 `validationActions: [Audit, Warn]`으로 관찰한 뒤 비운영 클러스터 검증 후 `[Deny, Audit]`로 올립니다(`Deny`와 `Warn`은 함께 쓸 수 없습니다). 전체 매니페스트는 KCS 7151145 Step 3에 있습니다.

```yaml
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicy
metadata:
  name: eso-require-explicit-auth-identity
# matchConstraints: secretstores, clustersecretstores, vaultdynamicsecrets, clustergenerators
# validations: vault/akeyless kubernetes 인증에 secretRef 또는 serviceAccountRef가 있어야 통과
---
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicyBinding
metadata:
  name: eso-require-explicit-auth-identity
spec:
  policyName: eso-require-explicit-auth-identity
  validationActions: [Audit, Warn]   # 검증 후 [Deny, Audit]
```

**③ OLMv0 역할 집계를 끕니다.** 기존 RoleBinding/ClusterRoleBinding 중 기본 `admin`·`edit`·`view`를 참조하는 것을 먼저 검토하고, 정당한 사용자는 자체 Role/RoleBinding으로 옮긴 뒤 적용합니다.

```yaml
apiVersion: operators.coreos.com/v1
kind: OLMConfig
metadata:
  name: cluster
spec:
  features:
    roleAggregation:
      disable: true
```

- 이 설정은 **self-managed OCP**용입니다. OpenShift Dedicated·ROSA 같은 관리형에서는 사용할 수 없어 지원 절차를 따라야 합니다.
- **기존 클러스터는 업그레이드만으로 해결되지 않습니다.** 고정 릴리스는 신규 설치의 기본값만 바꾸고, 기존 클러스터는 위 opt-in을 직접 적용해야 합니다.
- OCP 4.12–4.16처럼 admission API가 없는 버전은 Red Hat 지원에 완화 절차를 문의해야 합니다.
- `external-secrets-controller` ClusterRole에 `serviceaccounts/token`이 필요 없는 구성이라면, 그 권한을 좁히는 것이 2차 피해를 줄입니다(직접 수정은 조정으로 되돌아가므로 지원 쪽에 요청).

의심 객체·낯선 `server` 주소를 찾았다면 변경 전에 감사 로그와 객체 메타데이터를 보존하고, IR 절차에 따라 자격 증명을 교체하세요.

## 7. 미확인 / 확인된 것

- **확인:** CVE 레코드·CVSS·CWE, RHSB-2026-022 등재, KCS 7151145 완화 절차와 컨트롤러 권한 표, Bugzilla 재현 환경과 전체 체인, cve.org의 "All versions are affected".
- **미확인:** 공개 PoC, 야생 악용, CISA KEV 등재(없음), 고정 ESO 버전·배포 시점.
- **참고:** 업스트림 `external-secrets/external-secrets` 저장소의 GHSA 목록·최신 릴리스(v2.15.0, 2026-11-10)에는 이 CVE가 없습니다. Bugzilla는 업스트림 초안 PR #7133이 "컨트롤러 토큰 노출" 클래스를 인정하지만 병합되지 않았다고 적습니다. 즉 **이 CVE는 Red Hat 제품 기준 레코드**이고, 업스트림 Helm 설치 클러스터의 영향 여부는 별도 판단이 필요합니다. 다만 `auth.kubernetes`에서 두 참조를 비우는 설정 자체는 업스트림에서도 같은 방식으로 컨트롤러 토큰을 사용합니다.

## 8. 출처

- Red Hat CVE-2026-130877: https://access.redhat.com/security/cve/CVE-2026-130877
- Red Hat 보안 권고 RHSB-2026-022: https://access.redhat.com/security/vulnerabilities/RHSB-2026-022
- Red Hat KCS 7151145 (완화): https://access.redhat.com/kb/7151145
- Bugzilla 2582108 (재현·체인): https://bugzilla.redhat.com/show_bug.cgi?id=2582108
- cve.org 레코드: https://www.cve.org/CVERecord?id=CVE-2026-130877
- 교차 확인: Tenable CVE 페이지, GitHub Advisory Database GHSA-C8X3-4JF8-R3X9

## 9. 이 폴더의 파일

- `README.md` / `README_en.md` — 국·영문 정리
- `check_eso_cve_2026_130877.sh` — 읽기 전용 점검(`--self-test` 8/8, `--kubectl`/`--oc`)
- `slides/` — 카드뉴스 7장(1080×1350)과 표지·메커니즘 MP4
- `caption.txt` / `threads_copy.txt` — 발행 원고

기준일 2026-12-13. 카드뉴스는 67편으로 @devsecops.kr에 발행했습니다.
