# Post 140 GHLEAK — Data of 1,974 SNU College of Liberal Studies students sat in a public GitHub repository for about 23 months

[한국어](README.md) | [English](README_en.md)

> **Published in the 2027-01-01 14:00 KST slot** (Instagram shared 14:37 KST · Threads 3-post thread 14:43–14:49) — Instagram: <https://www.instagram.com/p/DhpEWPaI4kn/> (8-slide carousel, MP4 on 1·3·5) · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhpFJPfH3Mf) → [2/3](https://www.threads.com/@devsecops.kr/post/DhpFd_cnwnB) → [3/3](https://www.threads.com/@devsecops.kr/post/DhpFrlEn9XU) (`Cybersecurity` tag on all three) · GitHub commit `2317cc7`
>
> Seoul National University College of Liberal Studies official notice 2026-12-31 · The Korea Herald 2026-12-29 · Seoul Shinmun 2027-01-01 · DFIR Wire 2026-12-29
> Prepared by @devsecops.kr · Post 140 · Sources checked 2027-01-01 KST
> The carousel (Keynote Big Number style) is `slides/` — 8 images (1080×1350) and three silent 5.0 s MP4s (slides 1·3·5). Quotes below are taken verbatim from printed PDFs of the source pages.

## At a glance

- **SNU's College of Liberal Studies disclosed it on 2026-12-31.** Records of **1,974** students — names, student ID numbers, major selection and cancellation details, and changes in academic status (including leave-of-absence reasons) — had been posted on an external site (**GitHub**).
- **Exposure window: 24 January 2025 – 17 December 2026, about 23 months.** A former academic advisor posted the files while building a web program.
- **Students, not the university, found it.** In March 2026 another student found what appeared to be records of **more than 1,200 graduates** in a separate GitHub repository belonging to the same professor. It was made private, but the student council was not told. A student found the 1,974-student files again on 17 December.
- **Unknown:** whether the two record sets overlap, and whether anyone downloaded the files. The Personal Information Protection Commission (PIPC) told The Korea Herald on 29 December it had received **no breach report** on the case — it did not say whether the case meets the mandatory reporting criteria.
- **A `public` GitHub repository can be viewed and downloaded by anyone with the link.** Common mistakes: committing `.csv`/`.xlsx`/`.sql` dumps, missing `.gitignore` rules, or only switching a repo to `private` without removing the commit history.
- Three checks for today: ① list your `public` repos and search for data files ② check commit history too ③ add `.gitignore` rules and automate secret/PII scanning.
- Read-only check script: [`check_public_repo_pii.sh`](check_public_repo_pii.sh) (built-in `--self-test` 6/6; no network; modifies nothing).

## 1. Official notice — what, when, how

SNU College of Liberal Studies notice "개인정보 유출 안내" (Personal Information Leak Notice), author 박준영, 2026-12-31:

| Item | Notice text |
| --- | --- |
| Exposed data | Name, student ID number, major selection and cancellation details, changes in academic status (including information related to leave-of-absence reasons) |
| Exposure period | 24 Jan 2025 – 17 Dec 2026 |
| Cause | A former academic advisor posted the material while producing a web program |
| Response | All affected repositories deleted; the professor confirmed in writing that all retained data was deleted; recurrence-prevention measures being prepared |
| Damage report | Student council Google Form <https://forms.gle/95cDpzd4n3suJeYP6> |
| Follow-up | College of Liberal Studies student council Instagram `@snucls_community` |
| Legal rights | Claims for damages or statutory damages under Articles 39 and 39-2 of the Personal Information Protection Act; Personal Information Dispute Mediation Committee (www.kopico.go.kr, 1833-6972) |

> Notice wording: "자유전공학부 학생의 개인정보가 외부 사이트(GitHub)에 공개되었던 사실이 확인되어 안내드립니다." / "■ 유출 항목: 성명, 학번, 전공 선택 및 취소 내역, 학적 변동 사항(휴학 사유 관련 정보 포함)" / "■ 유출 시점: 2025. 1. 24.~2026. 12. 17." / "■ 유출 경위: 전 학사지도교수가 웹 프로그램을 제작하는 과정에서 관련 자료가 공개 게시됨"

- Notice URL: <https://snuc.snu.ac.kr/%EA%B3%B5%EC%A7%80%EC%82%AC%ED%95%AD/?mod=document&uid=1006>

## 2. What reporting confirmed — students found it, twice

- **Who and how many:** 1,974 students who entered the College of Liberal Studies between 2009 and 2022 (The Korea Herald, citing an SNU official).
- **How long:** about **23 months** (24 Jan 2025 – 17 Dec 2026). A student discovered the files on 17 December 2026.
- **Cause:** a former academic advisor uploaded files holding names, student ID numbers, majors and academic-status changes to a public GitHub repository while developing a software program. The notice says "전 학사지도교수" (former academic advisor); The Korea Herald says "former visiting professor".
- **March 2026 earlier incident:** another student found what appeared to be the personal information of **more than 1,200 graduates** in a **separate repository** belonging to the same professor. The college's administrative office made it private after the alert, but the **student council was not informed**.
- **Unknown:** whether the two sets of records overlap, or whether the files were downloaded by third parties.
- **No regulator report:** PIPC told The Korea Herald on Tuesday 29 December it had received no data breach report concerning the case, but did not say whether it met the mandatory reporting criteria. Per the PIPC official, breaches involving **1,000 or more individuals**, sensitive information or unique identification data, and breaches from hacking or unauthorized access are subject to reporting; Korean law generally requires notifying affected individuals within **72 hours** of becoming aware, and reporting qualifying incidents to authorities in the same window.
- **Quote:** "It was a student who discovered the leak, not the university" (student council member).

> Context from the same article (not covered in the carousel): SNU separately disclosed a breach at its central library (website hacked 20 Nov 2026, reported 4 Dec), and data provided to Rep. Baek Seung-ah showed 28 hacking incidents since 2021, two of which exposed 1,132 records combined. SNU received an A grade in the PIPC's 2025 assessment of public institutions' personal information management.

## 3. A separate incident the same week — SNU Google Mail breach, 30 Dec 2026

Seoul Shinmun (2027-01-01), citing SNU's notice to members sent on 31 December, reported a **separate incident**. Do not confuse it with the College of Liberal Studies GitHub case.

- An email service maintenance vendor, **에쓰비씨테크놀러지**, was hacked. On 30 December an outside attacker abused the vendor's admin integration credentials to access SNU's Google Workspace admin system, and a file containing the full user list leaked.
- Leaked items: **name, email address, affiliation, and student/staff status — four fields**. The exact number of affected people is not yet confirmed.
- SNU revoked the vendor's integration access, blocked the attacker's IP and exfiltration path, and reported to PIPC, KISA and the Ministry of Education.

## 4. Why it keeps happening — `public` vs `private`, three common mistakes (general guidance)

A `public` GitHub repository can be viewed and downloaded by anyone (The Korea Herald: "Anyone can view or download the files stored in public repositories"). A `private` repository is limited to invited people. Repository visibility is one toggle at creation.

| Common mistake | What happens | How to prevent |
| --- | --- | --- |
| Committing `.csv`/`.xlsx`/`.sql` dumps as-is | Test/backup data goes straight into a public repo | `.gitignore` rules, review staged files before commit |
| Missing `.gitignore` data rules | New data files get committed by habit | Add `*.csv`, `*.xlsx`, `*.sql`, `*.env`, `dump/` |
| Only switching to `private` without deleting | Files remain in earlier commits, forks and caches | Rewrite history + rotate any exposed keys/tokens |

- **Deleting a file does not remove it from history.** Earlier commits remain in git; GitHub may also have caches and forks. Rewrite history (e.g. `git filter-repo`) and rotate exposed credentials. Follow GitHub Docs "Removing sensitive data from a repository".
- GitHub Docs: Setting repository visibility — <https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/setting-repository-visibility> · Removing sensitive data — <https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository>

## 5. Three checks in 30 seconds

1. **List your `public` repositories and search for data files** — GitHub profile → Repositories; search each repo for `csv` `xlsx` `sql` `dump`.
2. **Check commit history** — deleting the file is not enough; it stays in previous commits. In a local clone:
   ```bash
   git log --all --full-history -- "*.csv"
   git log --all --full-history -- path/to/file
   ```
3. **`.gitignore` and automated scanning** — add `*.csv` `*.xlsx` `*.sql` `*.env` `dump/` to `.gitignore` and wire secret/PII pattern scanning into CI.

## 6. Check script — `check_public_repo_pii.sh`

Scans a local clone read-only. No network; it does not write or delete anything in the scanned repository. Needs bash, find, grep, sed, awk (git optional for `--history`).

```bash
bash check_public_repo_pii.sh                 # scan the current directory
bash check_public_repo_pii.sh /path/to/repo
bash check_public_repo_pii.sh --root /path --history   # include data files left only in past commits
bash check_public_repo_pii.sh --self-test     # self-test on temp fixtures (6/6)
```

**What it catches**

| Check | Content |
| --- | --- |
| `data-file` | `*.csv` `*.xlsx` `*.xls` `*.tsv` `*.sql` `*.sqlite` `*.db` `*.jsonl` `*.parquet` `*.bak` `*.dump`, `*dump*` files |
| `pii-pattern` | Student-ID-like (`2022-12345`), email, mobile phone (`010-1234-5678`), Korean resident number (`900101-1234567`) — first 512 KB of text files |
| `gitignore` | Missing `.gitignore` rules for data extensions found in the repo |
| `secret-scan` | AWS access key (`AKIA…`), GitHub token (`ghp_`·`github_pat_`), OpenAI key (`sk-…`), PRIVATE KEY block |
| `git-history` | (`--history`) data files left only in past commits |

**Sample output**

```
[HIGH] data-file    data/students.csv
[HIGH] pii-pattern  student-id  2022-12345  (data/students.csv)
[WARN] gitignore    missing rule: *.csv
[PASS] secret-scan  no key pattern found
summary: high=2 warn=1 pass=1
```

- Exit codes: `0` no HIGH, `1` HIGH found, `2` usage error.
- `--self-test` covers six cases (clean repo / leaked CSV with four PII patterns and a gitignore warning / covered `.gitignore` rule / AWS key / no false positive on ordinary dates and counts / `--history` finds a deleted CSV) — all pass.
- **Limits:** the regular expressions are heuristics and can both miss and over-match. Open the file and verify every `[HIGH]`/`[WARN]` hit. The script does not delete files or rewrite history.

## 7. If it is already public — removal order (guidance)

1. **Narrow visibility first** — make the repository `private` or delete it. (Visibility change or deletion alone does not erase earlier commits, forks or caches.)
2. **Rotate exposed credentials** — treat API keys, tokens and passwords in code or data as already public; revoke and reissue at the issuer.
3. **Rewrite history** — remove the files from all commits with `git filter-repo` and force-push; ask GitHub Support to purge caches.
4. **Check forks and copies** — ask fork owners to delete; copies already downloaded cannot be controlled.
5. **Check notification/report duties** — verify the 72-hour notification and reporting criteria for personal data breaches.

## 8. Remedies — College of Liberal Studies students

- **Report damage:** student council Google Form <https://forms.gle/95cDpzd4n3suJeYP6> (in the official notice).
- **Follow-up:** College of Liberal Studies student council Instagram `@snucls_community`.
- **Legal rights** (notice): claims for damages or statutory damages under Articles 39 and 39-2 of the Personal Information Protection Act; Personal Information Dispute Mediation Committee (www.kopico.go.kr, 1833-6972).
- **Impersonation caution** (notice): do not respond to contact or requests for personal data or money using the leaked information, and do not open links from unclear sources. If you find reposting or misuse, keep evidence such as screenshots and report via the form.

## 9. Unconfirmed / caution

- Whether the two sets of records (March 2026 repo, 1,200+ graduates; 2025–2026 repo, 1,974 students) **overlap**, and whether **third parties downloaded** the files, remain unknown.
- PIPC did not say whether the case **meets the mandatory reporting criteria**. Only "no report received" and the criteria themselves are confirmed.
- Whether the March incident led to a **full audit** is not in the public record; what is confirmed is "made private" and "student council not informed".
- The professor's title differs between the notice ("전 학사지도교수", former academic advisor) and The Korea Herald ("former visiting professor").
- "More than 1,200" is an **estimate** in the source wording ("what appeared to be", "more than 1,200").
- The 30 December Google Mail leak is a **separate incident** reported by Seoul Shinmun from SNU's internal notice; the scale is not yet confirmed.
- The script's regular expressions are heuristics.

## 10. Sources

- SNU College of Liberal Studies official notice, 2026-12-31 — <https://snuc.snu.ac.kr/%EA%B3%B5%EC%A7%80%EC%82%AC%ED%95%AD/?mod=document&uid=1006>
- The Korea Herald, "[Exclusive] Nearly 2,000 SNU students' data left exposed on GitHub for almost two years", 2026-12-29 (Jie Ye-eun) — <https://www.koreaherald.com/article/10982674>
- Seoul Shinmun, "서울대 이번엔 이메일 정보 유출…대학가 잇단 해킹 비상(종합)", 2027-01-01 (이지) — <https://www.seoul.co.kr/news/society/2027/01/01/20270101500077>
- DFIR Wire, "SNU student records sat exposed on GitHub for 23 months", 2026-12-29 (Priya Raman) — <https://dfirwire.com/articles/snu-student-records-sat-exposed-on-github-for-23-months>
- GitHub Docs — repository visibility / removing sensitive data from a repository (general behaviour and procedure)

## Folder layout

```
140_snu_github_public_leak_jan2027/
├── README.md / README_en.md      this document
├── check_public_repo_pii.sh      read-only check script (--self-test 6/6)
├── caption.txt / threads.txt / bgm.txt
├── sources.md                    source cross-check and unknowns
├── slides/                       slide_01~08 PNG + slide_01·03·05 MP4 (5.0 s, silent)
└── (evidence crops used in the carousel live in the working folder evidence/crops)
```

Comment the keyword **`GHLEAK`** and we will DM you this summary and the check script link.
