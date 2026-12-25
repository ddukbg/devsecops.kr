# NAVER Cloud public-sector managed Kubernetes (NKS) hack — admin emails and phone numbers of some customer organisations leaked (2026-12-25)

[한국어](README.md) | [English](README_en.md)

On 2026-12-25, **NAVER Cloud** reported that its **public-sector cloud** offered **managed Kubernetes service (NKS)** saw abnormal access by an external attacker, and that **part of the email addresses and phone numbers of some customer organisations' administrator accounts** had been leaked. NAVER Cloud said it **immediately blocked external access and invalidated administrator authentication credentials** upon detecting the incident, and **reported it to the Personal Information Protection Commission (PIPC) and the Korea Internet & Security Agency (KISA)** and other authorities. [^1] [^2] [^3]

> The company said the impact was **limited to some customer organisations' administrator accounts using NKS in the public-sector cloud**, and that **there was no damage to the users of those public institutions' services**. The **exact cause, intrusion path and scope of the leak are under investigation** with the authorities. [^1] [^2] [^4]

## At a glance

| Item | Detail |
| --- | --- |
| Incident | Abnormal access by an external attacker to NAVER Cloud public-sector managed Kubernetes (NKS); administrator account information of some customer organisations leaked |
| Public release | **2026-12-25** (DailySecu exclusive 17:26 · Yonhap 19:48 · Newsis and MK 20:32) |
| Detection & action | **2026-12-23** abnormal access detected → immediate block of external access and invalidation of administrator authentication credentials (Yonhap, MK, Korea Economic TV, DailySecu) |
| Reported | PIPC, KISA and other authorities (DailySecu and Korea Economic TV: PIPC report on 12-24) |
| Confirmed leak | **Email addresses and phone numbers of administrator accounts** needed to configure NKS (some customer organisations' admin accounts) |
| Scope | Limited to some customer organisations' admin accounts using NKS in the public-sector cloud. No damage to the public institution's service users, per the company |
| Unconfirmed | Exact cause and intrusion path, attacker and technique, exact scale and number of affected organisations, whether customer systems were breached or secondary harm occurred |
| Verification time | 2026-12-25 19:50–20:45 KST (source articles read directly in the browser) |

## Timeline

- **2026-12-23** — NAVER Cloud detected an abnormal access attempt by an external attacker on managed Kubernetes service (NKS) in its public-sector cloud, and immediately blocked external access and invalidated administrator authentication credentials. [^1] [^4]
- **2026-12-23–24** — Reported to PIPC, KISA and other authorities. DailySecu reported that NAVER Cloud filed the incident with PIPC on 12-24; a KISA official said "a breach occurred at NAVER Cloud on 12-23 and an investigation is underway." [^3] [^5]
- **2026-12-25 17:26** — DailySecu broke the incident and KISA's investigation in an exclusive. [^3]
- **2026-12-25 19:48–20:33** — Yonhap (19:48), Financial News (19:49/20:06/20:33), Korea Economic TV (20:00/20:23), Newsis and MK (20:32) reported NAVER Cloud's statement: leaked fields, scope, emergency measures, and that the investigation continues. [^1] [^2] [^4] [^6] [^7]

### Dates that differ between reports

| Item | Reports |
| --- | --- |
| Detection | 12-23 (Yonhap, MK, Korea Economic TV, KISA per DailySecu) / detected 12-22, reported 12-23 (Newsis) |
| Report to authorities | PIPC on 12-24 (DailySecu, Korea Economic TV 20:00) / 12-23 (Newsis) / "detected on 23rd and reported" (Yonhap) |

## Leaked fields and scope

| Category | Detail |
| --- | --- |
| Confirmed leak | Email addresses and phone numbers of administrator accounts needed to configure NKS |
| Scope | Some customer organisations' admin accounts using NKS in the public-sector cloud |
| Service users | No damage to the public institution's service users, per the company |
| Customer notice | Newsis: the company confirmed the leak during the investigation and informed affected customer organisations |
| Scale | Exact scale and number of affected organisations not yet disclosed (MK) |

## Why it matters

1. **Managed Kubernetes (NKS) runs operations on the customer's behalf** — Kubernetes is open-source software that deploys and manages "containers" across many servers; NKS is the managed service NAVER Cloud provides so customers do not have to operate the infrastructure themselves. It is like a building's management office holding the keys and facilities on behalf of tenant companies. [^1]
2. **What leaked were admin account emails and phone numbers** — Configuring NKS requires administrator accounts. Admin contact details, together with names and affiliations, can become material for impersonation calls or texts and password-reset phishing. [^1] [^2]
3. **Scale and physical separation** — DailySecu said NAVER Cloud's official website says **more than 65,000 companies and institutions** use the platform, and that the public-sector cloud's infrastructure and network are **physically separated** from the general cloud. The company said the impact was limited to some customer organisations' admin accounts using NKS in the public-sector cloud. [^1] [^3]
4. **Another cloud provider breach** — DailySecu noted NHN Cloud disclosed a breach on 12-06 and in a 12-19 update confirmed personal data of some customers was leaked. No technical link between the two incidents has been confirmed. [^3]

> **Still unconfirmed**: exact cause and intrusion path, attacker and technique, exact scale and number of affected organisations or customers, whether customer systems were breached, secondary harm or misuse, official KISA/PIPC investigation findings, and NAVER Cloud's own official notice page.

## Three practical checks

1. **NKS customers: start with administrator accounts** — Check where admin accounts, kubeconfig files, API keys and service account tokens remain, and confirm with NAVER Cloud's notices and support channel whether administrator authentication credentials have been rotated or reissued. [^1]
2. **Prepare for admin email and phone number exposure** — Do not respond to impersonation calls or texts asking for passwords or one-time codes; re-confirm MFA re-registration or password-reset requests through official notices and the support channel. [^1] [^2]
3. **Least privilege and restricted access by default** — Review RBAC least privilege, enforced MFA, API server IP allowlists, and audit log retention and alerts. The read-only script below statically checks kubeconfig, RBAC manifests and API server settings.

## Check script

`check_k8s_admin_audit.sh` in this folder **changes nothing**: it only reads text files under the paths you give it and looks for exposed administrator credentials, over-privileged RBAC and externally open API server settings.

```bash
chmod +x check_k8s_admin_audit.sh
./check_k8s_admin_audit.sh                          # current directory
./check_k8s_admin_audit.sh ~/.kube /srv/k8s/manifests
./check_k8s_admin_audit.sh --json
./check_k8s_admin_audit.sh --self-test              # rule self-test (20/20)
```

Exit codes: `0` no findings · `1` risk or warning found · `2` unreadable path · `3` usage error.

Rules:
- `KUBECONFIG-PERM` (risk) — kubeconfig readable or writable by group/others (not 0600)
- `KUBECONFIG-INSECURE` (risk) — `insecure-skip-tls-verify: true` in kubeconfig
- `KUBECONFIG-STATIC-CRED` (warning) — plaintext `token`, `password` or `client-key-data` in kubeconfig
- `CLUSTERADMIN-BINDING` (risk) — (Cluster)RoleBinding to `cluster-admin` or `system:masters`
- `WILDCARD-RBAC` (warning) — `*` wildcard in Role/ClusterRole rules (apiGroups, resources, verbs)
- `ANON-AUTH` (risk) — `anonymous-auth=true` / `enableAnonymousAuthentication: true`
- `ALWAYS-ALLOW` (risk) — `AlwaysAllow` in the authorization mode
- `LEGACY-TOKEN` (risk) — `--token-auth-file` / `--basic-auth-file`
- `PUBLIC-BIND` (warning) — `bind-address: 0.0.0.0`
- `PUBLIC-API-OPEN` (warning) — `0.0.0.0/0` open together with 6443 or apiserver settings
- `ADMIN-CONTACT` (warning) — plaintext `admin_email=`, `admin_phone=`, admin contact details
- `SECRET-STRINGDATA` (warning) — Secret manifest with plaintext `stringData:`
- `AUDIT-OFF` (warning) — `audit-log-path=/dev/null`, `audit: off`
- `DEFAULT-SA-BINDING` (warning) — `default` ServiceAccount bound in a (Cluster)RoleBinding

> This is an auxiliary check. Real actions and reporting duties follow your organisation's security policy, applicable law, and NAVER Cloud's notices and support channel.

## Confirmed vs unconfirmed

**Confirmed** — 12-23 abnormal external access to NKS in the public-sector cloud; immediate external access block and invalidation of administrator authentication credentials; report to PIPC, KISA and others; leak of some administrator account email addresses and phone numbers needed to configure NKS; scope limited to some customer organisations' admin accounts and no damage to service users (company); cause, path and scale under investigation; 65,000+ companies and institutions and physical separation of the public-sector cloud (DailySecu); no confirmed technical link to the earlier NHN Cloud incident.

**Unconfirmed** — exact cause and intrusion path, attacker and technique, exact scale and number of affected organisations, whether customer systems were breached, secondary harm or misuse, official KISA/PIPC findings, NAVER Cloud's official notice page. Newspic Partners returned a `login?ref=NO_LOGIN` redirect, so no affiliate link is included.

## References

- Yonhap (2026-12-25 19:48): <https://www.yna.co.kr/view/AKR20261225061400017>
- Financial News (2026-12-25 19:49, Yonhap wire): <https://www.fnnews.com/news/202612251949061181>
- Newsis (2026-12-25 20:32): <https://www.newsis.com/view/NISX20261225_0003924130>
- MK (2026-12-25 20:32): <https://www.mk.co.kr/news/it/12243067>
- DailySecu exclusive (2026-12-25 17:26, updated 17:32): <https://www.dailysecu.com/news/articleView.html?idxno=210496>
- Korea Economic TV (2026-12-25 20:00): <https://www.wowtv.co.kr/NewsCenter/News/Read?articleId=2026122525627>
- Korea Economic TV (2026-12-25 20:23): <https://www.wowtv.co.kr/NewsCenter/News/Read?articleId=A202612250071>
- Financial News (2026-12-25 20:06): <https://www.fnnews.com/news/202612251956285271>

[^1]: Yonhap, "NAVER Cloud public-sector service hacked… admin information leaked", 2026-12-25 19:48. <https://www.yna.co.kr/view/AKR20261225061400017>
[^2]: Financial News (Yonhap wire), same article, 2026-12-25 19:49. <https://www.fnnews.com/news/202612251949061181>
[^3]: DailySecu, "[Exclusive] NAVER Cloud cyber breach on December 23… KISA launches investigation", 2026-12-25 17:26 (updated 17:32). <https://www.dailysecu.com/news/articleView.html?idxno=210496>
[^4]: MK, "NAVER Cloud public-sector service hacked… customer admin information leaked", 2026-12-25 20:32. <https://www.mk.co.kr/news/it/12243067>
[^5]: Newsis, "NAVER Cloud also hacked… public-sector service admin information leaked", 2026-12-25 20:32. <https://www.newsis.com/view/NISX20261225_0003924130>
[^6]: Korea Economic TV, "NAVER Cloud breached… public-sector admin information leaked", 2026-12-25 20:23. <https://www.wowtv.co.kr/NewsCenter/News/Read?articleId=A202612250071>
[^7]: Korea Economic TV, "After NHN, NAVER Cloud breach… public-sector admin information leaked", 2026-12-25 20:00. <https://www.wowtv.co.kr/NewsCenter/News/Read?articleId=2026122525627>
