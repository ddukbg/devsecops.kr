# 68 system-hacking reports from large Korean firms in the first half of December — from DDoS to system takeover (2026-12-20)

[한국어](README.md) | [English](README_en.md)

A summary of the **KISA report on cyber incident filings by large Korean companies for 1–15 December over the last three years**, submitted to Rep. Hwang Jung-a (Science, ICT, Broadcasting and Communications Committee) and released on 2026-12-20. In the first half of this month large companies reported **68 cyber incidents**, **9.7 times** the same period last year (7) and **34 times** 2024 (2), and **63 of the 68 (92.6%) were system hacking**. In 2024 both reports were DDoS; the nature of the attacks has changed.

> Bottom line: **nine of ten reports are no longer DDoS, which temporarily blocks service, but system hacking, which can take over core systems, steal confidential data or destroy data.** KISA withheld the original filings, citing the risk of further attacks, and submitted only the first letter of each company's name; per-incident intrusion paths, vulnerabilities and damage are not public (unconfirmed).

## At a glance

| Item | Details |
| --- | --- |
| Published | 2026-12-20. Yonhap 06:30 · Newsis 09:12 · cross-checked with Hankook Ilbo, Edaily, Chosun Biz, News1, Financial News and Aju Economy |
| Reported incidents | **68** cyber incident reports by large companies, 1–15 December — 2 in 2024, 7 in 2025 → **9.7×** year over year, **34×** vs 2024 |
| Type | 2026: **system hacking 63 (92.6%)**, malware infection/distribution 5. System hacking rose from 5 in 2025 → **12.6×**. Both 2024 reports were DDoS |
| Single-day peak | **9 system-hacking reports on 6 December alone** — more than all filings for 1–15 December 2025 (7) |
| Affected firms | First-letter basis: 6 in 2025 → **31 in 2026** (at least 31). Repeat filings by the same firm are possible, so the exact count cannot be determined |
| Representative case | **LG Energy Solution** halted production at 15 domestic and overseas sites and restarted all of them about **87 hours** later. MSIT saw a link between LG Energy Solution, LG CNS and LG Electronics and formed a **joint public-private investigation team on 12-11** |
| Government response | 12-18 "Comprehensive cyber security and personal information protection measures" — plans a **standing vulnerability report/action/disclosure system** from next year |
| Pilot project | **698** white-hat hackers · 15 organisations (7 private, 8 public) · 6/29–7/24 · **1,343** reports → **202** confirmed vulnerabilities, all fixed · no service disruption |
| Bill | Rep. Hwang's **"AI White-Hat Hacker Institutionalisation Act"** (amendment to the Information and Communications Network Act), to be introduced — legitimate access for testing within a KISA pre-registered scope, fine reduction for firms fixing in time, punishment for leaking data or demanding money |
| Current law | Testing vulnerabilities without the operator's permission is network intrusion — up to **5 years' imprisonment or a fine of up to KRW 50 million** |
| Check script | Read-only `check_external_exposure_baseline.sh` (`--self-test` **48/48**, `--json`, exit 0/1/2) |

## 1. What happened — 68 incidents in half a month, 92.6% system hacking

- Per the KISA data obtained by Rep. Hwang, large-company incident reports for 1–15 December went **2 (2024) → 7 (2025) → 68 (2026)** (34× and 9.7×).
- The mix changed clearly. **Both 2024 reports were DDoS attacks.** In 2025 there were 5 system-hacking and 2 malware reports; in **2026, 63 of 68 (92.6%) were system hacking** and 5 malware. System-hacking reports alone rose **5 → 63 (12.6×)** in a year.
- **Nine system-hacking reports were filed on 6 December alone** — one day exceeded the whole 1–15 December 2025 total of 7.
- KISA said disclosing security details could help further attacks or disrupt the companies' business, so it submitted **only the first letter of each company's name** instead of the original filings. Repeat filings are possible, so the number of affected firms cannot be pinned down, but even on the first-letter basis it rose from **6 in 2025 to 31 in 2026**.
- Yonhap noted: "Unlike DDoS attacks, which cause temporary service disruption, system hacking or malware infection can lead to takeover of core systems, theft of confidential information and data corruption, so the damage is wider and recovery takes considerable time and cost."

### Large-company incident reports, 1–15 December (KISA → Rep. Hwang Jung-a's office)

| Year | Total | DDoS | System hacking | Malware |
| --- | --- | --- | --- | --- |
| 2024 | 2 | 2 | 0 | 0 |
| 2025 | 7 | 0 | 5 | 2 |
| 2026 | **68** | 0 | **63 (92.6%)** | 5 |

## 2. Why it moved from DDoS to system hacking

- **DDoS** floods traffic to make a service unusable for a while. **System hacking** breaks into information systems such as servers; reports describe it as leading to core-system takeover, theft of confidential data and data corruption (Hankook Ilbo defines it as "unauthorised intrusion into information systems such as servers").
- The articles and Rep. Hwang point to **AI** as the driver of more advanced attacks. She said the attacker "holds a spear called cutting-edge AI while the defender is holding a 20th-century shield", and that now is the "golden time" to switch to a defence posture that finds and fixes vulnerabilities first.
- Defenders face a **legal and institutional gap**. Under the current Information and Communications Network Act, even security-minded vulnerability testing without the operator's permission can be punished as network intrusion (up to 5 years in prison or KRW 50 million fine), which chills proactive testing.
- **Unconfirmed**: per-incident intrusion paths, vulnerability classes, attackers and damage for the 68 reports are not public because KISA did not release the original filings. There is no basis for a figure on how many of the 68 came through any specific path (e.g. VPN or admin consoles).

## 3. Representative case: LG Energy Solution, 15 sites stopped for 87 hours

| When | What | Source |
| --- | --- | --- |
| 12/6 | LG Energy Solution and LG CNS reported incidents (LG Electronics on 12/8). After confirming the attack, the company pre-emptively cut network systems to stop spread | Yonhap 12-10 |
| 12/7 | DART filing around 10:00 — production halted at all domestic and overseas sites, **15 facilities** | Yonhap 12-07 |
| 12/10–11 | MSIT judged the LG Energy Solution, LG CNS and LG Electronics incidents to be **related** and formed a **joint public-private investigation team** (ICT network policy director as lead; MSIT, MOTIE, KISA and private forensics/malware/cloud experts) | MSIT · Yonhap 12-10 |
| ~87 hours | All **15 domestic and overseas production sites resumed** | Yonhap · Newsis 12-20 |

- **Not confirmed**: cause, attacker and scale of damage had no official announcement as of 2026-12-20. Yonhap's 12-07 report said "the industry assumes ransomware" (not confirmed).
- Posts 57 and 58 covered the LG affiliate link and the 87-hour restart. Post 87 is centred on the **overall 1–15 December statistics (68)**, with LG Energy Solution as the representative case.

## 4. Government and National Assembly response — standing reporting system and the "AI White-Hat Hacker Act"

- **12/18 "Comprehensive cyber security and personal information protection measures"**: the government said it will introduce a **standing vulnerability report, action and disclosure system** next year, continuously testing and receiving reports on vulnerabilities in internet-facing systems.
- **This year's pilot** ("standing vulnerability reporting and action system"): **698** white-hat hackers tested live production services at **15** companies and public organisations (7 private firms, 8 public services) within scopes they had authorised, from 29 June to 24 July. Of **1,343** reports, **202** were confirmed vulnerabilities and all were fixed; there were no service disruptions caused by testing (Edaily, 11-23).
- **"AI White-Hat Hacker Institutionalisation Act"** (amendment to the Information and Communications Network Act, Rep. Hwang to introduce):
  - a registered white-hat hacker testing **within a scope pre-reported to KISA** and following the rules gets **legitimate access**
  - a company that fixes within the **set deadline** gets a **reduction of administrative fines**
  - **leaking** information obtained during testing or **demanding money** is punishable
- **Boundary**: as of 2026-12-20 the bill is **announced, not yet introduced**. Until it passes, the current Act still applies.

## 5. Confirmed vs unconfirmed

| Status | Items |
| --- | --- |
| Confirmed | 68 reports for 1–15 December (2 in 2024, 7 in 2025) · 63 system hacking (92.6%) · 5 malware · system hacking 12.6× · 9 on 6 December · first-letter firm count 6 → 31 · LG Energy Solution 15 sites / 87 hours · joint investigation team (12/11) · 12/18 measures · pilot 698 hackers, 15 orgs, 1,343 → 202 · current law 5 years / KRW 50M |
| Unconfirmed | Individual company names (withheld by KISA) · exact number of affected firms (repeat filings possible) · per-incident path, vulnerability, attacker and damage · cause of the LG Energy Solution incident (only an industry "suspected ransomware" report) · when the AI White-Hat Hacker Act will be introduced or pass |

## 6. Practical checks — start with what is open to the internet

The 68 filings are statistics by report type, so individual entry paths cannot be identified. What can be checked first, regardless of type, is the **common baseline that reduces external exposure**.

```bash
# 1) Listening ports reachable from outside (VPN, admin console, LDAP, RDP, SSH)
ss -lntp | grep -E ':(22|389|636|3389|8443)\b'

# 2) Interactive accounts (leavers, vendors, long-unused accounts)
awk -F: '($3>=1000)&&($7!~/nologin|false/)' /etc/passwd

# 3) Recent script files in the web root
find /var/www -type f -mtime -7 \( -name '*.php' -o -name '*.jsp' -o -name '*.aspx' \) -ls
```

### Read-only check script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/87_kr_enterprise_system_hacking_surge_dec2026/check_external_exposure_baseline.sh
bash check_external_exposure_baseline.sh --self-test        # 48 self-test checks
bash check_external_exposure_baseline.sh                     # scan this host (--json)
bash check_external_exposure_baseline.sh --root /mnt/image --webroot /mnt/image/var/www   # image / offline root
```

- What it looks at: `/proc/net/tcp*` listeners (classifies exposed ports, loopback excluded) · `/etc/passwd` duplicate UID 0 and interactive accounts · `/etc/shadow` empty passwords · sshd settings (`PermitRootLogin`, `PasswordAuthentication`, `PermitEmptyPasswords`) · recent `authorized_keys` changes · suspicious cron patterns (`curl|sh`, `base64 -d`, `/dev/tcp` …) · SUID/SGID files modified in the last 30 days · web-root scripts modified in the last 7 days · world-writable PATH directories · `reboot-required` marker.
- It changes nothing and never prints key or password material. Exit codes 0 (nothing found), 1 (WARN/FAIL), 2 (usage error).
- What it does not do: internet-exposure inventory (firewall, security groups, VPN, WAF), account disablement or MFA, patch and backup status. See "what a human checks next" below.

### What a human checks next

1. **Internet-exposure inventory**: should VPN, webmail, admin consoles, LDAP, RDP and SSH really be reachable from outside? Can they move behind a firewall/security group, WAF or VPN?
2. **Accounts**: disable leavers, vendor and long-unused accounts; accounts without MFA; recently added `sudoers` entries and SSH keys
3. **Patches, backups, traces**: unpatched OS/WAS/VPN, offline immutable backups, recently changed web files, web shells and unexpected listeners

## 7. Sources

- Yonhap 2026-12-20 06:30 (Kwon Ha-young), "대기업도 속수무책…12월 첫 보름간 해킹사고 작년의 10배" — https://www.yna.co.kr/view/AKR20261218135200017
- Newsis 2026-12-20 09:12 (Yoon Hyun-seong), "대기업 침해사고 신고 작년보다 9.7배 폭증…'AI 화이트해커법' 추진" — https://www.newsis.com/view/NISX20261220_0003916196
- Hankook Ilbo 2026-12-20 (Yang Jin-ha), "대기업 해킹 사고 12월에만 68건… 지난해의 10배 육박" — https://www.hankookilbo.com/news/article/A2026122011280004177
- Edaily 2026-12-20 (Shin Young-bin), "보름 새 대기업 침해사고 68건…1년 만에 10배 급증" — https://www.edaily.co.kr/News/Read?mediaCodeNo=257&newsId=01279206645680488
- Chosun Biz 2026-12-20 (Choi Hyo-jung), "이달 대기업 사이버 침해사고 신고 68건… 전년 比 9.7배 증가" — https://biz.chosun.com/it-science/ict/2026/12/20/WQOKPZOQYBBF3M623MELNIKU5Q/
- News1 2026-12-20 (Lee Gi-beom), "이번 달만 대기업 해킹 68건…전년 대비 10배 늘어" — https://www.news1.kr/it-science/security-hacking/6392704
- Yonhap 2026-12-07, "LG엔솔, 랜섬웨어 추정 사이버공격에 글로벌 생산 중단(종합)" — https://www.yna.co.kr/view/AKR20261207056351003
- Yonhap 2026-12-10, "정부, LG 계열사 해킹 조사 착수…민관합동조사단 구성" — https://www.yna.co.kr/view/AKR20261210188800017
- Edaily 2026-11-23 (Han Kwang-beom), "화이트해커 698명 투입했더니…보안구멍 202건 막았다"

### Related article (NewsPick Partners)

[안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.

- 화이트해커 698명 투입했더니…보안구멍 202건 막았다 (Edaily, 2026-11-23) — https://im.newspic.kr/JbdfY1v

## Source and time of record

- Based on three article pages captured directly on 2026-12-20 14:00–14:30 KST (Yonhap, Newsis, Chosun Biz), search results from Hankook Ilbo, Edaily, News1, Financial News and Aju Economy, the Yonhap articles of 12-07 and 12-10, and the body of the Edaily 11-23 pilot article.
- The figures are as reported from the KISA data submitted to Rep. Hwang's office. The underlying filings have not been released.
