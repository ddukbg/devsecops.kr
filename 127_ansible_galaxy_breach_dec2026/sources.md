# 127편 `GALAXY` — Ansible Galaxy 제로데이 침해 출처·검증 노트

- 작성·캡처 시각: 2026-12-30 06:07~06:10 KST (Asia/Seoul)
- 대상: Ansible Galaxy(galaxy.ansible.com) 제로데이 악용 — 2026-12-07 09:02~09:18 UTC, 컬렉션 6개·14개 버전
- 상태: **발행 완료 (2026-12-30 06:34 KST)** — 인스타그램 `https://www.instagram.com/p/DhjDZUPo-WV/` · Threads 1/3 `https://www.threads.com/@devsecops.kr/post/DhjD0xwE2ln` → 2/3 `https://www.threads.com/@devsecops.kr/post/DhjD8rYkw9S` → 3/3 `https://www.threads.com/@devsecops.kr/post/DhjEFDNk5Fn` · GitHub `127_ansible_galaxy_breach_dec2026` 커밋 `eab8440` · `GALAXY` DM 규칙 등록 · 자체 검수 `qa/qa.md` 92/100

---

## 1. 1차 출처 (URL · 게시/확인 시각 · 이 편에서 쓴 내용)

### ① Lava Security — 상세 기술 분석 (2026-12-29)
- URL: https://lava.security/blog/ansible-galaxy-zero-day-breach
- 제목: "Ansible Registry Breach: Full Technical Details" · Shaul Rachmani, Michael Katchinskiy · 2026-12-29 (검색 인덱스 07:00 UTC)
- 원문 화면 캡처: 2026-12-30 06:07 KST (`sources_captures/raw/01_lava_article_20261230.png`) — 제목·부제·바이라인 크롭(`crops/lava_headline_01.png`, `crops/cover_lava.png`)
- 이 편이 쓴 내용:
  - 12월 7일 09:02~09:18 UTC(Galaxy 자체 Import 기록), 6개 컬렉션·14개 버전, 약 16분. `exfilpoc` 8버전 09:02~09:18, `exfilprobe` 1버전 09:09, `exfilprobe2` 2버전 09:11~09:12, `exfilprobe3` 1버전 09:13, `exfilprobe4` 1버전 09:14, `exfilprobe5` 1버전 09:15.
  - 공개 Import 로그 노출: **Galaxy API 토큰 31개, GitHub 사용자 토큰 62개, 운영 DB 비밀번호, AWS 액세스 키 쌍, GitHub OAuth 앱 클라이언트 시크릿, Django 시크릿 키, Redis 비밀번호, 관리자 4명 비밀번호 해시.**
  - 공격자 코드가 센 DB: **계정 38,215 · API 토큰 6,686 · 연동 GitHub 계정 20,432**. Galaxy 설정이 GitHub에 이메일 주소·조직 멤버십 읽기 권한을 요청했다고 서술.
  - 새 AWS 키 생성·다른 역할(assume role) 시도 **거부**.
  - 12월 26일 Lava 스캔이 첫 컬렉션 발견 → Red Hat Product Security 제보 → 같은 날 약 **16:25 UTC** Galaxy 오프라인(포럼에는 점검으로 안내). 12월 27일 Red Hat이 `galaxy_ng` 공개 저장소의 배포 설정에서 ansible-doc을 끔. 12월 28일 Ansible 커뮤니티가 침해 공식 확인, 자격증명 로테이션·전체 세션 무효화.
  - "Three things had to go wrong": ① ansible-doc이 업로드된 컬렉션의 파이썬 코드 실행 ② import worker가 운영 자격증명·격리 없이 실행 ③ Galaxy가 에러 출력을 공개 로그에 복사.
  - "The speed of the attacker's activity raises the possibility that AI tools were used" — **추정**.
  - "The logs exposed API tokens for 12 Galaxy administrators" (Supply Chain Impact 절) — 아래 3절 표기 차이 참고.
  - 권고: 12/7 이후 Galaxy 다운로드 감사, GitHub "Ansible Galaxy" OAuth 앱 해지, 게시용 Galaxy API 토큰 교체, 셀프호스티드 Galaxy NG·Private Automation Hub에 `run_ansible_doc = False`, import worker 자격증명 교체.

### ② StepSecurity — 검증 범위·노출 확인 (2026-12-28)
- URL: https://www.stepsecurity.io/blog/ansible-galaxy-compromise-what-we-verified-how-to-check-exposure
- 제목: "Ansible Galaxy Compromise: What We Verified Across 1,026 Collection Versions, and How to Check Your Exposure" · Venkata Gopi Yamparala · 2026-12-28
- 원문 화면 캡처: 2026-12-30 06:08 KST (`sources_captures/raw/02_stepsecurity_article_20261230.png`) — 제목 헤드라인 크롭(`crops/stepsec_headline_02.png`, `crops/cover_stepsec.png`)
- 이 편이 쓴 내용:
  - 공개 미러 기록: **09:11~09:22 UTC**(약 11분) 단일 네임스페이스에서 14회 업로드 — `exfilpoc`(8), `exfilprobe`, `exfilprobe2`(2), `exfilprobe3`, `exfilprobe4`, `exfilprobe5`. 네임스페이스는 6월부터 존재했고 평범한 컬렉션이 있었으며, 소유자가 직접 했는지 계정 탈취인지는 알 수 없다고 명시(이름 비공개).
  - 12월 7일~26일 게시 **1,026개 컬렉션 버전(318개 컬렉션)** 대조: 374개 git 태그 파일 일치, 652개 이전 버전과 비교(648개 통상 유지보수, 3개 보안연구 네임스페이스, 1개 `os_migrate.vmware_migration_kit 2.4.0` 출처 불명 압축 바이너리), 의존성·메타데이터 약 700건 변경 이상 없음, 인기 150개 컬렉션 두 미러 비교 487개 버전 바이트 일치, Harden-Runner 실행 이상 없음 → "사용자가 설치할 컬렉션의 악성 변경은 발견 못 함", "all-clear 아님".
  - 근본 원인 분석(Red Hat 공식 보고서 아님): import worker가 `ansible-doc`을 돌리며 doc fragment·filter/test 플러그인 파이썬을 import해 최상단 코드 실행. worker가 PostgreSQL 비밀번호·스토리지 접근·Kubernetes 서비스 계정 토큰 보유. 페이로드는 에러 출력에 결과를 쓰고 일부러 실패 → Galaxy가 import error log를 업로더에게 보여줌. **외부 서버·C2 도메인 없음 → "There is no network indicator to block."**
  - Red Hat 커밋: 12월 27일 19:24 UTC `ansible/galaxy_ng` `8dc9a6b` — `openshift/clowder/clowd-app.yaml`에 `run_ansible_doc = False` 한 줄. 이 파일은 console.redhat.com의 호스팅 Automation Hub 배포 설정이며 같은 importer를 씀 → 노출 가능성 시사, 실제 악용 여부는 Red Hat 미발표.
  - 셀프호스티드 `galaxy_ng`·Private Automation Hub: importer 설정(`/etc/galaxy-importer/galaxy-importer.cfg`)에 `run_ansible_doc = False`, 12/7 이후 import에서 doc fragment·filter plugin 컬렉션 점검, import worker 자격증명 교체.
  - 지표: doc fragment `pwnfrag.py`, 모듈 `pwn`, Import 로그 문자열 `pwnfrag-db9-done`, 악성 14개 버전의 SHA-256 표(원문 수록 — 본 README에는 옮기지 않음).
  - `ansible` PyPI 패키지(15.1.0·14.7.0, 12월 1일 업로드)는 영향 없음, `ansible-core`는 Galaxy로 빌드되지 않음. Ansible 15.2.0·community.general 14.2.0 릴리스 보류.
  - 타임라인: 12/7 09:11~09:22 업로드 → 12/7~26 1,026 버전 게시 → 12/26 16:25 Galaxy 오프라인 → 12/27 19:24 커밋 → 12/28 14:20 커뮤니티 공식 확인(자격증명 로테이션·전체 세션 무효화), 15:12 공개 보도.

### ③ GitHub — ansible/galaxy_ng 커밋 8dc9a6b
- URL: https://github.com/ansible/galaxy_ng/commit/8dc9a6bbf5febf8fc697b0b33d579ae2dc91f655
- 제목: "update importer cfg (#1080)" · drodowic · **2026-12-27 19:24:31 UTC** · 1 file changed, +1 −0 · Verified
- 변경: `openshift/clowder/clowd-app.yaml`
  ```diff
  @@ -45,6 +45,7 @@ objects:
         ANSIBLE_LOCAL_TMP = '/tmp/ansible'
         REQUIRE_V1_OR_GREATER = True
         CHECK_REQUIRED_TAGS = True
  +      run_ansible_doc = False
  ```
- 원문 화면 캡처: 2026-12-30 06:09 KST (`sources_captures/raw/03_github_commit_header_20261230.png` — 브라우저 CSS zoom 1.9배, `04_github_commit_diff_20261230.png` + 같은 시각 PDF `04_github_commit_8dc9a6b_20261230.pdf`). 슬라이드 6은 diff 크롭(`crops/commit_diff_04.png`) 사용, 표지 카드 3은 `crops/cover_commit.png`.
- 화면의 "authored 2 days ago"는 캡처 시점(12/30) 기준 상대 표시이며, 정확한 시각은 원문 메타데이터 기준 2026-12-27 19:24:31 UTC(= 12-28 04:24 KST) — 슬라이드·카드 라벨에는 UTC 기준을 표기.

---

## 2. 두 소스의 시각·집계 차이

| 항목 | Lava Security (12-29) | StepSecurity (12-28) |
| --- | --- | --- |
| 업로드 시각 | **09:02~09:18 UTC** (Galaxy 자체 Import 기록) | **09:11~09:22 UTC** (공개 미러 기록) |
| 기간 | 약 16분 | 약 11분 |
| 컬렉션·버전 | 6개 컬렉션 · 14개 버전 | 14개 업로드 · 같은 6개 컬렉션 |
| 노출 규모 | API 토큰 31 · GitHub 토큰 62 · 관리자 해시 4명 등 | 개별 토큰 수는 세지 않고 "GitHub OAuth 토큰·관리자 해시 조회" 확인 |

- 슬라이드 4·본문·README에는 Lava 시각(09:02~09:18 UTC)을 기본으로 표기하고, StepSecurity 공개 미러 기준(09:11~09:22 UTC, 약 11분)을 함께 적어 차이를 명시했습니다.
- Lava 문서 안에서도 표현이 하나 갈립니다: 총계 문단은 "31 Galaxy API tokens ... password hashes for four administrators", 'Supply Chain Impact' 절은 "The logs exposed API tokens for 12 Galaxy administrators". 31개 토큰·관리자 해시 4명과 함께 적고, "관리자 계정에 딸린 API 토큰이 12개"라는 뜻으로 읽히는 서술임을 README/sources에 남겼습니다(원문만으로 확정 불가).

---

## 3. 미확인·주의 표기 (슬라이드 6·README·Threads 반영)

- Red Hat의 **공식 근본 원인 보고서는 아직 없음** — 원인 분석은 Lava·StepSecurity의 공개 증거 기반 재구성.
- **Red Hat Hosted Automation Hub(console.redhat.com) 실제 악용 여부 미확인.**
- 업로드에 쓰인 **네임스페이스 소유자가 공격자인지 탈취된 계정인지 미확인**(네임스페이스 이름 비공개).
- **Lava의 "AI 도구 활용 가능성"은 추정**이며 확정 사실이 아님.
- 공격자가 확보한 자격증명으로 무엇을 더 했는지 미확인.
- StepSecurity 점검은 공개 미러가 보존한 범위(12/7~26, 미러 마지막 갱신 12/26 12:49 UTC)까지만 다룸 — 복구 못 한 치환 아카이브 9개, 레거시 롤 메타데이터 등은 미확인으로 명시.

## 4. 캡처·저작권 메모

- 표지·슬라이드 6에 쓴 것은 공개 블로그 제목/바이라인 블록과 GitHub 공개 커밋 diff뿐입니다. 기사 본문·보도사진·인물 사진은 사용하지 않았습니다.
- 커밋 diff 캡처에는 자격증명·개인정보가 없습니다(설정 한 줄 추가). Lava/StepSecurity 원문에 실린 자격증명·개인정보 크롭은 사용하지 않았습니다.
- 표지 배경은 자체 제작한 어두운 그리드 그라데이션(코드 생성)이며 AI 생성 이미지가 아닙니다.
- 슬라이드 3·5의 패널 모션은 자체 코드 애니메이션(OpenCV/Pillow)입니다.

## 5. BGM 추천 (무음 MP4 3개 — 인스타 앱에서 수동 삽입)

1. **dark investigative news pulse** 계열 — 낮은 서브 베이스와 느린 펄스, 표지·타임라인에 어울림
2. **minimal tech ticking / clean cyber ambient** 계열 — 잔잔한 클릭·패드, 흐름 설명 슬라이드에 어울림
(원본 대비 15~25% 낮춰 삽입)
