# 140편 GHLEAK — 출처·팩트 대조·미확인 사항

- 제작: 2027-01-01 KST
- 상태: **2027-01-01 14:00 KST 정규 슬롯 발행 완료** (인스타그램 14:37 공유 완료 · Threads 3타래 14:43~14:49 완료 · GitHub `ddukbg/devsecops.kr/140_snu_github_public_leak_jan2027` 커밋 `2317cc7` → 라이브 URL 반영 커밋)
  - 인스타그램: https://www.instagram.com/p/DhpEWPaI4kn/ (8장 캐러셀, 게시물 221→222, 팔로워 370)
  - Threads: 1/3 https://www.threads.com/@devsecops.kr/post/DhpFJPfH3Mf → 2/3 https://www.threads.com/@devsecops.kr/post/DhpFd_cnwnB → 3/3 https://www.threads.com/@devsecops.kr/post/DhpFrlEn9XU
  - GitHub: https://github.com/ddukbg/devsecops.kr/tree/main/140_snu_github_public_leak_jan2027
  - 뉴스픽 파트너스: `partners.newspic.kr/search/searchWord?word=개인정보유출` → `login?ref=NO_LOGIN` 리다이렉트 — 재시도 없이 스킵(뉴스픽 문구·Threads 꼬리 답글 없음)
- 대상 슬롯: 2027-01-01(금) 14:00 KST `📰-오후-데브섹옵스-카드뉴스-제작-발행`
- 주제: 서울대 학부대학 자유전공학부 학생 1,974명 정보가 GitHub `public` 저장소에 약 23개월 노출
- 주제 태그(Threads): `Cybersecurity` (1~3타래 모두)
- DM 키워드: `GHLEAK`
- GitHub 폴더: `ddukbg/devsecops.kr/140_snu_github_public_leak_jan2027`
- 검증 방법: 2027-01-01 14:03~14:06 KST 브라우저로 4개 원문을 직접 열어 인쇄(PDF) → `evidence/raw/` 보관, `make_crops_140.py`로 헤드라인·본문 해당 줄만 텍스트 크롭(`evidence/crops/`). `web_fetch`로 본문 교차 대조.

---

## 1. 원문 출처 (본문 직접 확인)

| # | 매체·일시 | 제목 | URL |
|---|---|---|---|
| A | 서울대학교 학부대학 공식 공지 2026-12-31 (작성자 박준영) | 개인정보 유출 안내 | https://snuc.snu.ac.kr/%EA%B3%B5%EC%A7%80%EC%82%AC%ED%95%AD/?mod=document&uid=1006 |
| B | The Korea Herald 2026-12-29 10:57 (수정 18:41, Jie Ye-eun) 단독 | [Exclusive] Nearly 2,000 SNU students' data left exposed on GitHub for almost two years | https://www.koreaherald.com/article/10982674 |
| C | 서울신문 2027-01-01 11:51 (이지 기자) 종합 | 서울대 이번엔 이메일 정보 유출…대학가 잇단 해킹 비상(종합) | https://www.seoul.co.kr/news/society/2027/01/01/20270101500077 |
| D | DFIR Wire 2026-12-29 (Priya Raman) | SNU student records sat exposed on GitHub for 23 months | https://dfirwire.com/articles/snu-student-records-sat-exposed-on-github-for-23-months |

> A 원문 핵심 그대로:
> - "자유전공학부 학생의 개인정보가 외부 사이트(GitHub)에 공개되었던 사실이 확인되어 안내드립니다."
> - "■ 유출 항목: 성명, 학번, 전공 선택 및 취소 내역, 학적 변동 사항(휴학 사유 관련 정보 포함)"
> - "■ 유출 시점: 2025. 1. 24.~2026. 12. 17."
> - "■ 유출 경위: 전 학사지도교수가 웹 프로그램을 제작하는 과정에서 관련 자료가 공개 게시됨"
> - "■ 대응 조치: 해당 저장소 모두 삭제, 해당 교수에게 보유 자료 전량 삭제 회신 접수, 재발 방지 대책 마련 중"
> - "■ 피해 사실 접수(학생회 구글폼): https://forms.gle/95cDpzd4n3suJeYP6"
> - "■ 후속 공지: 자유전공학부 학생회 인스타그램(@snucls_community)"
> - "「개인정보 보호법」 제39조 및 제39조의2에 따라 법원에 손해배상 또는 법정손해배상을 청구하실 수 있습니다." / "개인정보 분쟁조정위원회(www.kopico.go.kr, 1833-6972)"
>
> B 원문 핵심 그대로:
> - "Seoul National University confirms 1,974 students' data sat in a public GitHub repo for 23 months" (D 리드)
> - "the names, student ID numbers, majors and changes in academic status of 1,974 students to a public repository on GitHub while developing a software program"
> - "The student data had been publicly accessible for about 23 months when a student discovered the files on Dec. 17."
> - "In March, another student found what appeared to be the personal information of more than 1,200 graduates in a separate repository belonging to the same professor. The repository was made private after the student alerted the college's administrative office, but the student council said it was not informed of the incident."
> - "It remains unclear whether the two sets of records overlap or whether the files were downloaded by third parties."
> - "It was a student who discovered the leak, not the university" (학생회 관계자 인용)
> - "The Personal Information Protection Commission told The Korea Herald on Tuesday that it had received no data breach report concerning the case, but did not say whether the incident met the criteria for mandatory reporting."
> - "Breaches involving the personal information of 1,000 or more individuals, sensitive information or unique identification data, as well as breaches resulting from hacking or unauthorized access, are subject to reporting to the commission"
> - "organizations that handle personal information are generally required to notify affected individuals within 72 hours of becoming aware of a data breach"
> - "the personal information of 1,974 students who entered the College of Liberal Studies between 2009 and 2022 had been exposed"
>
> C 원문 핵심 그대로:
> - "서울대 학부대학은 지난달 31일 전 학사지도교수가 자유전공학부 학생들의 이름과 학번, 전공 선택 내역, 휴학 사유 관련 정보 등이 담긴 자료를 외부 사이트에 공개했다고 밝혔다. 해당 자료는 2025년 1월 24일부터 지난해 12월 17일까지 약 23개월간 노출됐다."
> - 별개 사건: "이메일 서비스 유지보수 업체인 에쓰비씨테크놀러지가 해킹당해 서울대 구글 메일 이용자들의 개인정보가 유출됐다" / "지난달 30일 외부 공격자가 유지보수 업체의 관리 연동 정보를 악용해 서울대 구글 워크스페이스 관리 시스템에 무단으로 접근" / "이름과 이메일 주소, 소속, 학생·교직원 여부 등 4개 항목"
>
> D 원문 핵심 그대로:
> - "1,974 SNU students' names, ID numbers, majors and status changes were public on GitHub for about 23 months." (Findings 01)
> - "A student discovered the exposure on Dec. 17; the privacy watchdog received no breach report." (02)
> - "The same professor leaked data on over 1,200 graduates in a separate March incident." (03)

---

## 2. 슬라이드별 팩트 대조표

| 슬라이드 | 주장 | 근거(원문 표현) | 상태 |
|---|---|---|---|
| 1 | `23개월` 노출 | A "2025. 1. 24.~2026. 12. 17." · C "약 23개월간 노출" · D 제목 "for 23 months" | 확인. 2025-01-24 → 2026-12-17 = 22개월 23일 ≈ 23개월(약) |
| 1 | GitHub 공개 저장소에 서울대 학생 1,974명 노출 | B "1,974 students … to a public repository on GitHub" · D Findings 01 | 확인 |
| 1 | 서울대 자유전공학부 · 2009~2022학번 | B "1,974 students who entered the College of Liberal Studies between 2009 and 2022" | 확인(입학 연도 기준) |
| 1 | 노출 기간 2025. 1. 24. ~ 2026. 12. 17. | A "■ 유출 시점: 2025. 1. 24.~2026. 12. 17." | 확인(스크립트 스트립 `snu_period`/`snu_title` 원문 크롭) |
| 2 | 유출 항목: 성명·학번·전공 선택·취소·학적 변동 / 휴학 사유 포함 | A "성명, 학번, 전공 선택 및 취소 내역, 학적 변동 사항(휴학 사유 관련 정보 포함)" | 확인 |
| 2 | 원인: 전 학사지도교수가 웹 프로그램을 만들면서 올린 자료가 GitHub `public` 저장소에 게시 | A "전 학사지도교수가 웹 프로그램을 제작하는 과정에서 관련 자료가 공개 게시됨" · B "uploaded files … to a public repository on GitHub while developing a software program" | 확인 |
| 2 | 비유: "서랍을 잠근 줄 알았는데 유리 진열장에 올려 둔 셈" / "비밀번호 없이 링크만 알면 누구나 내려받아요" | B "Anyone can view or download the files stored in public repositories." | 편집부 비유 + 확인된 GitHub 공개 저장소 성질 |
| 2 | 스트립 `snu_cause.png` | A "■ 유출 경위: 전 학사지도교수가 웹 프로그램을 제작하는 과정에서 관련 자료가 공개 게시됨" 원문 그대로 | 확인 |
| 3 | 2025.01.24 공개 저장소에 게시 | A 유출 시점 시작일 | 확인 |
| 3 | 2026.03 같은 교수 다른 저장소에서 졸업생 1,200여 명 추정 자료, 학생 제보로 발견, 비공개 전환만, 학생회에 미통보 | B "In March, another student found … more than 1,200 graduates in a separate repository belonging to the same professor. The repository was made private after the student alerted the college's administrative office, but the student council said it was not informed" · D Findings 03 | 확인. "추정"은 원문 "what appeared to be the personal information" |
| 3 | 2026.12.17 재학생이 또 발견, 약 23개월 노출 | B "a student discovered the files on Dec. 17" / "about 23 months" | 확인 |
| 3 | 2026.12.31 학부대학 공식 공지, 저장소 삭제·교수 보유 자료 삭제 회신 접수 | A 작성일 2026-12-31 · "■ 대응 조치: 해당 저장소 모두 삭제, 해당 교수에게 보유 자료 전량 삭제 회신 접수" | 확인 |
| 3 | ※ 두 자료 중복 여부·제3자 다운로드 여부 미확인 | B "It remains unclear whether the two sets of records overlap or whether the files were downloaded by third parties." · D "It remains unknown whether third parties downloaded the files." | 확인(미확인 표기) |
| 3 | 스트립 `seoul_23m.png` | C "서울대 학부대학은 지난달 31일 … 약 23개월간 노출됐다." 원문 크롭 | 확인 |
| 4 | 두 번 다 학생이 먼저 찾음 | B "It was a student who discovered the leak, not the university" · D "detection that came from students twice" | 확인 |
| 4 | 3월 사고는 학생회에 통보되지 않음 | B "the student council said it was not informed of the incident" | 확인 |
| 4 | 12.29 보도 시점, 개인정보위 신고 접수 없음 | B "The Personal Information Protection Commission told The Korea Herald on Tuesday that it had received no data breach report concerning the case" | 확인 |
| 4 | 1,000명 이상·민감·고유식별정보·해킹은 신고 대상, 인지 후 72시간 내 통지·신고 원칙 | B "Breaches involving … 1,000 or more individuals, sensitive information or unique identification data, as well as breaches resulting from hacking or unauthorized access, are subject to reporting" / "generally required to notify affected individuals within 72 hours" | 확인. 개인정보위가 "이 사건이 신고 대상인지"는 답하지 않음(B "did not say whether the incident met the criteria") → 슬라이드는 "신고 접수 없음"과 "기준"만 표기 |
| 4 | 별개 사건: 12.30 서울대 구글 메일 유출 (에쓰비씨테크놀러지 해킹, 이름·이메일·소속 등 4개 항목) | C 본문 그대로 · "구체적인 피해 규모는 아직 확인되지 않았다" | 확인(별개 사건으로 명확히 구분) |
| 4 | 스트립 `kh_quote.png` / `kh_subhead.png` | B 본문 인용·부제 원문 크롭 | 확인 |
| 5 | GitHub 공개 범위는 버튼 하나 차이 / public은 누구나 열람·다운로드, private는 초대된 사람만 | B "Anyone can view or download the files stored in public repositories." + GitHub Docs(저장소 가시성) | 확인(GitHub 일반 동작) |
| 5 | 흔한 실수 3가지(.csv·.xlsx·.sql 덤프 커밋, .gitignore 누락, 삭제 없이 private 전환만 → 커밋 이력 잔존) | 이번 사고(웹 프로그램 개발 중 공개 저장소 게시)와 일반적인 GitHub 유출 패턴에서 도출한 편집부 정리 | **권고·일반론(사실 주장 아님)**. 슬라이드 5 제목 "흔한 실수" |
| 5 | 한 번 올라간 파일은 삭제만으로 끝나지 않아요 / 이력 정리 후 노출된 키·토큰은 교체 | git 이력은 파일 삭제 커밋 뒤에도 이전 커밋에 남음(로컬 git 동작으로 확인 가능) · 공개 저장소 노출 시 크레덴셜 교체는 표준 권고 | **권고·일반론** |
| 6 | 30초 점검 3단계(public 저장소 목록·데이터 파일 검색 / 커밋 이력 확인 / .gitignore·자동 스캔) | 편집부 정리(README의 체크리스트와 동일) | **권고** |
| 6 | 자유전공학부 학생은 학생회 구글폼으로 피해 접수 / 사칭 연락·출처 불분명한 링크 주의 | A "■ 피해 사실 접수(학생회 구글폼): https://forms.gle/95cDpzd4n3suJeYP6" · "사칭 연락, 개인정보·금전 요구에 응하지 마시고 출처가 불분명한 링크는 열지 마세요" | 확인 |
| 7 | `check_public_repo_pii.sh`가 잡는 것(CSV/XLSX/SQL/JSONL/dump, 학번·이메일·전화·주민등록번호 패턴, .gitignore 규칙 누락, secret-scan) | 자체 제작 스크립트(`github_draft/check_public_repo_pii.sh`, `--self-test` 6/6 통과) | 확인(휴리스틱 패턴, 결과는 사람이 확인) |
| 7 | 패널 출력 예시 | 같은 스크립트를 누출 픽스처에 실행한 출력 형식 그대로 | 확인 |
| 8 | 정리 3수치: 23개월 / 1,974명 / 1,200+(3월 선행 사고 추정) | 1~3번과 동일 근거 | 확인("1,200+"는 "more than 1,200"·"추정" 표기) |

---

## 3. 미확인·주의 사항 (슬라이드·캡션에서 단정하지 않음)

- **두 자료(2026.03 저장소 1,200여 명 추정 / 2025~2026 저장소 1,974명)의 중복 여부**: B "It remains unclear whether the two sets of records overlap" → 슬라이드 3 하단 각주.
- **제3자 다운로드 여부**: B "or whether the files were downloaded by third parties" · D "It remains unknown whether third parties downloaded the files" → 슬라이드 3 하단 각주, Threads 2/3.
- **개인정보위 신고 대상 여부**: B에 따르면 개인정보위는 신고 접수 사실이 없다고 했지만 "이 사건이 의무 신고 기준에 맞는지"는 답하지 않았다. 슬라이드 4는 "신고 접수 없음"과 "신고 대상 기준"만 적고, 이 사건이 신고 대상이라고 단정하지 않는다.
- **3월 사고의 후속 조치(전수조사 여부)**: 공개된 원문에는 "비공개로 전환", "학생회에 통보하지 않음"만 확인된다. 전수조사를 했다는 기록도, 하지 않았다는 공식 확인도 없다 → 슬라이드 3은 "비공개로만 바꾸고, 학생회에는 알리지 않았어요"로만 표기.
- **교수 신분 표현**: A는 "전 학사지도교수", B·D는 "former visiting professor"로 표현이 다르다. 슬라이드는 공식 공지 표현("전 학사지도교수")을 사용.
- **1,974명의 범위**: B "students who entered the College of Liberal Studies between 2009 and 2022" → 슬라이드 1 "2009~2022학번"으로 표기(입학 연도 기준이라는 원문 표현에 맞춤).
- **1,200여 명은 "추정"**: B "what appeared to be the personal information of more than 1,200 graduates" → 슬라이드 3·8과 캡션에 "추정" 표기.
- **12.30 구글 메일 유출(에쓰비씨테크놀러지)**: C 단독 보도(서울대가 12.31 학내 구성원에게 보낸 안내문 기준). 유출 규모는 "아직 확인되지 않았다" → 슬라이드 4 하단에는 사건 구분과 4개 항목만 표기, 규모 미표기.
- **날짜 표기**: A "2025. 1. 24.~2026. 12. 17." · C "약 23개월간 노출" — 23개월은 "약" 기준(22개월 23일).
- **`check_public_repo_pii.sh` 패턴**: 학번·전화·주민번호·이메일 정규식은 휴리스틱이라 오탐·미탐이 있을 수 있다. README와 스크립트 `--help`에 명시.
- **뉴스픽 파트너스**: 2027-01-01 14:2x KST `partners.newspic.kr/search/searchWord?word=개인정보유출` → `login?ref=NO_LOGIN` 리다이렉트 — 재시도 없이 스킵(제휴 문구·Threads 꼬리 답글 없음).

---

## 4. 산출물·검수

- 슬라이드 8장(1080×1350): `slides/slide_01.png`~`slide_08.png`, 모션 `slide_01.mp4`·`slide_03.mp4`·`slide_05.mp4`(각 5.0초 무음·H.264 High·yuv420p·30fps·150프레임·`+faststart`)
- 배경: `bg/bg_cover.png`·`bg_chain.png`·`bg_aftermath.png` (AI 생성, 판독 가능한 문자·로고·워터마크 없음, 895×1120)
- 증거 크롭: `evidence/crops/` (SNU 공지 원문 4종, Korea Herald 헤드라인·부제·인용, 서울신문 헤드라인·본문, DFIR Wire 헤드라인·Findings 01) — 텍스트만, `_montage.png`로 대조
- 원본 PDF: `evidence/raw/` (snu_notice.pdf·koreaherald.pdf·seoulshinmun.pdf·dfirwire.pdf)
- 자체 검수: `qa/qa.md`, `qa/contact_sheet.png`, `qa/phone_all_390.png`, `qa/preview_all.png`, `qa/mp4_frames_140.png`, `qa/metrics_140.json`
- 점검 스크립트: `github_draft/check_public_repo_pii.sh` — `bash -n` 통과, `--self-test` 6/6

## 5. 발행 기록

- 인스타그램: https://www.instagram.com/p/DhpEWPaI4kn/ — 2027-01-01 14:37 KST 공유 완료, 8장 캐러셀(1·3·5번 MP4, 2·4·6·7·8번 PNG, 전 슬라이드 원본 4:5), 캡션 485자·<br> 10개(빈 줄 5쌍)·해시태그 5개, 토글 8개 OFF, 게시물 221→222·팔로워 370, 첫 시도 성공
- Threads: 1/3 https://www.threads.com/@devsecops.kr/post/DhpFJPfH3Mf (211자, slide_01.png, Cybersecurity) → 2/3 https://www.threads.com/@devsecops.kr/post/DhpFd_cnwnB (186자, slide_03.png, Cybersecurity) → 3/3 https://www.threads.com/@devsecops.kr/post/DhpFrlEn9XU (311자, slide_08.png, Cybersecurity, 폴더명 안내 + GHLEAK CTA, URL 없음)
- GitHub: 커밋 `2317cc7` (폴더 19파일 + 루트 README 2종, 국내 보안사고 42→43편) → 라이브 URL 반영 2차 커밋(이 문서·threads.txt·README 2종)
