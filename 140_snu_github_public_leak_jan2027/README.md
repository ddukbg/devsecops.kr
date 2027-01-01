# 140편 GHLEAK — 서울대 자유전공학부 학생 1,974명 정보, GitHub 공개 저장소에 약 23개월 노출

[한국어](README.md) | [English](README_en.md)

> **2027-01-01 14:00 KST 슬롯 발행 완료** (인스타그램 14:37 공유 완료 · Threads 3타래 14:43~14:49) — Instagram: <https://www.instagram.com/p/DhpEWPaI4kn/> (8장 캐러셀, 1·3·5번 MP4) · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/DhpFJPfH3Mf) → [2/3](https://www.threads.com/@devsecops.kr/post/DhpFd_cnwnB) → [3/3](https://www.threads.com/@devsecops.kr/post/DhpFrlEn9XU) (`Cybersecurity` 태그 3곳) · GitHub 커밋 `2317cc7`
>
> 서울대학교 학부대학 공식 공지 2026-12-31 · The Korea Herald 2026-12-29 · 서울신문 2027-01-01 · DFIR Wire 2026-12-29
> 정리: @devsecops.kr · 140편 · 원문 확인 2027-01-01 KST
> 카드뉴스(키노트 빅 넘버형)는 `slides/` 8장(1080×1350)과 5초 무음 모션 3개(1·3·5번)로 구성된다. 아래 인용은 브라우저로 인쇄한 원문 PDF에서 문구 그대로 발췌했다.

## 한눈에

- **서울대 학부대학이 2026-12-31 공지로 알렸다.** 자유전공학부 학생 **1,974명**의 성명·학번·전공 선택 및 취소 내역·학적 변동(휴학 사유 관련 정보 포함) 자료가 외부 사이트(**GitHub**)에 공개돼 있었다.
- **기간은 2025년 1월 24일 ~ 2026년 12월 17일, 약 23개월.** 전 학사지도교수가 웹 프로그램을 제작하는 과정에서 관련 자료가 공개 게시됐다.
- **발견한 건 학교가 아니라 학생이었다.** 2026년 3월에도 같은 교수의 다른 GitHub 저장소에서 졸업생 1,200여 명(추정) 자료가 학생 제보로 발견돼 비공개로 전환됐지만, 학생회에는 알리지 않았다. 12월 17일 재학생이 다시 발견했다.
- **두 자료의 중복 여부, 제3자 다운로드 여부는 확인되지 않았다.** 개인정보보호위원회는 12월 29일 보도 시점까지 이 건에 대한 유출 신고를 받지 못했다고 했다(이 사안이 의무 신고 대상인지는 답하지 않음).
- **공개 저장소(`public`)는 링크만 알면 누구나 보고 내려받을 수 있다.** `.csv`·`.xlsx`·`.sql` 덤프를 그대로 커밋하거나 `.gitignore` 규칙이 빠졌거나, 삭제 없이 `private` 전환만 해 커밋 이력에 남는 경우가 흔하다.
- 오늘 확인할 것 3가지: ① 내 `public` 저장소 목록과 데이터 파일 검색 ② 커밋 이력까지 확인 ③ `.gitignore` 규칙과 secret·개인정보 스캔 자동화.
- 읽기 전용 점검 스크립트: [`check_public_repo_pii.sh`](check_public_repo_pii.sh) (`--self-test` 6/6 내장, 네트워크·파일 수정 없음).

## 1. 공식 공지 — 무엇이, 언제, 어떻게

서울대학교 학부대학 공지 「개인정보 유출 안내」(작성자 박준영, 2026-12-31) 원문 요지:

| 항목 | 내용 (공지 원문) |
| --- | --- |
| 유출 항목 | 성명, 학번, 전공 선택 및 취소 내역, 학적 변동 사항(휴학 사유 관련 정보 포함) |
| 유출 시점 | 2025. 1. 24. ~ 2026. 12. 17. |
| 유출 경위 | 전 학사지도교수가 웹 프로그램을 제작하는 과정에서 관련 자료가 공개 게시됨 |
| 대응 조치 | 해당 저장소 모두 삭제, 해당 교수에게 보유 자료 전량 삭제 회신 접수, 재발 방지 대책 마련 중 |
| 피해 접수 | 학생회 구글폼 <https://forms.gle/95cDpzd4n3suJeYP6> |
| 후속 공지 | 자유전공학부 학생회 인스타그램 `@snucls_community` |
| 법적 권리 | 「개인정보 보호법」 제39조·제39조의2에 따른 손해배상·법정손해배상 청구, 개인정보 분쟁조정위원회(www.kopico.go.kr, 1833-6972) |

> 공지 원문: "자유전공학부 학생의 개인정보가 외부 사이트(GitHub)에 공개되었던 사실이 확인되어 안내드립니다." / "■ 유출 항목: 성명, 학번, 전공 선택 및 취소 내역, 학적 변동 사항(휴학 사유 관련 정보 포함)" / "■ 유출 시점: 2025. 1. 24.~2026. 12. 17." / "■ 유출 경위: 전 학사지도교수가 웹 프로그램을 제작하는 과정에서 관련 자료가 공개 게시됨"

- 공지 기준일 2026-12-31, 게시판 조회 250회(2027-01-01 14:04 KST 확인).
- 공지 URL: <https://snuc.snu.ac.kr/%EA%B3%B5%EC%A7%80%EC%82%AC%ED%95%AD/?mod=document&uid=1006>

## 2. 보도로 확인된 사실 — 학생이 두 번 발견했다

- **대상·규모**: 자유전공학부 **2009~2022학번 1,974명**. The Korea Herald는 서울대 관계자 말로 "2009년부터 2022년 사이 학부대학(College of Liberal Studies)에 입학한 1,974명"이라고 밝혔다.
- **노출 기간**: 약 **23개월**(2025-01-24 ~ 2026-12-17). 2026-12-17 재학생이 파일을 발견했다.
- **원인**: 전 학사지도교수가 웹 프로그램(software program)을 개발하면서 이름·학번·전공·학적 변동 자료가 담긴 파일을 GitHub 공개 저장소에 올렸다. 학부대학 공지는 "전 학사지도교수", 헤럴드는 "former visiting professor"로 표현한다.
- **2026년 3월 선행 사고**: 다른 학생이 같은 교수의 **별도 저장소**에서 졸업생 **1,200여 명**(추정)의 개인정보로 보이는 자료를 발견했다. 학생이 학부대학 행정실에 알려 저장소가 비공개로 전환됐지만, **학생회는 그 사실을 통보받지 못했다**.
- **미확인**: 두 자료가 겹치는지, 제3자가 파일을 내려받았는지는 확인되지 않았다.
- **신고 공백**: 개인정보보호위원회는 2026-12-29(화) The Korea Herald에 "이 건에 대한 유출 신고를 받은 적이 없다"고 했으나, 이 사건이 의무 신고 기준에 맞는지는 말하지 않았다. 개인정보위 설명 기준으로 **1,000명 이상**, 민감정보·고유식별정보, 해킹·무단 접근에 의한 유출은 신고 대상이며, 한국 법은 유출을 인지한 뒤 **72시간 안에** 정보주체에게 통지하고 신고 대상이면 당국에도 신고하도록 규정한다.
- **학생회 인용**: "It was a student who discovered the leak, not the university" (유출을 발견한 건 학교가 아니라 학생이었다).

> 참고: 헤럴드 기사에 따르면 서울대는 2026-11-20 중앙도서관 홈페이지 해킹(12-04 신고)도 별도로 공지했고, 2021년 이후 해킹 사고 28건(그중 2건에서 1,132건 노출)을 겪었다고 한다. 2025년 개인정보 관리 평가에서는 A등급을 받았다. (이번 카드뉴스에서는 다루지 않음)

## 3. 같은 날의 별개 사건 — 2026-12-30 서울대 구글 메일 유출

서울신문(2027-01-01)은 서울대가 12월 31일 학내 구성원에게 보낸 안내문을 근거로 **별개의 사고**를 보도했다. 학부대학 GitHub 사건과 혼동하지 말 것.

- 이메일 서비스 유지보수 업체 **에쓰비씨테크놀러지**가 해킹당해, 12월 30일 외부 공격자가 유지보수 업체의 관리 연동 정보를 악용해 서울대 구글 워크스페이스 관리 시스템에 무단 접근, 전체 사용자 목록 파일이 유출됐다.
- 유출 항목은 **이름·이메일 주소·소속·학생·교직원 여부 등 4개 항목**. 구체적 피해 규모는 아직 확인되지 않았다.
- 서울대는 업체 연동 권한을 회수하고 공격자 IP·유출 경로를 차단했으며 개인정보보호위원회·KISA·교육부 등에 신고했다.

## 4. 왜 반복되나 — `public` vs `private`, 흔한 실수 3가지 (일반론·권고)

GitHub 공개 저장소(`public`)는 누구나 보고 내려받을 수 있다(The Korea Herald 인용: "Anyone can view or download the files stored in public repositories"). `private` 저장소는 초대된 사람만 접근한다. 저장소를 만들 때 고르는 공개 범위가 버튼 하나 차이다.

| 흔한 실수 | 무슨 일이 일어나나 | 막는 법 |
| --- | --- | --- |
| `.csv`·`.xlsx`·`.sql` 덤프를 그대로 커밋 | 테스트·백업용 데이터가 그대로 공개 저장소에 올라간다 | `.gitignore` 규칙, 커밋 전 스테이징 검토 |
| `.gitignore`에 데이터 규칙 누락 | 새 데이터 파일이 습관적으로 함께 커밋된다 | `*.csv` `*.xlsx` `*.sql` `*.env` `dump/` 규칙 추가 |
| 삭제 없이 `private` 전환만 | 이전 커밋·포크·캐시에 남는다 | 이력 재작성 + 노출된 키·토큰 교체 |

- **한 번 올라간 파일은 삭제 커밋만으로 끝나지 않는다.** git 이력에는 이전 커밋이 남고, GitHub에는 캐시·포크가 있을 수 있다. 이력 정리(예: `git filter-repo`)와 노출된 자격증명 교체가 필요하다. 정확한 절차는 GitHub Docs의 "Removing sensitive data from a repository"를 따른다.
- GitHub Docs: Repository visibility — <https://docs.github.com/en/repositories/managing-your-repositorys-settings-and-features/repository-access-and-collaboration/setting-repository-visibility> · Removing sensitive data — <https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/removing-sensitive-data-from-a-repository>

## 5. 30초 점검 3단계

1. **내 `public` 저장소 목록과 데이터 파일 검색** — GitHub 프로필 → Repositories에서 공개 저장소를 확인하고, 각 저장소 검색창에 `csv` `xlsx` `sql` `dump`를 넣어 본다.
2. **커밋 이력까지 확인** — 파일만 지워도 이전 커밋에 그대로 남는다. 로컬 클론에서:
   ```bash
   git log --all --full-history -- "*.csv"
   git log --all --full-history -- path/to/file
   ```
3. **`.gitignore`와 자동 스캔** — `.gitignore`에 `*.csv` `*.xlsx` `*.sql` `*.env` `dump/` 규칙을 넣고, secret·개인정보 패턴 스캔을 CI에 붙인다.

## 6. 점검 스크립트 — `check_public_repo_pii.sh`

로컬 클론을 읽기 전용으로 스캔한다. 네트워크를 쓰지 않고, 스캔 대상 저장소의 파일을 쓰거나 지우지 않는다. 필요한 것은 bash·find·grep·sed·awk(`--history`는 git 선택).

```bash
bash check_public_repo_pii.sh                 # 현재 디렉터리 스캔
bash check_public_repo_pii.sh /경로/저장소
bash check_public_repo_pii.sh --root /경로 --history   # 과거 커밋에만 남은 데이터 파일까지
bash check_public_repo_pii.sh --self-test     # 임시 픽스처로 자체 검증 (6/6)
```

**잡는 것**

| 항목 | 내용 |
| --- | --- |
| `data-file` | `*.csv` `*.xlsx` `*.xls` `*.tsv` `*.sql` `*.sqlite` `*.db` `*.jsonl` `*.parquet` `*.bak` `*.dump`, `*dump*` 파일 |
| `pii-pattern` | 학번(`2022-12345` 형식)·이메일·휴대전화(`010-1234-5678`)·주민등록번호(`900101-1234567` 형식) — 텍스트 파일 앞 512KB |
| `gitignore` | 발견된 데이터 확장자에 대한 `.gitignore` 규칙 누락 |
| `secret-scan` | AWS 액세스 키(`AKIA…`)·GitHub 토큰(`ghp_`·`github_pat_`)·OpenAI 키(`sk-…`)·PRIVATE KEY 블록 |
| `git-history` | (`--history`) 과거 커밋에만 남은 데이터 파일 |

**출력 예**

```
[HIGH] data-file    data/students.csv
[HIGH] pii-pattern  student-id  2022-12345  (data/students.csv)
[WARN] gitignore    missing rule: *.csv
[PASS] secret-scan  no key pattern found
summary: high=2 warn=1 pass=1
```

- 종료 코드: `0` HIGH 없음, `1` HIGH 발견, `2` 사용법 오류.
- `--self-test` 6개 항목(깨끗한 저장소 / 누출 CSV·PII 4종·gitignore 경고 / gitignore 규칙 커버 / AWS 키 / 일반 날짜·숫자 오탐 없음 / `--history` 삭제된 CSV) 모두 통과.
- **한계**: 정규식 패턴은 휴리스틱이라 오탐·미탐이 있을 수 있다. `[HIGH]`·`[WARN]` 결과는 원문을 열어 확인한다. 스크립트는 삭제·이력 재작성을 하지 않는다.

## 7. 이미 공개됐다면 — 지우는 순서 (권고)

1. **공개 범위부터 좁힌다** — 저장소를 `private`로 전환하거나 삭제한다. (단, 전환·삭제만으로 이전 커밋·포크·캐시가 사라지지는 않는다)
2. **노출된 자격증명을 교체한다** — 코드·데이터에 있던 API 키·토큰·비밀번호는 이미 공개된 것으로 보고 발급처에서 폐기·재발급한다.
3. **이력을 정리한다** — `git filter-repo` 등으로 모든 커밋에서 파일을 제거하고 강제 푸시한다. GitHub 지원에 캐시 삭제를 요청한다.
4. **포크·사본을 확인한다** — 공개 저장소의 포크 소유자에게 삭제를 요청한다. 이미 내려받은 사본은 통제할 수 없다.
5. **통지·신고 의무를 확인한다** — 개인정보 유출 시 72시간 내 정보주체 통지·당국 신고 기준을 확인한다.

## 8. 피해 구제 — 자유전공학부 학생

- **피해 사실 접수**: 학생회 구글폼 <https://forms.gle/95cDpzd4n3suJeYP6> (학부대학 공지 원문)
- **후속 공지**: 자유전공학부 학생회 인스타그램 `@snucls_community`
- **법적 권리**(공지 원문): 「개인정보 보호법」 제39조 및 제39조의2에 따라 법원에 손해배상 또는 법정손해배상을 청구할 수 있고, 개인정보 분쟁조정위원회(www.kopico.go.kr, 1833-6972)에 분쟁조정을 신청할 수 있다.
- **사칭 주의**(공지 원문): 유출 정보를 악용한 사칭 연락, 개인정보·금전 요구에 응하지 말고 출처가 불분명한 링크는 열지 않는다. 유출 정보의 재게시·악용을 발견하면 화면 캡처 등 증빙을 보관해 구글폼으로 접수한다.

## 9. 미확인·주의

- 두 자료(2026.03 저장소 1,200여 명 추정 / 2025~2026 저장소 1,974명)의 **중복 여부**와 **제3자 다운로드 여부**는 확인되지 않았다.
- 개인정보위는 **이 사건이 의무 신고 기준에 맞는지** 답하지 않았다. "신고 접수 없음"과 "신고 대상 기준"만 확인된 사실이다.
- 3월 사고의 **전수조사 여부**는 공개된 원문에 없다. 확인되는 것은 "비공개로 전환", "학생회에 통보하지 않음"이다.
- 교수 신분 표현은 공지("전 학사지도교수")와 헤럴드("former visiting professor")가 다르다.
- 1,200여 명은 원문 표현대로 **추정**(what appeared to be / more than 1,200)이다.
- 12-30 구글 메일 유출은 서울신문이 서울대 학내 안내문을 근거로 보도한 **별개 사건**이며, 피해 규모는 아직 확인되지 않았다.
- 점검 스크립트의 정규식은 휴리스틱이다.

## 10. 출처

- 서울대학교 학부대학 공식 공지 「개인정보 유출 안내」 2026-12-31 — <https://snuc.snu.ac.kr/%EA%B3%B5%EC%A7%80%EC%82%AC%ED%95%AD/?mod=document&uid=1006>
- The Korea Herald, "[Exclusive] Nearly 2,000 SNU students' data left exposed on GitHub for almost two years", 2026-12-29 (Jie Ye-eun) — <https://www.koreaherald.com/article/10982674>
- 서울신문, "서울대 이번엔 이메일 정보 유출…대학가 잇단 해킹 비상(종합)", 2027-01-01 (이지) — <https://www.seoul.co.kr/news/society/2027/01/01/20270101500077>
- DFIR Wire, "SNU student records sat exposed on GitHub for 23 months", 2026-12-29 (Priya Raman) — <https://dfirwire.com/articles/snu-student-records-sat-exposed-on-github-for-23-months>
- GitHub Docs — Repository visibility / Removing sensitive data from a repository (일반 동작·절차)

## 폴더 구성

```
140_snu_github_public_leak_jan2027/
├── README.md / README_en.md      이 문서
├── check_public_repo_pii.sh      읽기 전용 점검 스크립트 (--self-test 6/6)
├── caption.txt / threads.txt / bgm.txt
├── sources.md                    원문 대조·미확인 사항
├── slides/                       slide_01~08 PNG + slide_01·03·05 MP4 (5.0초 무음)
└── (카드뉴스의 증거 크롭 원본은 작업 폴더 evidence/crops)
```

댓글 키워드 **`GHLEAK`** 를 남기면 이 정리본과 점검 스크립트 링크를 DM으로 보내드립니다.
