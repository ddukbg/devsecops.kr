# external-secrets-operator CVE-2026-130877 — a tenant's `edit` right becomes cluster admin

English · [한국어](README.md)

Red Hat's security bulletin **RHSB-2026-022** (published 2026-12-12) includes an External Secrets Operator (ESO) escalation path: **CVE-2026-130877**, CVSS 3.1 **9.9** (`AV:N/AC:L/PR:L/UI:N/S:C/C:H/I:H/A:H`). Red Hat impact is **Important**, CWE-200.

In one line: **a user who only holds `edit` in one namespace can configure a SecretStore so the ESO controller sends its own ServiceAccount token to a server the user controls.** That token reads every Secret in the cluster and can mint tokens for any ServiceAccount, which leads to cluster-admin.

## 1. Scope

| Item | Detail |
| --- | --- |
| Product | External Secrets Operator for Red Hat OpenShift (`external-secrets-operator-rhel9`, `external-secrets-rhel9`) |
| Versions | cve.org: **All versions are affected** — no fixed ESO version published as of 2026-12-13 |
| Install path | Installed through OLMv0 (OLM Classic). Operators installed only through OLMv1 do not use this role-aggregation path |
| Platform | RHSB-2026-022: OpenShift Container Platform 4 and 5. KCS 7151145: OCP 4.17+ (K8s 1.30+), self-managed and managed offerings (ROSA Classic/HCP, OSD, ARO Classic/HCP) |
| Reproduced on | OpenShift 4.20.46 and 4.21.10 with ESO for OCP 1.2.1 (stable-v1.2), External Secrets 2.5.0 operand |

This is not an ESO-only bug. The underlying flaw is OLMv0 **role aggregation** (**CVE-2026-133354**); ESO is one operator-specific escalation path (**CVE-2026-130877**). The same bulletin lists 18 operator paths, including ACS, cert-manager, Kiali, Quay and Tempo.

## 2. Two root causes

1. **An optional credential reference with an implicit fallback.** In Vault/Akeyless `auth.kubernetes`, only `mountPath` and `role` are required. `secretRef` and `serviceAccountRef` are optional, and **when both are omitted the controller authenticates with the token mounted into its own pod.** The destination `server` is a plain string with no pattern, format or CEL constraint, and `caBundle` is tenant-settable, so TLS is not a barrier.
2. **Role aggregation written by the operator itself.** ESO runs in `AllNamespaces` mode (its only supported mode) and, on every reconcile, recreates `external-secrets-edit` and `external-secrets-view` ClusterRoles carrying the `aggregate-to-edit`, `aggregate-to-admin` and `aggregate-to-view` labels. Kubernetes folds those into the built-in `edit` and `admin` roles, so a namespace `edit` holder can write these CRs. **OLM's `roleAggregation.disable` strips labels only from ClusterRoles OLM generated, so it does not remove these two** (deleting them by hand is undone on the next reconcile).

## 3. Attack chain (Bugzilla 2582108)

1. A tenant creates a SecretStore in their own namespace.
2. They point `provider.server` at a Vault address they control.
3. They omit `secretRef` and `serviceAccountRef` under `auth.kubernetes`.
4. The controller POSTs its `system:serviceaccount:external-secrets:external-secrets` token to that address.
5. Using the token's cluster-wide Secret access, they read `openshift-kube-apiserver/node-kubeconfigs`.
6. The `localhost-recovery.kubeconfig` inside authenticates as `system:admin`, and cluster-admin is granted to the original user.

The token itself is not cluster-admin. **Reading Secrets cluster-wide is the first stage; cluster-admin is the second hop.** The controller role can also create `serviceaccounts/token`, which reaches the same outcome another way (the report notes they did not exercise that path).

Permissions held by the controller identity (KCS 7151145):

| Resource | Verbs | Consequence |
| --- | --- | --- |
| `secrets` (cluster-wide) | get, list, watch, create, update, delete, patch | Read every Secret in the cluster |
| `serviceaccounts/token` | create | Mint a token for any SA, including cluster-admin-bound |

## 4. Why DevOps teams care

- ESO is the **company-wide secrets hub** between AWS Secrets Manager, Vault and GCP Secret Manager and EKS/GKE/OpenShift. One namespace's `edit` grant now reaches every Secret in the cluster.
- Giving developers and service accounts namespace `edit` is common in multi-tenant clusters. OpenShift grants `admin` on a project to the requester by default with self-service provisioning.
- Any Vault or Akeyless kubernetes auth block that lists only `mountPath` and `role` is exactly the vulnerable shape. The thing to audit is **your manifests**, not the advisory text.

## 5. Check

```bash
# 1) Is ESO installed through OLM, and which version
oc get csv -A | grep -i external-secrets

# 2) OLMv0 role aggregation state
oc get olmconfig cluster -o yaml | grep -A2 roleAggregation

# 3) Find stores/generators that omit both references
oc get secretstores.external-secrets.io,clustersecretstores.external-secrets.io -A -o json \
  | python3 -c '
import json,sys
for i in json.load(sys.stdin)["items"]:
    k=i.get("spec",{}).get("provider",{}).get("vault",{}).get("auth",{}).get("kubernetes")
    if k is not None and "secretRef" not in k and "serviceAccountRef" not in k:
        print("AMBIENT:", i["kind"], i["metadata"].get("namespace","-"), i["metadata"]["name"])'

# 4) Controller permissions
oc get clusterrole external-secrets-controller \
  -o jsonpath='{range .rules[*]}{.apiGroups}{" "}{.resources}{" "}{.verbs}{"\n"}{end}' \
  | grep -E 'secrets|serviceaccounts/token'
```

The read-only script `check_eso_cve_2026_130877.sh` runs all of the above at once.

```bash
bash check_eso_cve_2026_130877.sh              # picks oc, else kubectl
bash check_eso_cve_2026_130877.sh --kubectl
bash check_eso_cve_2026_130877.sh --self-test  # 8 classification fixtures, no cluster needed
```

## 6. Mitigation until a fix ships

**① Name the identity explicitly.** Set `serviceAccountRef` (preferred) or `secretRef` under `auth.kubernetes`, with a store-specific ServiceAccount and short-lived token scoped to that provider.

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
            name: my-app-vault-sa   # this SA, not the controller's token
```

**② Block the fallback with a ValidatingAdmissionPolicy.** A field-level policy that rejects creates/updates of SecretStore, ClusterSecretStore, VaultDynamicSecret and ClusterGenerator whose kubernetes auth omits both references. Start with `validationActions: [Audit, Warn]`, verify denial and healthy sync in a non-production cluster, then move to `[Deny, Audit]` (`Deny` and `Warn` cannot be combined). The full manifest is in KCS 7151145 Step 3.

```yaml
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicy
metadata:
  name: eso-require-explicit-auth-identity
# matchConstraints: secretstores, clustersecretstores, vaultdynamicsecrets, clustergenerators
# validations: vault/akeyless kubernetes auth must carry secretRef or serviceAccountRef
---
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingAdmissionPolicyBinding
metadata:
  name: eso-require-explicit-auth-identity
spec:
  policyName: eso-require-explicit-auth-identity
  validationActions: [Audit, Warn]   # then [Deny, Audit]
```

**③ Disable OLMv0 role aggregation.** First review RoleBindings/ClusterRoleBindings that reference the default `admin`, `edit`, `view` roles and move legitimate consumers to their own Role/RoleBinding, then apply:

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

- This setting applies to **self-managed OCP**. It is not available on managed offerings such as OpenShift Dedicated or ROSA; follow Red Hat support guidance there.
- **Upgrading alone does not remediate an existing cluster.** A fixed release only changes the default for new installs; existing clusters need the opt-in above.
- On OCP 4.12–4.16, where the admission APIs are unavailable, ask Red Hat Support for mitigation guidance.
- If no configured provider needs TokenRequest, narrowing the `serviceaccounts/token` grant on `external-secrets-controller` reduces the second hop (raise it with Red Hat; editing the ClusterRole directly is reverted).

If you find an unexpected store or an unfamiliar `server` address, preserve audit logs and object metadata before changing anything, and rotate credentials per your IR process.

## 7. Verified and unverified

- **Verified:** CVE record, CVSS, CWE; listing in RHSB-2026-022; KCS 7151145 mitigation and the controller permission table; Bugzilla reproduction environment and full chain; cve.org "All versions are affected".
- **Unverified:** public PoC, exploitation in the wild, CISA KEV listing (none), fixed ESO version and release date.
- **Note:** the upstream `external-secrets/external-secrets` advisory list and latest release (v2.15.0, 2026-11-10) do not carry this CVE. Bugzilla says upstream draft PR #7133 acknowledges the broader controller-token exposure class but is unmerged. **This is a Red Hat product CVE**; whether an upstream Helm install is affected needs separate judgement. The configuration pattern (kubernetes auth with both references omitted) does use the controller token upstream as well.

## 8. Sources

- Red Hat CVE-2026-130877: https://access.redhat.com/security/cve/CVE-2026-130877
- Red Hat bulletin RHSB-2026-022: https://access.redhat.com/security/vulnerabilities/RHSB-2026-022
- Red Hat KCS 7151145 (mitigation): https://access.redhat.com/kb/7151145
- Bugzilla 2582108: https://bugzilla.redhat.com/show_bug.cgi?id=2582108
- cve.org record: https://www.cve.org/CVERecord?id=CVE-2026-130877
- Cross-checks: Tenable CVE page, GitHub Advisory Database GHSA-C8X3-4JF8-R3X9

## 9. Files

- `README.md` / `README_en.md` — Korean and English write-up
- `check_eso_cve_2026_130877.sh` — read-only check (`--self-test` 8/8, `--kubectl`/`--oc`)
- `slides/` — seven 1080×1350 cards plus cover/mechanism MP4s
- `caption.txt` / `threads_copy.txt` — publishing copy

As of 2026-12-13. Published as card news #67 on @devsecops.kr.
