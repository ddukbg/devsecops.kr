# devsecops.kr

[한국어](README.md) | [English](README_en.md)

Resources and check scripts sent through DM by the Instagram DevSecOps magazine [@devsecops.kr](https://www.instagram.com/devsecops.kr/). Links received in DM point to files in this repository.

Folders are grouped into topic collections. Pick a topic below; every folder has a Korean `README.md` and an English `README_en.md`. Content is based on press reports and vendor advisories, with the verification date noted in each document. Patch timing and operational decisions belong to your organization's security policy.

**DM keywords** are the comment keywords printed in each post's caption. Leave the keyword in a comment and the matching resources and key checks arrive by DM.

## Latest

| Date | Topic | DM keyword |
| --- | --- | --- |
| 12-11 | [Microsoft IIS back-to-back zero-days — `CVE-2026-105519` + NemesIIS `CVE-2026-142748` (CVSS 8.1 / 9.8)](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README_en.md) — The 12-10 IIS out-of-band update and 12-08 NemesIIS are **different vulnerabilities**, both exploited in the wild and both in CISA KEV (due 12-12 and 12-13). NemesIIS abuses the fact that ASP.NET writes the request path's file name into the VB source it compiles **as a comment**: a typographic quote closes the comment and U+2028 opens a new line for attacker code (paths over 259 chars skip the suspicious-path check, the WinSxS carrier aspx compiles as VB, and the code runs in a type initializer before the 500). `CVE-2026-105519` breaks path-equivalence resolution on servers using **Forms authentication + configuration-based access restrictions**, so unauthenticated requests reach protected endpoints. Huntress counted **3,157 servers / 2,863 organizations** at 12-10 17:00 UTC (532 on 12-09, +100 in ten minutes); attackers ran `whoami`, dropped `_vti_XXXXXX.aspx` shells, hunted **machineKey** and connection strings, and deployed XMRig. **Three traps**: (1) install the Windows OOB *and* the 12-08 .NET Framework update and finish the restart; (2) the .NET update **does not change existing machine keys**, so stolen keys still forge ViewState and cookies after patching; (3) web shells survive an IIS restart, and the separate `http.sys` key leak (iis2bleed) ships in the December cumulative. Read-only PowerShell check script (`check_iis_zeroday_2026_12.ps1`, `-SelfTest`) | `IISZERO` | [KR](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README.md) · [EN](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README_en.md) |
| 12-11 | [Google Nano Banana 3 — split one image into layers and change only the text, only the object, only the background](nano-banana-3/README_en.md) — released 2026-12-08. Tap, scribble or prompt to select a pixel boundary and edit just that region, and decompose a flat image into background, object and text layers while the model fills what was hidden behind them from the surrounding texture. Colours are set by HEX code, typefaces by font name, and the model outputs transparent PNGs (`background="transparent"`) and layered SVG with editable text. Model ID `gemini-nano-banana-3`, `image_size` presets for native 1K/2K and upscaling to 8K, three `thinking_level` settings, and inputs that include multiple reference images and YouTube or Cloud Storage video. **SynthID and C2PA are inserted automatically** into every generated or edited image. The Gemini app is free for 18+, but 8K upscaling and the advanced Flow tools follow paid plans and no evidence shows 8K open to free users. Includes three prompt examples and the API parameter table | `NANOBANANA` | [KR](nano-banana-3/README.md) · [EN](nano-banana-3/README_en.md) |
| 12-10 | [Google Chrome `CVE-2026-134401` — improper input validation in Variations, code execution outside the sandbox (CVSS 9.6)](59_chrome_cve_2026_134401_dec2026/README_en.md) — On 11-23 Google shipped a Stable update with **one security fix**: `158.0.8127.88/.89`. The CVE describes improper input validation (`CWE-20`) in `Variations` that lets a **crafted HTML page run code outside the sandbox**; CISA-ADP scores it **CVSS v3.1 9.6** (`AV:N/AC:L/PR:N/UI:R/S:C/C:H/I:H/A:H`). **No exploitation observed** and not in CISA KEV (catalog of 1,821 entries queried 12-10), SSVC `Exploitation: none`. What is public is a **plaintext HTTP fallback lab** (11-24: `VariationsService::MaybeRetryOverHTTP()` retried over HTTP after a failed HTTPS fetch and the browser process accepted the seed; the fixed build gates it behind `kVariationsHttpFallback`, off by default) — code execution is not demonstrated. Fixed: `158.0.8127.88/.89` (Win/Mac), `158.0.8127.88` (Linux), Extended Stable `156.0.8078.114`, Android `158.0.8127.92`; **relaunch required**, a `RelaunchNotification` policy example, and a read-only check script (`check_chrome_version.sh`, `--self-test` 12/12) | `CHROME96` | [KR](59_chrome_cve_2026_134401_dec2026/README.md) · [EN](59_chrome_cve_2026_134401_dec2026/README_en.md) |
| 12-11 | [Four Korean breaches — Lotte ON 7.14M · Coway 78K · LG three affiliates probe · ISU System 3,000 files](58_isusystem_hr_breach_lgensol_restart_dec2026/README_en.md) — Four incidents confirmed between 11-27 and 12-10. **Lotte ON**: illegal login via abnormal system calls at 10:00 on 12-05, detected 12-07, KISA/PIPC notified; **7.14M members** (3.36M CI only, 3.78M full data), with shared-entrance door passwords and refund accounts among possibly exposed fields. **Coway**: auth flaw in the reseller (cody) app exposed **78,000 customers** between 02:13 on 12-08 and 00:44 on 12-09 (900 with card issuer and expiry; no RRN). **LG CNS, LG Energy Solution and LG Electronics**: the ministry confirmed the three breaches are related and judged them a serious incident, opening a **joint public-private probe on 12-11**; LG Energy Solution restarted 15 plants in **87 hours**. **ISU System**: about **3,000 file names** of EcoPro job applications it hosted (names and phone numbers) leaked — 11-27 00:46 first leak, 07:00 detection, 19:11 KISA report; HMM and Hyundai Corporation suspended hiring. Read-only script (`check_vendor_upload_hygiene.sh`, `--self-test` 9/9) for read-access scope, bulk-read alerting and personal data in file names | `ISUHACK` | [KR](58_isusystem_hr_breach_lgensol_restart_dec2026/README.md) · [EN](58_isusystem_hr_breach_lgensol_restart_dec2026/README_en.md) |
| 12-10 | [GitHub `gh secure` — five repo protections in one pass & Actions workflow log secret scanning GA (2026-12-08)](github-gh-secure-actions-log-scanning-2026-12/README_en.md) — two releases from the same day. `gh secure` turns on **branch protection, private vulnerability reporting, secret scanning with push protection, Dependabot and CodeQL** on a **public repo where you have admin access** with two commands (settings only, source code untouched, `SECURITY.md` not included). Workflow log scanning reads logs **after a run completes** and raises `location:actions-logs` alerts for supported provider patterns that masking missed. Limits: **GitHub Enterprise Cloud + Secret Protection/GHAS only, off by default (Policies > Advanced Security), only runs completed after enablement, generic/custom/AI patterns excluded, 10 alerts per secret type per workflow in private repos, no automatic removal**. Ruleset warning, `admin:org` scope, rotation of already-leaked keys, read-only check script (`check_gh_secure_readiness.sh`, `--self-test` 5/5) | `GHSECURE` | [KR](github-gh-secure-actions-log-scanning-2026-12/README.md) · [EN](github-gh-secure-actions-log-scanning-2026-12/README_en.md) |
| 12-10 | [Three Korean leaks in one week — KG Mobile 36,000 · SOOP Store 668 · LG CNS cloud PC](57_kr_leaks_soop_kgmobile_lgcns_dec2026/README_en.md) — In all three the entry point was a **lookup or admin screen used after login**. **KG Mobile**: a brute-force run against the private 1:1 inquiry board's "check my inquiry" field (name + password) exposed **36,000 posts** with name, phone, email and **inquiry text**; the Nov 3 intrusion was only noticed during a site check on **Dec 4** (KISA Dec 5, PIPC Dec 7). The inquiry body may contain dates of birth, SIM delivery addresses or refund account numbers. **SOOP Store**: **SQL injection in a partner admin feature** reached the database and exposed **668 users** — IDs, orders, payment amounts and **OAuth tokens for linked services**; tokens were invalidated the same day and partner secrets rotated (no real names, phone numbers or passwords). **LG CNS**: a **'Read me' note in Korean** on the internal network — a ransom-note pattern — left affiliate **cloud PC (VDI)** access blocked for days; 14 of 15 LG Energy Solution plants restarted as of Dec 9 20:00; encryption, exfiltration, initial access and any link between the two incidents remain **unconfirmed**. Covers lookup-API attempt limits, parameter binding for partner/admin features, token revocation and VDI privilege separation, plus a read-only script (`check_board_api_hygiene.sh`, `--self-test` 8/8) | `KRLEAK` | [KR](57_kr_leaks_soop_kgmobile_lgcns_dec2026/README.md) · [EN](57_kr_leaks_soop_kgmobile_lgcns_dec2026/README_en.md) |
| 12-09 | [Korea Science Academy student breached school servers — three teacher accounts, admin account and session switching (Dec 2026)](kosa-student-hack-20261209/README_en.md) — A first-year student at the Korea Science Academy of KAIST (the only gifted school under the Ministry of Science and ICT) accessed school messenger and academic systems from August for **about four months**; the school learned from a student tip on 5 December. The path described in the school's notice to students: **SQL injection in the academic system → at least three teacher accounts still on the initial password (password = ID) → admin account obtained → org-chart request manipulation with browser dev tools, switching into other teachers' sessions**. Confirmed: some non-exam (music/arts) grades for about 10 students, dormitory leave records altered, teachers' letters and staff messenger viewed. **Mid-term exam papers and the 2028 admissions guidelines remain allegations under investigation** (school: no exam papers on that server, all questions rewritten; guidelines not yet approved). Access used valid teacher logins, so it went undetected for four months. Covers initial passwords, session/object authorization, post-login event detection and a read-only script (`check_default_creds_and_session.sh`, `--self-test` 7/7) | `KSAHACK` | [KR](kosa-student-hack-20261209/README.md) · [EN](kosa-student-hack-20261209/README_en.md) |
| 12-09 | [Three Korean breaches in one day — NHN Payco 6.06M, Hyundai Card 800K, 136 clinics on NightSpire](kr_mega_breaches_dec2026/README_en.md) — All three disclosed 2026-12-08. **NHN Payco**: attacker used an NVIDIA GPU driver flaw in NHN Cloud's Gwangju AI data center on 11-29 to gain admin rights, then exfiltrated from Pangyo servers on 12-05 14:00–18:00 — 5.7M individual + 360K merchant members; date of birth, gender, nationality and CI in plaintext, some resident registration numbers and ID card images; login/payment PINs, card data and encryption keys untouched. **Hyundai Card**: mass lookups on an unauthenticated "merchant earning-rate lookup" page exposed about 800K merchant owners (RRN and card transaction data not leaked; leaked fields still under investigation). **136 clinics**: NightSpire ransomware via EMR/PACS maintenance vendors' remote access, double extortion at 10% of annual revenue; police recovered ~6.27M encrypted files at five hospitals. The entry points — cloud management layer, unauthenticated lookup API, maintenance remote access — map to three checks: management-layer patching and console IP limits, response-field and call-rate limits, and approved + MFA + session-logged remote access. Read-only check script | `KRBREACH2` | [KR](kr_mega_breaches_dec2026/README.md) · [EN](kr_mega_breaches_dec2026/README_en.md) |
| 12-09 | [Kubernetes control plane CVEs — GC service account token disclosure & kube-apiserver RCE](k8s-control-plane-cve-2026-126533-124275/README_en.md) — Both published 2026-12-08 and both rooted in client-go. **CVE-2026-126533 (CVSS 8.8)**: a crafted `ownerReferences[].name` redirects the garbage collector's owner lookup to `pods/services/nodes` proxy subresources, delivering the **GC service account token** to an attacker endpoint, which can then read Secrets in every namespace; kubeadm defaults are affected. Exceptions: GC disabled, `--use-service-account-credentials=false` with client certificates, KCM egress limited to the API server. **CVE-2026-124275 (CVSS 8.0)**: a CRD `additionalPrinterColumns[].jsonPath` using `range` evaluated concurrently races on a shared parser, giving kube-apiserver RCE (binary and architecture dependent) or a crash on any build. Affected 1.37.0-1.37.3 / 1.36.0-1.36.7 / <=1.35.11; fixed 1.37.4 / 1.36.8 / 1.35.12 (**fixes merged, release tags not cut yet**). Three mitigation policies, detection queries and a read-only check script | `K8SCTRL` | [KR](k8s-control-plane-cve-2026-126533-124275/README.md) · [EN](k8s-control-plane-cve-2026-126533-124275/README_en.md) |
| 12-08 | [GitHub Expiring User Tokens Mandatory (2027-01-05) & Copilot S2S Auth GA](github-expiring-tokens-copilot-s2s-2026-12/README_en.md) — Effective Jan 5, 2027, newly registered GitHub Apps and OAuth Apps on GitHub.com and GHE.com can no longer opt out of 8-hour user token expiration (existing apps and previously issued tokens unaffected). Paired with Dec 3 GA of Copilot Server-to-Server (S2S) auth using 1-hour installation tokens (`ghs_`) with org-level billing and instant app kill-switch. Covers K8s multi-pod refresh-token race locks and a read-only token hygiene audit script (`check_github_token_hygiene.sh`) | `GHTOKEN` |
| 12-08 | [TeamViewer Unauthenticated RCE `CVE-2026-125690` (CVSS 10.0 · `TV-2026-1017`)](teamviewer-cve-2026-125690/README_en.md) — Disclosed Dec 7 via TeamViewer PSIRT & NVD. CVSS 10.0 (`AV:N/AC:L/PR:N/UI:N/S:C`) vulnerability chain affecting TeamViewer Remote, Tensor, and ONE clients across Windows, macOS, Linux, ARM, Android, iOS, and legacy v15.64/v14.7/v13.2 (DEX, Frontline, Engage unaffected). No active exploitation or public PoC at disclosure; server-side partner restriction does not replace upgrading to desktop `15.84.7+`. Includes Linux/macOS/Windows read-only audit scripts | `TEAMVIEWER` |
| 12-08 | [HashiCorp CI compromise — release signing keys exposed, new releases restricted (HCSEC-2026-64)](hashicorp-ci-signing-key-breach-hcsec-2026-64/README_en.md) — From 12-05 13:59 UTC two bot accounts (`hc-github-team-secure-vault-core`, `hashibot-web`) pushed workflows with routine names such as `docs-check` and Go tests to **12 hashicorp repositories**; secrets left the CI of **at least six** (Vault, Packer, dev-portal, terraform-provider-aws/google/azurerm, plus hcp likely). The haul includes **`HC_RELEASES_KEY_PROD` and Signore signing credentials**, Artifactory credentials, the Terraform Registry sync token and a Vercel token, which together cover building, signing and shipping a release. No malicious code on default branches, releases or published artefacts as of 12-07, but **with the signing key gone a valid signature no longer proves trust for the next release**. HashiCorp restricted new releases in its 12-07 18:51 UTC bulletin and is rotating credentials. Pin aws `v6.75.0`, azurerm `v5.16.0`, google `v8.12.0`, hcp `v0.115.0`, Consul `v2.1.1`, Vault `v2.2.2`; commit `.terraform.lock.hcl`, hold auto-upgrades, hunt the five IOCs and the commit email. Read-only check script | `HASHI` |
| 12-08 | [Exchange Server SE OWA zero-day CVE-2026-145693 — no patch, May mitigation reused, July-blocked servers stay unprotected](exchange-owa-cve-2026-145693/README_en.md) — disclosed 12-06: XSS (`CWE-79`, classified Spoofing) in OWA, **Exploitation Detected**, CVSS 3.1 **9.3 Critical**. No account needed: one crafted email → user opens it in OWA → JS runs in the browser session → mail is read and sent as that user. Affects **every Exchange SE update level**; **Exchange Online is not affected**; 2016/2019 are out of support (ESU ended Oct 2026) and **permanently vulnerable**. The mitigation is the **same CSP rule as CVE-2026-42897 (M2.1.0)** re-enabled — but servers that removed or **blocked** it after the July SU are not restored by the EM Service, and builds below the June 2026 SU cannot receive new mitigation files. Covers `MitigationsApplied`/`MitigationsBlocked`, unblocking, EOMT (`-CVE "CVE-2026-42897"`), IE/Edge IE-mode blind spot, calendar print and inline-image side effects, CISA KEV 2026-12-07 (federal due 12-10), and a read-only check script | `EXCHANGE` |
| 12-07 | [South Korea Banking & E-Commerce Breach Wave: KDB (216), LF Mall (153K), 11st (7.4K)](reel_20_kr_kdb_ecommerce_breach_dec2026/README_en.md) — Cross-verified December 7 breach disclosures covering Korea Development Bank (216 customers, 13 fields including RRN/bank account/pension contract ID), LF Mall (153,376 users), and 11st (7,485 sellers & customers). Separates confirmed vs unconfirmed facts and includes a read-only Web/API log & header audit script (`check_web_api_breach_hygiene.sh`) | `KRBREACH` |
| 12-07 | [Amazon EBS Adaptive Volumes (`gp3a`/`io2a`) & Multi-AZ EBS Field Guide (AWS re:Invent 2026)](aws-ebs-adaptive-multiaz-2026/README_en.md) — Pay-for-stored-data `gp3a` (up to 50% off >250GB, automatic tier drop >500GB) and `io2a` (up to 25% off) alongside synchronous 2-AZ `Multi-AZ EBS` (`gp3` 6-nines, `io2` 10-nines, RPO 0, <10s `FailoverVolumes` API). Covers key caveats: no free 3,000 IOPS/125 MB/s baseline on `gp3a`, required guest OS `fstrim`, 2x cost and manual failover on Multi-AZ, mutual exclusion with ASG/Spot/Multi-Attach/Adaptive, plus a read-only readiness audit script | `EBSADAPT` |
| 12-07 | [AWS Ops Agent (formerly DevOps Agent) re:Invent 2026 Expansion — AI SRE, Constellations & Guardrails](aws-ops-agent-reinvent-2026/README_en.md) — announced Dec 2 at AWS re:Invent 2026, evolving `AWS DevOps Agent` into `AWS Ops Agent` (100% backward compatible with existing APIs/CLI/`aidevops:*` IAM policies; legacy `Release testing` removed). Adds GA `Code Change Risk Analysis` (free until 2027-02-02), cross-team `Agent Space Constellations`, domain Specialists (Networking, FinOps, AI Workload Ops, Well-Architected), and chat-driven `Directed Mitigation Plans` (disabled by default; human approval per stage). Seoul (`ap-northeast-2`) is supported for core Agent Spaces, while Networking (10 regions, excluding Seoul) and FinOps (`us-east-1` only) previews have regional limits. Covers `$0.0083/agent-sec` pricing, default-ON `Fast Agent` billing trap, Alert Storm filtering, EKS/IAM guardrails, and a read-only readiness audit script | `OPSAGENT` |
| 12-07 | [LG Group Cascading Cyber Emergency — LGES Global Plant Halt & LG CNS Cloud PC (VDI) Suspected Intrusion](reel_19_lg_group_cyber_emergency_dec2026/README_en.md) — Following LG Energy Solution's Dec 6 network isolation, a Dec 7 DART filing confirmed a global production halt across all domestic/overseas plants (restart undetermined). Hours later, LG CNS reported suspected intrusion in affiliate Cloud PC (VDI) environments to KISA, prompting temporary VDI shutdowns across LG Electronics, LG Display, and LG Innotek (direct correlation and data exfiltration unconfirmed). Includes read-only VDI & IT/OT isolation audit script | `LG` |
| 12-07 | [Docker Content Trust (DCT) permanent shutdown (2026-12-08) & Cosign / Notation migration](docker-content-trust-shutdown-2026-12/README_en.md) — permanent shutdown of Notary v1 (`notary.docker.io`) on Dec 8 (< 0.05% of Docker Hub pulls; announced Jul 2025 with Jul/Aug 2026 brownouts). Default opt-out workflows are unaffected, but CI/CD runners, shell profiles, Dockerfiles with `DOCKER_CONTENT_TRUST=1` or `docker trust` commands, and legacy K8s admission controllers (Portieris/Connaisseur) will fail immediately. Amazon ECR itself is unaffected, though CI pipelines pulling Docker Hub base images for EKS builds are at risk. Covers immutable `@sha256` digest pinning, Sigstore Cosign, CNCF Notation (AWS Signer + ECR), EKS Kyverno/Ratify, Docker Hardened Images (DHI), and a read-only audit script | `DCT` |
| 12-07 | [LG Energy Solution suspected ransomware attack — global IT systems shut down (2026-12-06)](lgensol-global-it-shutdown-2026-12/README_en.md) — early morning Dec 6 KST, LG Energy Solution detected a suspected ransomware attack on its internal online IT systems, preemptively shut down domestic and overseas IT systems, and notified KISA (cross-verified via MoneyToday & The Korea Herald). Investigating potential link to the Nov 27 VARS employee email exposure (customer, resident ID, and financial data unaffected). Threat actor, encryption/exfiltration scope, and factory OT impact remain unconfirmed. Covers 14-day post-leak SSO/VPN watch, network isolation vs. hard power-off forensic trade-offs, IT/OT segmentation, and a read-only readiness audit script | `LGENSOL` |
| 12-06 | [GitHub Dependabot alerts auto-pause on 1-year inactive repositories (effective 2026-12-08)](github-dependabot-inactive-pause-2026-12/README_en.md) — starting Dec 8, GitHub turns off Dependabot alerts across github.com and GHEC (including Data Residency) for repos with no qualifying activity in the past year (existing alerts archived, not deleted). Only branch/tag pushes, repo creation, and enabling alerts count as activity (scheduled GitHub Actions, issues, and PRs do not). GHES, enforced security configurations, and locked enterprise policies are exempt; includes read-only gh api org audit script | `DEPALERT` |
| 12-06 | [BerriAI LiteLLM Proxy 5-CVE Advisory Batch (CVE-2026-145672 CVSS 10.0)](litellm-proxy-cve-2026-145672/README_en.md) — published 2026-12-06 on NVD & GitHub Advisory DB. Unauthenticated Enterprise file read (CVE-2026-145672, CVSS 10.0, /proc/self/environ exfiltration leaking LITELLM_MASTER_KEY & provider keys; OSS-only deployments unaffected), missing Azure Entra 6-key blocklist (CVE-2026-145671, affects up to 1.108/1.109 branches), Vertex AI ertex_ai_credentials bypass (CVE-2026-145673, conditional root RCE), unsalted SHA-256 pass-the-hash (CVE-2026-145676), and /sso/debug/callback XSS (CVE-2026-145674). Upgrade to 1.108.26/1.112.2+, WAF 11-key blocklist, EKS egress allowlist, and read-only audit script | LITELLM |
| 12-07 | [NHN Cloud breach — entry via an NVIDIA GPU driver flaw, some servers in the Jeonnam-Gwangju data center](reel_18_nhn_cloud_dc_dec2026/README_en.md) — the 12-06 notice confirmed **unauthorized external access and malware installation**, with an emergency response and a KISA report. The first intrusion attempt was pinned to **11-29**, the entry path to an **NVIDIA GPU driver flaw**, affecting **some servers in the Jeonnam-Gwangju data center**. Traffic was found between some enterprise customer clouds and the attacker's external server; **no customer personal data leak is confirmed yet**. The company blocked the attacker's **external IPs** and removed **suspected-compromised admin privileges**. **Specific CVE, affected customers and server count are undisclosed**. Read-only check of GPU driver and Container Toolkit versions, egress since 11-29, and privilege/key rotation | `NHNCLOUD` |
| 12-06 | [Prometheus v3.17.0-rc.0 — two Remote Write 2.0 modes, metadata relabeling, UTF-8 PromQL names](51_prometheus_v317_rc/README_en.md) — RC published 2026-12-01 (tag `2026-11-30`); 188 PRs, 362 files, +41,942/-20,606, **the largest code diff of the last five minor releases**. `remote_write.mode` gains experimental `stateless`/`stateless-st` (PR 20098, v2 request only): `stateless` needs metadata-wal-records or type-and-unit-labels and drops classic histogram floats, untyped series and unmatched exemplars; `stateless-st` also needs st-storage and drops cumulative series without a start timestamp. `--enable-feature=metadata-relabeling` exposes `__type__`/`__unit__`/`__help__` (PR 20101), recording rule `metadata` blocks (PR 20243) and auto deduction (PR 20274), alert label cleanup (PR 20407). PromQL accepts dot and UTF-8 names unquoted by default (PR 20169/20345, printing stays quoted), plus `bitand`/`bitor`/`bitxor` (PR 19827), NHCB as classic (PR 18048) and OpenMetricsText 2.0 RC scraping (PR 20091). Security: Go 1.26.10 (CVE-2026-111943), x/net v0.62.0, `/graph` open redirect. Read-only readiness script | `PROM317` |
| 12-06 | [Three Korean breaches — Gongsocheong 13,927 · E9PAY 258 · Golfzon County booking data](reel_17_kr_breach_trio_dec2026/README_en.md) — three reports in one day. Gongsocheong's staff welfare site was accessed without authorization on 12-04, exposing **13,927** current and former staff (name, department, rank, status); the site is separate from KICS, and the office warned about voice phishing impersonating prosecutors (report 010-3570-8242). E9PAY confirmed **258 customers and 407 records** (resident number, account number, address, email, mobile) during follow-up to a KRW 2.5 bn theft, and put its **12-09 listing schedule on hold**. Golfzon County detected and blocked access on 12-01 and posted a notice on 12-03: **eight booking fields** may have been exposed (round date, tee time, playing partner, green fee), with passwords and payment data excluded and actual exfiltration still under investigation. No intrusion path or vulnerability type published for any of the three. Read-only script for cookie domain sharing, MFA and lookup API exposure | `KR3BREACH` |
| 12-06 | [Korean no-ransom guideline draft · 11st 7,485 · Woongjin Thinkbig 212](50_kr_finance_ransom_guideline/README_en.md) — the draft sent to every financial company writes in **KISA's recommendation not to pay decryption costs**, making no-payment the de facto principle (not legally binding, to apply next year). It also requires forensic preservation (no re-imaging, re-installation or log deletion; memory and disk first), a CEO-chaired response committee, pre-approved authority to isolate systems, halt deployment and switch to DR, independent verification of remediation (the team that caused the incident cannot close it alone), a recovery test beyond restart and reachable screens, and the same materiality standard for third-party incidents. Same week: 11st 7,485 records (about 80% sellers, 61 name+phone cases, IDs/passwords/cards not leaked) and Woongjin Thinkbig 212 (child name, birth date and assessment history; employee passwords). Intrusion paths undisclosed for both. Read-only check script for log retention, audit logs, DR and backup immutability | `NORANSOM` |
| 12-06 | [Amazon Q Developer · Language Servers for AWS 5-CVE Advisory (2026-206-AWS)](aws-language-servers-2026-206-aws/README_en.md) — MCP consent fingerprint/OR-logic bypass (`CVE-2026-137931`, `137932`), no-prompt code review OS command injection (`CVE-2026-137933`, CVSS 4.0 8.5, VS Code & JetBrains only), and symlink boundary bypass (`CVE-2026-137934`, `137935`). No workaround; upgrade to `v1.81.0` (`@aws/lsp-codewhisperer >= 0.0.130`) and restart IDE. Read-only audit script included | `AWSLSP` |
| 12-06 | [Node.js undici · RabbitMQ OAuth2 · three MCP servers — first-week-of-December patch set](49_nodejs_rabbitmq_mcp_patches/README_en.md) — undici kept the first request's TLS `servername` across a cross-origin redirect, so the second host's certificate was checked against the first name (`CVE-2026-141996`, 7.4, `fetch()` unaffected); an HTTP/2 `stream()` upload that loses the session after the response starts terminates the process (`CVE-2026-139829`, 7.5). RabbitMQ's management `/js/oidc-oauth/token-endpoint` proxy relays to the provider with the broker's `client_secret` and no caller authentication, minting JWTs with attacker-chosen scope (`CVE-2026-144233`, CVSS 4.0 9.1, accepted by the management API and the AMQP 0-9-1 listener). On the MCP side the git server's `.git/config` filters run commands from read-only tools (2026.11.18, LFS 2026.11.27), the AWS API MCP server accepts tokens issued to other apps (`CVE-2026-115413`, 7.3 → 1.6.0), and ruflo's ruvocal chat app reaches internal services (3.71.4). No in-the-wild exploitation reported; read-only check script | `NODEPATCH` |
| 12-06 | [OpenTelemetry OBI v1.0 — zero-code eBPF tracing, +25% CPU per request measured](48_opentelemetry_obi_v1/README_en.md) — the Grafana Beyla donation reached its first stable release (v1.0.0) on 2026-10-30, with Config v2 and telemetry-schema compatibility as the 1.0 contract and Config v1 frozen. The STCLab SRE team attached it to a C daemon (~2,400 req/s at the production CPU limit) and measured CPU per request rising 41.6 → 51.8 µs (**+25%**); about two-thirds is W3C `traceparent` header tracking that is off by default, and sampling cuts exports only — probes still run on every request. Kernel queue wait is missing (a 10s client timeout recorded as 0.125 ms 200 OK), full query strings are captured (strip session tokens), Java virtual threads are not enriched, and v1.0 keeps known Pod-restart metric gaps and parent/child span ordering issues. Deployment rules (no always-on on the high-traffic core, ~1% of the CPU limit on low-traffic workloads, two-hour incident expansion) and a read-only check script | `OBI10` |
| 12-05 | [Five Korean edge-surface breaches — Korea Post, Segye Ilbo, FreeT, Hyosung FMS, SNU library](kr-edge-breach-dec2026/README_en.md) — in all five the way in was a screen beside the main service, not its authentication. Korea Post: a guest delivery-location lookup hit with 100+ overseas IPs submitting random 13-digit waybill numbers for eight days, ~730,000 records (abnormalities noticed 11-23, six days in). Segye Ilbo: every application from 09/2016 to 2026 including drafts never submitted (ID photos, cover letters, CI; resident numbers and accounts never collected). FreeT: database via the work system, 57,731 (size added to a revised notice). Hyosung FMS: integration program credentials exposed, masked account and card numbers. SNU Central Library: 10 fields including student number, affiliation and address. Read-only check for guest lookup rate limits and enumeration, legacy applicant retention, and integration credentials | `EDGE5` |
| 12-05 | [AWS Credential Daemon (credsd) — plaintext `~/.aws` keys into the hardware keystore](aws-credential-daemon-credsd/README_en.md) — an AI coding agent running as the same uid reads the plaintext access keys and session caches under `~/.aws/`, and Sign-In sessions can now last up to 90 days. credsd seals long-lived material in the macOS data protection keychain or a Linux TPM 2.0, vends short-lived sessions on demand, and logs the kernel-reported uid, pid and executable path locally (Apache 2.0, AWS CLI v2 preview). `aws sso login`, automatic migration of existing keys and native SDK support are not there yet (use `credential_process`), and the scope-down ceiling is described differently by the blog, the overview and the command reference, so verify before rollout. Read-only check script | `CREDSD` |
| 12-05 | [Calico FlexVolume container escape — node root from a spelling change](calico-flexvolume-cve-2026-129109/README_en.md) — the FlexVolume driver the Tigera Operator installs on every Linux node (`nodeagent~uds`) runs as root under the kubelet; the API server reserves volume option keys only by exact spelling while the driver matched keys case-insensitively through Go `encoding/json`. A differently-spelled reserved key carrying a `../` pod UID was joined into the host path without validation and bind-mounted read-write into the pod (`CVE-2026-129109`, CVSS 4.0 9.4 Critical). Needs only a namespace without the restricted profile and pod-create rights; on a control-plane node the CA private key follows. Fixed in 3.32.4 / 3.33.1 and operator v1.42.8 / v1.44.1, **3.31.x has no fixed build**, `flexVolumePath: None` leaves a custom-path driver behind, plus a read-only check script | `CALICO` |
| 12-04 | [Five Korean finance and MSP breaches — Saltware AWS keys, ISMS-P revocation hearing](kr-msp-finance-breach-dec2026/README_en.md) — one hijacked FitCloud account led to stolen admin credentials and customer AWS access keys at Saltware (size undisclosed), NH Investment at 7,901 confirmed, Welcome Payments 1,327 with 35 masked card numbers and billing keys, Coupang facing an ISMS-P revocation hearing on 12-09 (37.55M records), KDB investigating a possible pension data leak (on-site check 12-05). Eight banks since late September, plus a read-only AWS credential check script | `MSPKEY` |
| 12-04 | [Linux kernel IPv6 netfilter bypass — one `u8` after 21 years](linux-netfilter-cve-2026-139281/README_en.md) — a long IPv6 extension header chain pushes the Next Header offset past 255, the `u8` truncates it (287→31), reassembly overwrites the wrong byte, and conntrack records UDP 53 while the kernel delivers to UDP 9999. `CVE-2026-139281` (9.1 Critical from Red Hat, Medium 6.9 from Ubuntu), present since 2.6.15, fixed in 5.10.275/5.15.226/6.1.193/6.6.163/6.12.119/6.18.65/7.3.6/7.4-rc1, Debian stable and Ubuntu standard kernels still vulnerable, only RHEL 8 has an erratum, plus a read-only check script | `NETFILTER` |
| 12-03 | [GitHub Actions `pull_request_target` blocked by default (2026-12-02)](github-actions-prt-default-block-2026-12/README_en.md) — permanent enforcement on public repos across GitHub Free, Team and GHEC (after Nov 9 & Nov 16 brownouts), Private/Internal/GHES exemptions and `workflow_run`/`issue_comment` blind spots, `actions/checkout@v7` & read-only cache, AWS IAM OIDC `sub` lockdown and a read-only local/org audit script | `PRTARGET` |
| 12-03 | [Lezhin Entertainment: 3.24 million records, and what stayed behind after the cloud migration](lezhin-324m-cloud-migration-leak/README_en.md) — IDs and dates of birth for customers who joined before June 2024, encrypted name/phone/address/refund account, and support history (~3.24M records plus ~49,000 tickets; found 11/30, reported 12/3), passwords not leaked and what remains unpublished, plus a migration-residue checklist and read-only AWS check script | `LEZHIN` |
| 12-03 | [AWS re:Invent 2026 — four agent governance launches](aws-reinvent-2026-agent-guardrails-iam/README_en.md) — Greenlight (preview, 7 Regions) turns natural-language rules into deterministic ones and checks every tool call in Strands Box or AgentCore Gateway; IAM for Agents gives each agent a SPIFFE identity with CloudTrail attribution (no extra charge on EKS except Bahrain and UAE); Bedrock Gateway enforces per-user, per-group and per-role dollar limits before the model call (gated preview); Ergo offers $1/$3 per 1M tokens, 400+ tok/s and a 1M context under a custom licence with a $20M model-as-a-service clause, including the limits on paths around the engine and on split requests | `GREENLIGHT` |
| 12-02 | [Three runtime security items — Django4Shell, Istio 1.30.9, Node.js on 9 Dec](runtime-security-django4shell-istio-node-2026-12/README_en.md) — Django 6.1.4/6.0.11/5.2.20 (JSON assigned to `RasterField` reaches GDAL, which writes a file the next worker imports; staff + PostGIS + `EHdr` + writable CWD, `GeometryField` safe), Istio fixes seven CVEs (unauthenticated istiod kill at 8.6, SAN spoofing to TLS keys at 8.2, ambient ztunnel policy bypass at 6.8), and Node.js 12/9 for 26, 24 and 22 at HIGH; includes a read-only check script | `RUNTIME` |
| 12-01 | [Anthropic's six-week delay and OpenAI's capability ceiling — two documents from 2026-11-30](ai-frontier-pause-2026-12/README_en.md) — pretraining moved from November to January 2027 (at least six weeks, not incident-driven), 18,000+ internal security issues fixed, 100+ staff moved, restricted clusters, a 14-day waiting period versus the 60–90 days proposed for law, and OpenAI's two principles with perplexity and monitorability but no number, overseer or enforcement; plus the regulatory-capture critique, the antitrust suit and a four-item adoption checklist | `AIPACE` |
| 12-01 | ['Moeui AI' launches 15 Dec · Korea's financial-sector AX plan — four concerns to check first](korea-ai-agent-concerns-2026-12/README_en.md) — 46 public-service tasks from 27 institutions (31 in 2026, 15 in 2027), a "90% of paid overseas services" claim with no published comparison, own-account transfer sandbox in January plus a new payment-instruction licence, network-separation removal and relaxed credit-information consent, the FSC's own line that hallucination still blocks AI explanations of financial products, six breaches confirmed the same day, and a read-only delegation/log/approval check with a contract checklist | `KOREAAI` |
| 12-01 | [Gemini 4 Carbon and the 3D Hadwiger conjecture — 14 to 8, and what the check covers](gemini-hadwiger-conjecture-2026-12/README_en.md) — arXiv:2611.32334 (v1 11-24, v3 11-27), bound 14 → 8 (a cube needs 8), found by a Google harness and formalized in 15,025 lines of Lean 4, plus the layer the kernel does and does not cover | `HADWIGER` |
| 12-01 | [OpenAI vs Apple — counterclaims over AI device trade secrets](openai-apple-trade-secrets-2026-12/README_en.md) — Apple's complaint (Dkt. 1, 10 Jul) and OpenAI's 81-page answer and counterclaims (Dkt. 217, 27 Nov, 12 causes of action): an unreturned work laptop, a colleague's authenticated Mac and an unknown authentication bug against six months of personal-account transfers, the personal iCloud/iMessage practice and supplier pressure, the 16 Oct stipulated order, Apple's 30 Nov move to 481 trade secrets, and a read-only offboarding check | `APPLEAI` |
| 12-01 | [Five Korean finance and public-sector breaches on 1 Dec — confirmed and unconfirmed](kr-dec01-breaches-2026-12/README_en.md) — NH Investment & Securities 5,102 (5,042 staff + 60 customers), Hanwha Life 288, Samsung Securities VOC 12,168 (8,241 then +3,927 on re-check), 67 savings banks suspending a lookup and blocking overseas IPs, Korea Post ~730,000; what is open vs unpublished, plus web-surface, attachment and overseas-IP checklists | `DEC01KR` |
| 12-01 | [December 2026 security & cloud events — seven events with dates, fees and registration links](december-2026-events/README_en.md) — four in Korea (Hacking Prevention Workshop Dec 3, free, pre-registration closes Dec 2 17:00; incident response seminar Dec 9; fintech infosec seminar Dec 10; Secure Korea Dec 11) and three abroad (re:Invent until Dec 4, free online; Black Hat Europe Dec 7–10, £2,149; 40C3 Dec 27–30, from €200), with fees marked where organizers published none and the Black Hat MEA postponement to May 2027 | `DEC2026` |
| 12-01 | [Three CVEs, one mistake — the checked value was not the value that ran](cve-trio-docker-openshift-kiro-2026-12/README_en.md) — Docker Sandboxes `CVE-2026-136998` (8.2, approval bound to the service name, v0.43.0 up to before v0.55.0), OpenShift oauth-proxy `CVE-2026-140330` (7.4, exemption checked on the decoded path while the raw URI was forwarded; no errata yet), AWS Kiro Web `CVE-2026-136267` (8.8, tool-call markup inside content the agent read ran without consent; fixed service-side) — comparison table and a read-only check script | `CVETRIO` |
| 12-01 | [React2Keys — 50,000+ credentials through React2Shell, patching is not the end](react2keys-react2shell-campaign/README_en.md) — 400+ organizations, 19,000+ hosts, 50,000+ credentials (CVE-2025-55182, CVSS 10.0), CT-log polling every 3 minutes, a single unauthenticated POST, the `bluelocale-foothold` SSH key, fixed versions and rotation order | `REACT2KEYS` |
| 12-01 | [Three Korean breaches, two endings — Hantu Savings Bank, Korea Post, Shinhan Vietnam](kr-finance-epost-breach-dec2026/README_en.md) — 86,611 records (86,433 + 178 re-leaked the next day), ~730,000 for Korea Post over eight days, and zero for Shinhan Vietnam after a 3h10m preemptive stop; guest lookup BOLA, rate limits, replay tests and an isolation runbook | `KRSEC` |
| 12-01 | [RSA-2048 "cracked" rumor — fact check on Musk's seven words](musk-rsa2048-rumor-factcheck/README_en.md) — zero evidence, public record stops at RSA-896 (2,048 GPUs, 10.07 days, 30 GPU-years), the author's own "no impact on deployed RSA-2048, but RSA-1024 is exposed", why AES, Bitcoin and TLS 1.3 are not affected, and a NIST 2030/2035 inventory | `RSA2048` |
| 11-30 | [November 2026 in review — 15 breaches and the paperwork that passed](korea-breach-closing-2026-11/README_en.md) — KEPCO 1.52M in plaintext, Korea Post 113,855 in one day, Olive Young 790 + 2.4M records, FSEC 48 firms; 1,019 reports Jan–Oct (2.3× last year), four gaps the checklist missed and a decryption-point inventory | `NOV30` |
| 11-30 | [Gmail third-party "Send as" sunset (Jan 2027) — Cloudflare, AWS SES & DMARC migration](gmail-sendas-sunset-2027/README_en.md) — consumer Gmail ends third-party Send as, web POP and Gmailify; Workspace & inbound forwarding exempt; 4 migration options & OAuth extension risk | `SENDAS` |
| 11-30 | [Cacti `4HTTP2ROOT` — RCE from a guest account in four requests](cacti-4http2root-zeroday/README_en.md) — unauthenticated on 1.2.31 and earlier with guest enabled, exploitation observed on 11-27, guest off plus the manual patch (8910e2a) until 1.2.32 | `CACTI` |
| 11-30 | [GitHub AI security and agent trends, four picks](github-ai-security-agents-2026-11/README_en.md) — Claude-BugHunter (28.3k★), PyRIT v1.2, OpenSandbox/CubeSandbox and Hody across attack validation, execution isolation and evidence masking, plus four checks before adopting | `AISEC` |
| 11-29 | [`mcp-server-kubernetes` auth bypass & `--server` token theft (`CVE-2026-46519` · `CVE-2026-61459`)](k8s-mcp-cve-2026-61459/README_en.md) — `tools/list`-only filtering bypassed via `tools/call`, `--server` flag exfiltrates ServiceAccount Bearer tokens, fixed in 3.9.0 | `K8SMCP` |
| 11-29 | [AWS re:Invent 2026 — five keynotes and the security track, for practitioners](aws-reinvent-2026-guide/README_en.md) — KST keynote times and speakers, 12 of ~120 security sessions to book first, five checks to run in your own org | `REINVENT` |
| 11-29 | [Post-quantum key exchange (PQC): keep the certificate, switch `X25519MLKEM768`](pqc-hybrid-tls-x25519mlkem768/README_en.md) — a one-line `openssl s_client` check, Naver/Kakao measured, NGINX and cloud rollout, fragmented ClientHello pitfall | `PQC` |
| 11-29 | [Docker Engine: a `docker cp` opens `:ro` mounts](docker-engine-cve-2026-135124/README_en.md) — TOCTOU race below 29.10.1; not fixed by swapping images | `DOCKER` |
| 11-28 | [Claude's Riemann proof, does it break encryption?](claude-riemann-hypothesis-security/README_en.md) — RSA-2048, ECC and PQC unaffected; 1024-bit RSA lifetime and a four-step check | `RIEMANN` |
| 11-28 | [KEPCO: encrypted at rest, leaked in plaintext](kepco-plaintext-exfiltration/README_en.md) — 650,487 customers' records left decrypted with no key leakage | `PLAIN` |
| 11-28 | [Four Korean breaches in four days](kr-breach-domino-2026-11-28/README_en.md) — Korea Post, Danawa, E9pay, KOFST | `DOMINO` |
| 11-27 | [Traefik mTLS header bypass](traefik-mtls-cve-2026-137480/README_en.md) — forged `Ssl-Client-*` headers, fixed in 3.7.18 | `MTLS` |
| 11-27 | [Jenkins Script Security sandbox escape](jenkins-script-security-cve-2026-136835/README_en.md) — `@Builder` runs at compile time | `JENKINS` |
| 11-27 | [AI agent gateways](ai-agent-mcp-envoy-gateway/README_en.md) — Workspace MCP mandate and ELB for Envoy | `MCP` |

## Collections

- [🚨 Korean incidents & data breaches](#kr-breach) — 19
- [☸️ Kubernetes · cloud · network](#k8s-cloud) — 21
- [🔧 CI/CD · supply chain · runtime](#cicd) — 10
- [🤖 AI security · practical guides](#ai-guide) — 19
- [Quick checks](#quick) — runnable read-only scripts

<a id="kr-breach" name="kr-breach"></a>
## 🚨 Korean incidents & data breaches

Breaches confirmed in Korea, plus the defence rules pulled out of each one.

| Topic | Summary | DM keyword | Docs |
| --- | --- | --- | --- |
| 12-11 | [Four Korean breaches — Lotte ON 7.14M · Coway 78K · LG three affiliates probe · ISU System 3,000 files](58_isusystem_hr_breach_lgensol_restart_dec2026/README_en.md) — Four incidents confirmed between 11-27 and 12-10. **Lotte ON**: illegal login via abnormal system calls at 10:00 on 12-05, detected 12-07, KISA/PIPC notified; **7.14M members** (3.36M CI only, 3.78M full data), with shared-entrance door passwords and refund accounts among possibly exposed fields. **Coway**: auth flaw in the reseller (cody) app exposed **78,000 customers** between 02:13 on 12-08 and 00:44 on 12-09 (900 with card issuer and expiry; no RRN). **LG CNS, LG Energy Solution and LG Electronics**: the ministry confirmed the three breaches are related and judged them a serious incident, opening a **joint public-private probe on 12-11**; LG Energy Solution restarted 15 plants in **87 hours**. **ISU System**: about **3,000 file names** of EcoPro job applications it hosted (names and phone numbers) leaked — 11-27 00:46 first leak, 07:00 detection, 19:11 KISA report; HMM and Hyundai Corporation suspended hiring. Read-only script (`check_vendor_upload_hygiene.sh`, `--self-test` 9/9) for read-access scope, bulk-read alerting and personal data in file names | `ISUHACK` | [KR](58_isusystem_hr_breach_lgensol_restart_dec2026/README.md) · [EN](58_isusystem_hr_breach_lgensol_restart_dec2026/README_en.md) |
| Korea Science Academy student breach (2026-12-09) | A first-year student accessed campus messenger and academic systems from August for about four months, discovered via a student tip on 5 December. SQL injection → three or more teacher accounts on the initial password → admin account → org-chart request manipulation to switch into other teachers' sessions. Confirmed: some non-exam grades (about 10 students), dormitory leave records altered, teachers' letters viewed / **unconfirmed**: mid-term exam papers, 2028 admissions guidelines. Valid teacher logins hid it for four months; initial-password inventory, object authorization and account-switch logging checks | `KSAHACK` | [KR](kosa-student-hack-20261209/README.md) · [EN](kosa-student-hack-20261209/README_en.md) |
| Three major Korean breaches — NHN Payco, Hyundai Card, 136 clinics (2026-12-08) | **NHN Payco** 6.06M (5.7M individual + 360K merchant members) — admin rights via an NVIDIA GPU driver flaw at NHN Cloud's Gwangju AI data center on 11-29, exfiltrated from Pangyo servers on 12-05; DOB/gender/nationality/CI in plaintext, some RRNs and ID images, while login and payment PINs, card data and encryption keys stayed in. **Hyundai Card** ~800K merchant owners — mass lookups on an unauthenticated earning-rate lookup page, RRN and card transactions not leaked. **136 clinics** — NightSpire double extortion through EMR/PACS maintenance vendors' remote access, 10% of annual revenue demanded, 6.27M encrypted files recovered at five hospitals. Entry points: management layer, unauthenticated lookup, maintenance access | `KRBREACH2` | [KR](kr_mega_breaches_dec2026/README.md) · [EN](kr_mega_breaches_dec2026/README_en.md) |
| LG Energy Solution global IT shutdown (2026-12-06) | Early Dec 6 suspected ransomware attack triggered preemptive global IT power-off and KISA notification; link to Nov 27 VARS employee email exposure under investigation (threat actor, encryption/exfiltration scope, and factory OT impact unconfirmed). Post-leak 14-day SSO/VPN watch, VLAN isolation vs. power-off forensics, IT/OT wall & S3 Object Lock read-only audit | `LGENSOL` | [KR](lgensol-global-it-shutdown-2026-12/README.md) · [EN](lgensol-global-it-shutdown-2026-12/README_en.md) |
| Three Korean breaches — Gongsocheong, E9PAY, Golfzon County (2026-12-06) | Gongsocheong welfare booking site 13,927 (name, department, rank; separate from KICS; prosecutor-impersonation phishing) · E9PAY 258 customers / 407 records (follow-up to a KRW 2.5 bn theft; resident and account numbers; 12-09 listing schedule suspended) · Golfzon County eight booking fields possibly exposed (blocked 12-01, notice 12-03; passwords and payment data excluded). Intrusion paths undisclosed in all three; check external touchpoint separation, MFA, response fields and impersonation channels | `KR3BREACH` | [KR](reel_17_kr_breach_trio_dec2026/README.md) · [EN](reel_17_kr_breach_trio_dec2026/README_en.md) |
| Korean no-ransom guideline draft + 11st / Woongjin Thinkbig (2026-12-06) | Draft guideline writes in KISA's recommendation against paying decryption costs (de facto no-payment; not legally binding, applying next year), with forensic preservation first, a CEO-chaired response committee, pre-approved isolation/DR authority, independent verification of remediation (the team that caused the incident cannot close it alone), recovery judged beyond a restart, and the same standard for third-party incidents · 11st 7,485 (about 80% sellers, 61 name+phone cases, IDs/passwords/cards not leaked) · Woongjin Thinkbig 212 (child name, birth date and assessment history; employee passwords) · intrusion paths undisclosed | `NORANSOM` | [KR](50_kr_finance_ransom_guideline/README.md) · [EN](50_kr_finance_ransom_guideline/README_en.md) |
| Five Korean edge-surface breaches (2026-12-04) | Korea Post ~730,000 through a guest delivery-location lookup hit by 100+ overseas IPs with random 13-digit waybill numbers (eight days, six days to notice); Segye Ilbo applications and drafts from 09/2016 to 2026 (ID photos, cover letters, CI; deleted within a year but left on the server); FreeT 57,731 via the work system; Hyosung FMS integration credentials exposed (size undisclosed); SNU Central Library student numbers and addresses (size undisclosed). No vulnerability type published in any of them; guest lookup, legacy retention and integration account checks | `EDGE5` | [KR](kr-edge-breach-dec2026/README.md) · [EN](kr-edge-breach-dec2026/README_en.md) |
| Korean finance & MSP breach chain (2026-12-04) | Hijacked FitCloud account led to stolen admin credentials and customer AWS key exposure at Saltware (size undisclosed), NH Investment 7,901, Welcome Payments 1,327 (35 with card numbers), Coupang ISMS-P revocation hearing 12-09, KDB possible pension leak under investigation. Entry points were exposed query and admin screens, not the core ledger; partner keys stay valid until revoked | `MSPKEY` | [KR](kr-msp-finance-breach-dec2026/README.md) · [EN](kr-msp-finance-breach-dec2026/README_en.md) |
| Lezhin Entertainment, 3.24M records (2026-12-03) | IDs and dates of birth for customers who joined before June 2024, encrypted name/phone/address/refund account, and support history. The company says data was moved from existing servers to a cloud environment and the leaked data came from an old repository. Intruder, first point of leakage and disposal of leftover copies are unpublished; covers leftover volumes, snapshots, AMIs, migration buckets and staging DBs | `LEZHIN` | [KR](lezhin-324m-cloud-migration-leak/README.md) · [EN](lezhin-324m-cloud-migration-leak/README_en.md) |
| Five Korean finance & public breaches (2026-12-01) | NH Investment & Securities 5,102 — staff names, employee numbers, departments; Hanwha Life 288 — direct site; Samsung Securities VOC 12,168 — attachment re-count; 67 savings banks — lookup suspended, overseas IPs blocked; Korea Post ~730,000 — eight days of delivery-location changes. No vulnerability path published for any of them; web surface, object authorization, rate limits, attachment authorization | `DEC01KR` | [KR](kr-dec01-breaches-2026-12/README.md) · [EN](kr-dec01-breaches-2026-12/README_en.md) |
| Three Korean breaches (2026-11-22–30) | Hantu Savings Bank 86,611 — only the IP and path were blocked, and 178 more left the same page the next day; Korea Post ~730,000 over eight days of guest lookups; Shinhan Vietnam zero after stopping service 3h10m in. Authorization, rate limits, replay tests, isolation runbook | `KRSEC` | [KR](kr-finance-epost-breach-dec2026/README.md) · [EN](kr-finance-epost-breach-dec2026/README_en.md) |
| November 2026 in review (the whole month) | KEPCO 1.52M in plaintext, Korea Post 113,855 in one day, Olive Young 790 + 2.4M records, FSEC 48 firms, five international cases; "no deficiencies" versus the four places it actually broke, plus decryption points, BOLA and rate limits | `NOV30` | [EN](korea-breach-closing-2026-11/README_en.md) · [KR](korea-breach-closing-2026-11/README.md) |
| Korean breaches, November 2026 | 37 financial companies, KEPCO, Samsung Securities, KICC, CJ Olive Young, Danawa, Suhyup Bank, Hotel Story — the external entry points that keep getting hit, with lookup and response checklists | `KR` `DOSSIER` `FIN` `KICC` `KEPCO` `SAMSUNG` `VOC` | [KR](korea-breach-tracker-2026-11/README.md) · [EN](korea-breach-tracker-2026-11/README_en.md) |
| Four Korean breaches in four days (2026-11-28) | Korea Post 113,855 people in one day, Danawa leak admission, E9pay 90+ attacks and KRW 2.5bn, KOFST 210,000 records — lookup-API authorisation and withdrawal controls | `DOMINO` | [KR](kr-breach-domino-2026-11-28/README.md) · [EN](kr-breach-domino-2026-11-28/README_en.md) |
| KEPCO: encrypted at rest, leaked in plaintext | Why encryption at rest cannot stop the app/API decryption layer; response minimisation and object-level authorisation checklists | `PLAIN` | [KR](kepco-plaintext-exfiltration/README.md) · [EN](kepco-plaintext-exfiltration/README_en.md) |
| CJ Olive Young back-office breach | Internal work-system account breached: 790 employees, partners and customers plus 2,406,338 member-number records; payment data and passwords untouched | `OLIVE` | [KR](cj-oliveyoung-breach/README.md) · [EN](cj-oliveyoung-breach/README_en.md) |
| Danawa full outage | Suspected external intrusion, web and app down 15+ hours; confirmed vs unconfirmed, user and operator checklists | `DANAWA` | [KR](danawa-service-outage/README.md) · [EN](danawa-service-outage/README_en.md) |
| Crypto exchange breaches | Bithumb's 15-day intrusion — the way in was groupware, vendor agents and hot wallets, not cold wallets | `CRYPTO` | [KR](crypto-exchange-breaches/README.md) · [EN](crypto-exchange-breaches/README_en.md) |
| Securities API defense rulebook | The three holes written into a 77,545-person breach report — RFC 8693 token exchange, Redis HLL rate limiting, MyBatis `${}` blocking | `SECURITIES` | [KR](securities-api-defense/README.md) · [EN](securities-api-defense/README_en.md) |

<a id="k8s-cloud" name="k8s-cloud"></a>
## ☸️ Kubernetes · cloud · network

Where infrastructure actually breaks: proxies, ingress controllers, cluster policy, kernels and load balancers.

| Topic | Summary | DM keyword | Docs |
| --- | --- | --- | --- |
| Microsoft IIS zero-days (CVE-2026-105519 · NemesIIS, 2026-12-10) | 12-08 NemesIIS and the 12-10 IIS OOB are separate — the first lets one request run code because the path lands in the compiled ASP.NET source as a comment; the second breaks path-equivalence checks on servers using Forms auth and configuration-based restrictions. Both in KEV, 3,157 servers hit. Install the Windows OOB and the .NET Framework update, finish the restart, then rotate machine keys and hunt `_vti_*.aspx` shells | `IISZERO` | [KR](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README.md) · [EN](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README_en.md) |
| Kubernetes control plane CVEs (CVE-2026-126533 · CVE-2026-124275, 2026-12-08) | An unvalidated client-go metadata client resolves crafted ownerReferences into proxy paths and hands over the GC token (8.8); a shared jsonpath parser races on `range` printer columns and gives apiserver RCE or a crash (8.0). kubeadm defaults affected, versions down to 1.35, fixes 1.37.4 / 1.36.8 / 1.35.12 not tagged yet — three VAP policies block proxy requests, bad owner names and range columns, and KCM egress stays API-server only | `K8SCTRL` | [KR](k8s-control-plane-cve-2026-126533-124275/README.md) · [EN](k8s-control-plane-cve-2026-126533-124275/README_en.md) |
| Prometheus v3.17.0-rc.0 (Remote Write 2.0 · metadata) | Remote Write 2.0 `mode: stateless`/`stateless-st` makes each batch self-contained — but drops untyped series, classic histogram floats and unmatched exemplars (and for stateless-st, cumulative series without a start timestamp), so count before you switch. Metadata reaches relabeling as `__type__`/`__unit__`/`__help__` (PR 20101); recording rules take `metadata` blocks (PR 20243). PromQL accepts dot/UTF-8 names unquoted while printing stays quoted | `PROM317` | [KR](51_prometheus_v317_rc/README.md) · [EN](51_prometheus_v317_rc/README_en.md) |
| OpenTelemetry OBI v1.0 (eBPF instrumentation) | HTTP/gRPC from the kernel with no code change or restart — measured 41.6 → 51.8 µs CPU per request (+25%, two-thirds of it the default-off traceparent), and sampling does not reduce probe cost. Kernel queue wait missing (a 10s timeout logged as 0.125 ms 200 OK), full query-string capture (strip session tokens), no Java virtual-thread log enrichment, Config v1 frozen and the receiver on collector/v0.15.2 | `OBI10` | [KR](48_opentelemetry_obi_v1/README.md) · [EN](48_opentelemetry_obi_v1/README_en.md) |
| Calico FlexVolume container escape (CVE-2026-129109) | Changing the capitalization of a reserved volume option key passes the API server and still fills the driver's field, so a `../` pod UID becomes a host path — the kubelet runs the driver as root, and a control-plane node hands over the CA private key. A namespace without restricted plus pod-create rights is enough; fixed in 3.32.4 and 3.33.1, and 3.31.x has no fixed build | `CALICO` | [KR](calico-flexvolume-cve-2026-129109/README.md) · [EN](calico-flexvolume-cve-2026-129109/README_en.md) |
| Linux kernel IPv6 netfilter bypass (CVE-2026-139281) | An extension header chain past 255 bytes truncates the Next Header offset in a `u8` (287→31), so reassembly overwrites the wrong byte — conntrack records UDP 53 while the packet is delivered to UDP 9999, and host `ct state` rules pass it on that record. Since 2.6.15; fixed in 5.10.275, 5.15.226, 6.1.193, 6.6.163, 6.12.119, 6.18.65, 7.3.6 and 7.4-rc1; Debian bookworm/trixie and Ubuntu standard kernels still vulnerable | `NETFILTER` | [KR](linux-netfilter-cve-2026-139281/README.md) · [EN](linux-netfilter-cve-2026-139281/README_en.md) |
| CVE trio (Docker Sandboxes · OpenShift oauth-proxy · AWS Kiro Web) | Checked one value, ran another — approval keyed to a service name, exemptions matched on the decoded path while the raw URI was forwarded, and content an agent read executed as a command. Comparison table, versions and mitigations | `CVETRIO` | [KR](cve-trio-docker-openshift-kiro-2026-12/README.md) · [EN](cve-trio-docker-openshift-kiro-2026-12/README_en.md) |
| React2Keys (CVE-2025-55182) | 50,000+ credentials from 19,000 hosts still running a year-old React2Shell — CT logs polled every 3 minutes, one unauthenticated POST, and the `bluelocale-foothold` SSH key that survives patching | `REACT2KEYS` | [KR](react2keys-react2shell-campaign/README.md) · [EN](react2keys-react2shell-campaign/README_en.md) |
| Gmail third-party "Send as" sunset (Jan 2027) | Consumer Gmail retires third-party Send as (web & mobile), web POP and Gmailify; Workspace & Cloudflare inbound forwarding exempt; AWS SES Easy DKIM/Custom MAIL FROM & Cloudflare SMTPS :465 migration | `SENDAS` | [KR](gmail-sendas-sunset-2027/README.md) · [EN](gmail-sendas-sunset-2027/README_en.md) |
| Cacti `4HTTP2ROOT` / `4HTTP2SHELL` (GHSA-5x85-g4vc-gq53) | A guest-stored SQL string reaches the graph preview `LIMIT` clause, rewrites `poller_item.arg1`, and the poller runs it through `popen()`; 1.2.31 and earlier, exploitation seen 11-27, no CVE and no 1.2.32 | `CACTI` | [KR](cacti-4http2root-zeroday/README.md) · [EN](cacti-4http2root-zeroday/README_en.md) |
| Post-quantum key exchange (PQC) · TLS | Not a certificate swap — make the TLS 1.3 key exchange `X25519 + ML-KEM-768` hybrid (RFC 10024, `0x11EC`) and read the negotiated group with `openssl s_client -brief` | `PQC` | [KR](pqc-hybrid-tls-x25519mlkem768/README.md) · [EN](pqc-hybrid-tls-x25519mlkem768/README_en.md) |
| Traefik Ingress NGINX mTLS header bypass (CVE-2026-137480) | Client auth applies per host since v3.7.15 while `Ssl-Client-*` headers are built per Ingress, so an `optional_no_ca` neighbour lets a forged `Ssl-Client-Verify: SUCCESS` through; fixed in 3.7.18 / 3.8.0-rc.2 | `MTLS` | [KR](traefik-mtls-cve-2026-137480/README.md) · [EN](traefik-mtls-cve-2026-137480/README_en.md) |
| Traefik semicolon path authorization bypass (CVE-2026-137481) | `sanitizePath` leaves `/..;x/` unresolved, so public and protected routers sharing a Java backend skip auth middleware; 2.11.62 / 3.7.18 | `TRAEFIK` | [KR](traefik-cve-2026-137481-gh-cli/README.md) · [EN](traefik-cve-2026-137481-gh-cli/README_en.md) |
| Kyverno apiCall URL parser differential (GHSA-pcx2-xcq4-65vf) | A `?x=/namespaces/{ns}/` decoy passes validation while the executor drops everything after `?`, reading cluster-scoped resources and Secrets in other namespaces; fixed in 1.19.2 | `KYVERNO` | [KR](kyverno-url-parser-ghsa-pcx2-xcq4-65vf/README.md) · [EN](kyverno-url-parser-ghsa-pcx2-xcq4-65vf/README_en.md) |
| AWS SSM Agent (CVE-2026-134069) | Windows AMIs before 2026-09-09 share one SSM registration key; DHMC role credential theft; in-place patch does not fix it | `SSM` | [KR](aws-ssm-agent-cve-2026-134069/README.md) · [EN](aws-ssm-agent-cve-2026-134069/README_en.md) |
| NFS2ROOT (CVE-2026-99362) | Unauthenticated remote root in Linux kernel `nfsd`; AWS/EKS scope test and fixed kernels | `NFS` | [KR](cve-2026-99362-nfs2root/README.md) · [EN](cve-2026-99362-nfs2root/README_en.md) |
| SSRF · URL parser differential | One `?` makes the validator and the client see different destinations; six bypass variants and IMDSv2 hop limit 1 | `SSRF` | [KR](ssrf-url-parser-visual/README.md) · [EN](ssrf-url-parser-visual/README_en.md) |
| SYN Flood · TCP backlog | An attack that fills the queue, not the link; SYN queue vs accept queue and kernel counters | `SYN` | [KR](syn-flood-tcp-backlog/README.md) · [EN](syn-flood-tcp-backlog/README_en.md) |
| Cloud secret exposure chain | Rackspace Spot, Radware WAF, Azure APIM, Argo CD — IoCs and rotation order by issuer | `SPOT` `SECRET` | [KR](cloud-secrets-exposure/README.md) · [EN](cloud-secrets-exposure/README_en.md) |
| AWS local emulator | `aws/aws-emulator` covers 438 API models, but a green local test is not production safety — IAM, KMS and telemetry limits | `AWS` | [KR](aws-emulator/README.md) · [EN](aws-emulator/README_en.md) |
| Lambda 30-minute timeout | Raising `--timeout 1800` alone breaks concurrency, SQS visibility and NAT keep-alive: six traps | `LAMBDA` | [KR](lambda-30min-timeout/README.md) · [EN](lambda-30min-timeout/README_en.md) |
| VMware VMSA-2026-0011 | vCenter authentication bypass (CVSS 9.8) and ESX I/O filter RCE; separate from last week's zero-day, check again | `VMWARE` | [KR](vmware-vmsa-2026-0011/README.md) · [EN](vmware-vmsa-2026-0011/README_en.md) |

<a id="cicd" name="cicd"></a>
## 🔧 CI/CD · supply chain · runtime

Breaches that start from build pipelines, developer accounts and deployment credentials, plus runtime CVEs in what those pipelines ship (JDK, NGINX, Node.js).

| Topic | Summary | DM keyword | Docs |
| --- | --- | --- | --- |
| GitHub `gh secure` — five repo protections in one pass & Actions log secret scanning GA (2026-12-08) | `gh secure --yes` enables branch protection, PVR, secret scanning with push protection, Dependabot and CodeQL on any public repo you administer (settings only). Log scanning raises `location:actions-logs` alerts **after a run completes** — Enterprise Cloud + SP/GHAS only, off by default, no backfill, provider patterns only, 10-alert cap per secret type | `GHSECURE` | [KR](github-gh-secure-actions-log-scanning-2026-12/README.md) · [EN](github-gh-secure-actions-log-scanning-2026-12/README_en.md) |
| HashiCorp CI compromise — release signing keys exposed (HCSEC-2026-64, 2026-12-07) | Two bot accounts pushed malicious workflows and Go tests to 12 repositories; at least six leaked `HC_RELEASES_KEY_PROD`, Signore signing credentials, a registry sync token and a Vercel token. No tampered published release, but **a valid signature no longer proves trust until the keys are rotated** — pin pre-12-05 versions and hold automatic upgrades | `HASHI` | [KR](hashicorp-ci-signing-key-breach-hcsec-2026-64/README.md) · [EN](hashicorp-ci-signing-key-breach-hcsec-2026-64/README_en.md) |
| GitHub Dependabot 1-year inactive alert auto-pause (2026-12-08) | Auto-pauses alerts after 365d inactivity (archived, not deleted). Scheduled Actions/PRs/Issues do not reset the clock; exempt on GHES and Enforced Security Configurations; read-only org audit script | `DEPALERT` | [KR](github-dependabot-inactive-pause-2026-12/README.md) · [EN](github-dependabot-inactive-pause-2026-12/README_en.md) |
| Node.js undici · RabbitMQ OAuth2 · three MCP servers (2026-12-04~05) | undici's redirect keeps the first request's `servername`, validating the second host against the first name (`CVE-2026-141996` 7.4, `fetch()` unaffected) · HTTP/2 `stream()` upload loses the session and the process exits (`CVE-2026-139829` 7.5) · RabbitMQ management token proxy injects the broker secret with no caller auth, minting any-scope JWTs (`CVE-2026-144233` 9.1) · git MCP server runs `.git/config` filters (2026.11.18/11.27) · AWS API MCP skips audience validation (`CVE-2026-115413` 7.3 → 1.6.0 + `AUTH_AUDIENCE`) · ruflo SSRF (3.71.4) | `NODEPATCH` | [KR](49_nodejs_rabbitmq_mcp_patches/README.md) · [EN](49_nodejs_rabbitmq_mcp_patches/README_en.md) |
| GitHub Actions `pull_request_target` blocked by default (2026-12-02) | Public repos on GitHub Free, Team and GHEC block `pull_request_target` by default from 2 Dec 2026 — Pwn Request 3 conditions, Private/Internal/GHES exemptions, `actions/checkout@v7`, read-only cache, AWS OIDC `sub` scoping and a read-only audit script | `PRTARGET` | [KR](github-actions-prt-default-block-2026-12/README.md) · [EN](github-actions-prt-default-block-2026-12/README_en.md) |
| Three runtime security items (Django4Shell · Istio 1.30.9 · Node.js 12/9) | GDAL writes a file during form validation, `sitecustomize.py` lands and the next worker runs it; conditions are staff, PostGIS, `EHdr` and a writable directory. Plus istiod DoS at 8.6, SAN spoofing at 8.2 and the 9 Dec Node.js HIGH notice | `RUNTIME` | [KR](runtime-security-django4shell-istio-node-2026-12/README.md) · [EN](runtime-security-django4shell-istio-node-2026-12/README_en.md) |
| Three CI/CD supply-chain defences (Claude Security · Package Firewall · Continuum) | PR scanning, npm install blocking and patch PRs from validated findings — human approval last, with plan, pricing and Region limits plus what the three leave uncovered | `SUPPLYAI` | [KR](cicd-supply-chain-ai-2026-12/README.md) · [EN](cicd-supply-chain-ai-2026-12/README_en.md) |
| 1Password GitHub account breach | One employee's corporate GitHub account led to private source copies, CI/CD access and malicious backend code; four controls (no classic PATs, CODEOWNERS, OIDC, recovery-code handling) | `1PASS` | [KR](1password-github-breach/README.md) · [EN](1password-github-breach/README_en.md) |
| Docker Engine `docker cp` read-only mount bypass (CVE-2026-135124) | The daemon applies read-only flags late, through a path inside the container, so a path swap during the copy leaves the host directory writable — below 29.10.1, distribution `docker.io` backports lag | `DOCKER` | [KR](docker-engine-cve-2026-135124/README.md) · [EN](docker-engine-cve-2026-135124/README_en.md) |
| Jenkins Script Security `@Builder` sandbox escape (CVE-2026-136835) | Arbitrary class constructors run at compile time, before the sandbox is applied; script-security `1436.1438.v3dc5ef7d16f2`, core 2.479.3+ | `JENKINS` | [KR](jenkins-script-security-cve-2026-136835/README.md) · [EN](jenkins-script-security-cve-2026-136835/README_en.md) |
| GitHub Actions OIDC vs static keys | Instead of an indefinite `AKIA` key, 15 min–1 hour STS credentials checked against `sub`/`aud`; migration, retirement and common traps | `OIDC` | [KR](github-oidc-vs-static-key/README.md) · [EN](github-oidc-vs-static-key/README_en.md) |
| Java4Shell · NGINX2Shell | OpenJDK AVX-512 VBMI RCE and NGINX HTTP/2 RCE — check the CPU instruction set and proxy settings first | `JAVA` | [KR](java4shell-nginx2shell/README.md) · [EN](java4shell-nginx2shell/README_en.md) |
| NGINX CVE-2026-132779 | With TLS 1.3 `ssl_early_data`, an unauthenticated client pins worker CPU at 100%; 1.31.10 / 1.30.8 | `NGINX` | [KR](nginx-cve-2026-132779/README.md) · [EN](nginx-cve-2026-132779/README_en.md) |

> The seven GitHub CLI 2.106.0 security fixes are documented in the [Traefik semicolon path bypass](traefik-cve-2026-137481-gh-cli/README_en.md) folder.

<a id="ai-guide" name="ai-guide"></a>
## 🤖 AI security · practical guides

For teams deploying agents and teams defending against them, plus hands-on guides for documents and data.

### AI security

| Topic | Summary | DM keyword | Docs |
| --- | --- | --- | --- |
| Four agent governance launches at re:Invent 2026 (Greenlight · IAM for Agents · Bedrock Gateway · Ergo) | Control moved outside the agent harness — natural-language rules become deterministic checks in Strands Box or AgentCore Gateway before a call runs (preview, 7 Regions), a SPIFFE identity and short-lived JWT/X.509 credentials per agent with CloudTrail attribution (free on EKS except Bahrain and UAE), per-user, per-group and per-role dollar budgets that stop calls before they reach a model (gated preview), and Ergo at 1.1T parameters, 55B active, 1M context, $1/$3 and 400+ tok/s under a custom licence with a $20M clause, including cumulative and split-request bypasses | `GREENLIGHT` | [KR](aws-reinvent-2026-agent-guardrails-iam/README.md) · [EN](aws-reinvent-2026-agent-guardrails-iam/README_en.md) |
| AWS Credential Daemon (credsd) — local credential isolation | Seals `~/.aws` plaintext keys and session caches in the macOS keychain or a Linux TPM 2.0 and vends short-lived sessions only — cuts off same-uid agent inheritance, signs at the Strands Box egress (the sandbox sees placeholder keys only). Preview limits (`aws sso login`, automatic key migration, SDK support), a scope-down contradiction between `creds boundary` and the overview doc, and the file-backend exception on Linux hosts without a TPM | `CREDSD` | [KR](aws-credential-daemon-credsd/README.md) · [EN](aws-credential-daemon-credsd/README_en.md) |
| Frontier AI pacing (Anthropic · OpenAI) | Anthropic delayed pretraining six weeks (November to January 2027; proactive, not incident-driven) and OpenAI proposed limits on superintelligence — weights, alignment and monitorability explained, 14 days versus 60–90 days, perplexity 0.99 → 0.76 → next window 0.68–0.7, the capture critique and the antitrust suit, four checks for adopters | `AIPACE` | [KR](ai-frontier-pause-2026-12/README.md) · [EN](ai-frontier-pause-2026-12/README_en.md) |
| OpenAI v. Apple trade secret suit | An unreturned work laptop, a colleague's authenticated Mac and a previously unknown authentication bug (Apple) against six months of personal-account transfers, personal iCloud/iMessage and supplier pressure (OpenAI) — allegations only; six offboarding controls to check | `APPLEAI` | [KR](openai-apple-trade-secrets-2026-12/README.md) · [EN](openai-apple-trade-secrets-2026-12/README_en.md) |
| `mcp-server-kubernetes` auth bypass & token theft | `ALLOW_ONLY_READONLY_TOOLS` only filters `tools/list` while `tools/call` executes (`< 3.6.0`), and `--server` argument injection leaks ServiceAccount Bearer tokens (`< 3.9.0`, CVSS 9.8) | `K8SMCP` | [KR](k8s-mcp-cve-2026-61459/README.md) · [EN](k8s-mcp-cve-2026-61459/README_en.md) |
| RSA-2048 crack rumor fact check | Seven words from Musk — no evidence, the public record stops at RSA-896 (2,048 GPUs, 10.07 days, 30 GPU-years), and the number that matters is RSA-1024 against NIST's 2030/2035 schedule | `RSA2048` | [KR](musk-rsa2048-rumor-factcheck/README.md) · [EN](musk-rsa2048-rumor-factcheck/README_en.md) |
| Claude, the Riemann hypothesis and encryption | The proof does not break RSA — unconditional GRH results, the AI × Lean verification turning point, retiring 1024-bit RSA and crypto-agility | `RIEMANN` | [KR](claude-riemann-hypothesis-security/README.md) · [EN](claude-riemann-hypothesis-security/README_en.md) |
| 'Moeui AI' 15 Dec · financial AX plan | Launch on 15 December, authority and liability rules in H1 2027 — training data and consent reform, why an approval button does not carry the liability, network-separation removal in the same week as six breaches, and what the 90% claim leaves unpublished. Includes a read-only delegation/log/approval check and a contract checklist | `KOREAAI` | [KR](korea-ai-agent-concerns-2026-12/README.md) · [EN](korea-ai-agent-concerns-2026-12/README_en.md) |
| AI agent gateways | Google Workspace restricts direct REST calls from agents (2027-02-01) and AWS opens ELB for Envoy GA — both funnel inspection and patching through one gateway | `MCP` | [KR](ai-agent-mcp-envoy-gateway/README.md) · [EN](ai-agent-mcp-envoy-gateway/README_en.md) |
| AI agent intrusions | EU Commission, Korean universities, finance and diplomacy; ARTEX / Storm-0940 / KimJEN automating recon, intrusion and defacement | `AI` | [KR](ai-agent-attacks/README.md) · [EN](ai-agent-attacks/README_en.md) |
| Six security AI agents | Red/Blue team open-source comparison and in-house adoption guardrails | `AGENT` | [KR](ai-security-agents/README.md) · [EN](ai-security-agents/README_en.md) |
| Claude CVP + Mythos | Anthropic's approval programme for defenders using relaxed guardrails; tier conditions and the 12/15 static-key ban | `CVP` | [KR](claude-cvp-mythos/README.md) · [EN](claude-cvp-mythos/README_en.md) |
| AI agent sandboxes | AWS Nitro Sandboxes vs Google Agent CE — hardware isolation beyond containers and NSM PCR key policy | `SANDBOX` | [KR](agent-sandboxes/README.md) · [EN](agent-sandboxes/README_en.md) |
| OpenShell (CNCF) | Open-source runtime isolating agents at the OS kernel level; 0.1.x limits | `OPEN` | [KR](openshell-cncf/README.md) · [EN](openshell-cncf/README_en.md) |
| Fake Ollama BYOVD + MCP | A fake Korean Ollama site shipping an antivirus-killing driver, and unauthenticated SSE MCP server patches | `OLLAMA` | [KR](fake-ollama-byovd-mcp/README.md) · [EN](fake-ollama-byovd-mcp/README_en.md) |
| OpenRouter prompt theft | ZDR protects only the first hop — upstream inference provider review and token rotation | `OPENROUTER` | [KR](openrouter-prompt-theft/README.md) · [EN](openrouter-prompt-theft/README_en.md) |
| Four GitHub AI security tools | Claude-BugHunter, PyRIT v1.2, OpenSandbox/CubeSandbox and Hody — red-team within authorisation, check the isolation grade, know the published masking limits | `AISEC` | [KR](github-ai-security-agents-2026-11/README.md) · [EN](github-ai-security-agents-2026-11/README_en.md) |
| Gemini · 3D Hadwiger conjecture | A proof found by an AI harness and formalized in Lean 4 — 14 to 8, four dimensions still open, and which layer the kernel covers (the stated theorem) versus what it does not (the statement, build reproduction, peer review) | `HADWIGER` | [KR](gemini-hadwiger-conjecture-2026-12/README.md) · [EN](gemini-hadwiger-conjecture-2026-12/README_en.md) |

### Practical guides

| Topic | Summary | DM keyword | Docs |
| --- | --- | --- | --- |
| Google Nano Banana 3 | Layer decomposition, object-level editing, transparent PNG and editable SVG — the `gemini-nano-banana-3` API values and the caveats (automatic SynthID/C2PA, 8K as an API upscale, availability by plan) | `NANOBANANA` | [KR](nano-banana-3/README.md) · [EN](nano-banana-3/README_en.md) |
| PDF redaction | A black box is not a deletion — why 230 people's data was recoverable from ten court rulings, plus metadata stripping and a CI extraction gate | `PDF` | [KR](pdf-redaction-ci/README.md) · [EN](pdf-redaction-ci/README_en.md) |

### Event guides

| Topic | Summary | DM keyword | Docs |
| --- | --- | --- | --- |
| AWS re:Invent 2026 | The week agents go to production — five keynotes in KST, which of ~120 security sessions to book first, and the MCP/agent checks to run in your own org | `REINVENT` | [KR](aws-reinvent-2026-guide/README.md) · [EN](aws-reinvent-2026-guide/README_en.md) |
| December 2026 events (7) | Security and cloud events in or after December 2, 2026 — four in Korea (all in Seoul) and three abroad. Fees that organizers did not publish are marked as not announced, with pre-registration deadlines and official links | `DEC2026` | [KR](december-2026-events/README.md) · [EN](december-2026-events/README_en.md) |

<a id="quick" name="quick"></a>
## Quick checks

```powershell
# IIS zero-days — .NET Release/System.Web version, OOB and .NET KBs, reboot pending, machine keys, shells, logs (read-only)
Invoke-WebRequest https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/60_ms_iis_cve_2026_105519_nemesiis_dec2026/check_iis_zeroday_2026_12.ps1 -OutFile check_iis_zeroday_2026_12.ps1
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -SelfTest   # 11 logic cases
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -Json
```

Every script is read-only and does not change the system.

```bash
# Prometheus 3.17 RC readiness — version, feature-flag combinations, remote_write mode, name validation (read-only GET)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/51_prometheus_v317_rc/check_prom_317_readiness.sh
bash check_prom_317_readiness.sh --self-test      # 13 checks, no network
bash check_prom_317_readiness.sh --url http://localhost:9090
```

```bash
# Prometheus 3.17 RC readiness — version, feature-flag combinations, remote_write mode, name validation (read-only GET)
bash check_prom_317_readiness.sh --self-test      # 13 checks, no network
bash check_prom_317_readiness.sh --url http://localhost:9090
```

```bash
# External touchpoint (welfare / booking) web app exposure — cookie domain sharing, MFA, admin and lookup blocks (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/reel_17_kr_breach_trio_dec2026/check_edge_app_exposure.sh
bash check_edge_app_exposure.sh --self-test              # 13 parser assertions
curl -sSI https://welfare.example.go.kr | tee headers.txt
bash check_edge_app_exposure.sh --config /etc/nginx --headers headers.txt
```

```bash
# IR readiness — journal retention, audit logs, log copies, backup immutability (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/50_kr_finance_ransom_guideline/check_ir_forensic_readiness.sh
bash check_ir_forensic_readiness.sh --self-test
bash check_ir_forensic_readiness.sh --backup-path /backup
```

```bash
# OBI v1.0 readiness: kernel, BTF, lockdown, privileges, Config v2 (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/48_opentelemetry_obi_v1/check_obi_readiness.sh
bash check_obi_readiness.sh --config /etc/obi/config.yaml
```

```bash
# Plaintext ~/.aws keys, session caches and shell exports (local, read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-credential-daemon-credsd/check_aws_creds_exposure.sh
bash check_aws_creds_exposure.sh --csv
```

```bash
# Calico FlexVolume escape (CVE-2026-129109) exposure check (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/calico-flexvolume-cve-2026-129109/check_calico_flexvol.sh
bash check_calico_flexvol.sh --csv
```

```bash
# Linux IPv6 conntrack bypass (CVE-2026-139281) exposure check (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/linux-netfilter-cve-2026-139281/check_netfilter_ipv6.sh
bash check_netfilter_ipv6.sh --csv
```

```bash
# gh secure & Actions log secret scanning readiness (read-only, GET/status only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-gh-secure-actions-log-scanning-2026-12/check_gh_secure_readiness.sh
bash check_gh_secure_readiness.sh --self-test      # 5 logic cases
bash check_gh_secure_readiness.sh --repo owner/repo
```

```bash
# GitHub Actions pull_request_target, Pwn Request & AWS OIDC audit (local/org, read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-actions-prt-default-block-2026-12/check_gha_prt_policy.sh
bash check_gha_prt_policy.sh --dir .
```

```bash
# Agent governance check — Bedrock logging, CloudTrail, Pod Identity, budgets, roles (AWS CLI, read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-reinvent-2026-agent-guardrails-iam/check_agent_guardrails.sh
bash check_agent_guardrails.sh --cluster my-eks
```

```bash
# AI agent delegation, logging and approval gates (read-only, never prints secrets)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/korea-ai-agent-concerns-2026-12/check_ai_agent_guardrails.sh
bash check_ai_agent_guardrails.sh --path . --csv
```

```bash
# AI-produced Lean 4 artifact — toolchain pin, sorry, custom axioms, native_decide (read-only, no build)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/gemini-hadwiger-conjecture-2026-12/audit_lean_artifact.sh
bash audit_lean_artifact.sh --tarball ./hadwiger_3d_lean.tar.gz --csv

# Frontier AI pacing, 2026-11-30 — are the two source documents still saying the same thing? (read-only, GET only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/ai-frontier-pause-2026-12/check_pacing_updates.sh
bash check_pacing_updates.sh
```

```bash
# AI security tools, four picks — environment check and install commands (read-only, installs nothing)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-ai-security-agents-2026-11/README_tools.sh
bash README_tools.sh --print-install
```

```bash
# November review — where plaintext is produced, object-level auth, rate limits (read-only static search)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/korea-breach-closing-2026-11/check_app_dataflow.sh
bash check_app_dataflow.sh --repo /path/to/your/api
```

```bash
# Cacti 4HTTP2ROOT — guest account, numeric settings, poller commands and log artifacts (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/cacti-4http2root-zeroday/check_cacti_4http2root.sh
bash check_cacti_4http2root.sh --csv
```

```bash
# React2Keys — react-server-dom-* / next versions, bluelocale-foothold SSH key, .env and K8s token (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/react2keys-react2shell-campaign/check_react2keys.sh
bash check_react2keys.sh --path /srv/app1 --path /srv/app2 --csv
```

```bash
# Docker Engine version and running containers with :ro bind mounts (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/docker-engine-cve-2026-135124/check_docker_ro_cp.sh
bash check_docker_ro_cp.sh --csv
```

```bash
# TLS hybrid key exchange (X25519MLKEM768) negotiation check (read-only, OpenSSL 3.5+)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/pqc-hybrid-tls-x25519mlkem768/check_pqc_tls.sh
bash check_pqc_tls.sh naver.com kakao.com github.com
```

```bash
# RSA inventory — SSH keys, local certificates, TLS endpoints (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/musk-rsa2048-rumor-factcheck/check_rsa_inventory.sh
bash check_rsa_inventory.sh --hosts hosts.txt
```

```bash
# Legacy RSA, SHA-1 certificate and DKIM key check (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/claude-riemann-hypothesis-security/check_legacy_rsa_certs.sh
bash check_legacy_rsa_certs.sh --hosts hosts.txt --csv
```

```bash
# Offboarding and personal-account exposure check (macOS, read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/openai-apple-trade-secrets-2026-12/check_offboarding_gaps.sh
bash check_offboarding_gaps.sh --csv
```

```bash
# NFS2ROOT exposure check (read-only, CSV aggregation)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/cve-2026-99362-nfs2root/check_nfs2root.sh
sudo bash check_nfs2root.sh --csv
```

```bash
# Java4Shell / NGINX2Shell trigger conditions
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/java4shell-nginx2shell/check_java_nginx_exposure.sh
bash check_java_nginx_exposure.sh
```

```bash
# PDF redaction CI gate (requires poppler-utils)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/pdf-redaction-ci/check_pdf_redaction.sh
bash check_pdf_redaction.sh document.pdf
```

```bash
# AWS Windows AMI / SSM Agent / DHMC exposure check (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-ssm-agent-cve-2026-134069/audit_ssm_windows_ami.sh
bash audit_ssm_windows_ami.sh
```

```bash
# Traefik versions, access-log traces and gh CLI version (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/traefik-cve-2026-137481-gh-cli/check_traefik_ghcli.sh
bash check_traefik_ghcli.sh --context prod
```

```bash
# Traefik mTLS host / Ingress annotation / header stripping check (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/traefik-mtls-cve-2026-137480/check_traefik_mtls.sh
bash check_traefik_mtls.sh --context prod
```

```bash
# Kyverno version and namespaced Policy apiCall exposure check (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/kyverno-url-parser-ghsa-pcx2-xcq4-65vf/check_kyverno_parser.sh
bash check_kyverno_parser.sh --context prod
```

```bash
# GitHub / CI-CD supply chain audit (read-only, needs gh CLI login)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/1password-github-breach/audit_github_cicd.sh
bash audit_github_cicd.sh ORG/REPO
```

```bash
# SYN queue / accept queue audit (read-only, needs iproute2)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/syn-flood-tcp-backlog/check_syn_backlog.sh
bash check_syn_backlog.sh --csv > syn_audit.csv
```

```bash
# SSRF validator comparison (no outbound requests, standard library only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/ssrf-url-parser-visual/safe_url_check.py
python3 safe_url_check.py
```

```bash
# AI agent access audit: Workspace REST calls and Envoy proxy posture (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/ai-agent-mcp-envoy-gateway/check_agent_gateway_usage.sh
bash check_agent_gateway_usage.sh --dir .
```

```bash
# Jenkins Script Security sandbox escape (CVE-2026-136835) exposure check (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/jenkins-script-security-cve-2026-136835/check_jenkins_script_security.sh
bash check_jenkins_script_security.sh --url "$JENKINS_URL" --user bot --token "$TOKEN" --jenkins-home /var/lib/jenkins
```

```bash
# Custom domain MX / SPF / DKIM / DMARC / AWS SES & Cloudflare SMTPS readiness audit (read-only)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/gmail-sendas-sunset-2027/check_domain_mail_readiness.sh
bash check_domain_mail_readiness.sh yourdomain.com
```

> The documents and scripts here are aids for triage. Check vendor advisories and your organization's policy as well.

| 2026-11-30 | **Google Brotli Decoder OOB Write (Node.js · Envoy Proxy)** | CVE-2026-111497 (CVSS 9.2) | BROTLI | [English Guide](./brotli-cve-2026-111497/README_en.md) · [한국어](./brotli-cve-2026-111497/README.md) | [check_brotli_exposure.sh](./brotli-cve-2026-111497/check_brotli_exposure.sh) |

| 2026-11-30 | **Korea Exchange (KRX) KIND Disclosure System Malware Breach & Web Hardening** | KR Financial Infrastructure Breach | KRX | [English Guide](./krx-kind-malware-breach-2026-11/README_en.md) · [한국어](./krx-kind-malware-breach-2026-11/README.md) | [check_krx_web_upload_audit.sh](./krx-kind-malware-breach-2026-11/check_krx_web_upload_audit.sh) |
