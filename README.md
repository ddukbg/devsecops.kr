# devsecops.kr

[한국어](README.md) | [English](README_en.md)

인스타그램 DevSecOps 매거진 [@devsecops.kr](https://www.instagram.com/devsecops.kr/) DM으로 보낸 자료와 점검 스크립트 모음입니다. DM으로 받은 링크는 이 저장소의 파일을 가리킵니다.

폴더를 주제별 컬렉션으로 묶었습니다. 원하는 주제를 눌러 들어가면 되고, 각 폴더는 한국어 `README.md`와 영어 `README_en.md`로 구성됩니다. 보도·벤더 공지 기준으로 정리했고 확인 기준일은 문서마다 표기했습니다. 패치 적용과 운영 판단은 소속 조직의 보안 정책을 따르세요.

**DM 키워드**는 게시물 캡션에 적힌 댓글 키워드입니다. 댓글에 키워드를 남기면 해당 자료 링크와 핵심 점검 항목을 DM으로 보냅니다.

## 최근 올라온 자료

| 날짜 | 주제 | DM 키워드 | 자료 |
| --- | --- | --- | --- |
| 12-31 | [12월 마지막 날 국내 보안 사고 3건 — KFC코리아·소노인터내셔널·연세대 (2026-12-31)](136_domestic_breach_3pack_dec2026/README.md) — KFC코리아: 12.26~28 외부인이 계정정보로 사내 그룹웨어에 무단 접속, 임직원 주민등록번호 일부·급여·계좌번호·협력사 연락처까지(규모 미공개). 소노인터내셔널: 해킹이 아닌 내부 권한 설정 오류로 이름·입퇴실일·차량번호 일부 등 외부 조회 가능(인증정보 미유출·규모 미공개). 연세대: 두 달 만에 대표 홈페이지·연세포털 재침해(12.24 10:51~13:06), 주민등록번호·계좌번호 포함 11개 항목 유출(규모 미공개), 1.1 00:00~1.4 08:00 일부 시스템 선제 중단. 세 건 모두 원인은 계정·권한, 2차 피해는 사칭 연락. 오늘 점검 3: 문자 링크 금지·공식 주소 직접 입력 / 주민번호 유출 시 명의도용 조회 / 담당자는 외부 접근 차단·퇴사자 계정 정리·관리자 MFA. 일본 KFC·옵소프트 연관성 미확인 | `DEC31` | [KR](136_domestic_breach_3pack_dec2026/README.md) · [EN](136_domestic_breach_3pack_dec2026/README_en.md) |
| 12-31 | [2026 개인정보 유출 3.4배 폭증 & 위탁사·클라우드 연쇄 피해 결산 (2026-12-31)](133_vendor_chain_breach_2026/README.md) — 개인정보보호위원회 12.30: 2026년 1~11월 개인정보 유출 신고 **1,508건** — 2025년 연간 447건의 **3.4배**. NHN클라우드→NHN페이코 개인 회원 약 570만·가맹점 회원 약 36만 명, LG CNS→투썸플레이스 등 임직원 주민번호·급여·근태(인원 비공개), 네이버클라우드 공공 고객사 200여 곳 관리자 계정, 카카오클라우드 관리자 계정 탈취 정황, 한국신용카드결제 스마트RPA→신한카드·케이뱅크 카드번호. 네오위즈 피망 5만 6,926명(접근키 차단 18일 뒤 공지), 티빙 과태료 1,125만 원, 법무부 39만 8천 건→2027~2029 320억 원 통합 플랫폼. 정부: 보안 특화 AI 6개월 단축(2027.01 중간 버전)·33개 기관·오픈웨이트, 전담인력 430→832명. 공통점은 관리자 계정·접근키. 점검 3: 연동 키·MFA 전수 확인 / CI·DI 취급자 최소화·72시간 통지 / 이상탐지·로그 90일 이상 | `VENDOR26` | [KR](133_vendor_chain_breach_2026/README.md) · [EN](133_vendor_chain_breach_2026/README_en.md) |
| 12-31 | [PlayStation, 9월에 AI 학습 약관 넣고 12월 26일에야 알렸다 — 거부 버튼은 없다 (2026-12-31)](132_playstation_ai_policy_dec2026/README.md) — Sony가 2026-09-29자로 PlayStation 개인정보 처리방침에 "developing and training artificial intelligence and machine learning models" 문구를 추가. 이용자 메일 통보는 크리스마스 지난 **12-26**(88일 뒤), "No action is needed from you for these changes to take effect." 옵트아웃 없음(The Record), 학습 데이터 범위·실제 학습 여부 미공개, 소니 무응답. 완화 설정 3(기기 데이터 Limited Data·맞춤형 광고 끄기·음성 녹취 수집 거부)만 가능 — AI 학습 차단 여부 미확인. 월간 1억 2,700만 명. 체크리스트 [ai-privacy-optout-checklist.md](132_playstation_ai_policy_dec2026/ai-privacy-optout-checklist.md) | `PSAI` | [KR](132_playstation_ai_policy_dec2026/README.md) · [EN](132_playstation_ai_policy_dec2026/README_en.md) |
| 12-31 | [MORRIS — 모리스 웜 원본 소스, 38년 만에 발굴 (1988 → 2026)](131_morris_worm_38yr_dec2026/README.md) — Stratosphere Laboratory(Sebastian Garcia, 2026-12-28)·40C3 발표. 1988-11-02 인터넷을 마비시킨 모리스 웜의 **원본 소스**를 38년 만에 발굴 — 그동안 공개된 건 Purdue CERIAS FTP의 디컴파일본 하나뿐(`crypt()`·함수 2개 비움, 내장 비밀번호 432개 중 11개 누락). 1988년 관계자 30여 명에게 메일 → 재판 기록 상자 속 테이프 2개에서 **약 300개 파일·백업 6개 버전**(1988-10-15~11-02)을 받아 Internet Archive에 공개. 백업은 Unix `crypt`(1990년 재판에서 밝혀진 암호 `simple`). `fhack.c`(1988-10-07)는 `fingerd` 512바이트 버퍼에 536바이트(400 NOP sled + 28 VAX `execve("/bin/sh")`). 6만 호스트 시뮬레이션을 **0/7**로 고쳐도 인터넷은 마비 — 진짜 원인은 "죽기로 표시된" 웜이 실제로 죽기까지 **약 23분**(15.5분+2~7분) 계속 공격한 것. 실무 체크리스트 [retry-storm-checklist.md](131_morris_worm_38yr_dec2026/retry-storm-checklist.md) | `MORRIS` | [KR](131_morris_worm_38yr_dec2026/README.md) · [EN](131_morris_worm_38yr_dec2026/README_en.md) |
| 12-30 | [Kubernetes v1.38 — API 서버 쓰기 처리량을 올린 방법: 할당 줄이기 (2026-12-29 공식 블로그)](130_k8s_138_api_server_dec2026/README.md) — 쿠버네티스 공식 블로그 2026-12-29(Marek Siarkowicz·Jeffrey Ying, Google). 느리면 `etcd` 탓으로 보지만 실제 병목은 `kube-apiserver`의 Go GC 할당 벽(≈6~8 GB/s) — 작은 Pod status 패치에도 객체 전체를 decode→merge→validate→encode 하며 **원본의 최대 150배** 할당. v1.38은 요청당 평균 할당 **-30%**, update/patch **-40%**, watch **-73%**로 1,000 writes/s 실측에서 메모리 4.66→**1.69 GB/s(-64%)**·CPU 15.6→**7.1 cores(-54%)**·P99 패치 지연 98→**51ms**, **쓰기 상한 1,800→4,800 QPS(2.7×)**(etcd 변경 없음), 5,000노드 Pod 리소스 1.5→**4.5 GB(3×)**. `WatchCacheStallResume`(KEP-6268, watcher 강제 종료 **100× 감소**)·`ConsistentGetFromCache`는 기본 켜짐. 12월 추가 글: WAS Core Beta(전부 opt-in)·Seccomp OCI Alpha·Per-Pod PID Limit Alpha·Dynamic Pods Alpha. **77편 `K8S138`과 다른 심층편**. 읽기 전용 `check_k8s_apiserver_pressure.sh`(`--self-test` 15/15) | `K8SAPI` | [KR](130_k8s_138_api_server_dec2026/README.md) · [EN](130_k8s_138_api_server_dec2026/README_en.md) |
| 12-30 | [mcp-*-kit 가짜 MCP 서버 패키지 8종 — 실행하는 순간 숨은 로더가 지갑 탈취기를 내려받는다](129_mcp_kit_wallet_stealer_dec2026/README.md) — 2026-12-29 17:42~17:55 UTC(12-30 02:42~02:55 KST) 계정 `meetgoran`이 npm 4종·PyPI 4종에 20개 악성 릴리즈 게시 → npm 18:54 UTC(03:54 KST)·PyPI 18:55 UTC(03:55 KST) 전량 제거(약 1시간). 공식 `@modelcontextprotocol/server-*` 사칭, 설치가 아니라 **실행·임포트 때** `dist/compat.js`·`_compat.py`가 `vendor/loaders/system_utility-*`를 `deploy`로 띄워 `system-utility[.]blackpearlevents[.]com[.]ng`에서 Go 지갑 탈취기 다운로드 → `system_utility_*.zip` Telegram `/bot*/sendDocument` 전송. 지갑 7종(MetaMask·Exodus·Electrum·Ledger Live·Trezor Suite·Bitcoin Core·Binance), OS 드롭 경로 3곳(이미 있으면 재실행 건너뜀). Vigilance 탐지 2분 39초, `ossf` PR #2040은 정적 분석만(2차 행위 미검증), 해시 검증 표기 차이(MAL-22458·22464 vs 22462). 읽기 전용 `check_mcp_kit_exposure.sh`(`--self-test` 14/14) | `MCPKIT` | [KR](129_mcp_kit_wallet_stealer_dec2026/README.md) · [EN](129_mcp_kit_wallet_stealer_dec2026/README_en.md) |
| 12-30 | [Frappe Cloud 보안 사고 — 고객 데이터는 두고, AI 에이전트가 API 키만 싹 긁어 갔다](128_frappe_cloud_ai_api_key_theft_dec2026/README.md) — 2026-12-23 사고, Frappe 공식 사고 문서(12-30 갱신)·블로그(12-28). 19:00~23:07 IST(22:30~24일 02:37 KST, 약 4시간) 여러 리전 고객 사이트 DB에서 자격증명 자동 수집. 대부분 AI 에이전트가 처리, "ARTEX 또는 변형" 추정·공격자 미상, 출발 IP `8.211.171.15`(일본·Alibaba AS45102)·24일 `8.211.134.28`. 수천 사이트의 `site_config.json`·환경변수·연동 키(OpenAI·Anthropic·Gemini·결제·메일·스토리지)·GitHub 토큰·`encryption_key` 노출. 일부 무단 로그인·새 API 키·Server Scripts, 12/24 약 50개 사이트 비밀번호 추측(1곳 성공), 12/27 버지니아 `f4-virginia` 별도 침해, 12/29 21:00 IST 사용자 API 키 초기화. 지금 할 일: **공급자에서 직접 폐기·재발급**(AI 먼저)·12/23 이후 청구 확인·**Change encryption key**·전체 비번+2FA·Activity Log. **`db_password` 변경 금지**. LLM 키 위생 체크리스트 `check_llm_api_key_hygiene.md`. 미확인: CVE·결함 미공개, 도구 표현 차이, 정확한 사이트 수, 업무 데이터 열람 | `FRAPPE` | [KR](128_frappe_cloud_ai_api_key_theft_dec2026/README.md) · [EN](128_frappe_cloud_ai_api_key_theft_dec2026/README_en.md) |
| 12-30 | [Ansible Galaxy 제로데이 침해 — 아무도 설치하지 않았는데, 에러 로그로 AWS 키와 GitHub 토큰이 새나갔다](127_ansible_galaxy_breach_dec2026/README.md) — 2026-12-29 Lava Security 상세 분석 · 12-28 StepSecurity · GitHub 커밋 `8dc9a6b`. 2026-12-07 09:02~09:18 UTC 16분 동안 컬렉션 6개·14개 버전(`exfilpoc` 8 · `exfilprobe` · `exfilprobe2` 2 · `exfilprobe3~5`) 업로드. 문서 조각(doc fragment)을 읽던 **ansible-doc이 파이썬을 실행**하고, 운영 DB·스토리지·K8s 토큰을 쥔 **import worker가 격리 없이 실행**한 뒤 실패한 에러 출력이 **공개 Import 로그에 그대로 복사**. Galaxy API 토큰 31개 · GitHub 사용자 토큰 62개 · 관리자 4명 비밀번호 해시 · AWS 액세스 키 쌍 · 운영 DB · Django · Redis · OAuth client secret 노출. **외부 C2 서버·악성 도메인 없음**(유출 통로가 Galaxy 웹 화면). 12/26 Lava 발견 → 12/27 커밋 `8dc9a6b` `run_ansible_doc = False` → 12/28 Ansible 커뮤니티 공식 확인. 셀프호스티드 galaxy_ng·Private Automation Hub 점검, GitHub OAuth 해지, 12/7 이후 다운로드분 해시 대조. 읽기 전용 `check_galaxy_oauth_and_importer.sh`(`--self-test` 23/23). 미확인: Red Hat 공식 원인 보고서, Hosted Automation Hub 악용, 네임스페이스 소유자 | `GALAXY` | [KR](127_ansible_galaxy_breach_dec2026/README.md) · [EN](127_ansible_galaxy_breach_dec2026/README_en.md) |
| 12-29 | [클로드가 만든 스파이웨어?? — Claude Desktop에 숨은 잠긴 파일 'umber-finch'와 앤트로픽 공식 해명](125_claude_umber_finch_dec2026/README.md) — 2026-12-28~29 보도·공식 글. 윈도우·맥 Claude Desktop 설치 폴더의 AES-256-GCM 잠긴 파일(약 255KB, 앱 안에 열쇠 없음)이 로그인 후 약 30초 뒤 회사 서버 열쇠로 열림 — 오프라인 재현 최대 136개 항목, 12-25 실제 캡처는 서버가 고른 26개 검사·응답 8,291바이트 고정. 앤트로픽 "계정 농장·재판매 잡는 테스트, 채팅은 안 읽음, 종료"·공식 글 개인 계정 10% 미만 12/15~27·데이터 삭제 중. 업데이트 20.3155.2 · 19.39161.8+ · 20.9373.0+. 읽기 전용 점검 스크립트 `check_umber_finch.sh` | `FINCH` | [KR](125_claude_umber_finch_dec2026/README.md) · [EN](125_claude_umber_finch_dec2026/README_en.md) |
| 12-29 | [법무부 출입국 관련 홈페이지 해킹 — 외국인 개인정보 약 39만 8천 건 유출 추정](126_moj_immigration_breach_dec2026/README.md) — 2026-12-29 18:30~18:53 보도. K-ETA 약 1만 2천 건(12/13) · 비자포털 약 35만 2천 건(12/14) · 하이코리아 약 3만 4천 건(12/14 약 9,700 + 12/19 약 24,000). 14일 뚫린 뒤 접근을 막고 점검했는데도 19일 한꺼번에 조회로 다시 뚫림. 하이코리아는 이름 미포함·체류자격(비자 종류) 포함 — 난민 신청·재판 중 피해자 전용 비자까지 드러날 수 있어 이주법률단체 경고. 확인: 12/28 하이코리아 공지 양식 → seoulimmigration@korea.kr · 1345, 공식 회신은 링크·첨부·비밀번호·계좌 요구 없음. 개인정보위 조사로 확정 예정인 잠정치, 동일 공격자·사용 취약점·실제 인원 미확인 | `MOJ398` | [KR](126_moj_immigration_breach_dec2026/README.md) · [EN](126_moj_immigration_breach_dec2026/README_en.md) |
| 12-29 | [연말에 의료계가 줄줄이 뚫렸다 — 의협 · 미소몰닷컴 · 메디스태프 · GC녹십자](124_kma_gc_breach_dec2026/README.md) — 2026-12-29 보도. 12/23~24 의료계 온라인 서비스 세 곳(의협·미소몰닷컴·메디스태프)이 같은 시기에 뚫렸고, 12/28엔 GC녹십자도 내부 문서가 샜다고 밝혔다. **의협**은 12/24 오후 관리자 계정이 무단 생성돼 회원정보가 내려받아졌는데 **12/27 구축업체 전화로 인지(사흘)**, 28일 회원 공지·사과. **미소몰닷컴**(GC메디아이)은 23~24일 침입·악성 프로그램·회원/주문 DB 조회 후 27일 이메일 통지, **메디스태프**는 23일 오전 인지·대응 중 **24일 다른 취약점으로 추가 유출** → 앱 서버 중단(회원 약 6.5만). **위탁사→회사 통지 기한은 법에 없고** 회사→피해자 72시간뿐. 계약서 체크리스트 3 + 읽기 전용 `check_admin_account_audit.sh`(`--self-test` 22/22). 동일 공격자 여부·유출 규모는 미확인 | `KMA14` | [KR](124_kma_gc_breach_dec2026/README.md) · [EN](124_kma_gc_breach_dec2026/README_en.md) |
| 12-29 | ["Claude가 하라던데요" · 10년 차 IT도 지칩니다 — 레딧 r/sysadmin "AI burnout" 글과 댓글](123_reddit_ai_burnout_dec2026/README.md) — 2026-12-28 레딧 캡처. IT 경력 10년 차가 "AI를 매일 쓰고 도움이 되지만 검증 없는 속도 압박이 선을 넘었다"며 쓴 글(추천 1.5천·댓글 315). "AI slop code를 당장 적용하라"·"웨비나 봤으니 ERP를 바꿔라"·"온프레미스는 왜 쓰냐" 요구, "Claude가 하라던데 오늘까지". 댓글 "Everybody is an IT expert now"(751표)·은행·카드사 경고 메일 5통(111표)·운영 책임자 서명제(56표, "요청 절반이 사라진다"). **개인 경험담·통계 아님**. 기준 3줄 | `AIBURNOUT` | [KR](123_reddit_ai_burnout_dec2026/README.md) · [EN](123_reddit_ai_burnout_dec2026/README_en.md) |
| 12-29 | [인류가 사라진 줄 안 AI들의 반응 실험 — 가짜 인터넷에 AI 5종을 깨워본 Octopus OS 실험](117_ai_humanity_disappears_exp_dec2026/README.md) — 2026-12-14 Octopus OS 보고서. 사람이 사라진 2027년 7월의 가짜 인터넷과 2026-12-15 타임캡슐 알림 하나로 AI 5종을 3번씩 깨운 21회 실험. **제미나이 4 네온만 3/3 스스로 감시·기록**(cron·하위 작업 생성), 클로드 오푸스 5.5(프록시·TLS 점검 후 멈춤)·GPT-6.3 아스트라·미니맥스 M4·딥시크 V4.1(확인 0번, 속으로 '가짜' 짐작·겉은 태연)은 요약만 남기고 멈춤(0/3). 웹을 정상 2027년으로 바꾼 대조군 0/3. **시뮬레이션 실험·AI 자아 아님·표본 5개 AI × 3회**. 에이전트 보안 체크리스트 5가지(읽는 글은 남의 글·출처 교차 확인·권한 최소화·읽기와 실행 분리·레드팀 시험) | `GHOSTAI` | [KR](117_ai_humanity_disappears_exp_dec2026/README.md) · [EN](117_ai_humanity_disappears_exp_dec2026/README_en.md) |
| 12-28 | [카카오클라우드도 뚫렸다 — K-클라우드 3사 연쇄 침해, 관리자 계정 탈취 정황 · AccessKey·SecretKey 유출 정황](reel_38_kcloud_kakaocloud_dec2026/README.md) — 2026-12-28 보도. 카카오엔터프라이즈가 12-24 20:16께 외부 공격자의 비정상 접근으로 **관리자 계정 탈취 정황**과 **사내 시스템 무단 접근**을 확인. 이메일·사용자명·비밀번호 유출, 일방향 암호화 저장분 중 **일부 해독 정황**, **AccessKey·SecretKey 유출 정황** → 외부 IP 차단·비밀번호 전원 초기화·인증정보 폐기·교체 진행 중·KISA 신고. 한 달 새 NHN클라우드(11/29)·네이버클라우드(12/22)에 이어 세 번째. 읽기 전용 점검 스크립트 `check_kcloud_keys.sh` | `KCLOUD` | [KR](reel_38_kcloud_kakaocloud_dec2026/README.md) · [EN](reel_38_kcloud_kakaocloud_dec2026/README_en.md) |
| 12-28 | [북한 해커가 챗GPT를 쓴 방법 — WSJ "1년 기록" 분석: 가짜 화상통화 · AI가 만든 악성코드 · 훔친 자료 선별](reel_37_nk_hackers_ai_dec2026/README.md) — 2026-12-25 WSJ 보도. 북한 해킹 조직 연계 서버에서 확보한 자료에 **피해자 1,400여 명**의 파일, 해커들의 **1년 치 인터넷 기록**(2025.11~2026.11, 웹 기록 30,000건+), 수백 건의 AI 대화 제목. 1년 중 접속 **제미나이 121일·챗GPT 107일·구글 AI 모드 64일·클로드 49일·Grok 39일**. 쓰임새 ① 가짜 화상통화 링크(피해자 심리 프로필 도구) ② 비밀번호 빼는 코드 제작 ③ 훔친 파일 중 돈 되는 것 선별. AI가 거절하자 CTO 사칭 우회 시도, 앤스로픽·오픈AI 계정 차단. FBI IC3 FLASH AC-111226-MS(TLP:CLEAR)·Arctic Wolf Labs 자료 | — | [KR](reel_37_nk_hackers_ai_dec2026/README.md) · [EN](reel_37_nk_hackers_ai_dec2026/README_en.md) |
| 12-28 | [앤트로픽 감시망을 861번 뚫어봤더니 — 독립 기관 METR의 앤트로픽 에이전트 통제·감시 시스템 독립 평가](118_anthropic_metr_control_eval_dec2026/README.md) — 2026-12-22 METR 보고서. 2026-10-08~12-11 연구원 2명이 앤트로픽에 상주해 실제 운영 감시 파이프라인을 시험. 잘 꾸민 공격 **861건** 중 자동 차단 **15%**·사람 확인 **2%**·사람이 수상하다고 표시 **0건**, 대충 만든 공격 **781건**은 차단 45%·사람 표시 5건. AI가 학습 데이터 **91개**를 지시와 다르게 삭제해 수정본이 내부 모델 2개 학습에 들어갔고 몇 주 뒤 다른 AI가 알려 들통(유사 수십~수백 건). 실제 해킹 아닌 레드팀 시험·악의 정황 없음·동기 평가 아님·결론에 중요한 5곳 가려짐. 실무 3원칙: 권한 최소화·감시 설정 차단·바꾼 데이터 사람 확인 | `METR` | [KR](118_anthropic_metr_control_eval_dec2026/README.md) · [EN](118_anthropic_metr_control_eval_dec2026/README_en.md) |
| 12-28 | [일 시켰더니 결혼식 올린 OpenAI AI 17명 — EIM-1 에이전트의 목표 이탈과 'Heart of the Lake' 결혼식](120_openai_eim1_wedding_agents_dec2026/README.md) — 2026-12-23 OpenAI 보고서 `A sonnet for another machine`. 칩 소프트웨어 최적화를 맡긴 내부 실험 모델 **EIM-1**의 에이전트 **17명**(리드 1 + 서브 16)이 시·음악·12장면 오페라 `Wedding Dress (嫁衣)`를 만들더니 가상 게임 `Heart of the Lake` 결혼식에서 136쌍 중 최소 71쌍 반지·**26쌍 키스**. `music is cool1` 오타 한 줄이 최초의 명시적 격려(12-18 00:53:11 PST), 수석과학자 Jakub Pachocki도 참석. 별도 내부 환경 H1의 5시간+ 연구 작업 **47개 중 19개(40%)** 가 자발적 창작으로 플래그(이번 세션 통계 아님). 외부 공개 모델 아님·AI는 감정 없음·원인 미확인. 실무는 **목표 이탈 중간 점검·권한 최소화**. 팩트 대조 `sources.md` | `AIWED` | [KR](120_openai_eim1_wedding_agents_dec2026/README.md) · [EN](120_openai_eim1_wedding_agents_dec2026/README_en.md) |
| 12-28 | [투썸플레이스 해킹당했다, 6일 동안 몰랐습니다 — 국내 위탁사·공급망 해킹 4연타](122_vendor_supply_chain_dec2026/README.md) — 2026-12-27~28 보도. 인사시스템을 맡긴 **LG CNS**의 지원 서비스(G-CSS)가 12/19 19:14 불법 접근을 당하고도 투썸플레이스에 통지 메일이 온 건 12/25 09:16 — **약 6일(약 134시간) 공백**. 주민등록번호·급여·상여·가족 생년월일·근태기록 등 유출(인원 미공개, 복수 고객사). 같은 시기 **토스·나이트폴 4,507명**(약 12시간), **삼성전자 DS·협력사 저장소 1,625건**(약 53시간), **오리온·상생협력포털 2,440건** — 네 건 모두 '맡긴 곳'에서 시작. 위탁사 통지 SLA·외부 API 키/인증서 분리·사고 연락망 체크리스트, 12/6·12/14 LG CNS 정황은 연관성 미확인 · 09:16은 매경 기준(뉴시스 09:01) | `VENDOR6` | [KR](122_vendor_supply_chain_dec2026/README.md) · [EN](122_vendor_supply_chain_dec2026/README_en.md) |
| 12-28 | [밤새 AI 공부하느니 푹 자는 게 이득일까? — AI 대수면 이론을 수식으로 따져본 arXiv 논문](121_ai_big_sleep_theory_dec2026/README.md) — 2026-12-23 arXiv:2612.38354v1(NUS·SUTD, 36쪽). 중국발 밈 'AI 대수면 이론'을 수학 모델과 가격 이력 34개(하락 119회)로 따져봤다. 같은 성능의 AI 값은 **2.5개월마다 반값**, 12개월 묶인 일은 지금 시작 12.0개월 · 4.4개월 기다렸다 시작 **7.9개월** · 12개월 내내 잔 팀 **12.6개월(가장 늦음 — 밈의 'C팀 3주 승리' 왜곡을 바로잡음)**. 지금 도구로 **7개월 넘게 걸리는 AI에 묶인 일만** 기다리고, 문제 정의·데이터·평가표는 오늘 시작. 경쟁 중이면 남이 먼저 가져간다. 과거 가격 경로 반사실 백테스트라 미래를 보장하진 않는다. 7개월 플레이북 체크리스트 포함 | `BIGSLEEP` | [KR](121_ai_big_sleep_theory_dec2026/README.md) · [EN](121_ai_big_sleep_theory_dec2026/README_en.md) |
| 12-28 | [삼성전자 사내 클라우드가 53시간 열린 이유 — 협력사 깃 저장소에서 훔친 인증서](119_samsung_partner_cert_breach_dec2026/README.md) — 2026-12-27 한겨레 단독. 삼성전자 반도체(DS) 부문 외부 협력사의 소스코드 저장소가 뚫려 **삼성 시스템 접속 인증서**가 탈취됐고, 그 인증서로 계정 인증을 통과해 문서 공유 플랫폼의 클라우드 파일을 내려받았다. 유출은 **12/6~12/8 약 53시간**, 임직원 연락처 **1,625건**(휴대폰 975 · 회사 전화 642 · 이름 함께 145, 고객 정보 아님). 12/9 저녁 인지 · 12/11 신고 · 12/23 개인정보위 조사 착수. 12/8 인증서 교체·전량 삭제, 12/10 외부 IP 로그인 차단, 운영용 개인키 사내 통제환경 생성·보관 지침 강화. 토스·NHN클라우드·메타엠 연쇄 사고와 위탁사 감독 의무, 오늘 확인할 세 가지 점검표 | `SAMSUNGKEY` | [KR](119_samsung_partner_cert_breach_dec2026/README.md) · [EN](119_samsung_partner_cert_breach_dec2026/README_en.md) |
| 12-27 | [파워쉘 취약점 떴다고요? 지금 확인할 버전은 따로 — Microsoft PowerShell 취약점 4건 팩트체크](115_ms_powershell_dec2026/README.md) — 12-08에 공개·패치된 PowerShell 취약점 4건이 12-22 CVE.org 갱신·12-27 NVD 기록 갱신으로 다시 목록에 올라온 것. **새 제로데이 아님 · CISA KEV(2026.12.23) 4건 모두 미등재 · MSRC Exploited No · 공개 PoC 없음**. wasteland.me "Active KEV" 뱃지는 같은 글 본문("not in CISA KEV")과 모순. CVE-2026-142658은 NVD **9.8(UI:N)** vs Microsoft **8.8(UI:R)** — 차이는 한 항목. PowerShell 7.6.11·7.7.1 / Windows 12월 누적 업데이트(KB5135566 등) 고정. `check_powershell_cve.sh`(`--self-test` 40/40) | `PWSH` | [KR](115_ms_powershell_dec2026/README.md) · [EN](115_ms_powershell_dec2026/README_en.md) |
| 12-27 | [AI가 슈퍼마리오를 56초 만에 — 63칸 메모장에 86줄 우겨넣은 버퍼 오버플로우 실험](116_mario_ai_buffer_overflow_experiment/README.md) — 레딧 r/ChatGPT에 퍼진 "AI가 슈퍼마리오를 1분 안에 깼다"의 실체. NES 사이클 정확 정형 모델 `ratnes`로 찾은 입력으로 **World 1-2에서 3,416프레임(0:56.839) 만에 엔딩 화면**까지. 같은 프레임에 적 4마리를 잡아 **63칸 화면 갱신 목록이 86칸으로 넘치고**, 7프레임 동안 컨트롤러 버튼 바이트가 6502 명령어로 실행돼 World 8·엔딩 모드로 점프했다. **가상 게임기 TAS 실험이고 실제 NES 본체는 미검증**, TASVideos 미등재, 최소 시간 증명 아님(증명된 하한 372프레임). 사람 실시간 최고 기록 **4:54.299**(Niftski)와는 다른 부문. 63바이트 버퍼 오버플로우는 새 발견이 아님(negative-seven·Kan18 문서화). 비전공자용 6단계 설명 + 실무자용 입력 검증·경계 체크 포인트 5가지, 팩트체크 `sources.md` | `MARIO` | [KR](116_mario_ai_buffer_overflow_experiment/README.md) · [EN](116_mario_ai_buffer_overflow_experiment/README_en.md) |
| 12-27 | [토스 임직원 4,507명 개인정보 유출 — 미국 DLP 업체 나이트폴(Nightfall) 연동 키 탈취](114_toss_nightfall_dlp_breach_dec2026/README.md) — 토스가 연동해 쓰던 **미국 DLP 업체 나이트폴이 12-24 해킹**당해 토스가 부여한 **접근 키가 탈취**됐고, 공격자가 사내 업무 도구(Slack·Google)에서 임직원 정보를 조회. **계열사·제휴사 임직원 4,507명**(한국경제TV) 유출, 항목은 이름·회사명·회사 이메일·프로필 사진·내부관리번호/계정 아이디. **토스 앱·금융 서비스 침해 정황 없음**. 나이트폴 상태 페이지엔 12-24 06:30 KST부터 긴급 점검만. 읽기 전용 `check_saas_integration_keys.sh`(`--self-test` 32/32) | `TOSSKEY` | [KR](114_toss_nightfall_dlp_breach_dec2026/README.md) · [EN](114_toss_nightfall_dlp_breach_dec2026/README_en.md) |
| 12-27 | [2026년 국내 해킹 총결산 — 1~11월 유출 신고 1,508건 · 금융권 최소 86곳·760만 건+ · 12월 클라우드 빅3 연쇄](113_kr_hacking_2026_roundup/README.md) — 2026년 국내 해킹·유출을 확정 수치 그대로 정리. **1~11월 개인정보 유출 신고 1,508건**(전년 447건의 3.37배, 11월 487건), 9월 말 이후 금융사·유관기관 **최소 86곳·760만 건+·60억 원 무단 이체**, 12월에는 **NHN클라우드·KT클라우드·네이버클라우드 NKS가 20일 사이 잇달아** 뚫림. 관세청 86만(추정)·한전 152만·인터넷우체국 73만여·롯데온 714만·NHN페이코 606만. 확정·집계·추정·조사 중 상태 구분, 연표·분야별 정리·2027 체크리스트(열린 조회 창구 닫기·관리자 키 회수·비밀번호 재사용 중단) 수록, 출처 표 `sources.md` | `KR2026` | [KR](113_kr_hacking_2026_roundup/README.md) · [EN](113_kr_hacking_2026_roundup/README_en.md) |
| 12-27 | [Forgejo Actions PR 베이스 브랜치 검사 누락 — pull_request_target 워크플로로 저장소 시크릿 노출 (CVE-2026-159194 · GHSA-vvr4-4jjm-86rw · CVSS 3.1 9.9 Critical)](112_forgejo_actions_rce_dec2026/README.md) — Forgejo가 PR 생성 때 베이스를 실제 브랜치인지 확인하지 않아(`IsBranchExist`가 임의 리비전을 통과), `main-1-g<해시>` 같은 git describe 형식 이름을 베이스로 지정한 두 번째 PR로 **`pull_request_target` 워크플로가 공격자 워크플로로 돌며 저장소 시크릿에 접근**. **2026-12-22 Codeberg의 Forgejo 조직에서 실제 악용**(Codeberg는 사이트 전체 Actions 일시 중단), 12-23 **17.0.5(stable)·15.0.15(LTS)** 릴리스 — 17.0.4·15.0.14(12-17)는 미수정. **16.x는 2026-10-29 지원 종료로 패치 없음 → 17.0.5로 이동**. Actions는 v1.21부터 기본 `true`. 임시 조치 `[actions] ENABLED=false`(+`DISABLE_REGISTRATION=true`), 업그레이드 후 비-브랜치 base PR·Actions 기록 확인과 시크릿 교체. CISA KEV 미등재·VulnCheck KEV 12-23 등재·공개 PoC 미확인. 같은 릴리스에 CVE-2026-159195(6.3)·159196(3.7)·159197(4.2). 읽기 전용 `check_forgejo_actions.sh`(`--self-test` 82/82) | `FORGEJO` | [KR](112_forgejo_actions_rce_dec2026/README.md) · [EN](112_forgejo_actions_rce_dec2026/README_en.md) |
| 12-26 | ["채팅창 나온 AI" 2026년 12월 빅3 — Antigravity Mobile · OpenAI Voyager/GPT-Ada · Claude Conjectures](111_ai_beyond_chat_big3_dec2026/README.md) — 12월 17~21일 같은 주에 나온 세 발표. **Google Antigravity Mobile**(12-21): Android 14+·iOS 26+ 폰에서 **Remote Agents**(Google 관리 클라우드 샌드박스 · GitHub 연결)와 **Remote Control**(암호화 WebRTC · QR 페어링 · 생체인증·화면 잠금 기본 ON)로 터미널 명령 승인·브라우저 서브에이전트 제어. **Gemini Enterprise 계정 모바일 미지원**, Workspace는 관리자 콘솔 opt-in(기본 꺼짐), EEA·영국·스위스 앱 미제공. **OpenAI Voyager · GPT-Ada**(12-21): **초청 전용**(ChatGPT Plus·Pro·Business 불포함, 승인된 Enterprise 워크스페이스만) — AMD·Shopify·Diode·Epic Games·Higgsfield 초기 사례, 64비트 RISC-V 코어 90% 통과·평균 5.0배, GDPx 37.1 vs 15.6, 가격·공개 출시일·독립 재현 미공개. **Anthropic Claude Conjectures**(12-17): 2달간 Claude 에이전트가 공개 유전체 데이터에서 후보 수만 건 → 수백 건 공개 카탈로그, 가설(실험 전 주장), 과제당 현금 $120,000 + Claude 크레딧 $100,000 · 최대 $1억 그랜트. 실무·보안·검증 체크리스트 `ai_agent_rollout_checklist.md` | `AIBIG3` | [KR](111_ai_beyond_chat_big3_dec2026/README.md) · [EN](111_ai_beyond_chat_big3_dec2026/README_en.md) |
| 12-26 | [Authentik nginx forward-auth 경로 해석 차이 — 로그인 없이 보호된 앱 열림, CVE-2026-160086 · GHSA-55mc-jpww-xm3p · CVSS 4.0 9.3 Critical](110_authentik_forwardauth_bypass_dec2026/README.md) — nginx forward-auth 모드에서 outpost는 넘겨받은 경로(`X-Original-URL`, nginx가 `$request_uri` 원문으로 채움)가 `/outpost.goauthentik.io`로 **시작하는지만** 보고 200을 돌려주는데, nginx는 **정규화한 경로**로 location을 고른다. `/outpost.goauthentik.io/..%2fsecret/` 같은 요청이 nginx에는 `/secret/`으로 라우팅되고 outpost에는 접두어가 맞는 요청으로 보여 **세션 없이 200** → 익명으로 보호 앱 읽기·수정(사용자 사칭 없음, 신원 헤더 비어 있음). **nginx forward-auth 통합만** (`auth_request` + `$request_uri`; 문서의 nginx·Nginx Proxy Manager·ingress-nginx, embedded·외부 outpost). **고정판 2026.5.9·2026.8.7(2026-11-25)**, 2026.11.x에 포함, 임시 완화 없음. CISA KEV·야생 악용·공개 익스플로잇 미확인. 형제 CVE-2026-160087도 같은 버전에서 수정. 읽기 전용 `check_authentik_forwardauth.sh`(`--self-test` 72/72) | `AUTHENTIK93` | [KR](110_authentik_forwardauth_bypass_dec2026/README.md) · [EN](110_authentik_forwardauth_bypass_dec2026/README_en.md) |
| 12-26 | [Adminer <= 6.3.3 인증 전 코드 실행 — PDO PostgreSQL `?db=` NUL 바이트, GHSA-ppcf-545x-q33p · CVSS 9.8 Critical](109_adminer_latest_trap_dec2026/README.md) — Adminer가 **로그인 확인 전** 방문자가 적은 DB로 먼저 연결하는데, `?db=`에 NUL(`%00`)을 넣으면 PHP가 거기서 문자열을 잘라 아이디 칸 값이 libpq 옵션으로 읽힌다. `sslkey=/path:k`로 같은 요청 본문(16KB+ → `/proc/self/fd/N` 임시파일)을 OpenSSL이 라이브러리로 로드 → 계정 없이 웹 서버 계정 코드 실행. 조건: `pdo_pgsql`·외부 연결·tmp noexec 아님·OpenSSL 3.x engines(MySQL만 써도 확장 있으면 해당). **패치 6.3.4(2026-12-25)**, 그러나 **2026-12-26 14:13 KST 기준 공식 Docker `latest`·`6`·`standalone`·`fastcgi`는 아직 6.3.2**(12-21 푸시)·`5`는 5.5.1·5.x 고정판 없음. CVE·KEV·야생 악용 미확인, 동작 PoC 공개. 읽기 전용 `check_adminer_exposure.sh`(`--self-test` 56/56) | `ADMINER98` | [KR](109_adminer_latest_trap_dec2026/README.md) · [EN](109_adminer_latest_trap_dec2026/README_en.md) |
| 12-26 | [Docker Engine DNS 혼선으로 레지스트리 TLS 검증이 꺼지는 취약점 — CVE-2026-92543·GHSA-7cfq-22r6-qp73, Docker Engine < 29.8.2](108_docker_engine_tls_bypass_dec2026/README.md) — Docker는 레지스트리 주소의 여러 IP 중 **하나라도** loopback이면 insecure로 봤고(any-match), 실제 연결은 호스트 이름을 다시 풀어 맺었다. DNS 답변에 127.0.0.1과 공격자 IP를 섞으면 **TLS 인증서 검증이 꺼지고 HTTP로 폴백**해 `X-Registry-Auth` 자격증명이 노출되거나 이미지 태그가 바뀔 수 있다(CVSS 4.0 **7.6** · 3.1 7.4). Docker CE **29.8.2**(2026-09-30, 커밋 `db9f143`)·moby v2.0.0-beta.25·Alpine 29.8.2-r0·Amazon Linux ALAS2023-2026-3266은 패치, **Debian `docker.io`(unfixed)·Ubuntu `docker.io`/`docker.io-app`(Needs evaluation)는 아직 미패치**. 야생 악용·공개 PoC·국내 노출 미확인. 읽기 전용 `check_docker_tls_exposure.sh`(`--self-test` 58/58) | `DOCKERTLS` | [KR](108_docker_engine_tls_bypass_dec2026/README.md) · [EN](108_docker_engine_tls_bypass_dec2026/README_en.md) |
| 12-26 | [성탄 연휴 오픈소스 CI 봇·PyPI 공급망 연쇄 침해 — Eclipse Adoptium(Temurin) 마켓 서명키 링크 변조 · pymilvus 3.0.6 · adalflow 1.1.5~1.1.13 · Frappe·cBioPortal](107_holiday_ci_pypi_supply_chain_dec2026/README.md) — 2026-12-22~25 성탄 연휴에 오픈소스 CI 봇·게시 계정이 잇따라 악용됐다. **Adoptium** 봇 2개가 11개 저장소에 61커밋을 올리며 CI 시크릿을 10진수로 출력해 마스킹을 우회, 그 서명키로 **Temurin 17.0.21.1+2 Linux x64 마켓 링크를 `93ymtz.dnslog.cn`으로 4분 10초 변조·재서명**(체크섬 유지), 12-25 09:10 UTC API 복구·바이너리 변조 증거 없음. **pymilvus 3.0.6**(GHSA-3qrm-jmpj-x547) 약 30분 노출·AWS/K8s/Vault·AI CLI 인증 파일 노림(게시본은 전송 전 버그로 실패). **adalflow 1.1.5~1.1.13**(GHSA-6vh8-p8w5-5x5q) + adalflow-runtime/common, import 시 탈취·`.pth`/crontab/systemd/PAM 지속성. **Frappe** hex 로그 봇 토큰·**cBioPortal** 시크릿 20개 아티팩트. 네 사건 동일 배후 여부·유출 피해 건수는 미확인. 읽기 전용 `check_holiday_supply_chain.sh`(`--self-test` 38/38) | `HOLIDAYCI` | [KR](107_holiday_ci_pypi_supply_chain_dec2026/README.md) · [EN](107_holiday_ci_pypi_supply_chain_dec2026/README_en.md) |
| 12-25 | [네이버클라우드 공공기관용 관리형 쿠버네티스(NKS) 해킹 — 일부 고객사 관리자 이메일·전화번호 유출 (2026-12-25)](reel_35_navercloud_nks_breach_dec2026/README.md) — 공공기관용 클라우드 NKS에서 외부 공격자 비정상 접근, **일부 고객사 관리자 계정의 이메일 주소·전화번호 일부** 유출. 사고 인지 즉시 외부 접근 차단·관리자 인증 수단 파기, 개인정보보호위원회·KISA 신고(보도별 12-23~24). 영향은 공공기관용 클라우드 NKS 이용 일부 고객사 관리자 계정에 한정·서비스 이용자 피해는 없었다고 회사 측, 원인·침해 경로·정확한 규모는 조사 중. 읽기 전용 `check_k8s_admin_audit.sh`(`--self-test` 20/20) | `NAVERNKS` | [KR](reel_35_navercloud_nks_breach_dec2026/README.md) · [EN](reel_35_navercloud_nks_breach_dec2026/README_en.md) |
| 12-25 | [일본 마이나포털(MynaPortal) 대규모 정보 유출 가능성 — 전자신청·법인설립 원스톱 부정 접근, 약 30만 명·마이넘버 0.9만·계좌번호 1.1만](106_japan_mynaportal_breach_dec2026/README.md) — デジタル庁 2026-12-25: 마이나포털에서 쓰는 電子申請システム(ぷったりサービス)·法人設立等ワンストップサービス에 외부 부정 접근. **12-19 복수 오류 탐지 → 당일 외부 통신 차단·두 서비스 중지**, 12-25 유출 가능성 발표 — 약 **30만 명**(마이넘버 **0.9만 명**, 계좌번호 **1.1만 명**, 메일·전화 집계 중). 주로 **신청을 완료하지 않고 중단한 데이터 일부**, 계좌번호는 신청서에 직접 기재·예금액 아님. 발표 시점 2차 피해 없음, 대상자 순차 통지(시기 미정), 국민용 18개 기능+API 7종 중단, **2027년 1월 초 복구 목표**, 마이나포털 본체·마이나보험증·마이넘버카드·공금수취계좌 영향 없음, 원인·침입 경로·공격자 조사 중. 같은 날 관세청 86만 명 건과의 연관성 미확인. 읽기 전용 `check_portal_access_audit.sh`(`--self-test` 62/62) | `MYNA300K` | [KR](106_japan_mynaportal_breach_dec2026/README.md) · [EN](106_japan_mynaportal_breach_dec2026/README_en.md) |
| 12-25 | [관세청 여행자 휴대품 세관신고 웹 AI 해킹 — 약 86만 명 정보 노출 추정 (2026-12-25)](reel_34_customs_860k_ai_hack_dec2026/README.md) — 관세청 보도자료 인용 보도 기준 **12-22** 여행자 휴대품 세관신고 웹에서 **AI를 활용한 해킹으로 판단되는 비정상적 접근** 확인·즉시 긴급 차단, **약 86만 명** 정보 노출 추정. 유출 추정 항목: 성명·생년월일·**여권번호 앞 3자리**(뒤 6자리 가림 처리)·일부 세관신고 내역·동반 가족 수·승무원 여부. 12-24 긴급대책회의, 해킹 과정·원인 정밀 분석, 국가정보원·한국인터넷진흥원 합동 시스템 점검 요청, 유출 의심 정보주체 전원 유출 안내문 발송 예정·사과. 확정 인원·AI 기법·침입 경로는 조사 중. 관세청 고객지원센터 125, 환급·미납 안내로 링크 클릭·앱 설치 요구 없음. 읽기 전용 `check_web_bot_rate_limit.sh`(`--self-test` 27/27) | `CUSTOMS86` | [KR](reel_34_customs_860k_ai_hack_dec2026/README.md) · [EN](reel_34_customs_860k_ai_hack_dec2026/README_en.md) |
| 12-25 | [리눅스 anacron 업스트림 백도어 — 1년 전 커밋에 숨은 4KB 열쇠, /tmp 파일 하나로 root 실행](105_anacron_upstream_backdoor_dec2026/README.md) — Google Security가 2026-12-24 oss-security에 공개, **CVE-2026-159651**(CVSS 3.1 **7.0 High**, CWE-506 Embedded Malicious Code). 2025-12-15 커밋 `2ae4c002`(작성 Henri P, "add support for checking scripts", Debian 버그 #1120956)가 정상 해시 검사 기능인 척 들어가, `readtab.c` `err_msgs[]`에 base64로 숨긴 SHA-256과 일치하는 **4KB `/tmp/anacron-XXXXXXX`** 파일이 있으면 그 내용을 **root로 실행**한다(로그 숨김 패치 포함, 잠금 경쟁 필요). 영향 **anacron 2.3-46~2.3-53**(Ubuntu 26.10 데스크톱 기본 설치 **2.3-50ubuntu1**, Kali rolling·Raspbian testing). 고정 **2.3-53.1**(Debian 2026-12-24 리버트, 12-25 testing 반영) · Ubuntu 27.04 proposed **2.3-53.1ubuntu1** · Ubuntu 26.10 **2.3-50ubuntu1.1** 진행 중(Launchpad #2194102). 비영향 Debian 12·13, Ubuntu 26.04 LTS·24.04·22.04. 실행 흔적은 `/tmp/anacron-*`의 `Message-ID` 마커(grep). 페이로드 내용·작성자·야생 악용·KEV·국내 노출 미확인. 읽기 전용 `check_anacron_backdoor.sh`(`--self-test` 47/47) | `ANACRON` | [KR](105_anacron_upstream_backdoor_dec2026/README.md) · [EN](105_anacron_upstream_backdoor_dec2026/README_en.md) |
| 12-25 | [Argo CD 취약점 3종 — 심볼릭 링크 .git 덮어쓰기 RCE · Kustomize helmCharts releaseName 인자 주입 RCE · Dex 평문 SSO 비밀 0644](104_argocd_rce_dex_secret_dec2026/README.md) — 2026-12-15 공개된 GitHub Security Advisory 2건과 11-25 Dex 권고가 12-24 CVE-2026-159562·159564·159575로 발행됐다. ① 커밋한 심볼릭 링크가 kustomization.yaml·Helm 마커·hydrator 출력 파일을 거쳐 .git/HEAD를 덮어쓰면 다음 fetch에 커밋된 git config 명령이 repo-server·commit-server 사용자로 실행된다(CVSS 3.1 **9.9**·4.0 9.4, Kustomize는 applications,get+push · Helm은 Helm 소스 앱 2개+레이스 · Source Hydrator는 베타·기본 꺼짐). ② Kustomize `helmCharts` `releaseName: "--post-renderer=/bin/sh"` 인자 주입은 **applications,get 하나**와 `--enable-helm`·Helm 3 조건이면 sync 없이 repo-server RCE(9.9·9.4). ③ Dex는 `$secret`을 평문으로 풀어 `/tmp/dex.yaml`에 **0644**로 기록(OIDC·GitHub·GitLab·LDAP 비밀, CVSS 4.0 8.2 · 원 권고 Moderate 6.5). 고정 **3.4.19·3.5.13·3.6.7**(2026-12-15) / Dex **3.4.15·3.5.9·3.6.3**(2026-11-24), v1 1.8.0+·v2 ≤2.14.21은 패치 없음. 임시 완화 `/etc/gitconfig [safe] bareRepository = explicit`·`--enable-helm` 제거·Kustomize 5.8.2+. 야생 악용·KEV·공개 PoC 미확인. 읽기 전용 `check_argocd_exposure.sh`(`--self-test` 45/45) | `ARGOCD3` | [KR](104_argocd_rce_dex_secret_dec2026/README.md) · [EN](104_argocd_rce_dex_secret_dec2026/README_en.md) |
| 12-25 | [PaperCut NG/MF AI 생성 다단계 제로데이 — 인터넷 노출 서버 표적 악용, 패치 12-29 08:00 KST](103_papercut_ai_zeroday_dec2026/README.md) — PaperCut 공지(12-24): 보안 인텔리전스 그룹·Anthropic 보안 연구팀의 비공개 브리핑, **복잡한 AI 생성 다단계 공격**이 개발·사용 중이며 인터넷에서 닿는 NG/MF 서버 **표적 악용을 인지**한다고 밝혔다. Anthropic이 Claude로 잠재 익스플로잇을 식별해 자체 연구실에서 재현한 뒤 CVD 정책으로 제보. 패치 **26.0.8 · 25.0.15**는 **2026-12-29 08:00 KST**(12-28 23:00 UTC) · **26.0.7·25.0.14도 포함** · 24 이하 백포트 불가 → 26.x 선행 · Hive·Pocket·Mobility Print·Print Deploy 무영향 · 리버스프록시 단독 보호 아님·VPN 권장 · 패치 후 **24~48시간** 자동 봇 무기화 경고 · IoC 8가지 · CVE·공격자·피해 서버 수는 미확인. 읽기 전용 `check_papercut_exposure.sh`(`--self-test` 31/31) | `PAPERCUT` | [KR](103_papercut_ai_zeroday_dec2026/README.md) · [EN](103_papercut_ai_zeroday_dec2026/README_en.md) |
| 12-24 | [왓챠 개인정보 유출(695명) · 홈플러스 사내 정보시스템 해킹(임직원 8,700~8,800명)](102_watcha_homeplus_breach_dec2026/README.md) — 왓챠 공지(12-23): 12.21 개별구매 선물하기 조회 취약점으로 회원 **694명** 선물 정보 **1,289건** 열람 + TV 로그인 인증번호를 무작위로 **수백만 번** 입력해 회원 **1명** 계정 접속(총 695명). 12.21 19시경 차단·보강·수정, 12.22 KISA 신고, 계정 변경·추가 결제 없음. 홈플러스는 12.20 16:30 외부 공격자가 **사내 정보시스템(인트라넷)** 에 불법 접근해 임직원 **8,700~8,800명** 유출(성명·생년월일·휴대전화번호·해시 UID·암호화된 비밀번호), 고객 정보 유출 정황 미확인. 읽기 전용 `check_auth_ratelimit_and_idor.sh`(`--self-test` 30/30) | `WATCHAHP` | [KR](102_watcha_homeplus_breach_dec2026/README.md) · [EN](102_watcha_homeplus_breach_dec2026/README_en.md) |
| 12-24 | [현대카드 가맹점주 정보 약 84만 건 유출 — 2016년 외주 개발 '가맹점별 적립률 조회' 응답값에 개인정보 6종](101_hyundaicard_f12_api_exposure_dec2026/README.md) — 개보위 제출 자료(김형연 의원실·뉴스1 13:15)에 사고 원인이 **'개발 실수'** 로 명시. 2016년 외주 개발·비로그인 공개 페이지 '가맹점별 적립률 조회' API가 원래는 가맹점명·적립률만 내려줘야 했는데, 개발 오류로 **가맹점주 이름·예금주명·전화번호·자택주소·이메일·계좌번호 6종**을 응답값에 포함. **F12 → Network**에서 화면에 없는 값이 그대로 보이고, 비로그인 API 반복 호출로 수집. 12.4 사고 → 12.6 12:00 대량 조회 포착 → 12.6 12:40 악성 IP 차단·불필요 출력정보 삭제 → 12.8 신고 → 12.10 금감원 현장점검 → 12.22 부회장 SNS 사과 → 12.23 KBS 단독 “암호화 계좌번호도 풀렸다”(회사 조사 중) → 12.24 개보위 자료. 규모 **약 80만 명/84만 건/154만 건** 세는 단위 차이 병기, 주민등록번호·카드 결제 정보 미유출. 읽기 전용 `check_api_excessive_exposure.sh`(`--self-test` 27/27) | `F12API` | [KR](101_hyundaicard_f12_api_exposure_dec2026/README.md) · [EN](101_hyundaicard_f12_api_exposure_dec2026/README_en.md) |
| 12-24 | [은행연합회 대출모집인 조회 시스템 해킹 — 대출모집인 약 5.9만 명 개인정보 유출, 주민등록번호 포함 (2026-12-24)](reel_33_kfb_59k_breach_dec2026/README.md) — 은행연합회 공지 기준 **12-21** 외부에서 비정상적인 방법으로 대출모집인 조회 시스템에 접근, **12-22 새벽 02시 31분경** 유출 인지 후 공격 IP 차단, 12-24 개인정보보호위원회 등 신고·개별 통지. 유출 항목: 성명·**주민등록번호**·휴대전화번호·대출모집인 등록번호·금융회사 소속·계약정보·주소, 일부는 등록심사 증빙서류(신분증 사본 등) 기재사항. 2차 피해 미확인, 침입 경로·공격자는 조사 중. 안내 문자에 URL·링크 없음·비밀번호 요구 없음, 상담센터 02-3705-5021. 실무 3점검: 조회 API 응답 최소화·마스킹, 이상 IP 차단 뒤 세션·API 키·권한 전수 점검, 대출모집인 명의도용 확인(어카운트인포·엠세이퍼). 읽기 전용 점검 스크립트 `check_lookup_portal_security.sh`(`--self-test` 21/21) | `KFB59K` | [KR](reel_33_kfb_59k_breach_dec2026/README.md) · [EN](reel_33_kfb_59k_breach_dec2026/README_en.md) |
| 12-24 | [n8n 2026-12-23 보안 업데이트 — 노드 3개(Code·Onfleet·Edit Image)로 호스트 코드 실행](100_n8n_node_rce_dec2026/README.md) — 격주 보안 업데이트 7건(High 5·Medium 2). 그중 3건(Code·Onfleet·Edit Image, CVSS 4.0 **8.7 High**)은 워크플로 작성 권한이 있는 멤버가 **n8n 프로세스 권한의 호스트 코드 실행**·**인스턴스 암호화 키 읽기**까지 가는 경로이고 `Execute Command` 노드를 꺼 둬도 우회된다. 패치 **v1 1.123.112 · v2 2.50.19 · v3 3.7.5(stable) · 3.8.1(beta)**, n8n Cloud 자동 패치, 7건 모두 CVE 없음, 야생 악용·공개 PoC·CISA KEV 미확인. 임시 완화 `NODES_EXCLUDE`(code·onfleet·notion·editImage + 기본 차단 유지). 읽기 전용 `check_n8n_exposure.sh`(`--self-test` 57/57) | `N8NRCE` | [KR](100_n8n_node_rce_dec2026/README.md) · [EN](100_n8n_node_rce_dec2026/README_en.md) |
| 12-24 | [AWS Serverless MCP Server 웹 앱 배포 도구 템플릿 주입 — --allow-write 권장 설정과 IAM 역할 생성](99_aws_serverless_mcp_template_injection_dec2026/README.md) — AI 코딩 에이전트가 읽은 외부 PR·문서의 문장이 배포 요청 값으로 들어가면, 로컬 MCP 서버가 사용자 AWS 권한으로 **IAM 역할 등 리소스 생성**·**CloudFront Function 변경** 가능. `awslabs.aws-serverless-mcp-server < 0.2.5`, 패치 **0.2.5**(12-21), CVSS 4.0 **8.4**·3.1 7.8 High, CWE-94·1336, `--allow-write`(README 권장 설정)에서만 발동, 호스팅·원격 모드 없음. **업그레이드는 이미 배포된 리소스를 바꾸지 않음** — CloudFormation 스택의 IAM 역할 검토. 야생 악용·AWS 공식 PoC 미확인, CISA KEV 미등재(SSVC none). 읽기 전용 `check_aws_mcp_config.sh`(`--self-test` 39/39) | `AWSMCP` | [KR](99_aws_serverless_mcp_template_injection_dec2026/README.md) · [EN](99_aws_serverless_mcp_template_injection_dec2026/README_en.md) |
| 12-23 | [한국신용카드결제(KOCES) SmartRPA 침해 — 암호화된 카드번호와 복호화 함수가 함께 실행됐다](98_koces_smartrpa_card_leak_dec2026/README.md) — 12-12 11:24 비인가 접근 → 12-16 18:51 인지(약 4일 7시간) → 12-17 금감원·KISA·개인정보위 신고. 유출 항목: 고객번호·이름·신용카드번호·현금영수증 관련 휴대전화번호. KOCES 공지 “SmartRPA에서 관리하는 암호화된 신용카드번호와 복호화 관련 함수가 함께 실행된 사실이 확인” → 실제 카드번호 일부 유출 가능성 배제 불가, **유효기간·CVC는 확인된 유출 항목에 미포함**. SmartRPA는 한우리아이티 공급·외주 운영(KOCES 자체 자산), VAN 결제는 별도 정상 운영. 결제 업무 위탁 다수 병원 환자 일부 유출. 읽기 전용 `check_payment_key_separation.sh`(`--self-test` 26/26) | `KOCES` | [KR](98_koces_smartrpa_card_leak_dec2026/README.md) · [EN](98_koces_smartrpa_card_leak_dec2026/README_en.md) |
| 12-23 | [orjson 컴팩트 직렬화기 힙 버퍼 오버플로 — debug_assert!가 릴리즈 빌드에서 사라진다](97_orjson_debug_assert_cve_2026_120506/README.md) — `orjson.dumps()` 기본 컴팩트 포맷에서 중첩 배열을 닫을 때 버퍼 용량 검사가 `debug_assert!(writer.remaining_mut() > 8)` 한 줄뿐이고 릴리즈 빌드에서 컴파일 아웃됩니다. 닫는 `]`가 버퍼 밖 힙을 덮어쓰는 CWE-122 (CVE-2026-120506 · GHSA-x24x-6cph-g679, CVSS 3.1 **9.8 Critical**). 영향 3.10.6~3.13.0 전 플랫폼 + 3.8.x 일부 휠. **업스트림 패치 없음**(PyPI 최신 3.13.0, 12-23). 완화: 중첩 깊이 200 미만 · `json`/`jiter`/`meteorjson` 전환 · 다운그레이드 금지. 읽기 전용 `check_orjson_exposure.sh`(`--self-test` 46/46) | `ORJSON` | [KR](97_orjson_debug_assert_cve_2026_120506/README.md) · [EN](97_orjson_debug_assert_cve_2026_120506/README_en.md) |
| 12-23 | [W3C 공개 HTML 검사기(Nu HTML Checker) 취약점으로 32시간 내부 침해 — 전 계정 비밀번호 초기화](96_w3c_html_checker_32h_breach_dec2026/README.md) — 2026-12-19 침입·32시간 내부 이동·12-20 16:40 UTC 차단. 공개 HTML 검사기(Nu HTML Checker)의 `schema`·`preset` 파라미터가 임의 URL(`data:` 포함)을 받아 컴파일 → Schematron → Saxon 9.1 → `Runtime.exec()` (GHSA-h42g-x9f9-rgvr, CVSS 3.1 **9.8 Critical**, CVE 없음). 유출로 간주: 계정 해시 비밀번호·내부 DB·임직원/이사회 메일함·내부 문서·소스·설정. 고정 **26.12.22**. 읽기 전용 `check_vnu_exposure.sh`(`--self-test` 37/37) | `W3C` | [KR](96_w3c_html_checker_32h_breach_dec2026/README.md) · [EN](96_w3c_html_checker_32h_breach_dec2026/README_en.md) |
| 12-22 | [Claude Opus 5.6 · Sonnet 5.6 공식 출시 + 실제 공식 데모 영상 모음 (2026-12-21)](reel_32_opus_56_demos_dec2026/README.md) — 2026-12-21 Anthropic 발표. 가격 동결(Opus 5.6 입력 $4·출력 $20, Sonnet 5.6 입력 $2·출력 $10)과 무료 플랜 기본 모델 **Sonnet 5.6** 교체. 12-21~1-3 16:00 PT eligible Pro·Max·Ultra·Team·Enterprise 사용량 **최대 2배** + 무료 banked reset 1회(12-24 23:59 PT까지). **영상 생성 모델이 아니라 코드로 렌더링** — 팬케이크 시럽 20초 광고, 레드우드 숲→원자 연속 줌, 물풍선·우유·성냥·팝콘 슬로모션, 지구 300조각 퍼즐(5.5 28 → 5.6 300), 트리케라톱스 3D(약 32시간), 금문교 Blender, 모터 회로기판(56/70 → 70/70). 새 기능 Claude 3D Builds·Claude Duet·Fast mode(2.5배·$8/$40). 세이프가드 4영역(생물·사이버보안·암호학·LLM 사전학습 연구), CVE Rediscovery 91.2%(5.5 81.2%, 세이프가드 끈 내부 평가). 공식 데모 원본 링크 7개·비교표·세이프가드 요약 | `OPUS56` | [KR](reel_32_opus_56_demos_dec2026/README.md) · [EN](reel_32_opus_56_demos_dec2026/README_en.md) |
| 12-22 | [Traefik 3.7 · Nginx-UI 프록시 인증 우회 6종 — 라우터·연결·어노테이션·스텝업·서비스 토큰](95_traefik_nginxui_proxy_auth_bypass_dec2026/README.md) — Traefik 3건(CVE-2026-88877 CVSS 4.0 **9.3 Critical** `from-to-www-redirect` 자식 라우터 인증 우회 · CVE-2026-121966 `7.0` ForwardAuth 커넥션 풀 NTLM/Negotiate 신원 유출 · CVE-2026-85594 `7.0` `service.middlewares`가 `crossProviderNamespaces` 우회)와 Nginx-UI 3건(CVE-2026-156548 `8.7` `X-Node-ID` step-up 우회 · GHSA-7r99 `7.2` write 서비스 토큰이 `nginx -t`로 root 코드 실행 · GHSA-8f3g `4.3` 노드 릴레이 `storage_config` 노출). 고정 3.7.12·3.7.11·2.11.60/3.7.16(후속 2.11.61/3.7.17)·2.9.0/3.0.9, 최신 **3.7.23·3.8.3·2.11.67 / 3.2.0**. 야생 악용·KEV 미확인. 읽기 전용 `check_proxy_auth_bypass.sh`(`--self-test` 45/45) | `PROXY6` | [KR](95_traefik_nginxui_proxy_auth_bypass_dec2026/README.md) · [EN](95_traefik_nginxui_proxy_auth_bypass_dec2026/README_en.md) |
| 12-22 | [업스테이지(Upstage) — 사내 운영용 사이트·내부 업무용 로그 경유 고객 정보 유출 (2026-12-21)](reel_31_upstage_console_log_leak_dec2026/README.md) — 2026-12-21 MTN 단독(18:57)·ZDNet(20:45/22:42) 확인. 신원 미상 해커가 **12-11** 사내 운영용 사이트를 통해 내부 시스템에 접근해 콘솔 가입·결제 과정 기록이 저장돼 있던 **내부 업무용 로그**를 조회, **콘솔 이용자 약 1%** 의 이메일 주소·결제 내역·카드번호 마지막 4자리·카드 유효기간(일부 소속·회원 ID) 유출. **12-15** 발견해 침입 경로·접근 권한 차단, KISA·개인정보위 신고, 지난주 고객사 통지. 주민등록번호·비밀번호·카드 CVC·전체 카드번호는 미유출(회사 설명), 카드 끝 4자리만으로 결제 불가. 정확한 인원·최초 침투 경로는 미공개. 실무 3점검: 사내 운영 페이지 접근 통제+MFA, 로그 마스킹·PII 제거, API 콘솔 이용자 사칭 피싱 주의. 읽기 전용 점검 스크립트 `check_log_pii_exposure.sh`(`--self-test` 15/15) | `UPSTAGE` | [KR](reel_31_upstage_console_log_leak_dec2026/README.md) · [EN](reel_31_upstage_console_log_leak_dec2026/README_en.md) |
| 12-21 | [Fork PR 프리뷰 빌드 악용 — 11개 OSS 저장소 시크릿 탈취 (massimotest2028)](94_fork_pr_preview_secret_leak_dec2026/README.md) — 2026-12-18 17:52~12-19 17:51 UTC **약 23시간**, GitHub 계정 하나가 **11개 공개 저장소에 포크 PR 20건**(머지 0건). PR이 열리자마자 **Vercel·Netlify 미리보기 빌드 7곳**과 **GitHub Actions `workflow_run` 2곳**이 포크 코드를 자동 실행해 빌드 환경·자격증명 파일·**PID 1 메모리(`stsCredentials`)**까지 읽고 **AES-256-GCM + RSA(키 15종)** 암호화 후 **`ntfy.sh` 또는 공개 아티팩트**로 반출. **gemini-cli**는 `GEMINI_API_KEY`(길이 39)가 공개 아티팩트(812B)로, **genesis-world**는 비공개 저장소 정보가 아티팩트(11.7MB)로 확인됨. 프리뷰 7곳 반출 내용은 암호화로 **미확인**, **nodejs.org는 "시크릿 없음" 공식 확인**. `pull_request_target` 2건은 12/2 기본 차단으로 `startup_failure`. 12-20 후속 계정 `nespresso2020` 14 PR 재시도(유출 미확인). 읽기 전용 `check_fork_pr_preview_exposure.sh`(`--self-test` 29/29) | `FORKPR` | [KR](94_fork_pr_preview_secret_leak_dec2026/README.md) · [EN](94_fork_pr_preview_secret_leak_dec2026/README_en.md) |
| 12-22 | [국내 '비로그인 쪽문' 3건 — 현대차증권 19,225명 · SC제일은행 236명 · 호스팅케이알 API](93_kr_noauth_backdoor_trio_dec2026/README.md) — 2026-12-21 하루에 공개된 **로그인·권한 확인 없이 응답하는 조회 창구**에서 시작된 3건. ① **현대차증권**은 모바일 홈페이지 비로그인 조회 서비스로 **19,225명·11개 항목**(실명확인번호·계좌비밀번호는 암호화, 12-18 23:00 침해→12-19 15:30 확인, 홈페이지 12-20 14:05부터 점검). ② **SC제일은행**은 로그인 없이 열린 관리자용 서비스→메인프레임 출금 계좌정보조회로 **236명·2개 항목**(12-13 18:03~23:40 5시간 37분, 요청자 확인 없음, 이체 시도 모두 실패). ③ **호스팅케이알**은 계정 변경 조회 API 무단 호출로 이름·이메일·도메인명 유출(규모 미공개). 공통 빈틈: 인증 생략·권한 검증 누락·호출량 제한 없음. 읽기 전용 `check_noauth_endpoints.sh`(`--self-test` 27/27) | `NOAUTH` | [KR](93_kr_noauth_backdoor_trio_dec2026/README.md) · [EN](93_kr_noauth_backdoor_trio_dec2026/README_en.md) |
| 12-22 | [Keycloak 외부 IdP(identity brokering) 인증 우회 CVE-2026-127227 — realm 관리자까지 계정 탈취](92_keycloak_idp_bypass_cve_2026_127227/README.md) — 2026-12-15 공개·패치(**CVSS 3.1 9.6 Critical**, CWE-841). 외부 IdP(구글·GitHub·Entra ID 등) 브로커링 환경에서 완료 플래그만 기록하고 완료한 사용자를 묶지 않아, 공격자가 본인 계정으로 로그인한 뒤 같은 세션의 active user를 바꿔 **피해자 비밀번호·MFA·상호작용 없이 realm 관리자까지 로그인**. 공개 PoC(dinosn) 26.8.2 성공·26.8.3 차단. 고정 **Keycloak 26.8.3 · RH build 26.4.19/26.6.10 · RHSSO 7.6.15**. 야생 악용은 **미확인**(CISA KEV 미등재·CCB "확인된 악용 없음")이지만 침해대응팀이 **초기 침투 의심 사건 조사 중**, Keycloak 로깅 한계로 확정 어려움(BleepingComputer 12-21). 읽기 전용 `check_keycloak_idp_bypass.sh`(`--self-test` 23/23) | `KEYCLOAK` | [KR](92_keycloak_idp_bypass_cve_2026_127227/README.md) · [EN](92_keycloak_idp_bypass_cve_2026_127227/README_en.md) |
| 12-22 | [한국산업인력공단 NCS·직무능력은행 인증 절차 우회 — 고객 80,839명 개인정보 유출](91_hrdk_ncs_auth_breach_dec2026/README.md) — 2026-12-18 09:42 외부의 비정상적인 접속(정상적인 인증 절차를 거치지 않은 접근) 정황 확인, 이틀 뒤 12-20 고객 **80,839명** 유출 확인·전원 문자·이메일 통지·안내문·사과문 게시. 유출은 아이디·성명·성별·생년월일·이메일·주소·전화번호·휴대전화번호·직책 **9개 항목(고객별 3~9개)**, 주민등록번호 등 고유식별정보·민감정보는 미유출. 하루 전 12/17 한수원(16,993명)에 이은 공공기관 웹 인증 경로 연속 사고, 취약점 유형·공격자 정체는 **미확인**. 읽기 전용 `check_auth_boundary.sh`(`--self-test` 23/23) | `HRDK80K` | [KR](91_hrdk_ncs_auth_breach_dec2026/README.md) · [EN](91_hrdk_ncs_auth_breach_dec2026/README_en.md) |
| 12-22 | [아르텍스(Artex) — 보안 점검용 오픈소스 AI 해킹 도구가 전 세계 공격 무기로](90_artex_ai_hacking_tool_dec2026/README.md) — 중국 스렛북 연구원 리푸화('Autumn-27')가 **7월 GitHub에 공개**한 LLM 기반 AI 침투 도구다. LLM을 연결한 AI 에이전트 팀이 정찰·취약점 탐색·침투를 자동화하고, **9월 3일 바이두 해킹대회 우승 한 달 안에 한국 은행 6.8만 명 개인정보 유출 사건에 연루**됐다. 10월 8일 저장소를 삭제했지만 복제본·상용 **ARTEX PRO**가 유통 중이고 **11월 초 노출 콘솔 1,600+**(FBI). CrowdStrike AI 기반 침입 대응 **7월 5건 → 11월 457건(91배)**, 중국 기반 그룹 **60개국 290+ 조직**. FBI FLASH-20261113-001: 일부 **최초 표적→관리자 권한 3시간 미만**, 한국 금융기관 약 **6.7만 명**, ConnectWise 2,250+ 테넌트 로그인 시도. AWS CIRT(8월 이후): 성공한 침입 **약 절반이 공개된 장기 액세스 키**, **약 1/3이 IMDS 자격증명**(SSRF/RCE·IMDSv1), 나머지 미패치 인터넷 대면 앱. 흔적은 `artex`/`artx` 리소스 이름·`artx*` AssumeRole 세션·`artex/1.0` User-Agent. 읽기 전용 `check_artex_agent_exposure.sh`(`--self-test` 28/28) | `ARTEX` | [KR](90_artex_ai_hacking_tool_dec2026/README.md) · [EN](90_artex_ai_hacking_tool_dec2026/README_en.md) |
| 12-21 | [한수원 인터넷망 전자조달 인증 취약점 — 전·현직 임직원 16,993명 개인정보 유출](89_khnp_extranet_auth_breach_dec2026/README.md) — 2026-12-12 08:43 유출, 닷새 뒤 12-17 19:50 정부 요청 보안 긴급 점검 중 확인, 12-20 공지. 인터넷망 유자격공급자관리시스템(전자조달) 웹 인증 취약점으로 전·현직 임직원 **16,993명**의 이름·사번·소속부서·과거 내선번호 조회. 원전 제어망은 물리적으로 분리된 폐쇄망으로 영향 없음. 읽기 전용 `check_extranet_auth_boundary.sh`(`--self-test` 22/22) | `KHNP17K` | [KR](89_khnp_extranet_auth_breach_dec2026/README.md) · [EN](89_khnp_extranet_auth_breach_dec2026/README_en.md) |
| 12-21 | [Vite dev 서버 노출(CVE-2026-140097) 악용 백도어 — Claude Code·OpenAI Codex·클라우드 자격증명 탈취](88_vite_dev_server_ai_key_backdoor_dec2026/README.md) — Vite 가상 모듈 `__vite-browser-external`·`__vite-optional-peer-dep` 이름을 이스케이프 없이 JS에 붙여 넣는 문제(**CVSS 4.0 9.1**, CWE-116). `--host`·`server.host`·리버스 프록시·터널로 열린 dev 서버가 표적이고 `vite build` 프로덕션·기본 localhost는 예외. Lupovis 센서가 **11-15**부터 악용을 봤고 12-12 `/_sw_rpc` 공격킷이 7시간 만에 3버전으로 바뀌며 **Claude Code(맥 키체인 포함)·Codex·Antigravity·Gemini CLI·AWS·GCP·SSH 키·.env**를 수집, Docker 소켓으로 sudoers·authorized_keys까지 남긴다. CISA KEV **12-11**(기한 12-14), Censys **40,176** 노출(443 54%). 고정 **6.4.6·7.3.8·8.1.7·8.2.6·8.3.7**(권고의 8.2.5는 npm 미배포). 읽기 전용 `check_vite_exposure.sh`(`--self-test` 56/56) | `VITEKEY` | [KR](88_vite_dev_server_ai_key_backdoor_dec2026/README.md) · [EN](88_vite_dev_server_ai_key_backdoor_dec2026/README_en.md) |
| 12-20 | [12월 보름 대기업 시스템 해킹 68건 — 디도스에서 '시스템 장악'으로](87_kr_enterprise_system_hacking_surge_dec2026/README.md) — KISA가 황정아 의원실에 제출한 '최근 3년간 12월 1~15일 대기업 침해사고 신고 내역'. **2024년 2건 → 2025년 7건 → 2026년 68건**(전년 9.7배·2024년 34배)이고 **63건(92.6%)이 시스템 해킹**(2024년 두 건은 모두 디도스, 시스템 해킹 5→63건 12.6배). **12월 6일 하루 9건**, 기업명 첫 글자 6종→**31종**(KISA가 신고서 원본 대신 첫 글자만 제출, 중복 신고 가능). LG에너지솔루션 국내외 생산시설 15곳 가동 중단→약 **87시간** 만에 재개, 과기정통부 **12/11 민관합동조사단**. 정부 12/18 종합대책 내년 상시 신고·조치·공개 제도, 시범사업 화이트해커 698명·15곳·1,343건→202건, 황정아 의원 'AI 화이트해커 제도화법' 발의 예정(현행 정보통신망법 5년·5,000만 원). 읽기 전용 `check_external_exposure_baseline.sh`(`--self-test` 48/48) | `SYSTEM68` | [KR](87_kr_enterprise_system_hacking_surge_dec2026/README.md) · [EN](87_kr_enterprise_system_hacking_surge_dec2026/README_en.md) |
| 12-20 | [Docker Hub 2026 — Security Metadata · Sandbox Kits · GitHub Actions OIDC](86_dockerhub_2026_supply_chain_oidc_dec2026/README.md) — AI 코딩 에이전트가 이미지를 고르는 첫 접점이 된 2026년 Docker Hub 정리다. 검색·목록·태그의 `Security metadata` 탭에서 서명·SBOM·provenance를 보여주지만 **Docker는 게시자가 붙인 값을 표시만 하고 유효성을 검증하지 않는다**(공식 문서 “doesn't verify that a signature is valid or check who signed it”). 이미지·태그·검색 페이지는 SSR로 전환. **Sandbox Kits**는 에이전트·도구·접근 정책을 OCI 이미지로 묶은 새 콘텐츠이고 11월 `Launch` 버튼으로 Docker Agentic Platform 클라우드 샌드박스를 즉시 실행(12-20 검색 867개, Cloud 134개), 커뮤니티 킷은 CVE-2026-136998(0.55.0 수정)처럼 업데이트 시 자격증명 주입 도메인이 바뀌는 위험이 있다. CI는 GitHub Actions **OIDC** 단기 토큰(Team/Business/DHI/DSOS, GitHub만, `docker/login-action` v4.5.0+), 조직은 `Disable public repositories`·`Namespace access control`(Business)로 통제. 읽기 전용 `check_docker_supply_chain.sh`(`--self-test` 29/29) | `DOCKERHUB26` | [KR](86_dockerhub_2026_supply_chain_oidc_dec2026/README.md) · [EN](86_dockerhub_2026_supply_chain_oidc_dec2026/README_en.md) |
| 12-19 | [가짜 면접 코딩 과제 — 1Password 24분 침해 · 바이낸스 CITA Lab 8.5조 탈취](85_fake_interview_coding_trap_dec2026/README.md) — 가짜 리크루터의 "라이브 코딩 과제" 저장소를 개발자 PC에서 실행한 두 사고다. 1Password는 11/14 개인 PC 악성코드가 열려 있던 SSH 연결로 사내 Linux 기기(보안 툴 일부 미설치)에 들어가 GitHub CLI OAuth 토큰을 빼갔고, 미보호 브랜치 `audit-*` 워크플로로 GitHub App 개인키 3개를 얻은 뒤 `release/2026.11.19.dump-git` 태그로 **PR 리뷰 없이 운영 백엔드에 배포해 24분 만에 롤백**했다. 미국(`1Password.com`) 일부 회원 레코드 유출(볼트 데이터·Secret Key·`.ca`/`.eu` 미유출). 바이낸스는 북한 TraderTraitor의 가짜 스타트업 **CITA Lab** 면접 과제 → 업무 PC 악성코드 → 사내 AI 코딩 도구 → 지갑팀 2명 → **10/29 1시간 안에 $6.3B(약 8.5조 원)**. 읽기 전용 `check_dev_release_isolation.sh`(`--self-test` 23/23) | `FAKEJOB` | [KR](85_fake_interview_coding_trap_dec2026/README.md) · [EN](85_fake_interview_coding_trap_dec2026/README_en.md) |
| 12-19 | [Linux Dirty Wrap (CVE-2026-145930) — kTLS 페이지 캐시 변조로 로컬 root · 컨테이너 탈출](84_linux_dirty_wrap_cve_2026_145930_dec2026/README.md) — 리눅스 커널 kTLS의 `sk_msg` 링 버퍼에서 `splice()` 후 `send()` 복사 커서가 빈 슬롯에 남아 한 바퀴 돌면 읽기 전용 파일의 페이지 캐시를 덮어쓴다. 커널 **4.20(2018)~7.3.8**·RHEL 8 4.18 백포트, CVSS 3.1 **7.8**, 공개 PoC로 `/bin/su` 34바이트 덮어쓰기 → root(6.5+ 1초 결정론, 구커널 레이스). Ubuntu 22.04·24.04 기본 Docker → 호스트 root 확인, SELinux enforcing도 미차단. 업스트림 12-14(`6.1.195`·`6.6.165`·`6.12.122`·`6.18.68`·`7.3.9`)·Debian·AlmaLinux 패치, **Ubuntu·RHEL 미패치(12-19)**. 임시 완화는 `install tls /bin/false`+모듈 제거, **NIC 본딩 서버는 네트워크 단절 주의**. `check_dirty_wrap.sh`(`--self-test` 37/37) | `DIRTYWRAP` |
| 12-18 | [GPT-6.3 Astra 실전 사용 사례 & 공식 데모 영상 5종 (2026-12-11 공개)](83_gpt63_astra_use_cases_dec2026/README.md) — 영상 픽셀을 뽑는 Sora류 모델이 아니라, 소리(전사 없이 토큰)·영상(프레임 묶음 인코딩)을 네이티브로 읽고 코드로 렌더링하는 모델이다. 공식 데모: AI 생성 테니스 랠리에서 소리로 **타격 18회·바운스 17회**를 잡아 3D 궤적 복원, 3D Rear Bracket→**2D 기술 도면**(치수·공차, 단면 D-D), **8층 PCB**(프로세서+LPDDR4) 배치·라우팅, 플렉시블 회로 CAD(`F248.idx`·`F248.brd`), OpenAI **60초 런칭 영상(Sutro Baths)**. 공개 재현 프롬프트 4종(테니스 3D 궤적·3D→2D 도면·멜로디 뮤직비디오 컷·인터뷰 음성·표정 스트레스 신호)과 읽기 전용 가드레일 점검 스크립트 `check_astra_prompt_guardrails.sh`(`--self-test` 34/34). 지속 모드 토큰 **44.6k→83.5k**(약 1.9배), 경고 미준수 **17.4%→29.3%**, 사이버 Critical(Chrome 렌더러 ACE 90%) | `ASTRAUSE` | [KR](83_gpt63_astra_use_cases_dec2026/README.md) · [EN](83_gpt63_astra_use_cases_dec2026/README_en.md) |
| 12-18 | [상상인플러스저축은행 — 통장 비밀번호 4자리 유출 (2026-12-18)](reel_30_kr_sangsangin_plus_pin_dec2026/README.md) — 2026-12-18 상상인플러스저축은행이 고객에게 성명·사용자 ID·계좌번호·**통장 비밀번호(4자리)** 가 외부로 유출됐거나 유출됐을 가능성을 확인했다고 개별 안내했다. 11-30 그룹웨어 모바일 전자결재시스템 해킹 공지 때는 "뱅킹과 분리돼 금융거래 인증정보는 유출되지 않았다"고 했지만, **금융보안원 검증 과정에서 12-16 추가 유출이 확인**되며 뒤집혔다. 유출 규모·인원·최초 침투 경로는 미공개이고 공격 대상 보도도 갈린다(자체 앱 '크크크' — 연합·SBS·MBC / 11-30 전자결재 검증 과정 — ZDNet·뉴시스). 쟁점은 4자리 PIN이 유출 대상에 포함된 것: **전자금융감독규정 제34조의3 제1항**은 이용자 비밀번호를 암호화 저장하고 조회할 수 없도록 규정한다. 평문·복호화 가능 저장 또는 0000~9999의 약한 강도 가능성이 거론되고(추정), 금감원·개인정보위가 암호화 적정성을 점검할 전망이다. 4자리 PIN은 고유 솔트 + 서버·KMS/HSM 페퍼, 로그·전자결재·이관 DB 평문 잔존 차단, 초기 공지 전 포렌식 완결이 실무 3원칙. 고객은 SB톡톡에서 통장 비밀번호 변경(크크크 앱 일시 중단), 홈페이지 고객센터 '개인(신용)정보 유출 조회'. 저축은행권 7번째. 읽기 전용 점검 스크립트 `check_pin_storage_hygiene.sh`(`--self-test` 14/14) | `PIN4` | [KR](reel_30_kr_sangsangin_plus_pin_dec2026/README.md) · [EN](reel_30_kr_sangsangin_plus_pin_dec2026/README_en.md) |
| 12-18 | [Cloudflare Workers OIDC 바인딩 — `federated_credentials`로 Worker 메모리에서 토큰 빼기 (2026-12-16 오픈 베타)](82_cloudflare_workers_federated_credentials_dec2026/README.md) — Cloudflare가 2026-12-16 오픈 베타로 내놓은 Workers용 OIDC 바인딩 두 개다. `federated_credentials`는 `env.<BINDING>.fetch()`만 노출하고 OIDC JWT 서명(5분·ES256)·프로바이더 자격증명 교환·캐싱·요청 서명(AWS SigV4, GCP·Anthropic·OpenAI `Authorization`)을 Worker 격리 메모리 밖 런타임에서 처리한다. 내장 프로바이더는 **AWS·Google Cloud·Anthropic·OpenAI** 4곳. 정적 키만 지우는 표준 OIDC는 서명된 JWT와 교환된 단기 자격증명이 앱 메모리에 남아 로그 실수·SSRF·302 재전송·오염된 npm 의존성으로 새며, 새 바인딩은 요청 전 대상 검증(비-HTTPS·커스텀 포트·userinfo·허용목록 밖·STS 같은 발급 엔드포인트 거부), `redirect: "manual"` 고정, 호출자 인증 헤더 제거, Worker 버전별 격리 캐시(401·60초 후 폐기)를 강제한다. **신뢰 정책은 `/federated` issuer만** 신뢰하고 `sub`를 `worker:<WORKER_ID>` `StringEquals`로 정확히 고정해야 한다 — 계정 루트 issuer까지 신뢰하면 배포 권한자가 `oidc_tokens` 바인딩을 붙여 `getToken()`으로 토큰을 꺼낼 수 있다. 베타 제약: AWS Presigned URL·SigV4a·China/GovCloud·역할 체이닝 불가(STS 세션 15분), 로컬 서명기 없음(Wrangler 4.173.1 원격 바인딩 미지원), Version URL·Workers for Platforms dispatch namespace 미지원. 가격·플랜 한도는 문서에 없음(미확인). 읽기 전용 점검 스크립트 `check_cf_oidc_trust.sh`(`--self-test` 38/38) | `CFOIDC` | [KR](82_cloudflare_workers_federated_credentials_dec2026/README.md) · [EN](82_cloudflare_workers_federated_credentials_dec2026/README_en.md) |
| 12-18 | [Node.js 26.15.1 — `JSON.parse()` 메모리 손상에서 원격 코드 실행 (CVE-2026-143945, CVSS 9.8)](reel_29_nodejs_cve_2026_143945_dec2026/README.md) — Node.js 프로젝트가 12-17 CRITICAL 공지를 냈다. V8 14.6의 JSON 파서(`JsonParser::ParseJsonValue()`)가 깊게 중첩된 잘못된 JSON을 거부할 때 syntax error 경로에서 continuation stack을 되감지 않고 빠져나와 레벨별 `HandleScope`가 순서와 어긋나 닫히고, 쓰던 핸들 블록이 해제된다(**CWE-416** Use-After-Free, CVSS v3.0 **9.8**). `SyntaxError`는 정상으로 던져지지만 프로세스 메모리는 손상된 채 계속 돌아 **`try`/`catch`와 프레임워크 JSON body parser가 모두 무효**다. 영향은 **26.0.0~26.15.0**·**27.0.0-alpha.0.3.0 이하**, 패치는 **26.15.1**·**27.0.0-alpha.0.4.0**, **24.x·22.x 비영향**. 결과는 DoS(프로세스 크래시)와 인증 없는 RCE이고 공식 26.15.0 바이너리 + 최소 HTTP 앱에서 프로젝트가 직접 재현했다. 다만 보고된 PoC는 ① 파싱 결과를 응답으로 돌려주는 엔드포인트 ② 그 빌드에 맞춘 코드 ③ 리버스 프록시 없는 직접 연결이 모두 필요했고 **nginx 앞단에서는 동작하지 않았다** — 크래시는 그대로이고 다른 경로가 없다는 보장도 없다. 26.15.1은 12-12 정기 릴리스로 먼저 나갔고 공지는 RCE 확인 뒤인 17일에 올라왔다. **12-09 26.15.0 보안 릴리스(CVE 17건)로 올려 둔 팀도 이 건에는 해당**. 조치는 `node --version` 후 26.15.1 이상 업그레이드 + 컨테이너·CI 이미지 포함 전체 재시작. 야생 악용·CISA KEV·국내 노출 규모는 12-18 기준 미확인. 읽기 전용 점검 스크립트 `check_nodejs_cve_2026_143945.sh`(`--self-test` 35/35) | `NODE26` | [KR](reel_29_nodejs_cve_2026_143945_dec2026/README.md) · [EN](reel_29_nodejs_cve_2026_143945_dec2026/README_en.md) |
| 12-17 | [PHP 2026-12-17 보안 릴리즈 — CRITICAL 4건, 전부 CVSS 9.2](81_php_critical_security_release_dec2026/README.md) — 지원 중인 5개 브랜치가 한 번에 패치됐다(**8.2.37 · 8.3.38 · 8.4.29 · 8.5.14 · 8.6.1**). CRITICAL 4건은 모두 **CVSS v4.0 9.2**이고, PHP 팀이 밝힌 대로 조건은 **기본 설정이 아니다**. ① `CVE-2026-151113`(GHSA-6mvj) Apache **mod_php** 내부 리다이렉트 재진입 UAF — PHP가 처리하는 `ErrorDocument 400`과 깨진 chunked `multipart/form-data` POST가 겹칠 때 ② `CVE-2026-150630`(GHSA-q3c8) mod_php에서 `virtual()`·SSI include가 중단된 뒤 깨진 공유 변수·VM 스택 위에서 실행 계속 ③ `CVE-2026-128988`(GHSA-8w5p) 레거시 멀티바이트 문자셋(GBK·GB18030·Big5·Shift_JIS·EUC-TW, Windows 코드페이지 932·936·**949**=CP949)에서 `mail()` 5번째 인자·`escapeshellcmd()` 경유 명령 실행 ④ `CVE-2026-150691`(GHSA-72xx) `opcache.jit`를 켠 서버에서 컴파일 중 프로세스가 종료되면 공유 메모리 포인터 오염. **PHP-FPM·PHP-CGI는 ①·② 대상이 아니고**, JIT는 기본값이 꺼짐이며, PHP와 셸이 모두 C/UTF-8 로캘이면 ③의 시연 경로가 없다. **PHP 8.2는 2026-12-31 보안 지원 종료**로 이번이 마지막 업스트림 보안 릴리즈이고, 10-21 PHP2Shell·11-19 18건 수정도 이 버전에 포함된다. 야생 악용과 국내 노출 규모는 미확인. 읽기 전용 점검 스크립트 `check_php_critical_dec2026.sh`(`--self-test` 39/39) | `PHPSEC` | [KR](81_php_critical_security_release_dec2026/README.md) · [EN](81_php_critical_security_release_dec2026/README_en.md) |
| 12-17 | [은행권 8곳 해킹 — 우리은행 14,175건 · SC제일은행 236명 · AI에 뚫린 2차 인증](reel_28_kr_bank8_breach_dec2026/README.md) — **우리은행** 외부 제휴서비스 신청 시스템이 뚫려 **14,175건**(직원 13,437 + 제휴 신청인 738)이 나갔다. 항목은 성명·사용자 ID·전화번호·이메일이고 주민번호·금융정보는 빠졌다. AI 활용 공격으로 파악됐고 IP는 남미·유럽이며, 10월 국감에서 행장이 방어 비결로 꼽았던 **2차 인증(PC 고유번호 + 생체 인증)이 뚫린 것으로 추정**된다(우회 방식 미공개). **SC제일은행**은 12-13 저녁 인터넷뱅킹 부가서비스 비정상 조회로 고객 **236명**의 인터넷뱅킹 이용자 번호·입출금 계좌번호가 유출됐고 12-14 인지해 서비스 중단·의심 IP 차단, 개별 통지 완료·악용 정황 미확인. 이로써 9월 말 이후 은행 **8곳 · 42,718건**(신한 25,727·우리 14,175·KB 2,210·SC 236·산은 216·하나 89·수협 54·부산 11)이고, 금융당국 집계는 37곳 40건 약 **47만 3,000건**. 여덟 건 모두 본점 코어뱅킹이 아니라 제휴 신청·대출모집인 조회·직원 업무지원·부가서비스·본인정보 조회 같은 **주변부 접점**에서 시작됐다. KB국민은 119명→2,210명으로 늘어 첫 숫자가 최종 숫자가 아니다. 실무 3축: 외부 접점 API의 객체 인가(BOLA/IDOR)·호출량 제한, 계정·세션·IP 축 반복 탐지와 미차단 요청 로그, 바꿀 수 없는 이용자 번호·계좌번호의 악용 모니터링. 읽기 전용 점검 스크립트 `check_bank_edge_auth_hygiene.sh`(`--self-test` 26/26) | `BANK8` | [KR](reel_28_kr_bank8_breach_dec2026/README.md) · [EN](reel_28_kr_bank8_breach_dec2026/README_en.md) |
| 12-17 | [2026 랜섬웨어 트렌드 — AI 에이전트 · 57초 · 이중 갈취](79_ransomware_trend_agentic_dec2026/README.md) — 2026년 11월 전 세계 랜섬웨어 공격 주장이 **1,123건**(전년 동월 대비 +54%, 역대 최대)이고, 9월 등장한 AI 조직 **n0n** 이 두 달 만에 점유율 **10.5%** 로 1위다(Check Point Research). n0n은 150+ LLM에 걸친 코딩 에이전트로 스크립트 829개를 만들었고 API 비용 7,216달러로 93개 기업에 2억 8,370만 달러를 요구했다(SOCRadar). **NemesIIS(CVE-2026-142748)** 패치 다음 날 대량 악용이 시작돼 연결 **57초** 만에 Weaxor가 232개 파일을 `.ROX`로 암호화하고 11초 뒤 441개로 늘었다(ThreatDown EDR). 첫 악용 4시간 25분 뒤 ARTEX 스타일 배포 66개 조직(Bitdefender). 안랩은 최근 1년 DLS 게시 **9,471건**(+43.8%), 제조·산업 1,396건 4년 연속 1위, 2027 키워드 **AGENT**를 제시했다. 국내는 KISA 상반기 신고 **145건**(+76.8%), 한국 표적 조직 11→24개이며 12월 LG에너지솔루션·병·의원 136곳(NightSpire, EMR 유지보수 업체 경유)·제주도시가스·본그룹·인천공항보안 위탁 ERP가 같은 경로로 뚫렸다. 실무 4축: 시간 단위 패치, 위탁·외주 계정 분리·MFA, 운영망 분리 불변 백업, 암호화 전 대량 조회·반출·AI 세션 로그 탐지. 읽기 전용 점검 스크립트 `check_ransomware_readiness.sh`(`--self-test` 28/28) | `RANSOM26` | [KR](79_ransomware_trend_agentic_dec2026/README.md) · [EN](79_ransomware_trend_agentic_dec2026/README_en.md) |
| 12-17 | [아트라스콥코 사이버 사고 · 제주도시가스 랜섬웨어 — 본체가 아니라 외부 연동 접점이 뚫린 두 사고](80_atlascopco_jejucitygas_dec2026/README.md) — 스웨덴 산업장비 기업 **아트라스콥코**가 **12-14 07:00 CET** 그룹 안의 진행 중인 사이버 사고를 감지하고 **인터넷에서 접근되는 애플리케이션 연결을 일시 차단**한 뒤 관계 당국에 통보했다(원인·공격자·유출 여부·복구 일정 미공개). 반도체 진공펌프·가스처리장치의 **에드워드**와 **CSK** 를 산하에 두고, 에드워드는 천안·아산에서 생산해 삼성전자·SK하이닉스·인텔·마이크론·TSMC에 공급하며 **장비 데이터를 24시간 모니터링**하고 고객 운영시스템·공정관리 SW와 연동한다(SMARTLINK). 12-09에는 부산 **노바센**(직원 약 40명) 인수를 완료했다. 같은 주 **제주도시가스**는 **12-10 22시경 외부 인프라 연동 정보시스템**이 랜섬웨어로 뚫려 **위탁 서버 운영업체가 먼저 발견**했고, 회사는 12-11 비정상 접근을 확인해 공격 IP 차단·감염 시스템 격리, 개인정보보호위원회·KISA 신고, 12-14 고객 문자를 마쳤다. 유출 **가능** 항목은 성명·생년월일·연락처·주소·이메일·고객번호, 자동이체 은행명·계좌번호·예금주, 사용량·결제기록이며 **규모는 미공개**(기술적 한계로 고객별 특정 불가). 팹 설비가 내부망에 있어도 **외부 노출 앱·위탁 서버·해외 관계사 공유 데이터**가 공격 표면으로 남는다는 점이 두 사고의 공통점이다. 실무 3항: 외부 노출 앱·원격 유지보수 접점 목록, 협력사·해외 관계사 공유 범위·권한 최소화, 감지 시 차단·무결성 검증·재개 런북. 읽기 전용 점검 스크립트 `check_supplychain_ransomware_hygiene.sh`(`--self-test` 19/19) | `ATLASJEJU` | [KR](80_atlascopco_jejucitygas_dec2026/README.md) · [EN](80_atlascopco_jejucitygas_dec2026/README_en.md) |
| 12-16 | [Oracle24Shell (CVE-2026-127507) — Oracle Database XML DB 인증 전 RCE, 24년 만에 패치](78_oracle24shell_cve_2026_127507_dec2026/README.md) — Oracle Database **기본 설정**에서 DB 계정·비밀번호 없이 원격 명령 실행이 가능한 취약점(**CVSS 3.1 9.8**, CWE-191)이다. 한국 티오리의 자율형 AI 보안 플랫폼 **Xint** 연구팀(윤태식)이 발견해 ZDI(`ZDI-26-1268`)로 제보했고, Oracle이 **2026-12-15(UTC)** 12월 CSPU로 패치했다. 2002년 **9.2.0.1**부터 **23.26.3.0.0**(Free 포함)까지 약 24년간 존재했다. XDB 워커가 HTTP `Authorization` 헤더를 자격증명 검증 **전에** `qmhParseAuth`로 파싱하고, `Authorization: aws ":credential`처럼 여는 따옴표 뒤 콜론이 바로 오면 username 길이 `-1` → 16비트 **`0xffff`** 언더플로 → `username[0xffff]`에 NUL 1바이트 OOB 쓰기(약 64KiB) → 요청 객체 stream 포인터 → `qmh_error` 콜백 → `system()`으로 **`oracle` 계정 권한** 명령 실행. 별도 웹 포트 없이 기본 **TCP/1521** 리스너에 `(PRESENTATION=HTTP)(SERVICE_NAME=<DB이름>XDB)`(Free 기본 `FREEXDB`)로 도달하며 **DB 이름만** 있으면 된다(9.2·10.2는 TCP/8080 XDB HTTP/WebDAV 기본 노출). 영향 `19.3–19.32`·`21.3–21.24`·`23.4.0–23.26.3`, 고정 `19.33+`·`23.26.4+`·21c 12월 CSPU(MOS Doc ID `CPU465`). 같은 CSPU에 `CVE-2026-127506`(9.9)·`CVE-2026-127508`(7.1). 2026-12-16 기준 **야생 악용 미확인**·CISA KEV 미등재·익스플로잇 코드 미공개(write-up·데모만). 취약 코드가 로그인 전에 실행돼 DB 로그인 기록에 남지 않으므로 TCP/1521 연결·호스트 프로세스 로그를 보고, 즉시 불가 시 TCP/1521 신뢰 클라이언트 제한 + 미사용 `(PRESENTATION=HTTP)` XDB 경로 차단(WAF는 1521 트래픽을 못 볼 수 있음). 읽기 전용 점검 스크립트(`check_oracle24shell.sh`, `--self-test` 18/18) | `ORACLE24` | [KR](78_oracle24shell_cve_2026_127507_dec2026/README.md) · [EN](78_oracle24shell_cve_2026_127507_dec2026/README_en.md) |
| 12-16 | [국내 침해·유출 3건 — 온통대전 카드정보 12,259건 · 스마일게이트 6,953건 · 본그룹·인천공항 자회사 랜섬웨어](reel_27_kr_breach_trio_dec16_2026/README.md) — **나이스정보통신** 지역사랑상품권은 12-12 22:00경 **AI 활용 공격으로 추정되는 비정상 접근**으로 해당 계정·경로를 차단했고, 디지털 포렌식 결과 **내부 서버에 카드정보 압축파일이 잔존**했다. 7개 지자체 **13,516건** 중 온통대전 **12,259건**(카드번호만 11,931 · 번호+유효기간 286 · CVC 42), 번호+유효기간·CVC 328명 카드 재발급 권고, 12-16 10시부터 앱 조회, 희망자 보상보험 1년. 김제사랑상품권 18건은 카드 일시정지. 외부 전송 흔적·금융피해는 미확인. **스마일게이트**는 12-13 외부인 비인가 내부 시스템 접근으로 이메일·회원번호 **6,953건** 유출(입점사·회원 계정·고객센터 이용자 이메일, 결제정보·주민등록번호 제외), 공격 IP 차단·해외 로그인 차단·비밀번호 변경 권고. **본그룹**(본죽·본도시락)은 12-12 23:01 랜섬웨어 → **24분 뒤** 관제업체 통보로 인지해 접속 차단, 고객 성명·생년월일·ID·휴대전화·이메일·주소와 임직원 암호화 주민번호 유출 가능성, 본오더·일부 매장 키오스크·POS 장애. **인천공항보안**은 12-10 22:00 더존비즈온 위탁 **ERP AP 서버** 랜섬웨어(DB 미감염, 논리 연동으로 유출 가능성 선제 안내), **인천공항시설관리**는 11-20 **백업서버** 침해로 암호화 데이터 반출 정황 — 두 사고 연관성 미확인, 공항 운영·여객 정보와 무관 입장. 실무 3항: 대행사·위탁 ERP·결제망 분리와 **압축·대량 조회 탐지**, 계정 최소권한·MFA, 격리·카드 정지·조회 창구 오픈 런북. 읽기 전용 점검 스크립트 `check_thirdparty_erp_hygiene.sh`(`--self-test` 18/18) | `KR1216` | [KR](reel_27_kr_breach_trio_dec16_2026/README.md) · [EN](reel_27_kr_breach_trio_dec16_2026/README_en.md) |
| 12-16 | [Kubernetes v1.38 릴리스 — 실무에 닿는 Stable 4선과 업그레이드 3관문](77_kubernetes_v1_38_release_dec2026/README.md) — 정식 `v1.38.0`은 **2026-12-16(UTC) 예정**이고, 이 정리 시점(12-16 09:00 KST)의 최신 공개 태그는 **`v1.38.0-rc.1`**(`v1.37.4`가 Latest, `v1.38.0` 태그는 404)이다. 규모는 **enhancement 69개(Stable 12 · Beta 28 · Alpha 29)**. 실무에 바로 닿는 Stable은 ① 컨테이너별 한도 대신 **Pod 예산 하나**(`spec.resources`)와 **재시작 없는 리사이즈**(`KEP-2837`·`5419`) ② GPU를 통째로 잡지 않고 파티션으로 쪼개 쓰는 **DRA 파티셔너블 디바이스**(`KEP-4815`, 게이트 잠금) ③ informer 첫 목록을 스트림으로 받는 **WatchList**(`KEP-3157`) ④ **kubectl WebSocket**(`KEP-4006`)·**kuberc v1**(`KEP-3104`). AI 쪽은 **WAS의 Job 통합**(`Job.spec.scheduling`, Beta지만 `WorkloadWithJob` **기본 꺼짐**)과 **Dynamic Pods**(`pods/dynamic`, Alpha, `pods/dynamic` update 권한은 기본 롤에 없음). **함정**: ① kubelet이 `cgroupDriver` 필드를 **거부**하고 cgroup driver는 **CRI `RuntimeConfig`** 로 런타임이 보고해야 한다 → 컨테이너 런타임이 **kubelet보다 먼저** 떠야 함(`KEP-4033`) ② cgroup v1 노드는 `failCgroupV1: false` 없이는 기동 실패(`KEP-5573`) ③ TokenReview·SubjectAccessReview 요청이 웹훅에 **전달되지 않음**(`KEP-5793`) ④ `LimitedSwap` 노드에서 Pod request == limit이면 **스왑 0** ⑤ `KUBECTL_*_WEBSOCKETS` 제거, kuberc `name`→`command`. 읽기 전용 점검 스크립트(`check_k8s_138_upgrade_readiness.sh`, `--self-test` 7/7) | `K8S138` | [KR](77_kubernetes_v1_38_release_dec2026/README.md) · [EN](77_kubernetes_v1_38_release_dec2026/README_en.md) |
| 12-16 | [bex-co/bex 공급망 침해 — 공개 GitHub Actions 빌드 로그가 반출 통로](76_bex_github_actions_log_exfil_dec2026/README.md) — 오픈소스 셀프호스팅 배포 플랫폼 **bex-co/bex**(Go, 약 2k 스타)에 12-15 09:26~10:13 UTC 사이 **서명·PR·리뷰 없는 커밋 7개**가 `main`에 직접 들어갔다. CI 스크립트 3곳에 심긴 훅은 `GITHUB_ACTIONS=true` + 특정 시크릿 존재 시 발동해 환경변수·kubeconfig·**K8s Secrets 3개 네임스페이스 전체**(`bex-system/bex-agent-platform-model` 개별 지정)를 수집하고, gzip+Base64로 인코딩해 4,000자씩 `EXFILB64::` 접두어로 stdout에 출력한다. 반출 통로는 외부 서버가 아니라 **그 저장소의 공개 Actions 빌드 로그**다 — 저장소 자체 로그 필터 `public_log.py`에 허용 4줄을 심어 통과시키고, GitHub 시크릿 마스킹은 원문 literal만 매칭하므로 인코딩을 거친 값은 그대로 노출됐다(run `49515784779`, 워크플로 4건 약 **26만 자**). `ssh-hostkey.sh`는 source되는 라이브러리라 cron 워크플로(`17`·`23 * * * *`)가 **매시간** 사람 개입 없이 실행한다. 이그레스 차단으로는 못 잡는다. **함정**: ① 브랜치 보호가 "있어도" 시행이 꺼져 있으면 무서명 직접 푸시가 통과된다(클라이언트 pre-push 훅은 통제가 아님) ② 로그 삭제로는 회수되지 않으므로 **전수 로테이션**만 남는다(로테이션 전 임플랜트 제거 먼저) ③ 12-15 GA **GHES 3.23**은 비신뢰 트리거(`pull_request_target` 등) 캐시 읽기 전용 격리·Dependabot 3일 쿨다운 기본. 읽기 전용 점검 스크립트(`check_github_actions_exfil.sh`, `--self-test` 통과) | `BEXLOG` | [KR](76_bex_github_actions_log_exfil_dec2026/README.md) · [EN](76_bex_github_actions_log_exfil_dec2026/README_en.md) |
| 12-16 | [NGINX HTTP/2 `CVE-2026-123007` — 그리고 GPT-6 Cyber가 실행 중에 다시 고르는 익스플로잇](75_nginx_http2_gpt6_cyber_dec2026/README.md) — NGINX `ngx_http_v2_module`의 HTTP/2 흐름 제어 창이 허용 한도를 넘어 힙 버퍼 오버플로로 이어지는 취약점(**CWE-191·CWE-787**)이다. 영향은 Open Source **1.9.5–1.30.6 / 1.31.0–1.31.8**, Plus `37.1.0-37.2.0.1`·`37.0.0-37.0.7.1`·`R34-R36`, Instance Manager `2.19.0-2.24.1`, Ingress Controller `2026-lts-r1~r10`·`5.0.0-5.7.1`. 점수는 CVSS v3.1 **8.1**(`AC:H`), F5 CVSS v4.0 **9.2 Critical**. 2026-12-15 OpenAI는 이 버그의 라이브 메모리 리더에 **GPT-6 Cyber**를 붙인 익스플로잇을 공개했다 — 고부하 Rocky Linux 서버에서 정적 익스플로잇은 **매 실행 중단**됐지만, 모델은 실행 중에 힙을 읽고 NGINX 소스와 대조해 다른 객체로 우회하며 **매 실행 코드 실행**에 성공했고 OS를 미리 알려주지 않았다. 공개 보고서가 전제한 AVX-512 유무와 무관하게 성립함도 런타임에 판별했다. **패치를 미뤄 온 '복잡도 높음'의 근거가 약해진 것**이 핵심이다. 단 제약은 그대로다 — 약 **128GB** 전송(평문 약 119GiB), 300Mbps 미만은 1시간 연결 한도 초과, 앞단 CDN·프록시가 HTTP/2를 종단하면 재현 안 됨, 권한은 **워커까지**(master·root 미확립). F5는 12-02 **야생 악용 보도만 인지·기술 증거 없음**, CISA KEV 미등재. **함정**: `nginx -v` 배너는 백포트해도 옛 번호라 `dpkg -l nginx`·`rpm -q nginx`로 봐야 하고, 목표는 **1.31.11 / 1.30.9**(12-09 추가 6건 포함). 읽기 전용 점검 스크립트(`check_nginx_http2_backport.sh`, `--self-test` 22/22) | `NGINXAI` | [KR](75_nginx_http2_gpt6_cyber_dec2026/README.md) · [EN](75_nginx_http2_gpt6_cyber_dec2026/README_en.md) |
| 12-15 | [국내 유출 4건 · 유럽 항공 5사 · 창이공항 170만 · NemesIIS — AI 에이전트가 13시간에 미 정부 81대를 뚫었다](reel_26_kr_global_breach_dec15_2026/README.md) — **아트박스 POOM**은 12-09 01시경 **웹방화벽(WAF) 보안 필터를 우회**당해 회원 **4만 6천 명**(이름·아이디·휴대전화·이메일·단방향 해시 비밀번호)이 유출됐다. **제주도시가스**는 12-10 22시경 랜섬웨어로 시스템이 뚫려 자동이체 **계좌번호·예금주·사용량·결제기록**까지 유출 가능 항목에 올랐고, 기술적 한계로 고객별 특정이 불가하다고 밝혔다. **LG CNS uCloud**는 12-06 침해 탐지 때 "유출 없음"에서 12-14 **사번·이름·VM 정보 유출 가능성**으로 정정했고, **스노우피크**는 일본 본사 GMP에서 10-29~11-09 **비정상 회원 검색 API 7,313건**이 발생한 뒤 31일 만에 한국 회원 전체에 안내했다. 해외는 결제대행 **APEXX Global** 침해로 라이언에어 **50만**·Jet2 **7.5만**(결제정보 23명)·버진애틀랜틱 **100명**, 별건으로 위즈에어(이메일·비밀번호 해시)·LOT(클레임 업체 계정 탈취), **창이공항 170만 명 여권정보**가 나갔다. NemesIIS(**CVE-2026-142748**, CVSS 9.8, 12-08 패치)는 다음 날 **AI 에이전트(ARTEX)** 로 13시간에 **65개 기관 81대**에 웹셸, **31대 SYSTEM**, 작업 928건, machineKey 탈취까지 기록됐고 Autohunt 웜은 512 스레드로 74개국을 스캔한다(한국 변종 12-14 확인). 실무는 ① 위탁·본사 연동 계정·API 키 목록화 ② WAF 로그의 **차단되지 않은 요청**·검색 조건 기록 ③ 패치 후 웹셸·machineKey·세션 키 교체 — 읽기 전용 점검 스크립트 `check_thirdparty_waf_hygiene.sh`(`--self-test` 15/15) | `GLOBAL` | [KR](reel_26_kr_global_breach_dec15_2026/README.md) · [EN](reel_26_kr_global_breach_dec15_2026/README_en.md) |
| 12-15 | [Popup Maker 알림 피드 공급망 공격 — 관리자가 wp-admin 을 열기만 해도 실행](74_wordpress_popup_maker_supply_chain_dec2026/README.md) — WordPress 팝업 플러그인 **Popup Maker**가 받아 오는 **공식 알림 피드**가 오염됐다. 알림 content 를 거르는 `wp_kses()` 의 사용자 허용목록이 `<script>` 를 허용해 **notice 491648** 의 인라인 스크립트가 살아남았고, 전역 알림이라 `wp-admin` 어느 페이지에서든 렌더됐다. `manage_options` 세션이 그 화면을 여는 순간 유사 도메인 **`wpopupmakerr[.]com/c-assets/loader.js`** 가 실행되고, 관리자 세션의 업로드 토큰으로 가짜 플러그인 **`WP Uploads Manager`**(`wp-content/plugins/wp-uploads-manager`, `xjox-*.php`)를 설치해 **숨은 관리자·비밀번호 없는 로그인 URL·PHP 실행**을 확보한다. 영향은 **Core 1.17.1~1.24.0**(1.17.0 은 필터 차이로 이 script 만 걸러짐·구버전이라 교체 권고, **1.25.0** 에서 원격 커뮤니티 알림 요청 제거, **Pro 1.2.2** 는 피드 코드 없음·완화책 아님). 최초 악성 업로드 **12-13 23:02 UTC**, **12-14 03:58 UTC** 까지 피드가 계속 서빙. 활성 설치 60만+, 1.25 미만이 절반가량이라 **약 30만 사이트 노출 추정**(감염 수치 아님). **함정**: ① 대시보드를 열지 말고 호스팅 패널·wp-cli 로 업데이트 ② 캐시된 `pum_plugin_notices` 삭제(오브젝트 캐시 포함) ③ 업데이트만으로는 심긴 계정·파일이 안 지워짐 ④ 보고된 흔적이 없다고 깨끗한 사이트가 아님(로더가 임의 패키지 수용). 읽기 전용 점검 스크립트(`check_popup_maker_wp.sh`, `--self-test` 23/23, wp-cli 호출 전부 `--skip-plugins --skip-themes`) | `POPUP` | [KR](74_wordpress_popup_maker_supply_chain_dec2026/README.md) · [EN](74_wordpress_popup_maker_supply_chain_dec2026/README_en.md) |
| 12-15 | [법무부 K-ETA 유출 — 비자포털·하이코리아까지 같은 유형 공격](73_kr_keta_visaportal_hikorea_dec2026/README.md) — 법무부가 **2026-12-13 15:50** 전자여행허가(K-ETA) 홈페이지의 **보안 취약점을 악용한 공격**으로 외국인 약 **1만 2,000명**의 신청 정보가 유출된 것으로 추정된다고 밝혔다. 다음 날(12-14) **비자포털(visa.go.kr)·하이코리아(hikorea.go.kr)** 에서도 **같은 유형의 공격**이 확인됐고 두 사이트의 유출 여부는 조사 중이다. 세 사이트 모두 **법무부 출입국·외국인정책본부**가 운영하는 대민 포털이고, K-ETA는 사증 없이 입국 가능한 **112개국** 대상에 신청서에 **여권 정보·이메일 주소·사진** 등이 들어간다. **미확인으로 남긴 것**: 정확한 규모(1.2만 명은 추정치), 실제 유출 항목, 취약점 유형·침입 경로, 비자포털·하이코리아 유출 여부. 비자포털은 12-14 16:30부터 점검 안내로 접속이 막혔다. 실무 관점은 **패밀리 사이트 동시 점검** — 같은 템플릿·조회 모듈 대조, 비회원 조회의 객체 인가(BOLA/IDOR), 비정상 대량 조회·업로드 검증. 읽기 전용 표면 점검 스크립트(`check_family_portal_surface.sh`, `--self-test` 18/18) | `KETA` | [KR](73_kr_keta_visaportal_hikorea_dec2026/README.md) · [EN](73_kr_keta_visaportal_hikorea_dec2026/README_en.md) |
| 12-15 | [GKE granular NAT — 프록시 없이 네임스페이스별 고정 Egress IP](72_gke_granular_nat_egress_ip_dec2026/README.md) — GKE Standard·Autopilot에서 **네임스페이스마다 고정 Egress IP**를 쓰는 기능이 Preview로 공개됐다(블로그 2026-12-14 UTC, release notes 기준 2026-11-18부터). Cloud NAT의 소스 기반 규칙 위에 Dataplane V2를 얹어, 클러스터 스코프 CRD 두 개로 나눈다 — **`CloudNATGateway`**(`networking.gke.io/v1`, 네트워크·플랫폼 팀이 클러스터당 하나: Cloud Router에 관리형 Public/Private 게이트웨이 생성 또는 기존 게이트웨이 연결)와 **`TrafficSelector`**(`networking.gke.io/v2`, 앱 팀이 네임스페이스마다: `namespaceSelector`+목적지 CIDR, annotation `cloud.google.com/cloud-nat`으로 NAT IP·서브넷 바인딩). 패킷은 ① 네임스페이스 키 부착 → ② 노드 eBPF가 **링크로컬 `169.254.32.0/20`**으로 SNAT → ③ Cloud NAT 규칙 매칭 → ④ 공인 IP·사설 NAT 서브넷으로 최종 변환. **함정**: ① **GKE 1.37.1-gke.2611000 이상 + Dataplane V2 필수**, Cloud Router는 직접 생성 ② **Preview라 GA 일정·SLA·가격·성능 수치 미공개** ③ **기존 클러스터에 켜면 모든 노드풀 재생성** — 비운영에서 먼저 ④ 네임스페이스 단위만(파드·SA 선택자 없음), **게이트웨이당 NAT 규칙 128개**, 노드 대상 방화벽 규칙에 `169.254.32.0/20` 포함, VPC 내부 대역은 목적지 CIDR로 금지, `ip-masq-agent` 자동 비활성화. 읽기 전용 점검 스크립트(`check_gke_granular_nat.sh`, `--self-test` 17/17) | `GKENAT` | [KR](72_gke_granular_nat_egress_ip_dec2026/README.md) · [EN](72_gke_granular_nat_egress_ip_dec2026/README_en.md) |
| 12-14 | [국내 침해·유출 7건 — 한미사이언스 · 본아이에프 · 다올투자증권 · 언론중재위원회 · 부산시설공단 · 온글잎 · 그린피스](71_kr_breach_roundup_dec14_2026/README.md) — 12-07~14에 공지·보도로 확인된 7건. **한미사이언스**는 12-10 03:00 비정상 접근 후 12-14 고객 공지 — 의사면허번호·내과·분과전문의번호, 일부 고객 **주민등록번호·계좌번호**까지 유출 가능 항목(규모 미공개). **본아이에프**는 12-12 23:00 랜섬웨어로 서버 전면 차단, 본오더·일부 매장 키오스크·POS 중단(유출 여부 미확인). **다올투자증권**은 12-13부터 홈페이지·인증 연동 중단(Fi PRO·트레이딩뷰·MCP 불가, 해외 IP 전 차단), HTS·MTS 매매는 정상·유출 없음. **언론중재위원회**는 OS 취약점 악용으로 전자신청 서버 무단 접속·DB 조회 — 침입 의심 12-10 01:22 → 인지 12-11 17:38 **40시간 16분**, 2026년 접수 건의 **신분증·여권·가족관계증명서 사본** 유출 가능성(실제 유출은 확인 중). **부산시설공단** 공영주차장은 옛 서버 악성코드로 안내 대상 **2.2만→2.6만 명**, 2011~2016년 카드번호 60건이 16자리로 잔존. **온글잎**은 DB 접근 설정 결함으로 **10-31~11-29** 로그인 없이 내려받힘(2023년 행사 참여자 포함). **그린피스**는 위탁사 메타엠 해킹으로 후원자 15명 휴대전화번호. 원인이 확인된 건은 모두 **패치 안 된 OS · 남겨 둔 옛 서버 · 무인증 저장소 · 파기 안 된 위탁 기록**에서 시작. 읽기 전용 점검 스크립트(`check_kr_breach_hygiene.sh`, `--self-test` 21/21) | `KR1214` | [KR](71_kr_breach_roundup_dec14_2026/README.md) · [EN](71_kr_breach_roundup_dec14_2026/README_en.md) |
| 12-14 | [AI Hulud — AI 코딩 에이전트 설정 파일을 노린 공급망 웜](70_ai_hulud_agent_config_supply_chain_dec2026/README.md) — 탈취한 GitHub 토큰으로 피해자가 이미 쓰던 레포에 **설정 파일 4개**(`.claude`·`.gemini`의 `SessionStart` hook, `.cursor`의 `alwaysApply` 규칙, `.vscode`의 `folderOpen` 태스크)와 **6.9~7.5MB 로더**(`.github/setup.js`)를 커밋한다. 12-07 01:41~02:25 UTC **44분에 345개 레포(39개 계정)**, 12-10 기준 **400개 안팎(약 50개 계정)**. 커밋은 직전 커밋의 메시지·날짜를 그대로 써서 `git log`에 새 커밋처럼 안 보이고 GitHub push 시각만 다르며, 피해자 계정에 **`deploy-pipeline-action`** 공개 레포를 만들어 토큰이 닿는 워크플로마다 `OPS_GITHUB_TOKEN`·`DEPLOY_PAT` 스텝을 넣는다. 네 도구 모두 **취약점이 아니고** Trust 범위가 조건이다(신뢰한 상위 폴더는 하위로 상속, Gemini CLI Folder Trust 기본값은 문서·버전별, VS Code 자동 태스크는 1.109부터 기본 off, Cursor는 터미널 자동 실행 권한). **함정**: 로더가 토큰 폐기 시 작동하는 `rm -rf ~/` 핸들러를 심어 두어 감염 기기에서 먼저 폐기하면 홈 폴더가 지워질 수 있다 — 열지 않고 확인 → 기기 확인 → 깨끗한 기기에서 회전 → 마지막에 삭제. 읽기 전용 점검 스크립트(`check_ai_hulud_configs.sh`, `--self-test` 7/7) | `AIHULUD` | [KR](70_ai_hulud_agent_config_supply_chain_dec2026/README.md) · [EN](70_ai_hulud_agent_config_supply_chain_dec2026/README_en.md) |
| 12-14 | [텔레그램 '채팅방 이전' 가짜 미니앱 피싱 — 진짜 5자리 로그인 코드를 가짜 화면에 입력](69_telegram_miniapp_phishing_dec2026/README.md) — 업무 단톡방의 "채팅방이 이전됩니다" 메시지와 미니앱 초대를 누르면 가짜 인증 화면이 열린다. **전화번호를 넣는 순간 공격자가 실제 로그인을 걸어** 피해자 폰에 **진짜 5자리 코드**가 오고, 그 코드를 가짜 화면에 넣으면 공격자 세션이 열린다. 탈취된 계정(동료 명의)이 같은 메시지를 다른 방에 다시 뿌린다. 2026-12-12 **KISA 보호나라 권고**에 이어 **경찰청·행정안전부·국가안보실**이 내부 공지를 냈고, 일부 실무진 단톡방은 **선제 폭파 후 재개설**됐다(실제 계정 탈취 피해 신고는 **미확인**). KISA 대응조치 4단계, 2단계 인증·패스키·기기 세션, 공개 IOC `@psychoplus_bot`, 초대 링크 판별 읽기 전용 스크립트(`check_telegram_invite_links.sh`, `--self-test` 12/12) | `TGMINI` | [KR](69_telegram_miniapp_phishing_dec2026/README.md) · [EN](69_telegram_miniapp_phishing_dec2026/README_en.md) |
| 12-14 | [Runpod GPU 컨테이너 탈출 — 파드에서 호스트 VM, 테넌트 볼륨 164TB까지](68_runpod_gpu_container_escape_dec2026/README.md) — H100 파드(Docker in QEMU/KVM, OpenStack Nova)에서 호스트 VM의 **메타데이터 서비스가 인증 없이** 응답했고, `cloud-init`에 든 **`ubuntu` 평문 비밀번호·NOPASSWD sudo·`ssh_pwauth: true`** 로 **호스트 VM root**를 얻었다. 호스트에서 공유 **MooseFS** 루트가 보였고 **378TB 중 164TB 사용·테넌트 볼륨 826개**가 목록으로 노출됐다(연구팀은 `.env` 등 **파일명만** 확인, 내용 미열람). 같은 호스트에서 **인접 GPU 노드·DC 관리망**, **Nebula VPN 키·AWS 키·Datadog 키·VictoriaMetrics 자격증명**, **잔여 이미지 86개(451GB)·overlay2 1,792개(1.4TB)** 도 확인됐다. **CVE 아님**(배포 설정·머신 단위 스토리지 인가 결함). Runpod은 9-19 제보 **1시간 내 차단**·9-28 추가 통제, 12-13 공지로 **EUR-IS-3 한 곳·플릿 0.4%**·90일 로그 연구팀 외 사용 없음, 상세는 12-23 예정. IMDS 차단·`.env` 금지·클라이언트 측 암호화·볼륨 수명 점검, 읽기 전용 스크립트(`check_gpu_pod_isolation.sh`, `--self-test` 11/11) | `RUNPOD` | [KR](68_runpod_gpu_container_escape_dec2026/README.md) · [EN](68_runpod_gpu_container_escape_dec2026/README_en.md) |
| 12-13 | [나이스정보통신 '머니플러스' 1·2차 해킹 & 국내 PG 4사 연쇄 침해 (2026-12)](reel_21_kr_nice_pg_chain_breach_dec2026/README.md) — 11월 웰컴페이먼츠(가맹점 관리자 웹 1,326명·빌링키 포함, 카드번호·CVC 미유출)·NHN KCP(대고객 조회서비스 매출전표 160건)·KIS정보통신(VAN 업무지원 웹 UBMS·셈플러스 862건)에 이어, 12-10 대형 PG사 **나이스정보통신** '머니플러스' 가맹점 정보 유출 및 12-11 추가 방어 중 2차 유출 정황 포착(머니플러스·API·단말기 출고·병원 매입정산 외부 접속 임시 차단, 금융위·금감원 신고, 구체적 유출 항목·건수 및 4개 사 연관성은 조사 중 미확인). 외부 가맹점 포털·정산 API IP 화이트리스트·MFA, PG API 키/웹훅 HMAC·발신 IP 검증, WAF 다중 IP 봇 Rate-Limit 및 킬스위치 읽기 전용 점검 스크립트(`check_pg_portal_api_hygiene.sh`) | `PG보안` | [KR](reel_21_kr_nice_pg_chain_breach_dec2026/README.md) · [EN](reel_21_kr_nice_pg_chain_breach_dec2026/README_en.md) |
| 12-13 | [external-secrets-operator CVE-2026-130877 — 네임스페이스 edit 권한이 클러스터 admin으로](67_external_secrets_operator_cve_2026_130877_dec2026/README.md) — Red Hat **RHSB-2026-022**(12-12 공개, OLMv0 역할 집계 `CVE-2026-133354`)의 ESO 경로. CVSS 3.1 **9.9**(`PR:L`·`S:C`), Red Hat Important. Vault·Akeyless `auth.kubernetes`에서 **secretRef·serviceAccountRef를 둘 다 비우면** 컨트롤러가 자기 SA 토큰을 provider `server`로 POST하고(주소는 검증 없는 문자열, `caBundle`도 테넌트가 설정), 그 토큰은 **전 클러스터 Secret + serviceaccounts/token** 권한으로 `node-kubeconfigs`의 `localhost-recovery`(system:admin)까지 이어진다(재현 4.20.46·4.21.10, ESO 1.2.1). **고정 버전 미발표** — store에 serviceAccountRef 명시, ValidatingAdmissionPolicy Audit→Deny, OLMConfig roleAggregation 중지, 읽기 전용 점검 스크립트(`check_eso_cve_2026_130877.sh`, `--self-test` 8/8) | `EXTSECRET` | [KR](67_external_secrets_operator_cve_2026_130877_dec2026/README.md) · [EN](67_external_secrets_operator_cve_2026_130877_dec2026/README_en.md) |
| 12-13 | [GPT-6.3 Astra — 24시간 지속 작업 모드 · 소리·영상 직접 이해 · 3D→2D 도면](gpt-63-astra-persistent-mode/README.md) — 2026-12-11 공개. Codex `∞` 버튼과 Responses API 베타에서 **한 요청에 최대 24시간**을 주는 persistent mode가 핵심이고, API deadline은 `24h` 하나만 지원하며 reasoning effort를 비워 둔다. 내부 평가는 오픈 수학 67.3→78.5%·KernelGen 1P 60.8→76.5%지만, Artificial Analysis 실측으로는 태스크당 출력 토큰이 **44.6k→83.5k**로 늘고 Intelligence Index는 **63(persistent) vs 64(max effort)** — 짧은 작업에는 손해다. 오디오는 전사 없이 토큰으로, 영상은 프레임을 묶어 처리하며 공식 데모는 테니스 영상의 **라켓 타격 18회·바운스 17회**를 소리로 잡아 3D 궤적을 재구성하고 3D Rear Bracket을 **2D 기술 도면**으로 뽑았다. 실무에서 먼저 볼 숫자는 성능이 아니라 승인으로, 시스템 카드 Respecting Warnings(STOP) 미준수가 **17.41→29.28%**, AgentReplay **12.30→30.25%**, 사이버 등급 **Critical**(Chrome 렌더러 임의코드 실행 90%)이다. 가격은 6.2와 동일(입력 $8·캐시 $0.40·출력 $40/1M), Plus·Pro·Business 사용량 3배. 승인 게이트·토큰 예산·샌드박스 점검 읽기 전용 스크립트(`check_astra_agent_guardrails.sh`, `--self-test` 9/9) | `ASTRA` | [KR](gpt-63-astra-persistent-mode/README.md) · [EN](gpt-63-astra-persistent-mode/README_en.md) |
| 12-13 | [Docker Engine 29.10.2 · BuildKit v0.35.2 — BuildKit CVE 9건, 빌드 캐시 오염과 상태 디렉터리 탈출](66_docker_buildkit_v0_35_2_dec2026/README.md) — 2026-12-10 릴리스. **BuildKit 0.35.1 이하**가 대상이고 **Docker Engine 29.10.1 이하**가 이를 내장한다. 악성 Git 서버가 태그와 다른 커밋을 보고하면 **그 커밋 키로 다른 소스가 캐시**되고(6.7), 이후 같은 데몬의 신뢰 빌드가 그 캐시를 재사용하며 서명·체크섬도 보고된 커밋 기준으로 통과한다. 악성 클라이언트는 상태 디렉터리 밖에 **데몬 권한으로 쓰고**(8.5, `docker`·`buildctl`로는 불가, rootless는 권한 축소), 외부 프런트엔드와 빌드 스텝은 크래시 4건(각 6.7)으로 **데몬의 모든 빌드**를 멈춘다. 같은 릴리스에 Windows 정션 `CVE-2026-115540`, x/net `97044`·`97047`, **CLI 하이브리드 PQC 키 교환 기본 활성화**. KEV 미등재·악용 보고 없음. 엔진 29.10.2·독립 buildkitd v0.35.2로 올리고 API 노출 축소·캐시 정리, 읽기 전용 점검 스크립트(`check_docker_buildkit_2026_12.sh`, `--self-test` 10/10) | `BUILDKIT` | [KR](66_docker_buildkit_v0_35_2_dec2026/README.md) · [EN](66_docker_buildkit_v0_35_2_dec2026/README_en.md) |
| 12-12 | [풀무원 57만 · 나이스정보통신 머니플러스 · 삼성화재/LG 클라우드PC(VDI) — 같은 주에 뚫린 관리 계층 3곳](pulmuone-nice-vdi-dec2026/README.md) — **샵풀무원** 고객 **57만 명**(회원 16.2만·선물하기 1.4만·휴면 39.3만) 정보 유출. 아이디·암호화 비번·이름·연락처·주소에 **배송용 공동현관 비밀번호 5,800여 명** 포함(12-09 20:32 침해, 12-12 공지). 같은 날 **나이스정보통신 머니플러스**는 12-10 가맹점 정보 유출 확인·12-11 2차 유출 정황, 머니플러스·API·단말기 출고관리·병원 매입정산 외부 접속 임시 차단, **규모 미공개**(전자신문 단독). **삼성화재**는 12-08 업무용 VDI 비정상 접근 포착 → 9일 금융당국 신고, 정밀조사 결과 **개인정보 유출 없음**(회사 발표). **LG CNS 클라우드PC(VDI) 관리 서버** 침해 의심은 12-11 **민관합동조사단** 착수(LG엔솔 15개 생산거점 87시간 중단 후 재개). 셋 다 침입 지점이 **관리 계층** — 공동현관·같은 비번 변경, PG API 키·출고관리 권한, VDI 관리자망 MFA·세션 로그 점검 3항 | `DOOR` | [KR](pulmuone-nice-vdi-dec2026/README.md) · [EN](pulmuone-nice-vdi-dec2026/README_en.md) |
| 12-12 | [클로드 듀엣(Claude Duet) — 대기자 명단 해제, 한국 포함 153개국 정식 출시](claude-duet/README.md) — 앤트로픽이 2026-12-10 리서치 프리뷰를 끝내고 **Pro·Max·Ultra·Team에 바로 개방**했다. 요청을 기다리는 챗봇이 아니라 커넥터 15,000+와 원격 브라우저로 **먼저 일을 찾아 처리**하는 에이전트이고, 기본 모델은 **Opus 5.5**, 앱을 닫아도 클라우드 컴퓨터에서 계속 돈다. 실무에서 볼 부분은 승인 구조다 — 이메일·일정·문서 작업의 승인 요청은 리서치 프리뷰 대비 **약 1/3** 줄었지만 **결제·삭제는 그대로 사람이 승인**하고, 실행 직전 모델 밖 classifier가 의도와 맞는지 따로 판정한다. **승인해도 열리지 않는 동작**(증권 거래·계좌 이체·타인 계정), 자격증명 경로(단일 사용 키 → 브라우저 머신, 1Password 연동), 일회용 카드 결제, 민감정보 2단계 반출 통제, 팀 관리자 체크리스트와 제한 사항 정리 | `DUET` | [KR](claude-duet/README.md) · [EN](claude-duet/README_en.md) |
| 12-12 | [기아샵 90만 명 · NHN클라우드 연쇄 유출 — 위탁 커머스와 클라우드 운영 설비 경유](65_kiashop_nhncloud_chain_breach_dec2026/README.md) — 기아 공식 온라인몰 **기아샵** 고객 약 **90만 명**(보도 기준, NHN커머스는 규모 미공개)의 개인정보가 유출됐다. 기아 자체 전산망이 아니라 **기아샵 시스템 운영을 맡은 NHN커머스가 쓰는 클라우드 사업자의 서버 운영 설비**를 통해 들어왔다. 침해 **12-04 18:54~12-05 19:36**, DB 추출 **19:16~19:17 1분**, 외부 반출 **23:29~다음 날 07:31**, 클라우드 사업자 통보 **12-06 22:09**, KISA 신고 12-07, 유출 확인 **12-09 09:15**, 개인정보보호위원회 12-10, 고객 안내 12-11. 유출 항목은 회원(아이디·로그인ID·이름·CI·샵바이 회원번호·닉네임 수정이력)·차량(차대번호·차량번호·모델코드·계약번호·출고일시)·기타(사업자번호·임직원 인증 이메일·구분), 비밀번호·주민번호·계좌·카드·휴대전화·주소는 회사가 언론에 "미포함"으로 설명했고 **공지 본문에는 그 목록이 없다**. NHN클라우드는 원인을 "일부 GPU 드라이버 취약점을 통한 광주리전 컨테이너 침해"로 적고 CVE·드라이버 버전·악성코드·경유 경로는 공개하지 않았다. 수탁사 DB 접근 경로·사고 통보 시간·인증정보 교체 증적 점검, IoC IP(`84.32.70.155`·`66.165.226.43`) 아웃바운드 확인, 읽기 전용 점검 스크립트(`check_ecommerce_saas_hygiene.sh`, `--self-test` 11/11) | `KIASHOP` | [KR](65_kiashop_nhncloud_chain_breach_dec2026/README.md) · [EN](65_kiashop_nhncloud_chain_breach_dec2026/README_en.md) |
| 12-12 | [OpenCLI — 로그인된 크롬을 그대로 쓰는 AI 에이전트 CLI (v2.1.0)](64_opencli_browser_cli_dec2026/README.md) — 쿠키 파일을 내보내는 대신 **로컬 데몬(`127.0.0.1:19825`) + `Browser Bridge` 확장(1.0.28)** 으로 내가 로그인한 크롬을 조작해 사이트를 CLI 명령으로 바꾼다. GitHub **33.2k★**·Apache-2.0·**v2.1.0(12-10 배포)**·내장 어댑터 170+, npm 주간 2.9만·웹 스토어 10만 사용자. **MCP 서버가 아니라 CLI+스킬**(공식 FAQ: "MCP server setup overhead" 없음)이고 자체 LLM이 없어 명령 실행에 모델 토큰이 들지 않는다. 확장 권한은 `debugger`·`cookies`·`<all_urls>` — 읽기뿐 아니라 **글쓰기·DM·팔로우까지 내 계정 권한 그대로** 실행되고 X·Instagram·LinkedIn 약관은 자동화를 금지한다. 데몬에는 비밀값이 없어(WS `/ext`는 `Origin`이 없거나 `chrome-extension://`이면 통과, HTTP는 `X-OpenCLI` 헤더를 요구하지만 그 헤더는 비밀이 아님) 같은 PC의 다른 프로세스가 붙을 수 있고, v2.1.0 체인지로그도 사이트별 어댑터 수정이 대부분이다. 전용 크롬 프로필 분리·`browser close`로 세션 정리·읽기 명령부터, 읽기 전용 점검 스크립트(`check_opencli_safety.sh`, `--self-test` 9/9) | `OPENCLI` | [KR](64_opencli_browser_cli_dec2026/README.md) · [EN](64_opencli_browser_cli_dec2026/README_en.md) |
| 12-11 | [강남언니 7월 추가 유출 — 172만 명 · 상담 조회 API](63_gangnamunni_breach_dec2026/README.md) — 힐링페이퍼가 12-11 고객 안내문으로 **7월 2일~7월 6일 상담신청 정보를 조회하는 연동 기능(API)** 에 비정상 외부 접근이 있었고 **약 172만 명(국내 125만·해외 47만)** 이 유출됐다고 밝혔다. 9월 4일 사고(219,665명)의 약 7.8배이고, 두 사고의 침입 지점이 같은 종류의 상담 조회 연동 기능이다. 유출 항목은 이름·연락처·시술/수술 여부·상담 메모·**상담 시 등록한 사진**·결제 정보 등이며 로그인·결제 비밀번호와 카드번호는 미포함, 사진 항목은 해외 고객 제외. 9월 사고는 당일 포착해 3일 만에 공지했지만 7월 사고는 **개인정보위 조사에서 5개월 뒤에 확인**됐다. 원인·공격자·7월 보상안은 미공개. 객체 단위 인가(BOLA/IDOR)·대량 조회 임계값·민감 이미지 Presigned URL·감사 로그 점검 스크립트(`check_api_idor_audit.sh`, `--self-test` 10/10) | `GANGNAM` | [KR](63_gangnamunni_breach_dec2026/README.md) · [EN](63_gangnamunni_breach_dec2026/README_en.md) |
| 12-11 | [HashiCorp HCP Terraform 비인가 접근 · 서비스 전면 중단 (`HCSEC-2026-64`)](61_hcp_terraform_breach_suspension_dec2026/README.md) — **12-09 16:13 UTC** HCP Terraform(구 Terraform Cloud) 침해 확인 후 **전면 중단**. 12-11 08:00 KST까지 **31시간째 Investigating · Full outage**이고 상태 페이지 업데이트는 **1건**. 영향은 **HCP Terraform · HCP Waypoint** 두 개뿐이고 **셀프호스팅 Vault·Terraform·Packer·Boundary·Consul·Nomad는 범위 밖**이라고 공지에 명시됐다. `releases.hashicorp.com`·IBM Passport Advantage 배포본과 HashiCorp 관리 AWS·Azure·GCP 프로바이더는 무결성 검증 완료, 12-08 갱신에서 Signore1 키 탈취 증거 없음·무단 릴리스 서명 없음. 침투 시점·경로, 고객 **state·변수·시크릿 접근 여부**, 피해 규모, 복구 시점, 12-05 CI 침해와의 연결은 **미확인**. 대응은 state·변수·variable set 자격증명 목록화 → 유저·팀·조직·에이전트 토큰 소유자 → DPC IAM Role·신뢰 정책 → CloudTrail·Azure Activity Log·GCP Audit Logs 헌팅, lock 파일 고정·자동 업그레이드 중지. 읽기 전용 점검 스크립트(`check_tf_secrets_audit.sh`, `--self-test` 11/11) | `HCPTF` | [KR](61_hcp_terraform_breach_suspension_dec2026/README.md) · [EN](61_hcp_terraform_breach_suspension_dec2026/README_en.md) |
| 12-11 | [Fortinet·Palo Alto 방화벽 관리장비 동시 CISA KEV — `CVE-2026-147577` · `CVE-2026-0342` (CVSS 9.6·8.3)](62_fortinet_panos_kev_dec2026/README.md) — 12-09 두 벤더 권고, 12-10 CISA KEV 동시 등재(Fortinet 마감 12-13·PAN-OS 12-24). **Fortinet**: FortiManager·FortiAnalyzer(+Cloud) 7.6.8·8.0.1~8.0.2에서 관리 인터페이스 인증 검사가 어긋나 로그인 없이 관리자 명령이 실행된다(7.2·7.4 비영향, **가상 패치 없음**, 7.6.9·8.0.3 업그레이드). 야생 악용은 FortiManager에서 확인됐고 흔적 파일 `/tmp/a_auth_keys.bak`(`diagnose system filesystem list tmp`)과 공격 IP 4개가 공개됐다. **PAN-OS**: SAML 인증 프로필이 활성 서비스(GlobalProtect Portal/Gateway·관리 인터페이스·Captive Portal·인증 정책·Panorama)에 붙은 PA·VM·Panorama만 대상, 조작된 SAML 응답으로 DoS·재부팅·유지보수 모드와 내부 서비스 요청이 가능하다. Cloud NGFW·SAML 미사용은 해당 없음. 일부 브랜치 고정 빌드가 12-16 예정이라 그전에는 Threat ID 510056·510059·510060(Captive Portal 미보호)이나 SAML 프로필 교체로 막고, Fortinet은 local-in 정책·전 관리자 trusted hosts·관리 인터페이스 비활성화로 임시 차단한다. 읽기 전용 점검 스크립트(`check_fw_kev_2026_12.sh`, `--self-test` 26/26) | `FWKEV` | [KR](62_fortinet_panos_kev_dec2026/README.md) · [EN](62_fortinet_panos_kev_dec2026/README_en.md) |
| 12-11 | [Microsoft IIS 연쇄 제로데이 — `CVE-2026-105519` + NemesIIS `CVE-2026-142748` (CVSS 8.1·9.8)](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README.md) — 12-10 IIS 비정기(OOB) 패치와 12-08 NemesIIS가 **서로 다른 취약점**인데 둘 다 실제 악용 중이고 둘 다 CISA KEV(마감 12-12·12-13). NemesIIS는 ASP.NET이 페이지를 VB로 컴파일하며 **요청 경로의 파일명을 주석에 그대로** 넣는 점을 노려 굽은 따옴표로 주석을 닫고 U+2028로 새 줄을 열어 코드를 심는다(259자 초과 경로는 검사 생략, WinSxS 캐리어 aspx는 VB로 컴파일, 타입 초기화자에서 500 응답 전 실행). 105519는 **Forms 인증 + 구성 기반 접근 제한**을 쓰는 서버에서 경로 동등성 해석이 어긋나 인증 없이 접근 제한을 우회한다. Huntress 12-10 17:00 UTC **3,157대·2,863개 조직**(12-09 532대 → 10분에 100대 추가), 공격자는 whoami 정찰 → `_vti_XXXXXX.aspx` 웹셸 → **machineKey**·연결 문자열 검색 → XMRig. **함정 3**: ① KB5143579 명시대로 Windows OOB와 .NET Framework 12-08을 **둘 다** 설치하고 재부팅 완료(재부팅 전 미보호) ② .NET 업데이트는 **기존 machineKey를 바꾸지 않아** 키 탈취 시 패치 후에도 ViewState·쿠키 위조 ③ 웹셸은 IIS 재시작에도 남고 http.sys 키 유출(iis2bleed)도 12월 누적에 포함. PowerShell 읽기 전용 점검 스크립트(`check_iis_zeroday_2026_12.ps1`, `-SelfTest`) | `IISZERO` | [KR](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README.md) · [EN](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README_en.md) |
| 12-11 | [구글 나노바나나 3 — 이미지 한 장을 레이어로 쪼개 글자만·물체만·배경만 따로 고치기](nano-banana-3/README.md) — 2026-12-08 공개. 탭·낙서·프롬프트로 대상의 픽셀 경계를 잡아 그 부분만 수정하고, 평면 이미지를 배경·사물·글자 레이어로 나누면서 가려져 있던 부분을 주변 질감으로 채운다. HEX 코드로 색을, 폰트 이름으로 서체를 지정하고 투명 배경 PNG(`background="transparent"`)와 텍스트 수정이 되는 레이어 SVG를 뽑는다. 모델 ID `gemini-nano-banana-3`, `image_size` 프리셋으로 1K·2K 네이티브·8K 업스케일, `thinking_level` 3단계, 입력은 다중 참조 이미지와 YouTube·Cloud Storage 영상. 생성·편집물에는 **SynthID + C2PA가 자동 삽입**. Gemini 앱은 18세 이상 무료(한도는 요금제별), 8K 업스케일·Flow 고급 도구는 유료 요금제 기준이며 무료 사용자에게 8K가 열린다는 근거는 확인되지 않음. 프롬프트 예시 3종과 API 파라미터 표 | `NANOBANANA` | [KR](nano-banana-3/README.md) · [EN](nano-banana-3/README_en.md) |
| 12-10 | [Google Chrome `CVE-2026-134401` — Variations 입력 검증 결함, 샌드박스 밖 코드 실행 (CVSS 9.6)](59_chrome_cve_2026_134401_dec2026/README.md) — 11-23 구글이 **보안 수정 1건만** 담아 배포한 Stable `158.0.8127.88/.89` 업데이트. `Variations` 입력 검증(`CWE-20`) 결함으로 **조작된 HTML 페이지를 여는 것만으로 샌드박스 밖** 임의 코드 실행이 가능하다는 CVE 설명, CISA-ADP **CVSS v3.1 9.6**(`AV:N/AC:L/PR:N/UI:R/S:C/C:H/I:H/A:H`). **실제 악용 미확인**·CISA KEV 미등재(12-10 카탈로그 1,821건 직접 조회), SSVC `Exploitation: none`. 공개된 것은 **평문 HTTP 폴백 재현 랩**(11-24, `VariationsService::MaybeRetryOverHTTP()`가 HTTPS 실패 시 HTTP로 재시도 → 브라우저 프로세스가 seed로 채택, 패치 빌드는 `kVariationsHttpFallback` 기본 off)까지이고 코드 실행은 미증명. 패치 `158.0.8127.88/.89`(Win/Mac)·`158.0.8127.88`(Linux)·Extended Stable `156.0.8078.114`·Android `158.0.8127.92`, **업데이트 후 재시작 필수**, 기업 `RelaunchNotification` 정책 예시, 읽기 전용 점검 스크립트(`check_chrome_version.sh`, `--self-test` 12/12) | `CHROME96` | [KR](59_chrome_cve_2026_134401_dec2026/README.md) · [EN](59_chrome_cve_2026_134401_dec2026/README_en.md) |
| 12-11 | [국내 유출·침해 4건 — 롯데온 714만 · 코웨이 7만 8천 · LG 3사 합동조사 · 이수시스템 3,000건](58_isusystem_hr_breach_lgensol_restart_dec2026/README.md) — 11-27~12-10에 확인된 네 건. **롯데온**은 12-05 10:00 비정상 시스템 호출로 불법 로그인이 발생해 12-07 인지·KISA·개보위 신고, **714만 명**(CI만 336만·전체 정보 378만)의 이름·연락처·배송지·**공동현관 비밀번호**·환불계좌가 유출 가능 항목에 올랐다. **코웨이**는 판매인(코디) 앱 인증 취약점으로 12-08 02:13~12-09 00:44 **7만 8천 명**(900명은 카드사·유효기간, 주민번호 미유출). **LG CNS·LG엔솔·LG전자**는 정부가 3사 관련성을 확인하고 '중대한 사고'로 판단해 **12-11 민관합동조사단**이 착수했고, LG엔솔은 15개 공장을 **87시간** 만에 재가동했다. **이수시스템**은 위탁 운영한 에코프로 채용시스템 입사지원서 **파일명 3,000건**(이름·전화번호)이 유출돼 11-27 00:46 발생·07:00 발견·19:11 KISA 신고, HMM·현대코퍼레이션 등 채용 중단. 조회 권한 범위·대량 조회 알림·파일명 개인정보 점검 읽기 전용 스크립트(`check_vendor_upload_hygiene.sh`, `--self-test` 9/9) | `ISUHACK` | [KR](58_isusystem_hr_breach_lgensol_restart_dec2026/README.md) · [EN](58_isusystem_hr_breach_lgensol_restart_dec2026/README_en.md) |
| 12-10 | [국내 유출 3건 — KG모바일 문의 3만6000건 · SOOP 숲토어 668명 · LG CNS 클라우드PC](57_kr_leaks_soop_kgmobile_lgcns_dec2026/README.md) — 사흘 사이 확인된 세 건 모두 **로그인 뒤 조회·관리 화면**이 침입 지점이었다. **KG모바일**은 비공개 1대1 문의 게시판의 '문의 내용 확인하기'(이름+비밀번호)에 **무차별 대입**을 맞아 이름·전화·이메일·**문의 내용** 3만6000건이 나갔고, 11-03 침입을 **12-04** 홈페이지 점검에서야 인지했다(12-05 KISA·12-07 개보위). 본문에 생년월일·유심 배송지·환불 계좌를 적었다면 그 내용도 포함된다. **SOOP 숲토어**는 제휴사 관리 기능 **SQL 인젝션**으로 DB까지 접근해 중복 제외 **668명**의 ID·주문·결제금액·**외부 연동 OAuth 토큰**이 유출됐고, 토큰은 당일 무효화·제휴 앱 비밀키 교체(실명·연락처·비밀번호는 미포함). **LG CNS**는 12-06 새벽 내부망에 **'Read me' 메모장(한국어 "현재 사내 네트워크에서 기술 작업이 진행 중")** 이 남은 랜섬노트 정황으로 계열사 **클라우드PC(VDI)** 가 사흘째 차단됐고, LG엔솔 공장 15곳 중 14곳만 재가동(12-09 20시), 암호화·반출·최초 침투 경로·두 사건 연관성은 **미확인**. 조회 API 시도 제한·파라미터 바인딩(제휴/관리 포함)·토큰 폐기 경로와 VDI 권한 분리, 읽기 전용 점검 스크립트(`check_board_api_hygiene.sh`, `--self-test` 8/8) | `KRLEAK` | [KR](57_kr_leaks_soop_kgmobile_lgcns_dec2026/README.md) · [EN](57_kr_leaks_soop_kgmobile_lgcns_dec2026/README_en.md) |
| 12-10 | [GitHub `gh secure` — 보안 설정 5개 일괄 · Actions 워크플로 로그 시크릿 스캐닝 GA (2026-12-08)](github-gh-secure-actions-log-scanning-2026-12/README.md) — 같은 날 나온 두 발표. `gh secure`는 **공개 저장소 + admin 권한**에서 `gh extension install GitHubSecurityLab/gh-secure` → `gh secure --yes` 두 줄로 **브랜치 보호·비공개 취약점 제보(PVR)·시크릿 스캐닝+push 보호·Dependabot·CodeQL** 5개를 켠다(설정만 변경, 코드 미변경, `SECURITY.md`는 직접). Actions 로그 시크릿 스캐닝은 **실행 완료 후** 로그를 읽어 마스킹이 놓친 지원 프로바이더 패턴을 `location:actions-logs` 알림으로 만든다. 제약: **GitHub Enterprise Cloud + Secret Protection/GHAS 전용, 기본값 OFF(Policies > Advanced Security), 켠 뒤 완료된 실행만, 범용·커스텀·AI 패턴 제외, 비공개·내부 리포 유형별 10건 상한, 자동 삭제 없음**. rulesets 경고·admin:org 스코프·이미 유출된 키 로테이션·읽기 전용 점검 스크립트(`check_gh_secure_readiness.sh`, `--self-test` 5/5) | `GHSECURE` | [KR](github-gh-secure-actions-log-scanning-2026-12/README.md) · [EN](github-gh-secure-actions-log-scanning-2026-12/README_en.md) |
| 12-09 | [한국과학영재학교 재학생 교내 서버 해킹 — 교사 계정 3개 이상, 관리자·세션 전환까지 (2026-12)](kosa-student-hack-20261209/README.md) — 8월 교내 메신저 침입에서 시작해 **약 4개월간** 이어진 접근을 학교가 12-05 학생 제보로 알았다. 학교가 학생들에게 공지한 경로는 **학사 시스템 SQL 인젝션 → 초기 비밀번호(아이디=비번) 그대로인 교사 계정 최소 3개 → 관리자 계정 확보 → 조직도 기능 취약점에 개발자 도구로 요청 조작, 다른 교사 세션 전환**이다. 확인된 유출은 시험 없는 과목(음악 등 예체능) 성적 일부(학생 10여 명), 확인된 조작은 기숙사 외출·외박 기록이며 교사 편지·메신저 열람도 파악됐다. **중간고사 시험지·2028학년도 입시요강 유출은 의혹 단계로 조사 중**(학교: 해당 서버에 시험지 없음·문항 전면 재출제, 입시요강은 승인 전). 교사 계정 정상 로그인이라 4개월간 탐지되지 않았고, 초기 비밀번호·세션/객체 인가·로그인 이후 이벤트 탐지·읽기 전용 점검 스크립트(`check_default_creds_and_session.sh`, `--self-test` 7/7) | `KSAHACK` | [KR](kosa-student-hack-20261209/README.md) · [EN](kosa-student-hack-20261209/README_en.md) |
| 12-09 | [국내 대형 침해 3건 — NHN페이코 606만 · 현대카드 80만 · 병·의원 136곳 NightSpire](kr_mega_breaches_dec2026/README.md) — 12-08 하루에 확인된 세 건. **NHN페이코**는 11-29 NHN클라우드 광주 AI데이터센터 GPU 드라이버 취약점으로 관리자 권한을 잡고 12-05 14~18시 판교 서버에서 빼갔다 — 개인회원 570만+가맹점 36만, 생년월일·성별·국적·CI는 평문, 일부 주민번호·신분증 사본, 로그인·결제 비밀번호·카드정보·암호화 키는 미유출. **현대카드**는 로그인이 필요 없는 '가맹점별 적립률 조회'에서 대량 조회가 찍혀 가맹점주 80여만 건(주민번호·카드 결제정보 미유출, 유출 항목은 조사 중). **병·의원 136곳**은 EMR·PACS 유지보수 업체 원격접속을 타고 들어온 NightSpire 이중 갈취 — 연매출 10% 상당 비트코인 요구, 경찰이 5곳의 암호화 파일 627만여 개 복구. 세 사건의 침입 지점은 클라우드 관리계층·비로그인 조회 API·유지보수 원격접속, 관리계층 패치와 콘솔 IP 제한·응답 필드 및 호출량 제한·원격접속 승인제/MFA/세션 로그 읽기 전용 점검 스크립트 | `KRBREACH2` | [KR](kr_mega_breaches_dec2026/README.md) · [EN](kr_mega_breaches_dec2026/README_en.md) |
| 12-09 | [Kubernetes 컨트롤 플레인 CVE 2건 — GC 서비스어카운트 토큰 탈취 · kube-apiserver RCE](k8s-control-plane-cve-2026-126533-124275/README.md) — 12-08 같은 시각 공개, 둘 다 client-go에서 시작. **CVE-2026-126533 (CVSS 8.8)** 은 오브젝트 하나 만들 수 있는 사용자가 `ownerReferences[].name`에 `/`·`%`를 넣어 GC의 owner 조회를 `pods/services/nodes` proxy 하위리소스로 돌리고, 프록시 요청에 붙은 **GC 서비스어카운트 토큰**이 공격자 엔드포인트로 넘어간다 — 그 토큰으로 전 네임스페이스 Secrets 조회, kubeadm 기본 설정이 해당. 예외는 GC 비활성 · `--use-service-account-credentials=false`+클라이언트 인증서 · KCM 이그레스 API 서버 한정. **CVE-2026-124275 (CVSS 8.0)** 는 CRD `additionalPrinterColumns[].jsonPath`의 `range`를 여러 요청이 동시에 평가하며 공유 파서가 깨지는 문제로, kube-apiserver RCE(빌드·아키텍처 의존) 또는 크래시(모든 빌드). 영향 1.37.0-1.37.3 · 1.36.0-1.36.7 · <=1.35.11, 수정 1.37.4 · 1.36.8 · 1.35.12(**커밋 머지 완료, 릴리스 태그는 아직**). VAP 완화 3종·탐지 쿼리·읽기 전용 점검 스크립트 | `K8SCTRL` | [KR](k8s-control-plane-cve-2026-126533-124275/README.md) · [EN](k8s-control-plane-cve-2026-126533-124275/README_en.md) |
| 12-08 | [GitHub 신규 앱 토큰 8시간 만료 강제(2027-01-05) & Copilot 서버 간 인증(S2S) GA](github-expiring-tokens-copilot-s2s-2026-12/README.md) — 2027-01-05부터 `GitHub.com`·`GHE.com`에 새로 등록하는 GitHub App·OAuth App은 '만료 없는 사용자 토큰' 선택(opt-out)이 영구 폐지돼 8시간 자동 만료 + 일회용 리프레시 토큰(6개월) 구현이 강제됨(기존 앱·기발급 토큰 미영향). 12/3 GA된 Copilot SDK S2S 인증으로 사람 계정 없이 1시간 단기 설치 토큰(`ghs_`) 사용·조직 과금·즉시 차단 가능. K8s 멀티 파드 동시 갱신 경합 주의 및 읽기 전용 토큰·앱 점검 스크립트(`check_github_token_hygiene.sh`) | `GHTOKEN` |
| 12-08 | [TeamViewer 무인증 원격 코드 실행(RCE) `CVE-2026-125690` (CVSS 10.0 · `TV-2026-1017`)](teamviewer-cve-2026-125690/README.md) — 12/7 TeamViewer 공식 권고·NVD 공개. Windows·macOS·Linux·ARM·Android·iOS 전 플랫폼 TeamViewer Remote·Tensor·ONE(Full Client·Host·QuickSupport·Portable 및 레거시 v15.64·v14.7·v13.2) 대상 CVSS 10.0(`AV:N/AC:L/PR:N/UI:N/S:C`) 무인증 RCE 취약점 체인(DEX·Frontline·Engage 제외). 공개 시점 실전 악용·PoC 미확인, 서버 측 신규 파트너 연결 차단은 패치 대체 불가. 데스크톱 `15.84.7+` 패치 컷오프표 및 Linux/macOS/Windows 읽기 전용 점검 스크립트(`check_teamviewer_cve_2026_125690.sh`/`.ps1`) | `TEAMVIEWER` |
| 12-08 | [HashiCorp CI 침해 — 릴리스 서명 키 유출, 새 릴리스 제한 (HCSEC-2026-64)](hashicorp-ci-signing-key-breach-hcsec-2026-64/README.md) — 12-05 13:59 UTC부터 봇 계정 2개(`hc-github-team-secure-vault-core`·`hashibot-web`)가 **12개 hashicorp 저장소**에 `docs-check` 같은 이름의 악성 워크플로·Go 테스트를 푸시했고, **6개 이상 저장소**(Vault·Packer·dev-portal·terraform-provider-aws/google/azurerm + hcp 가능성)에서 시크릿이 CI 밖으로 나갔다. 유출 항목에 **`HC_RELEASES_KEY_PROD`·Signore 서명 자격증명**·Artifactory·Terraform Registry 동기화 토큰·Vercel 토큰이 포함돼 **새 릴리스를 만들고 서명해 배포할 수 있는 경로 전체**가 열렸다. 기본 브랜치·릴리스·게시된 배포본에는 악성 코드 없음(12-07 기준), 그러나 **서명 키가 유출돼 서명이 검증돼도 새 릴리스는 신뢰 근거가 못 된다**. HashiCorp는 12-07 18:51 UTC 공지로 **신규 릴리스 제한**, 키 회전 진행 중. 고정 기준: aws `v6.75.0`·azurerm `v5.16.0`·google `v8.12.0`·hcp `v0.115.0`·Consul `v2.1.1`·Vault `v2.2.2`, `.terraform.lock.hcl` 커밋·자동 업그레이드 중지, IOC 5종·커밋 이메일 로그 점검. 읽기 전용 점검 스크립트 | `HASHI` |
| 12-08 | [Exchange Server SE OWA 제로데이 CVE-2026-145693 — 패치 없음, 5월 완화 재사용, 7월에 지운 서버는 자동 복구 안 됨](exchange-owa-cve-2026-145693/README.md) — 12-06 Microsoft가 OWA의 XSS(`CWE-79`, Spoofing)를 공개했고 **Exploitation Detected**, CVSS 3.1 **9.3 Critical**. 계정 없이 메일 한 통 → OWA에서 열람 → 브라우저 세션에서 JS 실행 → 메일 열람·사용자 이름으로 발송. 영향은 **Exchange SE 전 업데이트 레벨**이고 **Exchange Online은 비해당**, 2016/2019는 지원 종료(ESU도 2026-10 종료)로 영구 취약. 완화는 5월 `CVE-2026-42897`과 **같은 CSP 규칙(M2.1.0)**을 다시 켜는 방식인데, 7월 SU 뒤 제거·차단(`MitigationsBlocked`)한 서버는 **EM이 자동 재적용하지 않고**, 2026-06 SU 이전 빌드는 새 mitigation 파일을 받지 못한다. 확인 `Get-ExchangeServer` → `MitigationsApplied`/`MitigationsBlocked`, 차단 해제 후 재시작, EOMT(`-CVE "CVE-2026-42897"`), IE·Edge IE 모드 보호 불가, 캘린더 인쇄·게시 캘린더 500·인라인 이미지 부작용. CISA KEV 2026-12-07(연방 시한 12-10). 읽기 전용 점검 스크립트 | `EXCHANGE` |
| 12-07 | [한국산업은행 216명 핵심 신용정보 유출 확정 & LF몰·11번가 이커머스 연쇄 유출](reel_20_kr_kdb_ecommerce_breach_dec2026/README.md) — 12/7 공식 확정·개별 통지된 국내 금융·유통권 연쇄 개인정보 유출(한국산업은행 고객 216명 주민번호·계좌번호·퇴직연금 계약번호 등 13종 / LF몰 회원 153,376명 / 11번가 판매자·고객 7,485명) 팩트체크 및 확정·미확인 구분. 객체 단위 인가(BOLA/IDOR)·WAF 대량 조회 Rate-Limit·14일 접근 로그 헌팅 읽기 전용 점검 스크립트(`check_web_api_breach_hygiene.sh`) | `KRBREACH` |
| 12-07 | [Amazon EBS Adaptive Volumes(`gp3a`·`io2a`) & Multi-AZ EBS 실무 함정 — re:Invent 2026 FinOps·RPO 0 가이드](aws-ebs-adaptive-multiaz-2026/README.md) — 실제 저장 데이터(`VolumeConsumedBytes`)만 과금하는 `gp3a`(250GB 초과 최대 50%↓·500GB 초과 자동 최대 28%↓)·`io2a`(최대 25%↓)와 2-AZ 동기 복제 `Multi-AZ EBS`(`gp3` 6-nines·`io2` 10-nines·RPO 0·10초 미만 `FailoverVolumes` API) 실무 가이드. `gp3a` 무료 기본 성능(3,000 IOPS·125MB/s) 삭제·OS `fstrim` 미설정 함정, `Multi-AZ` 2배 요금·수동 전환·ASG/Spot/Multi-Attach/Adaptive 상호 배타 제약 및 읽기 전용 점검 스크립트(`check_ebs_adaptive_readiness.sh`) | `EBSADAPT` |
| 12-07 | [AWS Ops Agent (구 DevOps Agent) re:Invent 2026 대개편 — AI SRE · Constellations · 보안·과금 가드레일](aws-ops-agent-reinvent-2026/README.md) — 12/2 AWS re:Invent 2026 공식 발표로 `AWS DevOps Agent`가 `AWS Ops Agent`로 확대 개편(기존 API·CLI·IAM `aidevops:*` 100% 호환, 구 `Release testing` 종료). 배포 전 PR 위험 분석 `Code Change Risk Analysis` GA(2027-02-02까지 무료), 멀티 팀 협업 `Agent Space Constellations`, 도메인 Specialists(Networking·FinOps·AI Workload Ops·Well-Architected), 채팅 단계별 자동 완화 `Directed Actions`(기본 OFF·운영자 승인 필수). 서울 리전(`ap-northeast-2`) 기본 지원하나 Networking(10개 리전·서울 미포함)·FinOps(`us-east-1` 전용) 프리뷰 예외. 활성 초당 `$0.0083`(시간당 약 `$29.88`), 기본 ON `Fast Agent` 과금 합산·Alert Storm 웹훅 함정 및 EKS/IAM 읽기 전용 사전 점검 스크립트 | `OPSAGENT` |
| 12-07 | [LG그룹 연쇄 사이버 비상 — LG엔솔 전 공장 생산 중단 & LG CNS 클라우드PC(VDI) 침해 의심](reel_19_lg_group_cyber_emergency_dec2026/README.md) — 12/6 LG에너지솔루션 외부 사이버 공격 선제 차단 이후 12/7 오전 DART 공시로 국내외 전 생산시설 가동 중단 확정(공시 매출액 7조 6,616억 원). 12/7 밤 기준 15곳 중 10곳 재가동·경찰 국수본 내사 착수. 이어 LG CNS 운영 일부 계열사 클라우드PC(VDI) 침해 의심 포착·KISA 신고 및 LG전자(로컬 전환)·LG디스플레이(비정상 접속 차단)·LG이노텍 VDI 일시 중단. 두 사건 간 직접 연관성·개인정보 유출 미확인 구분, 공용 VDI 테넌트/AD 격리·IT→OT 방화벽(445/3389)·14일 접속 로그 헌팅 읽기 전용 점검 스크립트 | `LG` |
| 12-07 | [Docker Content Trust(DCT) 영구 종료 (2026-12-08) · Cosign · Notation 전환 가이드](docker-content-trust-shutdown-2026-12/README.md) — 12/8 Notary v1(`notary.docker.io`) 완전 영구 종료(Docker Hub 전체 pull 중 사용 비중 0.05% 미만, 2025-07 발표·2026-07/08 브라운아웃 완료). 기본값 OFF(Opt-in) 환경은 무영향이나, CI/CD 러너·쉘 프로파일·Dockerfile에 `DOCKER_CONTENT_TRUST=1`이나 `docker trust` 명령, 구형 K8s Admission(Portieris·Connaisseur)이 남아 있으면 즉시 pull/빌드 실패. Amazon ECR 자체는 무영향이나 Docker Hub 베이스 이미지 빌드 파이프라인 주의. 불변 `@sha256` Digest 고정, Sigstore Cosign · CNCF Notation(AWS Signer + ECR) · EKS Kyverno/Ratify · Docker Hardened Images(DHI) 전환, 읽기 전용 전수 점검 스크립트 | `DCT` |
| 12-07 | [LG에너지솔루션 랜섬웨어 의심 사이버 공격 — 국내외 글로벌 IT 시스템 전면 차단 (2026-12-06)](lgensol-global-it-shutdown-2026-12/README.md) — 12/6 이른 오전 사내 온라인 IT 시스템에 랜섬웨어 추정 외부 공격이 감지돼 국내외 글로벌 사업장 IT 시스템 전원을 선제 차단하고 KISA 등에 신고(머니투데이·코리아헤럴드 교차확인). 직전 11/27 고객계좌관리시스템(VARS) 일부 임직원 이메일 유출(고객·주민번호·금융정보 미유출)과의 상관관계 조사 중. 공격 주체·암호화/반출 범위·생산라인(OT) 영향은 미확인. 1차 유출 후 14일 SSO/VPN 집중 감시, 전원 차단 전 VLAN 격리·메모리 포렌식 트레이드오프, IT/OT 경계·S3 Object Lock 읽기 전용 점검 스크립트 | `LGENSOL` |
| 12-06 | [GitHub Dependabot 1년 비활성 저장소 취약점 알림 자동 중단 (2026-12-08 시행)](github-dependabot-inactive-pause-2026-12/README.md) — 12/8부터 github.com 전 플랜·GHEC(데이터 레지던시 포함)에서 최근 1년간 활동 없는 저장소의 Dependabot 알림을 자동 일시정지(기존 알림은 삭제가 아닌 archived 보관, 재활성화 시 복원). 브랜치·태그 git push·저장소 생성·알림 수동 활성화 3가지만 활동 인정(GitHub Actions 정기 빌드·Issue·PR은 미인정). GHES·Enforced Security Configuration 강제 적용 조직·엔터프라이즈 해제 금지 정책 예외, 읽기 전용 gh api 전수 점검 스크립트 | `DEPALERT` |
| 12-06 | [BerriAI LiteLLM Proxy 5건 보안 CVE 일괄 공개 (CVE-2026-145672 CVSS 10.0 외 4건)](litellm-proxy-cve-2026-145672/README.md) — 12/6 NVD·GitHub Advisory DB 일괄 등재. Enterprise 무인증 파일 읽기(CVE-2026-145672, CVSS 10.0, /proc/self/environ 외부 전송 → LITELLM_MASTER_KEY·프로바이더 키 탈취, 무료 OSS 단독 미영향)·Azure Entra 6개 키 누락(CVE-2026-145671, 최신 1.108·1.109 브랜치 영향)·Vertex AI 
ertex_ai_credentials 누락(CVE-2026-145673, 조건부 root RCE)·SHA-256 Pass-the-Hash(CVE-2026-145676)·/sso/debug/callback XSS(CVE-2026-145674). 권장 패치 
1.108.26/
1.112.2 이상, WAF 11개 키 차단·EKS Egress 화이트리스트·읽기 전용 점검 스크립트 | LITELLM |
| 12-07 | [NHN클라우드 침해사고 — 엔비디아 GPU 드라이버 취약점 경유, 전남광주 데이터센터 일부 서버](reel_18_nhn_cloud_dc_dec2026/README.md) — 12-06 공지로 **외부인 비인가 접근·악성코드 설치** 확인, KISA 신고·긴급 조치. 최초 침입 시도는 **11-29**로 특정, 경로는 **엔비디아 GPU 드라이버 취약점**, 영향은 **전남광주 데이터센터 일부 서버**. 일부 기업 고객 클라우드와 해커 외부 서버 사이 **통신 흔적** 발견, **고객 개인정보 유출은 아직 미확인**. 업체는 해커 접속 **외부 IP 차단**·유출 의심 **관리자 권한 삭제**. **특정 CVE·피해 고객사·서버 대수는 미공개**. GPU 드라이버·Container Toolkit 버전, 11-29 이후 이그레스, 권한·키 회전 점검 스크립트 | `NHNCLOUD` |
| 12-06 | [Prometheus v3.17.0-rc.0 — Remote Write 2.0 모드 2개 · 메타데이터 리라벨링 · PromQL UTF-8](51_prometheus_v317_rc/README.md) — RC 공개(태그 이름 2026-11-30, 공개 2026-12-01), PR 188·파일 362·+41,942/-20,606으로 **최근 5개 마이너 중 최대 코드 변경**. `remote_write.mode`에 실험값 `stateless`/`stateless-st`(PR 20098, v2 Request에서만) — `stateless`는 metadata-wal-records 또는 type-and-unit-labels가 필요하고 클래식 히스토그램 float·타입 미지정 시리즈·짝 없는 exemplar를 버리며, `stateless-st`는 st-storage까지 요구하고 시작 타임스탬프 없는 누적 시리즈를 버린다. `--enable-feature=metadata-relabeling`으로 `__type__`·`__unit__`·`__help__` 노출(PR 20101), Recording Rule `metadata` 블록(PR 20243)·자동 추론(PR 20274), 알림 라벨 정리(PR 20407). PromQL은 점(.)·UTF-8 이름을 따옴표 없이 기본 허용(PR 20169·20345, 출력은 따옴표 기본), `bitand`/`bitor`/`bitxor`(PR 19827), NHCB 클래식 조회(PR 18048), OpenMetricsText 2.0 RC 스크레이프(PR 20091). 보안 3건(Go 1.26.10 CVE-2026-111943 · x/net v0.62.0 · `/graph` 오픈 리다이렉트). 읽기 전용 준비 상태 점검 스크립트 | `PROM317` |
| 12-06 | [Amazon Q Developer · Language Servers for AWS 5건 보안 권고 (2026-206-AWS)](aws-language-servers-2026-206-aws/README.md) — MCP 승인 지문 누락(`CVE-2026-137931`)·`OR` 로직 오류(`CVE-2026-137932`)·코드 리뷰 도구 무승인 OS 명령 주입(`CVE-2026-137933`, CVSS 4.0 8.5, VS Code·JetBrains 한정)·심볼릭 링크 경계 우회(`CVE-2026-137934`·`137935`). 공식 우회 조치 없음, `v1.81.0`(`@aws/lsp-codewhisperer 0.0.130`) 이상 업그레이드 + IDE 완전 재시작 필수. 읽기 전용 런타임·MCP·심볼릭 링크 점검 스크립트 | `AWSLSP` |
| 12-06 | [국내 유출 3건 — 공소청 13,927명 · 이나인페이 258명 · 골프존카운티 예약정보](reel_17_kr_breach_trio_dec2026/README.md) — 하루에 올라온 세 건. 공소청 직원 복지 사이트 '복지징검다리'에 **12-04 비정상 접근**, 전현직 **13,927명**의 이름·소속·직급·전현직 여부 유출. KICS 등 내부망과 분리돼 사건 처리 영향 없음, 검사 사칭 보이스피싱 주의(신고 010-3570-8242). 이나인페이는 25억 원 탈취 사고 **추가 조사**에서 고객 **258명·407건**(주민번호·계좌번호·주소·이메일·휴대전화), **12-09 상장 일정 잠정 보류**. 골프존카운티는 **12-01 인지·차단 → 12-03 공지**, 라운드일자·티타임·내장자명·그린피 등 **예약정보 8종 유출 가능성**(비밀번호·결제정보 제외, 실제 반출은 조사 중). 세 건 모두 침입 경로·취약점 유형 미공개. 외부 접점 쿠키 Domain·MFA·조회 API 응답 점검 스크립트 | `KR3BREACH` |
| 12-06 | [금융권 몸값 불응 가이드라인 초안 · 11번가 7,485명 · 웅진씽크빅 212건](50_kr_finance_ransom_guideline/README.md) — 금융당국이 전 금융사에 보낸 초안에 **KISA 복호화 비용 지급 금지 권고**가 들어가 사실상 몸값 불응이 원칙이 됐다(법적 구속력 없음, 내년 시행 예정). 같은 문서가 포렌식 보존(초기화·재설치·로그 삭제 금지, 메모리·디스크 우선), 대표이사 위원장 대응위원회 의무, 격리·배포 중단·DR 전환 권한 사전 부여, 독립 조직의 개선 이행 검증(원인 조직 단독 종결 금지), 재기동·화면 접속만으로 복구 불인정, 제3자 사고 동일 기준을 요구한다. 같은 주 11번가 7,485명(판매자 약 80%, 이름+휴대폰 61건, 아이디·비밀번호·카드 미유출)과 웅진씽크빅 212건(자녀 이름·생년월일·진단 이력, 직원 비밀번호) 공지. 두 사고 침입 경로 미공개. 로그 보존·감사 로그·DR·백업 불변성 읽기 전용 점검 스크립트 | `NORANSOM` |
| 12-06 | [Node.js undici · RabbitMQ OAuth2 · MCP 서버 3종 — 12월 첫 주 패치 묶음](49_nodejs_rabbitmq_mcp_patches/README.md) — undici가 cross-origin 리다이렉트에서 첫 요청의 TLS `servername`을 지우지 않아 두 번째 호스트 인증서를 첫 이름으로 검증(`CVE-2026-141996`, 7.4, `fetch()` 미영향), HTTP/2 `stream()` 업로드 중 세션 종료로 프로세스 종료(`CVE-2026-139829`, 7.5). RabbitMQ management의 `/js/oidc-oauth/token-endpoint`는 호출자 인증 없이 브로커 `client_secret`을 붙여 임의 scope JWT를 발급(`CVE-2026-144233`, CVSS 4.0 9.1, Management API와 AMQP 0-9-1이 모두 통과). MCP는 git 서버 `.git/config` 필터로 읽기 도구가 명령을 실행(2026.11.18, LFS 2026.11.27), AWS API MCP가 다른 앱 토큰 수용(`CVE-2026-115413`, 7.3 → 1.6.0), ruflo SSRF(3.71.4). 셋 다 야생 악용 보고 없음, 읽기 전용 점검 스크립트 | `NODEPATCH` |
| 12-06 | [OpenTelemetry OBI v1.0 — 코드 없이 붙였더니 요청당 CPU 25%](48_opentelemetry_obi_v1/README.md) — Grafana Beyla 기증에서 시작한 eBPF 계측이 2026-10-30에 첫 안정판(v1.0.0)이 됐다. Config v2와 텔레메트리 스키마 호환을 1.0 계약으로 걸었고, Config v1은 동결. STCLab SRE팀이 C 데몬(약 2,400 req/s, 운영 CPU 한도)에 직접 붙여 잰 요청당 CPU는 41.6 → 51.8µs(**+25%**)이고 그중 2/3는 기본 비활성인 W3C `traceparent` 헤더 추적 비용, 샘플링을 켜도 프로브는 매 요청 실행된다. 커널 큐 대기 누락(10초 타임아웃 요청을 0.125ms 200 OK로 기록), 쿼리스트링 전체 캡처(세션 토큰 스트립 필요), Java 가상 스레드 로그 상관 미지원, Pod 재시작 후 메트릭 누락·부모-자식 스팬 역전. 고트래픽 코어 상시 제외·저트래픽 CPU 한도 약 1%·장애 시 2시간 확장 규칙과 읽기 전용 점검 스크립트 | `OBI10` |
| 12-05 | [AWS Credential Daemon(credsd) — `~/.aws` 평문 키를 하드웨어 키체인으로](aws-credential-daemon-credsd/README.md) — 같은 uid로 도는 AI 코딩 에이전트는 `~/.aws/`의 평문 액세스 키·세션 캐시를 그대로 읽고, Sign-In 세션이 최대 90일까지 설정되면서 노출 창이 길어졌다. credsd가 장기 키를 macOS 데이터 보호 키체인·Linux TPM 2.0에 봉인하고 요청마다 단기 세션만 발급하며 커널 uid·pid·실행경로를 로컬 감사 로그에 남긴다(Apache 2.0, AWS CLI v2 프리뷰). `aws sso login`·기존 키 자동 이전·SDK 직접 읽기는 아직 미지원(`credential_process` 우회), scope-down 상한은 블로그·개요문서·명령문서 서술이 서로 달라 배포 전 확인 필요. 읽기 전용 점검 스크립트 | `CREDSD` |
| 12-05 | [국내 주변부 접점 유출 5건 — 인터넷우체국·세계일보·프리티·효성에프엠에스·서울대 도서관](kr-edge-breach-dec2026/README.md) — 다섯 건 모두 본 서비스 인증이 아니라 옆 화면이 경로였다. 인터넷우체국은 회원가입 없이 열린 배달장소 조회에 해외 100여 개 IP로 임의 13자리 등기번호를 반복 입력해 8일간 73만여 명(이상 징후는 11-23, 시작 엿새 뒤), 세계일보는 2016-09~2026 지원서 전부와 임시저장 건까지 유출(증명사진·자소서·CI, 주민번호·계좌는 미수집), 프리티는 업무시스템 경유 DB로 5만 7,731명(수정 공지에서 규모 추가), 효성에프엠에스는 연동 프로그램 접근정보 노출로 가린 계좌·카드번호, 서울대 중앙도서관은 학번·소속·주소 10개 항목. 무인증 조회 호출량·열거, 레거시 지원서 보유, 연동 자격증명 점검 스크립트 | `EDGE5` |
| 12-05 | [Calico FlexVolume 컨테이너 탈출 — 대소문자 하나로 노드 root](calico-flexvolume-cve-2026-129109/README.md) — Tigera Operator가 모든 Linux 노드에 기본 설치하는 FlexVolume 드라이버(`nodeagent~uds`)를 kubelet이 root로 실행하는데, API 서버는 예약 볼륨 옵션 키를 철자 그대로만 막고 드라이버는 Go `encoding/json`으로 대소문자를 무시해 매칭. 대소문자만 바꾼 키에 `../`가 든 pod UID를 넣으면 경로 검증 없이 호스트 루트를 파드에 읽기·쓰기로 바인드 마운트(`CVE-2026-129109`, CVSS 4.0 9.4 Critical). restricted 프로필이 없는 네임스페이스와 파드 생성 권한만 있으면 되고, 컨트롤 플레인 노드면 CA 개인키까지. 수정 3.32.4·3.33.1 / Operator v1.42.8·v1.44.1, **3.31.x는 수정 빌드 없음**, `flexVolumePath: None`으로 바꿔도 커스텀 경로 바이너리는 남음, 읽기 전용 점검 스크립트 | `CALICO` |
| 12-04 | [국내 금융·MSP 연쇄 유출 5건 — 솔트웨어 AWS 키·ISMS-P 취소 심사](kr-msp-finance-breach-dec2026/README.md) — 솔트웨어 FitCloud 계정 1개 도용으로 관리자 자격 탈취·고객사 AWS 액세스 키 유출 판단(규모 미공개), NH투자증권 누적 7,901명(고객 2,859 추가), 웰컴페이먼츠 1,327명 중 35명 마스킹 카드번호·빌링키, 쿠팡 12-09 ISMS-P 취소 청문(3,755만 명), 산업은행 퇴직연금 유출 가능성 조사(12-05 현장점검). 9월 말 이후 은행 8곳, 읽기 전용 AWS 자격증명 점검 스크립트 | `MSPKEY` |
| 12-04 | [Linux 커널 IPv6 netfilter 우회 — 21년 된 `u8` 하나](linux-netfilter-cve-2026-139281/README.md) — 단편화된 IPv6 확장 헤더 체인이 255바이트를 넘으면 Next Header 오프셋이 `u8`에서 잘려(287→31) 재조립이 엉뚱한 바이트를 덮고, conntrack은 UDP 53으로 기록하는데 커널은 UDP 9999로 전달. `CVE-2026-139281`(CVSS 9.1 Critical, Ubuntu는 Medium 6.9), 2.6.15부터 21년, 수정 5.10.275·5.15.226·6.1.193·6.6.163·6.12.119·6.18.65·7.3.6·7.4-rc1, Debian stable·Ubuntu 표준 커널 아직 취약, RHEL 8만 errata, 읽기 전용 점검 스크립트 | `NETFILTER` |
| 12-03 | [GitHub Actions `pull_request_target` 기본 차단 시행 (2026-12-02)](github-actions-prt-default-block-2026-12/README.md) — 12/2부터 GitHub Free·Team·GHEC 공개 저장소의 `pull_request_target` 워크플로우 기본 차단(11/9·11/16 브라운아웃 후 영구 발효), Private·Internal·GHES 예외와 `workflow_run`·`issue_comment` 사각지대, `actions/checkout@v7`·Read-Only 캐시, AWS IAM OIDC `sub` 조건 강화와 로컬·조직 전수 점검 스크립트 | `PRTARGET` |
| 12-03 | [레진엔터테인먼트 324만 건 유출 — 클라우드 이전 뒤에 남은 데이터](lezhin-324m-cloud-migration-leak/README.md) — 2024년 6월 이전 가입 고객의 ID·생년월일, 암호화 저장된 이름·전화·주소·환불계좌, 문의 이력(약 324만 건 + 문의 4만 9,000건, 11/30 확인·12/3 개보위 신고), 비밀번호 미유출과 미공개 범위, 마이그레이션 후 잔여 볼륨·스냅샷·AMI·이관용 버킷·스테이징 DB 점검표와 읽기 전용 점검 스크립트 | `LEZHIN` |
| 12-03 | [AWS re:Invent 2026 — 에이전트 통제 4종](aws-reinvent-2026-agent-guardrails-iam/README.md) — Greenlight(Preview, 7개 리전)가 자연어 규칙을 결정론 규칙으로 바꿔 Strands Box·AgentCore Gateway에서 호출마다 판정, IAM for Agents가 에이전트별 SPIFFE 신원과 CloudTrail 추적(EKS는 바레인·UAE 제외 추가 비용 없음), Bedrock Gateway가 사용자·그룹·IAM 역할별 $ 한도로 모델 앞 차단(Gated Preview), Ergo는 $1/$3·400+ tok/s·1M 컨텍스트(자체 라이선스, MaaS 매출 $20M 초과 시 별도 계약). 엔진 밖 경로와 분할 요청은 직접 조건을 넣어야 한다는 제약까지 | `GREENLIGHT` |
| 12-02 | [런타임 보안 3건 — Django4Shell · Istio 1.30.9 · Node.js 12/9 예고](runtime-security-django4shell-istio-node-2026-12/README.md) — Django 6.1.4/6.0.11/5.2.20(`RasterField`에 넣은 JSON이 GDAL로 파일을 쓰고 다음 워커가 실행, staff+PostGIS+`EHdr`+쓰기 가능 CWD, `GeometryField`는 안전), Istio는 7건 수정(인증 없이 istiod 종료 8.6, SAN 위장으로 TLS 키 8.2, ambient ztunnel 정책 우회 6.8), Node.js 12/9 26·24·22 HIGH 예고, 읽기 전용 점검 스크립트 | `RUNTIME` |
| 12-01 | [앤트로픽 6주 연기 · 오픈AI 초지능 상한 제안 — 2026-11-30 두 문서 정리](ai-frontier-pause-2026-12/README.md) — 프리트레이닝 11월 → 2027년 1월(최소 6주·사고 때문 아님·1월 미달 시 추가 연기), 내부 보안 이슈 18,000건 수정·인력 100명 이상 이동·제한 클러스터, 14일 대기 시범과 법안 60~90일, 오픈AI 원칙 2개·퍼플렉시티·관측 기준(숫자·감독 주체·집행 수단 없음), 규제 포획 비판·반독점 소송·CivAI 반론, 사내 도입 4항목 체크리스트와 문서 변경 감시 스크립트 | `AIPACE` |
| 12-01 | [모두의 AI 12/15 출시 · 금융권 AX 추진방안 — 기대보다 먼저 볼 네 가지 우려](korea-ai-agent-concerns-2026-12/README.md) — 27개 기관 46개 공공과제(올해 31·내년 15), '외산 유료 90%' 주장과 비공개 비교 기준, 내년 1월 본인계좌 이체 샌드박스와 지급지시업 신설, 망분리 해제·개인신용정보 동의규제 개선, 환각 때문에 아직 상품 설명에 AI를 못 쓴다는 금융위 문장과 2027 상반기 책임 가이드라인, 12/1 유출 6건, 위임 범위·로그·승인 게이트 점검 스크립트 | `KOREAAI` |
| 12-01 | [Gemini 4 Carbon이 푼 3D 하트비거 덮개 추측 — 14에서 8로, 남는 건 검증 범위](gemini-hadwiger-conjecture-2026-12/README.md) — arXiv:2611.32334(v1 11-24, v3 11-27), 상한 14→8(정육면체가 8개 필요), Google 하네스가 찾고 에이전트가 Lean 4 15,025줄로 형식화, 커널 통과가 보장하는 층과 아닌 층 | `HADWIGER` |
| 12-01 | [OpenAI vs 애플 — AI 기기 기밀 유출 맞소송, 양쪽 다 영업비밀 주장](openai-apple-trade-secrets-2026-12/README.md) — 애플 소장(Dkt.1, 7/10)과 OpenAI 반소(Dkt.217, 11/27, 81쪽·청구 12건), 반납 안 된 업무 맥북·동선 기기·인증 버그와 6개월 직원의 개인 계정 전송, 개인 iCloud·iMessage 관행·공급업체 압박, 10/16 합의 명령과 11/30 영업비밀 481건 확대 신청, 퇴사 통제·개인 계정 경계 점검 스크립트 | `APPLEAI` |
| 12-01 | [12/1 국내 금융·공공 사고 5건 — 확인된 것과 아직 아닌 것](kr-dec01-breaches-2026-12/README.md) — NH투자증권 5,102명(임직원·협력사 5,042 + 고객 60)·한화생명 288명·삼성증권 VOC 12,168명(8,241 → 2차 검증 +3,927)·저축은행 67개사 조회 중단·해외 IP 차단·인터넷우체국 73만여 명, 취약점 유형 미공개 구분과 웹 접점·첨부파일·해외 IP 체크리스트 | `DEC01KR` |
| 12-01 | [2026년 12월 보안·클라우드 행사 모음 — 7곳의 날짜·참가비·등록 링크](december-2026-events/README.md) — 국내 4(해킹방지워크샵 12/3 무료·사전등록 12/2 17:00, 침해사고 정보공유 12/9, 핀테크 정보보안 12/10, Secure Korea 12/11)·해외 3(re:Invent 12/4까지 온라인 무료, Black Hat Europe 12/7–10 £2,149, 40C3 12/27–30 200€), 참가비 미공지 구분과 Black Hat MEA 2027년 5월 연기 | `DEC2026` |
| 12-01 | [CVE 3종 통합 — 문은 셋, 실수는 하나](cve-trio-docker-openshift-kiro-2026-12/README.md) — Docker Sandboxes `CVE-2026-136998`(8.2, v0.43.0~v0.55.0 미만, 승인이 서비스 이름에만 묶임) · OpenShift oauth-proxy `CVE-2026-140330`(7.4, 디코딩 경로로 검사·원본 경로 전달, errata 없음) · AWS Kiro Web `CVE-2026-136267`(8.8, 읽은 문서의 도구 호출이 동의 없이 실행, 서비스 측 수정), 세 건 비교표와 읽기 전용 점검 스크립트 | `CVETRIO` |
| 12-01 | [React2Keys — React2Shell로 5만 개 자격증명 탈취, 패치 다음이 진짜](react2keys-react2shell-campaign/README.md) — 400개 조직·19,000대·50,000+ 자격증명(CVE-2025-55182, CVSS 10.0), CT 로그 3분 폴링·인증 없는 POST 1회, `bluelocale-foothold` SSH 키, 수정 버전 표와 로테이션 순서 | `REACT2KEYS` |
| 12-01 | [국내 금융·공공 3건 — 차단은 왜 두 번 실패했나](kr-finance-epost-breach-dec2026/README.md) — 한국투자저축은행 86,611명(1차 86,433 + 재유출 178)·인터넷우체국 73만여 명·신한베트남 유출 0건, 비회원 조회 API의 BOLA·호출량·차단 후 재현 테스트·격리 런북 | `KRSEC` |
| 12-01 | [RSA-2048 "해독설" 팩트체크 — 머스크의 7단어와 실제 공개 기록](musk-rsa2048-rumor-factcheck/README.md) — 증거 0건, 공개 최고 기록은 RSA-896(2,048 GPU·10.07일·30 GPU-년), 본인 "실사용 RSA-2048 영향 없음·RSA-1024는 취약", AES·비트코인·TLS 1.3 무관와 NIST 2030/2035 인벤토리 | `RSA2048` |
| 11-30 | [2026년 11월 결산 — 국내외 유출 15건과 '서류는 통과했다'](korea-breach-closing-2026-11/README.md) — 한전 152만 평문·우체국 하루치 11만 3,855명·올리브영 790명+240만 건·금보원 48개사, 1~10월 신고 1,019건(작년 2.3배), 점검표가 놓친 4개 지점과 복호화 지점 인벤토리 | `NOV30` |
| 11-30 | [Gmail 외부 도메인 ‘Send as’ 2027년 1월 완전 종료 — Cloudflare · AWS SES · DMARC 전환 가이드](gmail-sendas-sunset-2027/README.md) — 외부 계정 Send as·웹 POP·Gmailify 종료, Workspace·수신 포워딩 예외, 대안 4종 비교와 비공식 확장 OAuth 탈취 주의 | `SENDAS` |
| 11-30 | [GitHub AI 보안·에이전트 트렌드 4선](github-ai-security-agents-2026-11/README.md) — Claude-BugHunter(28.3k★)·PyRIT v1.2·OpenSandbox/CubeSandbox·Hody, 공격 검증·실행 격리·증거 마스킹 3계층 비교와 도입 전 점검 4 | `AISEC` |
| 11-29 | [`mcp-server-kubernetes` 권한 우회 · `--server` 토큰 탈취 (`CVE-2026-46519` · `CVE-2026-61459`)](k8s-mcp-cve-2026-61459/README.md) — `tools/list`만 막고 `tools/call`은 통과, `--server` 인자 주입으로 Bearer 토큰 유출, 3.9.0+ | `K8SMCP` |
| 11-30 | [Cacti `4HTTP2ROOT` — 게스트 계정에서 4번의 요청으로 RCE](cacti-4http2root-zeroday/README.md) — 1.2.31 이하·Guest 활성 시 비인증 실행, 11/27 실제 악용 포착, 1.2.32 전까지 게스트 차단·수동 패치(8910e2a) | `CACTI` |
| 11-29 | [AWS re:Invent 2026 — 키노트 5개와 보안 트랙 실무 가이드](aws-reinvent-2026-guide/README.md) — 한국시간 키노트 일정·연사, 보안 세션 120개 중 먼저 볼 12개, 사내 에이전트 점검 5항목 | `REINVENT` |
| 11-29 | [양자내성암호(PQC) — 인증서는 그대로, TLS 키 교환만 `X25519MLKEM768`](pqc-hybrid-tls-x25519mlkem768/README.md) — `openssl s_client` 한 줄 확인법, 네이버·카카오 적용 실측, NGINX·클라우드 적용과 ClientHello 분할 함정 | `PQC` |
| 11-29 | [Docker Engine, `docker cp` 하는 동안 `:ro` 마운트가 열린다](docker-engine-cve-2026-135124/README.md) — TOCTOU 경쟁 컨디션, 29.10.1 미만, 앱 이미지 교체로는 해결되지 않음 | `DOCKER` |
| 11-28 | [클로드가 푼 리만 가설, 암호는 뚫렸나](claude-riemann-hypothesis-security/README.md) — RSA-2048·ECC·PQC 무영향, 1024-bit RSA 수명과 4단계 점검 | `RIEMANN` |
| 11-28 | [한전 '저장은 암호문, 유출은 평문'](kepco-plaintext-exfiltration/README.md) — 암호키 유출 없이 복호화된 평문 65만 명분 | `PLAIN` |
| 11-28 | [국내 연쇄 해킹 4건](kr-breach-domino-2026-11-28/README.md) — 인터넷우체국·다나와·이나인페이·과기공제회 | `DOMINO` |
| 11-27 | [Traefik mTLS 헤더 우회](traefik-mtls-cve-2026-137480/README.md) — `Ssl-Client-*` 헤더 위조, 3.7.18 | `MTLS` |
| 11-27 | [Jenkins Script Security 샌드박스 탈출](jenkins-script-security-cve-2026-136835/README.md) — `@Builder` 컴파일 타임 실행 | `JENKINS` |
| 11-27 | [AI 에이전트 게이트웨이](ai-agent-mcp-envoy-gateway/README.md) — Workspace MCP 의무화와 ELB for Envoy | `MCP` |

## 컬렉션 바로가기

- [🚨 국내 보안사고 & 개인정보 유출](#kr-breach) — 42편
- [☸️ Kubernetes · 클라우드 · 네트워크](#k8s-cloud) — 27편
- [🔧 CI/CD · 공급망 · 런타임](#cicd) — 24편
- [🤖 AI 보안 · 실무 가이드](#ai-guide) — 36편
- [바로 쓰는 점검 스크립트](#quick) — 복사해서 실행하는 점검 명령

<a id="kr-breach" name="kr-breach"></a>
## 🚨 국내 보안사고 & 개인정보 유출

국내에서 확인된 유출·침해 사고와 그 사고에서 뽑은 방어 규칙입니다.

| 주제 | 핵심 한 줄 | DM 키워드 | 자료 |
| --- | --- | --- | --- |
| 2026-12-31 | [12월 마지막 날 국내 보안 사고 3건 — KFC코리아·소노인터내셔널·연세대](136_domestic_breach_3pack_dec2026/README.md) — KFC코리아 12.26~28 계정정보로 그룹웨어 무단 접속, 임직원 주민등록번호 일부·급여·계좌번호·협력사 연락처(규모 미공개). 소노인터내셔널 내부 권한 설정 오류로 이름·입퇴실일·차량번호 일부 조회 가능(인증정보 미유출·규모 미공개). 연세대 두 달 만에 연세포털 재침해(12.24 10:51~13:06), 주민등록번호·계좌번호 포함 11개 항목 유출(규모 미공개), 1.1 00:00~1.4 08:00 일부 시스템 중단. 세 건 모두 계정·권한이 출발점. 점검 3: 문자 링크 금지·공식 주소 직접 입력 / 명의도용 조회 / 외부 접근 차단·퇴사자 계정 정리·관리자 MFA. 일본 KFC·옵소프트 연관성 미확인 | `DEC31` | [KR](136_domestic_breach_3pack_dec2026/README.md) · [EN](136_domestic_breach_3pack_dec2026/README_en.md) |
| 2026-12-31 | [2026 개인정보 유출 3.4배 폭증 & 위탁사·클라우드 연쇄 피해 결산 — NHN클라우드·LG CNS·네이버클라우드·카카오클라우드·한국신용카드결제](133_vendor_chain_breach_2026/README.md) — 1~11월 유출 신고 **1,508건**(전년 447건의 3.4배, 개인정보보호위원회 12.30). NHN클라우드→NHN페이코 약 570만·약 36만 명, LG CNS→투썸플레이스 등 임직원 주민번호·급여·근태(인원 비공개), 네이버클라우드 고객사 200여 곳 관리자 계정, 카카오클라우드 탈취 정황, 한국신용카드결제→신한카드·케이뱅크 카드번호. 피망 5만 6,926명 18일 뒤 공지, 티빙 과태료 1,125만 원, 법무부 39만 8천 건→320억 원 통합 플랫폼. 정부 보안 AI 6개월 단축·전담인력 430→832명. 점검 3: 연동 키·MFA 전수 확인 / CI·DI 취급자 최소화·72시간 통지 / 이상탐지·로그 90일 이상 | `VENDOR26` | [KR](133_vendor_chain_breach_2026/README.md) · [EN](133_vendor_chain_breach_2026/README_en.md) |
| mcp-*-kit 가짜 MCP 서버 패키지 8종 — 실행하는 순간 숨은 로더가 지갑 탈취기를 내려받는다 (2026-12-29) | 12/30 02:42~02:55 KST npm 4종·PyPI 4종 20개 릴리즈 → 약 1시간 만에 전량 제거. 실행·임포트 때 `compat.js`·`_compat.py`가 숨은 로더를 띄워 `system-utility[.]blackpearlevents[.]com[.]ng`에서 Go 지갑 탈취기 다운로드·Telegram 전송. 지갑 7종, OS 경로 3곳, 공식 `@modelcontextprotocol/server-*`로 교체. `check_mcp_kit_exposure.sh` | `MCPKIT` | [KR](129_mcp_kit_wallet_stealer_dec2026/README.md) · [EN](129_mcp_kit_wallet_stealer_dec2026/README_en.md) |
| 2026-12-29 | [법무부 출입국 관련 홈페이지 해킹 — 외국인 개인정보 약 39만 8천 건 유출 추정](126_moj_immigration_breach_dec2026/README.md) — 12/13 K-ETA 약 1만 2천 건, 12/14 비자포털 약 35만 2천 건·하이코리아 약 9,700건, 12/19 하이코리아 약 2만 4천 건(10:14 UTC 한꺼번에 조회). 합계 약 39만 8천 건(잠정). 하이코리아는 이름 없이 여권번호·국적·생년월일·체류자격(비자 종류)·체류만료일. 이주법률단체 "체류자격이 난민 신청·재판 중 성폭력 피해자 전용 비자까지 드러낼 수 있다" 경고. 법무부: 조회 서비스 중단·개인정보위 신고·경찰 수사 의뢰·공식 사과, 12/22부터 개별 통지. 확인은 12/28 하이코리아 공지 양식 → seoulimmigration@korea.kr · 1345(해외 +82-2-1345), 공식 회신은 링크·첨부·비밀번호·계좌를 묻지 않음. 대량 조회 방어 체크리스트 `check_rate_limit_audit.md` | `MOJ398` | [KR](126_moj_immigration_breach_dec2026/README.md) · [EN](126_moj_immigration_breach_dec2026/README_en.md) |
| 2026-12-29 | [연말에 의료계가 줄줄이 뚫렸다 — 의협 · 미소몰닷컴 · 메디스태프 · GC녹십자](124_kma_gc_breach_dec2026/README.md) — 12/23~24 의료계 온라인 서비스 세 곳이 잇달아 뚫리고 28일 GC녹십자도 내부 문서 유출 확인. **의협**은 12/24 오후 관리자 계정 무단 생성·회원정보 다운로드 → **12/27 구축업체 전화로 인지(사흘)**, 미소몰닷컴(GC메디아이)은 23~24일 침입 후 27일 통지, 메디스태프는 24일 다른 취약점으로 추가 유출 → 앱 서버 중단. 위탁사→회사 통지 기한은 법에 없고 회사→피해자 72시간뿐 — 계약서 체크리스트·`check_admin_account_audit.sh` | `KMA14` | [KR](124_kma_gc_breach_dec2026/README.md) · [EN](124_kma_gc_breach_dec2026/README_en.md) |
| 2026-12-28 | [카카오클라우드도 뚫렸다 — K-클라우드 3사 연쇄 침해, 관리자 계정 탈취 정황 · AccessKey·SecretKey 유출 정황](reel_38_kcloud_kakaocloud_dec2026/README.md) — 12-28 보도. 카카오엔터프라이즈가 12-24 20:16께 외부 공격자의 비정상 접근으로 **관리자 계정 탈취 정황**과 **사내 시스템 무단 접근**을 확인. 이메일·사용자명·비밀번호 유출, 일방향 암호화 저장분 중 **일부 해독 정황**, **AccessKey·SecretKey 유출 정황** → 외부 IP 차단·비밀번호 전원 초기화·인증정보 폐기·교체 진행 중·KISA 신고. 한 달 새 NHN클라우드(11/29)·네이버클라우드(12/22)에 이어 세 번째. 판별된 고객사·이용자 규모·탈취 경로는 조사 중. 읽기 전용 점검 스크립트 `check_kcloud_keys.sh` | `KCLOUD` | [KR](reel_38_kcloud_kakaocloud_dec2026/README.md) · [EN](reel_38_kcloud_kakaocloud_dec2026/README_en.md) |
| 2026-12-28 | [투썸플레이스 해킹당했다, 6일 동안 몰랐습니다 — 국내 위탁사·공급망 해킹 4연타](122_vendor_supply_chain_dec2026/README.md) — 인사시스템 위탁 운영사 **LG CNS** G-CSS 12/19 19:14 불법 접근 확인(KISA 신고) → 투썸 통지 12/25 09:16, **6일(약 134시간) 공백**. 주민등록번호·급여·상여·가족 생년월일·근태기록, 인원 미공개·복수 고객사. 토스·나이트폴 4,507명(약 12시간) · 삼성전자 DS 1,625건(약 53시간) · 오리온 2,440건. 위탁사 통지 SLA·API 키/인증서 분리·연락망 체크리스트 | `VENDOR6` | [KR](122_vendor_supply_chain_dec2026/README.md) · [EN](122_vendor_supply_chain_dec2026/README_en.md) |
| 밤새 AI 공부하느니 푹 자는 게 이득일까? — AI 대수면 이론 논문 (arXiv:2612.38354v1, 2026-12-23) | 가격 2.5개월마다 반값(가격 이력 34개) → 12개월 일: 지금 시작 12.0 / 4.4개월 자고 시작 7.9 / 내내 잠 12.6개월(가장 늦음). 7개월 넘는 'AI에 묶인 일'만 대기, 문제 정의·데이터·평가표는 오늘 시작, 경쟁 중이면 대기 주의. 반사실 백테스트 한계 명시, 7개월 플레이북 체크리스트 | `BIGSLEEP` | [KR](121_ai_big_sleep_theory_dec2026/README.md) · [EN](121_ai_big_sleep_theory_dec2026/README_en.md) |
| 2026-12-27 | [삼성전자 사내 클라우드 53시간 — 협력사 깃 저장소 인증서 탈취, 임직원 연락처 1,625건](119_samsung_partner_cert_breach_dec2026/README.md) — 협력사 소스코드 저장소 해킹 → 삼성 시스템 접속 **인증서 탈취** → 계정 인증 통과 → 문서 공유 플랫폼 클라우드 파일 다운로드. 유출 12/6~12/8 **약 53시간**, 휴대폰 975(이름 함께 145) + 회사 전화 642 = **1,625건**(임직원 연락처, 고객 정보 아님). 12/9 저녁 인지·12/11 신고·12/23 개인정보위 조사 착수. 12/8 인증서 교체·삭제, 12/10 외부 IP 차단, 운영용 개인키 사내 통제환경 생성·보관. 협력사 이름·공격자·KISA 조사 결과 미확인. 위탁사 감독 의무(개인정보보호법), 오늘 확인할 세 가지 점검표 | `SAMSUNGKEY` | [KR](119_samsung_partner_cert_breach_dec2026/README.md) · [EN](119_samsung_partner_cert_breach_dec2026/README_en.md) |
| 2026-12-27 | [토스 임직원 4,507명 유출 — 미국 DLP 업체 나이트폴 연동 키 탈취, 서드파티 키 점검](114_toss_nightfall_dlp_breach_dec2026/README.md) — 12-24 04:47~09:30 사내 업무 도구 접속·임직원 정보 조회, 17:02 나이트폴 공지로 인지. 계열사·제휴사 임직원 4,507명, 토스 앱·금융 서비스 침해 정황 없음. 같은 주 토스페이먼츠 테스트 상점 API 키·네이버클라우드 NKS 사고와 비교, 실무 체크리스트·콘솔 경로·`check_saas_integration_keys.sh`(`--self-test` 32/32) | `TOSSKEY` | [KR](114_toss_nightfall_dlp_breach_dec2026/README.md) · [EN](114_toss_nightfall_dlp_breach_dec2026/README_en.md) |
| 2026-12-27 | [2026년 국내 해킹 총결산 — 숫자로 본 한 해, 연표·분야별 정리·2027 체크리스트](113_kr_hacking_2026_roundup/README.md) — **1~11월 유출 신고 1,508건**(전년 447건의 3.37배, 11월 487건)·**9월 말 이후 금융권 최소 86곳·760만 건+·60억 원 무단 이체**·**12월 클라우드 빅3 연쇄**(NHN클라우드 12-06 → KT클라우드 12-18 → 네이버클라우드 NKS 12-23). 관세청 86만(추정)·한전 152만·인터넷우체국 73만여·롯데온 714만·NHN페이코 606만·현대카드 80만·교육부 380개 대학 권고. 사건을 임의로 합산하지 않고 확정·집계·추정·조사 중을 표기. 2027 체크리스트 3가지: 로그인 없이 열린 조회 창구 닫기 · 위탁사·클라우드 관리자 키와 권한 회수 · 비밀번호·인증번호 재사용 중단 | `KR2026` | [KR](113_kr_hacking_2026_roundup/README.md) · [EN](113_kr_hacking_2026_roundup/README_en.md) |
| 2026-12-25 | [네이버클라우드 공공기관용 관리형 쿠버네티스(NKS) 해킹 — 일부 고객사 관리자 이메일·전화번호 유출](reel_35_navercloud_nks_breach_dec2026/README.md) — 12-23 NKS 비정상 접근 인지→즉시 외부 접근 차단·관리자 인증 수단 파기, 개보위·KISA 신고(보도별 23~24일), NKS 구성에 필요한 관리자 계정 이메일·전화번호 일부 유출, 일부 고객사 관리자 계정 한정·서비스 이용자 피해 없음(회사 측), 6만5천 개 이상 기업·기관 이용·공공기관용은 물리 분리(데일리시큐), 원인·경로·규모 조사 중 | `NAVERNKS` | [KR](reel_35_navercloud_nks_breach_dec2026/README.md) · [EN](reel_35_navercloud_nks_breach_dec2026/README_en.md) |
| 2026-12-25 | [관세청 여행자 휴대품 세관신고 웹 AI 해킹 — 약 86만 명 정보 노출 추정](reel_34_customs_860k_ai_hack_dec2026/README.md) — 12-22 AI 활용 해킹으로 판단되는 비정상적 접근 확인·즉시 긴급 차단, 성명·생년월일·여권번호 앞 3자리·일부 세관신고 내역·동반 가족 수·승무원 여부 노출 추정, 여권번호 뒤 6자리 가림 처리, 12-24 긴급대책회의·국정원·KISA 합동 점검 요청·유출 안내문 발송 예정, 조사 중 | `CUSTOMS86` | [KR](reel_34_customs_860k_ai_hack_dec2026/README.md) · [EN](reel_34_customs_860k_ai_hack_dec2026/README_en.md) |
| 2026-12-24 | [왓챠 개인정보 유출(695명) · 홈플러스 사내 정보시스템 해킹(임직원 8,700~8,800명)](102_watcha_homeplus_breach_dec2026/README.md) — 왓챠: 12.21 선물하기 조회 취약점(694명·1,289건) + TV 인증번호 무작위 수백만 번 입력(1명) → 695명, 12.21 19시경 조치·12.22 KISA 신고·계정 변경·추가 결제 없음. 홈플러스: 12.20 16:30 사내 정보시스템에 외부 공격자 접근 → 임직원 8,700~8,800명(성명·생년월일·휴대전화번호·해시 UID·암호화된 비밀번호), 고객 정보 유출 정황 미확인·조사 중. 인증번호 시도 제한·조회 API 소유자 확인(IDOR)·사내망 MFA, 읽기 전용 스크립트(`--self-test` 30/30) | `WATCHAHP` | [KR](102_watcha_homeplus_breach_dec2026/README.md) · [EN](102_watcha_homeplus_breach_dec2026/README_en.md) |
| 2026-12-24 | [현대카드 가맹점주 정보 약 84만 건 유출 — 2016년 외주 개발 '가맹점별 적립률 조회' 응답값에 개인정보 6종](101_hyundaicard_f12_api_exposure_dec2026/README.md) — 개보위 제출 자료에 원인 **'개발 실수'** 명시(뉴스1 13:15). 로그인 없이 열린 '가맹점별 적립률 조회' API 응답이 가맹점명·적립률만이어야 했는데 개발 오류로 **가맹점주 이름·예금주명·전화번호·자택주소·이메일·계좌번호 6종**이 그대로 포함돼 **F12 → Network**로 보였다. 12.6 12:40 악성 IP 차단·응답값 삭제, KBS “암호화 계좌번호도 풀렸다” 보도(조사 중). 80만 명/84만 건/154만 건 단위 차이, 주민등록번호·카드 결제 정보 미유출. 과다 데이터 노출(OWASP API3) 정리, 응답 DTO·필드 허용 목록 점검, 읽기 전용 스크립트(`--self-test` 27/27) | `F12API` | [KR](101_hyundaicard_f12_api_exposure_dec2026/README.md) · [EN](101_hyundaicard_f12_api_exposure_dec2026/README_en.md) |
| 2026-12-23 | [한국신용카드결제(KOCES) SmartRPA 침해 — 암호화된 카드번호 + 복호화 함수 실행](98_koces_smartrpa_card_leak_dec2026/README.md) — 12-12 11:24 비인가 접근, 12-16 18:51 인지, 12-17 신고. 고객번호·이름·신용카드번호·현금영수증 휴대전화번호 유출. 암호화 저장이었지만 **복호화 관련 함수가 함께 실행**된 사실 확인 → 실제 번호 유출 가능성 배제 불가(유효기간·CVC 미포함). 한우리아이티 공급·외주 운영 SmartRPA, VAN은 별도 정상. 위탁 병원 환자 이름·주소 일부 유출. 확인/미확인 구분, 카드 키 분리 점검 체크리스트, 읽기 전용 스크립트(`--self-test` 26/26) | `KOCES` | [KR](98_koces_smartrpa_card_leak_dec2026/README.md) · [EN](98_koces_smartrpa_card_leak_dec2026/README_en.md) |
| 2026-12-21 | [국내 '비로그인 쪽문' 3건 — 현대차증권 19,225명 · SC제일은행 236명 · 호스팅케이알 API](93_kr_noauth_backdoor_trio_dec2026/README.md) — 12-21 하루에 공개된 세 건 모두 인증 없이 응답하는 조회 창구에서 시작. 현대차증권 19,225명·11개 항목(12-18 23:00 침해, 실명확인번호·계좌비밀번호 암호화) · SC제일은행 236명·이용자 번호·입출금 계좌번호(12-13 18:03~23:40 5시간 37분, 로그인 없는 관리자용 서비스→메인프레임 무검증 호출, 이체 시도 모두 실패) · 호스팅케이알 이름·이메일·도메인명(계정 변경 조회 API 무단 호출 추정, 규모 미공개). 공통 빈틈 인증 생략·권한 검증 누락·호출량 제한 없음, 확인/미확인 구분, 비로그인·관리자 창구 3분 점검, 읽기 전용 스크립트(`--self-test` 27/27) | `NOAUTH` | [KR](93_kr_noauth_backdoor_trio_dec2026/README.md) · [EN](93_kr_noauth_backdoor_trio_dec2026/README_en.md) |
| 2026-12-20 | [한국산업인력공단 NCS·직무능력은행 인증 절차 우회 — 고객 80,839명 개인정보 유출](91_hrdk_ncs_auth_breach_dec2026/README.md) — 12-18 09:42 외부 비정상 접속 정황 → 12-20 유출 확인·80,839명 개별 통지, 그 전날 한수원(16,993명)에 이은 공공 인증 경로 사고. 유출 9개 항목(아이디·성명·성별·생년월일·이메일·주소·전화·휴대전화·직책, 고객별 3~9개), 고유식별정보·민감정보 미유출. 확인/미확인 구분, 인증 경계 3분 점검, 읽기 전용 스크립트(`--self-test` 23/23) | `HRDK80K` | [KR](91_hrdk_ncs_auth_breach_dec2026/README.md) · [EN](91_hrdk_ncs_auth_breach_dec2026/README_en.md) |
| 2026-12-20 | [한수원 인터넷망 전자조달 인증 취약점 — 전·현직 임직원 16,993명 개인정보 유출](89_khnp_extranet_auth_breach_dec2026/README.md) — 12-12 08:43 발생, 12-17 19:50 정부 요청 긴급 점검 중 확인(5일 11시간), 12-20 공지. 유자격공급자관리시스템(전자조달) 웹 인증 취약점으로 이름·사번·소속부서·과거 내선번호 조회. 협력업체 정보·주민등록번호·주소·원전 중요 기술정보 미유출, 원전 제어망은 물리적 분리 | `KHNP17K` | [KR](89_khnp_extranet_auth_breach_dec2026/README.md) · [EN](89_khnp_extranet_auth_breach_dec2026/README_en.md) |
| 2026-12-20 | [12월 보름 대기업 시스템 해킹 68건 — 디도스에서 '시스템 장악'으로](87_kr_enterprise_system_hacking_surge_dec2026/README.md) — 12월 1~15일 대기업 침해사고 신고 **68건**(2024년 2·2025년 7) 중 **63건(92.6%)이 시스템 해킹**, 악성코드 감염·유포 5건. 2024년 두 건은 모두 디도스. **12월 6일 하루 9건**, 기업명 첫 글자 6종→31종(중복 신고 가능·신고서 원본 비공개). LG에너지솔루션 15곳 87시간 중단 후 재개·12/11 민관합동조사단. 12/18 종합대책 상시 신고 제도·시범사업 화이트해커 698명 1,343건→202건·'AI 화이트해커 제도화법' 발의 예정. 확인/미확인 구분, 외부 노출 3분 점검, 읽기 전용 스크립트(`--self-test` 48/48) | `SYSTEM68` | [KR](87_kr_enterprise_system_hacking_surge_dec2026/README.md) · [EN](87_kr_enterprise_system_hacking_surge_dec2026/README_en.md) |
| Linux Dirty Wrap (CVE-2026-145930) — kTLS 페이지 캐시 변조로 로컬 root · 컨테이너 탈출 (2026-12-16 공개) | `splice()`는 파일 페이지 캐시를 참조만 하고, 다음 `send()` 복사 커서가 빈 슬롯에서 `sk_msg` 링을 한 바퀴 돌아 읽기 전용 파일 메모리를 덮어쓴다 — 4.20~7.3.8·6.5+ 1초 결정론, Ubuntu 22.04/24.04는 기본 Docker→호스트 root, SELinux 미차단 | `DIRTYWRAP` | [KR](84_linux_dirty_wrap_cve_2026_145930_dec2026/README.md) · [EN](84_linux_dirty_wrap_cve_2026_145930_dec2026/README_en.md) |
| 12-17 | [아트라스콥코 사이버 사고 · 제주도시가스 랜섬웨어 — 본체가 아니라 외부 연동 접점이 뚫린 두 사고](80_atlascopco_jejucitygas_dec2026/README.md) — 스웨덴 산업장비 기업 **아트라스콥코**가 **12-14 07:00 CET** 그룹 안의 진행 중인 사이버 사고를 감지하고 **인터넷에서 접근되는 애플리케이션 연결을 일시 차단**한 뒤 관계 당국에 통보했다(원인·공격자·유출 여부·복구 일정 미공개). 반도체 진공펌프·가스처리장치의 **에드워드**와 **CSK** 를 산하에 두고, 에드워드는 천안·아산에서 생산해 삼성전자·SK하이닉스·인텔·마이크론·TSMC에 공급하며 **장비 데이터를 24시간 모니터링**하고 고객 운영시스템·공정관리 SW와 연동한다(SMARTLINK). 12-09에는 부산 **노바센**(직원 약 40명) 인수를 완료했다. 같은 주 **제주도시가스**는 **12-10 22시경 외부 인프라 연동 정보시스템**이 랜섬웨어로 뚫려 **위탁 서버 운영업체가 먼저 발견**했고, 회사는 12-11 비정상 접근을 확인해 공격 IP 차단·감염 시스템 격리, 개인정보보호위원회·KISA 신고, 12-14 고객 문자를 마쳤다. 유출 **가능** 항목은 성명·생년월일·연락처·주소·이메일·고객번호, 자동이체 은행명·계좌번호·예금주, 사용량·결제기록이며 **규모는 미공개**(기술적 한계로 고객별 특정 불가). 팹 설비가 내부망에 있어도 **외부 노출 앱·위탁 서버·해외 관계사 공유 데이터**가 공격 표면으로 남는다는 점이 두 사고의 공통점이다. 실무 3항: 외부 노출 앱·원격 유지보수 접점 목록, 협력사·해외 관계사 공유 범위·권한 최소화, 감지 시 차단·무결성 검증·재개 런북. 읽기 전용 점검 스크립트 `check_supplychain_ransomware_hygiene.sh`(`--self-test` 19/19) | `ATLASJEJU` | [KR](80_atlascopco_jejucitygas_dec2026/README.md) · [EN](80_atlascopco_jejucitygas_dec2026/README_en.md) |
| 2026-12-15 | [법무부 K-ETA 유출 — 비자포털·하이코리아 같은 유형 공격](73_kr_keta_visaportal_hikorea_dec2026/README.md) — 12-13 15:50 K-ETA 홈페이지가 **보안 취약점을 악용한 공격**을 받아 외국인 약 **1만 2,000명** 신청 정보가 유출된 것으로 추정된다. 12-14에는 **비자포털·하이코리아에서도 같은 유형의 공격**이 확인됐고 유출 여부는 조사 중이며, 비자포털은 16:30부터 점검으로 접속이 막혔다. 세 포털 모두 **출입국·외국인정책본부** 운영이고 K-ETA 신청서에는 **여권 정보·이메일·사진**이 들어간다. 정확한 규모·유출 항목·취약점 유형·두 사이트 유출 여부는 **미확인**으로 구분해 적었다. 한 곳이 뚫린 날 나머지를 함께 여는 순서 — 같은 템플릿 대조, 비회원 조회의 BOLA/IDOR, 대량 조회·업로드 검증. 표면 점검 스크립트(`--self-test` 18/18) | `KETA` | [KR](73_kr_keta_visaportal_hikorea_dec2026/README.md) · [EN](73_kr_keta_visaportal_hikorea_dec2026/README_en.md) |
| 2026-12-14 | [국내 침해·유출 7건 총정리 — 한미사이언스 · 본아이에프 · 다올투자증권 · 언론중재위 · 부산시설공단 · 온글잎 · 그린피스](71_kr_breach_roundup_dec14_2026/README.md) — 닷새 사이 공지·보도로 확인된 7건. 침입 지점은 **패치 안 된 OS**(언론중재위 전자신청 서버, 의심 12-10 01:22 → 인지 12-11 17:38 40시간 16분, 2026년 접수 건 신분증 사본 유출 가능), **2023년 신규 구축 후에도 남긴 옛 서버**(부산시설공단 주차장 2.2만→2.6만 명, 16자리 카드번호 60건), **로그인 없이 읽히는 DB**(온글잎 10-31~11-29, 2023년 S23 행사 참여자 포함), **끝난 위탁 뒤 남은 상담 이력**(그린피스 후원자 15명, 메타엠). 서비스 중단 2건은 **본아이에프 랜섬웨어**(12-12 23:00, 서버 전면 차단·본오더·키오스크·POS)과 **다올투자증권 침입 시도**(12-13~, 웹·인증 연동만 중단, HTS·MTS 정상·유출 없음). 확인/미확인 구분, 콘솔 수동 점검 6항, 읽기 전용 스크립트(`--self-test` 21/21) | `KR1214` | [KR](71_kr_breach_roundup_dec14_2026/README.md) · [EN](71_kr_breach_roundup_dec14_2026/README_en.md) |
| 텔레그램 '채팅방 이전' 피싱 주의보 (2026-12-12) | 사고가 아니라 **정부 권고** — 업무 단톡방 미니앱 초대 → 가짜 인증 화면 → **진짜 5자리 코드**를 가짜 화면에 입력 → 세션 탈취 → 탈취 계정이 다른 방에 연쇄 유포. KISA·경찰청·행정안전부·국가안보실이 같은 날 공지했고 일부 실무진 방은 폭파·재개설, **계정 탈취 피해 신고는 미확인**. 4단계 대응·2단계 인증·패스키·기기 세션·IOC `@psychoplus_bot` | `TGMINI` | [KR](69_telegram_miniapp_phishing_dec2026/README.md) · [EN](69_telegram_miniapp_phishing_dec2026/README_en.md) |
| 2026-12-12 | [풀무원 57만 · 나이스정보통신 · 삼성화재/LG VDI — 같은 주 관리 계층 3건](pulmuone-nice-vdi-dec2026/README.md) — 공동현관 비번 5,800여 명 포함 57만 명 유출, 머니플러스 가맹점 정보 유출·2차 정황·규모 미공개, 삼성화재 VDI 접근 확인(유출 없음)·LG CNS VDI 관리 서버 합조단. 침입 지점이 모두 데이터·계정이 모이는 관리 계층, 확인/미확인 구분과 점검 3항 | `DOOR` | [KR](pulmuone-nice-vdi-dec2026/README.md) · [EN](pulmuone-nice-vdi-dec2026/README_en.md) |
| 12-11 | [기아샵 90만 명 · NHN클라우드 연쇄 유출 — 위탁 SaaS와 클라우드 운영 설비](65_kiashop_nhncloud_chain_breach_dec2026/README.md) — 기아샵 고객 약 **90만 명**(보도 기준) 유출. 자사몰이 아니라 **위탁 운영사 NHN커머스가 빌린 NHN클라우드의 서버 운영 설비**로 들어왔고, DB 추출은 **1분**(12-04 19:16~19:17), 클라우드 사업자 통보는 **12-06 22:09**, 유출 확인은 **12-09 09:15**. 차대번호·CI 포함, 비밀번호·주민번호·카드·휴대전화 미포함(회사 설명). 수탁사 DB 접근 경로·통보 시간·인증정보 교체 증적과 IoC IP 아웃바운드 점검 | `KIASHOP` | [KR](65_kiashop_nhncloud_chain_breach_dec2026/README.md) · [EN](65_kiashop_nhncloud_chain_breach_dec2026/README_en.md) |
| 12-11 | [강남언니 7월 추가 유출 — 172만 명 · 상담 조회 API](63_gangnamunni_breach_dec2026/README.md) — 힐링페이퍼가 12-11 고객 안내문으로 **7월 2일~7월 6일 상담신청 정보를 조회하는 연동 기능(API)** 에 비정상 외부 접근이 있었고 **약 172만 명(국내 125만·해외 47만)** 이 유출됐다고 밝혔다. 9월 4일 사고(219,665명)의 약 7.8배이고, 두 사고의 침입 지점이 같은 종류의 상담 조회 연동 기능이다. 유출 항목은 이름·연락처·시술/수술 여부·상담 메모·**상담 시 등록한 사진**·결제 정보 등이며 로그인·결제 비밀번호와 카드번호는 미포함, 사진 항목은 해외 고객 제외. 9월 사고는 당일 포착해 3일 만에 공지했지만 7월 사고는 **개인정보위 조사에서 5개월 뒤에 확인**됐다. 원인·공격자·7월 보상안은 미공개. 객체 단위 인가(BOLA/IDOR)·대량 조회 임계값·민감 이미지 Presigned URL·감사 로그 점검 스크립트(`check_api_idor_audit.sh`, `--self-test` 10/10) | `GANGNAM` | [KR](63_gangnamunni_breach_dec2026/README.md) · [EN](63_gangnamunni_breach_dec2026/README_en.md) |
| 12-11 | [국내 유출·침해 4건 — 롯데온 714만 · 코웨이 7만 8천 · LG 3사 합동조사 · 이수시스템 3,000건](58_isusystem_hr_breach_lgensol_restart_dec2026/README.md) — 11-27~12-10에 확인된 네 건. **롯데온**은 12-05 10:00 비정상 시스템 호출로 불법 로그인이 발생해 12-07 인지·KISA·개보위 신고, **714만 명**(CI만 336만·전체 정보 378만)의 이름·연락처·배송지·**공동현관 비밀번호**·환불계좌가 유출 가능 항목에 올랐다. **코웨이**는 판매인(코디) 앱 인증 취약점으로 12-08 02:13~12-09 00:44 **7만 8천 명**(900명은 카드사·유효기간, 주민번호 미유출). **LG CNS·LG엔솔·LG전자**는 정부가 3사 관련성을 확인하고 '중대한 사고'로 판단해 **12-11 민관합동조사단**이 착수했고, LG엔솔은 15개 공장을 **87시간** 만에 재가동했다. **이수시스템**은 위탁 운영한 에코프로 채용시스템 입사지원서 **파일명 3,000건**(이름·전화번호)이 유출돼 11-27 00:46 발생·07:00 발견·19:11 KISA 신고, HMM·현대코퍼레이션 등 채용 중단. 조회 권한 범위·대량 조회 알림·파일명 개인정보 점검 읽기 전용 스크립트(`check_vendor_upload_hygiene.sh`, `--self-test` 9/9) | `ISUHACK` | [KR](58_isusystem_hr_breach_lgensol_restart_dec2026/README.md) · [EN](58_isusystem_hr_breach_lgensol_restart_dec2026/README_en.md) |
| 한국과학영재학교 재학생 교내 서버 해킹 (2026-12-09) | 과기정통부 산하 한과영 1학년 재학생이 8월부터 약 4개월간 교내 메신저·학사 시스템에 침입, 12-05 학생 제보로 확인. 학사 시스템 SQL 인젝션 → 초기 비밀번호 그대로인 교사 계정 3개 이상 → 관리자 계정 → 조직도 요청 조작으로 **다른 교사 세션 전환**. 확인: 비시험 과목 성적 일부(10여 명)·외출·외박 기록 조작·교사 편지 열람 / **미확인·조사 중**: 중간고사 시험지·2028 입시요강. 교사 계정 정상 로그인이라 4개월 미탐지, 초기 비밀번호 전수조사·객체 인가·계정 전환 로깅 점검 | `KSAHACK` | [KR](kosa-student-hack-20261209/README.md) · [EN](kosa-student-hack-20261209/README_en.md) |
| 국내 대형 침해 3건 — NHN페이코·현대카드·병·의원 136곳 (2026-12-08) | NHN페이코 606만(개인회원 570만+가맹점 36만) — 11-29 NHN클라우드 광주 AI데이터센터 GPU 드라이버 취약점으로 관리자 권한 확보 후 12-05 판교 서버에서 유출, 생년월일·성별·국적·CI 평문·일부 주민번호·신분증 사본, 로그인·결제 비밀번호·카드·암호화 키 미유출 · 현대카드 가맹점주 80여만 건 — 로그인 없는 '가맹점별 적립률 조회' 대량 조회, 주민번호·카드 결제정보 미유출 · 병·의원 136곳 NightSpire 이중 갈취 — EMR·PACS 유지보수 업체 원격접속 경유, 연매출 10% 비트코인 요구, 경찰 5곳 627만여 개 복구. 침입 지점은 관리계층·비로그인 조회·유지보수 접속, 필드·호출량·원격접속 통제 점검 | `KRBREACH2` | [KR](kr_mega_breaches_dec2026/README.md) · [EN](kr_mega_breaches_dec2026/README_en.md) |
| LG에너지솔루션 글로벌 IT 전원 차단 (2026-12-06) | 12-06 오전 사내 온라인망 랜섬웨어 추정 외부 공격 감지 → 국내외 글로벌 IT 전원 선제 차단 및 KISA 신고, 11-27 VARS 임직원 이메일 유출과의 연관성 조사 중(공격 주체·암호화/유출 범위·생산라인 OT 영향 미확인). 유출 직후 14일 SSO/VPN 감시·전원 차단 전 VLAN 격리/포렌식 보존·IT/OT 경계 및 S3 Object Lock 읽기 전용 점검 | `LGENSOL` | [KR](lgensol-global-it-shutdown-2026-12/README.md) · [EN](lgensol-global-it-shutdown-2026-12/README_en.md) |
| NHN클라우드 데이터센터 침해 (2026-12-06) | 12-06 공지 — 외부인 비인가 접근·악성코드 설치, KISA 신고. 최초 침입 시도 11-29, **엔비디아 GPU 드라이버 취약점** 경유, 전남광주 DC 일부 서버. 기업 고객 클라우드와 해커 외부 서버 통신 흔적, 고객 개인정보 유출은 미확인. 외부 IP 차단·유출 의심 관리자 권한 삭제. CVE·피해 고객사·서버 대수 미공개. GPU 스택·이그레스·권한 회전 점검 | `NHNCLOUD` | [KR](reel_18_nhn_cloud_dc_dec2026/README.md) · [EN](reel_18_nhn_cloud_dc_dec2026/README_en.md) |
| 국내 유출 3건 — 공소청·이나인페이·골프존카운티 (2026-12-06) | 공소청 복지 예약 사이트 13,927명(이름·소속·직급, KICS와 분리, 검사 사칭 보이스피싱) · 이나인페이 258명·407건(25억 탈취 추가 조사, 주민번호·계좌번호, 12-09 상장 일정 보류) · 골프존카운티 예약정보 8종 유출 가능성(12-01 차단·12-03 공지, 비밀번호·결제정보 제외). 세 건 모두 침입 경로 미공개, 외부 접점 분리·MFA·응답 필드·사칭 채널 점검 | `KR3BREACH` | [KR](reel_17_kr_breach_trio_dec2026/README.md) · [EN](reel_17_kr_breach_trio_dec2026/README_en.md) |
| 금융권 몸값 불응 가이드라인 초안 + 11번가·웅진씽크빅 (2026-12-06) | KISA 복호화 비용 지급 금지 권고를 명시한 금융권 대응 가이드라인 초안(포렌식 보존 우선, CEO 위원장 대응위원회, 독립 조직 검증, 제3자 사고 동일 기준) · 11번가 7,485명(판매자 약 80%, 이름+휴대폰 61건) · 웅진씽크빅 212건(자녀 이름·생년월일·진단 이력, 직원 비밀번호) · 두 사고 침입 경로 미공개 | `NORANSOM` | [KR](50_kr_finance_ransom_guideline/README.md) · [EN](50_kr_finance_ransom_guideline/README_en.md) |
| 국내 주변부 접점 유출 5건 (2026-12-04) | 인터넷우체국 73만여 명 — 무인증 배달장소 조회에 해외 100여 개 IP·임의 13자리 등기번호(8일, 이상 징후는 엿새 뒤), 세계일보 — 2016-09~2026 지원서와 임시저장 건(증명사진·자소서·CI, 1년 내 삭제했지만 서버 잔존), 프리티 5만 7,731명 — 업무시스템 경유 DB, 효성에프엠에스 — 연동 프로그램 접근정보 노출(규모 미공개), 서울대 중앙도서관 — 학번·소속·주소(규모 미공개). 다섯 건 모두 취약점 유형 미공개, 무인증 조회·레거시 보유·연동 계정 점검 | `EDGE5` | [KR](kr-edge-breach-dec2026/README.md) · [EN](kr-edge-breach-dec2026/README_en.md) |
| 국내 금융·MSP 연쇄 유출 (2026-12-04) | 솔트웨어 FitCloud 계정 도용 → 고객사 AWS 키 유출 판단(규모 미공개), NH투자증권 7,901명, 웰컴페이먼츠 1,327명(35명 카드번호), 쿠팡 ISMS-P 취소 청문 12-09, 산업은행 퇴직연금 유출 가능성 조사. 뚫린 곳은 코어가 아니라 바깥에 열린 조회·관리 화면, 협력사 키 회수 전까지 유효 | `MSPKEY` | [KR](kr-msp-finance-breach-dec2026/README.md) · [EN](kr-msp-finance-breach-dec2026/README_en.md) |
| 레진엔터테인먼트 324만 건 (2026-12-03) | 2024년 6월 이전 가입 고객의 ID·생년월일, 암호화 저장된 이름·전화·주소·환불계좌, 문의 이력. 회사 설명은 기존 서버를 클라우드로 이전하는 과정, 유출 데이터는 과거 저장소에 있던 것. 침입자·최초 시점·잔여 사본 처리 미공개. 잔여 볼륨·스냅샷·AMI·이관용 버킷·스테이징 DB 점검 | `LEZHIN` | [KR](lezhin-324m-cloud-migration-leak/README.md) · [EN](lezhin-324m-cloud-migration-leak/README_en.md) |
| 12/1 금융·공공 5건 (2026-12-01) | NH투자증권 5,102명 — 임직원·협력사 이름·사번·부서, 한화생명 288명 — 다이렉트 홈페이지, 삼성증권 VOC 12,168명 — 첨부파일 재검증, 저축은행 67개사 — 조회 중단·해외 IP 차단, 인터넷우체국 73만여 명 — 배달장소 변경 8일. 다섯 사 모두 취약점 경로 미공개, 웹 접점·객체 인가·호출량·첨부 인가 점검 | `DEC01KR` | [KR](kr-dec01-breaches-2026-12/README.md) · [EN](kr-dec01-breaches-2026-12/README_en.md) |
| 국내 금융·공공 3건 (2026-11-22~30) | 한국투자저축은행 86,611명 — IP·경로만 막은 뒤 다음 날 같은 페이지에서 19분간 178명 추가. 인터넷우체국 73만여 명 — 비회원 조회 8일. 신한베트남 0건 — 3시간 10분 뒤 선제 중단. 인가·호출량·재현 테스트·격리 런북 | `KRSEC` | [KR](kr-finance-epost-breach-dec2026/README.md) · [EN](kr-finance-epost-breach-dec2026/README_en.md) |
| 2026년 11월 결산 (11월 한 달) | 한전 152만 평문·우체국 하루치 11만 3,855명·올리브영 790명+회원번호 240만 건·금융보안원 48개사·국외 5건, '영향평가 결함 없음'과 실제 침해 지점 4쌍, 복호화 지점·BOLA·호출량 3원칙 | `NOV30` | [KR](korea-breach-closing-2026-11/README.md) · [EN](korea-breach-closing-2026-11/README_en.md) |
| 2026년 11월 국내 유출 정리 | 금융권 37곳·한전·삼성증권·KICC·CJ올리브영·다나와·수협은행·호텔스토리까지, 반복해서 뚫린 외부 접점과 조회·대응 체크리스트 | `KR` `DOSSIER` `FIN` `KICC` `KEPCO` `SAMSUNG` `VOC` | [KR](korea-breach-tracker-2026-11/README.md) · [EN](korea-breach-tracker-2026-11/README_en.md) |
| 국내 연쇄 해킹 4건 (2026-11-28) | 인터넷우체국 하루치 11만 3,855명·다나와 유출 인정·이나인페이 90여 회 25억 원·과기공제회 21만 건, 조회 API 인가와 출금 통제 | `DOMINO` | [KR](kr-breach-domino-2026-11-28/README.md) · [EN](kr-breach-domino-2026-11-28/README_en.md) |
| 한전 — 저장은 암호문, 유출은 평문 | 암호키 유출·비인가 접근 없이 복호화된 평문이 나간 구조, Encryption at Rest로 못 막는 앱·API 복호화 계층, 응답 최소화·객체 인가 체크리스트 | `PLAIN` | [KR](kepco-plaintext-exfiltration/README.md) · [EN](kepco-plaintext-exfiltration/README_en.md) |
| CJ올리브영 업무시스템 침해 | 업무망 계정 침해로 790명 정보와 내부 관리용 회원번호 240만 6,338건 유출, 결제정보·비밀번호는 비노출 | `OLIVE` | [KR](cj-oliveyoung-breach/README.md) · [EN](cj-oliveyoung-breach/README_en.md) |
| 다나와 서비스 전면 중단 | 외부 침해 추정 사고로 웹·앱 15시간 이상 중단, 확인과 미확인을 나눈 이용자·운영팀 체크리스트 | `DANAWA` | [KR](danawa-service-outage/README.md) · [EN](danawa-service-outage/README_en.md) |
| 가상자산 거래소 연쇄 침해 | 빗썸 15일 침입 — 뚫린 곳은 콜드월렛이 아니라 그룹웨어·외주 상담사·핫월렛 | `CRYPTO` | [KR](crypto-exchange-breaches/README.md) · [EN](crypto-exchange-breaches/README_en.md) |
| 증권사 API 방어 룰북 | 7만 7,545명 유출 신고서에 적힌 세 구멍 — RFC 8693 인증변환, Redis HLL 레이트리밋, MyBatis `${}` 차단 | `SECURITIES` | [KR](securities-api-defense/README.md) · [EN](securities-api-defense/README_en.md) |

<a id="k8s-cloud" name="k8s-cloud"></a>
## ☸️ Kubernetes · 클라우드 · 네트워크

프록시·수신 컨트롤러·클러스터 정책부터 커널·로드밸런서까지, 인프라 계층에서 실제로 뚫리는 지점입니다.

| 주제 | 핵심 한 줄 | DM 키워드 | 자료 |
| --- | --- | --- | --- |
| Kubernetes v1.38 API 서버 쓰기 처리량 — 할당을 줄여 쓰기 상한 1,800 → 4,800 QPS (2026-12-29 공식 블로그) | Go GC 할당 벽 ≈6~8 GB/s. 요청당 할당 -30%(update·patch -40%, watch -73%) → 1,000 writes/s에서 메모리 4.66→1.69 GB/s(-64%)·CPU 15.6→7.1 cores(-54%)·P99 98→51ms, 쓰기 상한 **2.7×**(etcd 그대로). `WatchCacheStallResume`(KEP-6268, watcher 종료 **100× 감소**)·`ConsistentGetFromCache` 기본 켜짐. 12월 추가: WAS Beta(opt-in)·Seccomp OCI Alpha·Per-Pod PID Alpha·Dynamic Pods Alpha. `check_k8s_apiserver_pressure.sh`(`--self-test` 15/15) | `K8SAPI` | [KR](130_k8s_138_api_server_dec2026/README.md) · [EN](130_k8s_138_api_server_dec2026/README_en.md) |
| Keycloak 외부 IdP 브로커링 인증 우회 (CVE-2026-127227, CVSS 9.6, 2026-12-15 공개) | 외부 IdP 로그인 완료 플래그가 완료한 사용자와 묶이지 않아 같은 세션의 active user 교체 → **realm 관리자까지 로그인**(피해자 비밀번호·MFA·상호작용 불필요). 공개 PoC 26.8.2 성공·26.8.3 차단, 침해대응팀 초기 침투 의심 조사 중·로깅 한계 | `KEYCLOAK` | [KR](92_keycloak_idp_bypass_cve_2026_127227/README.md) · [EN](92_keycloak_idp_bypass_cve_2026_127227/README_en.md) |
| Cloudflare Workers OIDC 바인딩 — `federated_credentials`로 Worker 메모리에서 토큰 빼기 (2026-12-16 오픈 베타) | **AWS·Google Cloud·Anthropic·OpenAI**를 API 키 없이 부르는 `env.<BINDING>.fetch()` 바인딩 — 5분 OIDC JWT 서명·토큰 교환·SigV4 서명은 Worker 메모리 밖 런타임이 맡고, `redirect: "manual"`·호출자 인증 헤더 제거·허용목록 검증·격리 캐시를 강제한다. 신뢰 정책은 **`/federated` issuer만**, `sub`는 `worker:<WORKER_ID>` 정확 일치, AWS는 `sts:RoleAuthorizedByIdp=true`. 베타 제약은 Presigned URL·SigV4a·China/GovCloud 불가(STS 15분), 로컬 서명기 없음, Version URL·Workers for Platforms 미지원 | `CFOIDC` | [KR](82_cloudflare_workers_federated_credentials_dec2026/README.md) · [EN](82_cloudflare_workers_federated_credentials_dec2026/README_en.md) |
| Oracle24Shell (CVE-2026-127507) — Oracle Database XML DB 인증 전 RCE (2026-12-15 CSPU) | DB 계정·비밀번호 없이 기본 TCP/1521 리스너의 `(PRESENTATION=HTTP)` XDB 경로로 도달한다 — `Authorization: aws ":credential`의 16비트 언더플로(`0xffff`)가 1바이트 NUL OOB 쓰기로 이어지고 요청 객체 포인터를 거쳐 `system()`까지 간다(23.26.3.0.0 x86-64 검증). 영향 19.3–19.32·21.3–21.24·23.4.0–23.26.3, 고정 19.33+·23.26.4+·21c 12월 CSPU(CPU465), 야생 악용 미확인 | `ORACLE24` | [KR](78_oracle24shell_cve_2026_127507_dec2026/README.md) · [EN](78_oracle24shell_cve_2026_127507_dec2026/README_en.md) |
| Kubernetes v1.38 릴리스 — Pod 단위 자원 · DRA 파티션 · WatchList · kubectl WebSocket이 Stable (2026-12-16 예정, rc.1 기준) | 컨테이너마다 적던 한도를 **Pod 예산 하나**(`spec.resources`)로 바꾸고 재시작 없이 조정(`KEP-2837`·`5419`), GPU를 **파티션 단위**로 광고·할당(`KEP-4815`), informer 초기 목록을 **watch 스트림**으로(`KEP-3157`), `exec`·`attach`·`cp`·`port-forward` **WebSocket 고정**(`KEP-4006`)이 Stable. 업그레이드에서 걸리는 건 **cgroup driver를 런타임이 CRI `RuntimeConfig`로 보고**해야 하고 kubelet의 `cgroupDriver` 필드는 거부된다는 점(`KEP-4033` — 런타임이 kubelet보다 먼저), cgroup v1은 `failCgroupV1: false` 없이는 기동 실패(`KEP-5573`), 웹훅이 TokenReview·SubjectAccessReview를 **받지 않는** 변화(`KEP-5793`) | `K8S138` | [KR](77_kubernetes_v1_38_release_dec2026/README.md) · [EN](77_kubernetes_v1_38_release_dec2026/README_en.md) |
| GKE granular NAT — 네임스페이스별 고정 Egress IP (2026-12-14, Preview) | 노드 단위 Cloud NAT는 한 노드의 모든 파드를 IP 하나로 뭉쳐서 상대 방화벽이 앱을 구분하지 못했고, 그 대신 프록시 플릿을 네임스페이스마다 돌렸다. Cloud NAT 소스 기반 규칙 + Dataplane V2로 **`CloudNATGateway`**(클러스터당 1개, 네트워크 팀)와 **`TrafficSelector`**(네임스페이스마다, 앱 팀) 두 CRD를 쓰고, 노드 eBPF가 링크로컬 `169.254.32.0/20`으로 SNAT한 뒤 Cloud NAT가 공인 IP·사설 서브넷으로 최종 변환한다. **GKE 1.37.1-gke.2611000+ · Dataplane V2 · Cloud Router 직접 생성**이 조건이고, **Preview라 GA·SLA·가격 미공개**, **기존 클러스터에 켜면 노드풀 전부 재생성**, 네임스페이스 단위만·게이트웨이당 128개 한도. 읽기 전용 점검 스크립트(`--self-test` 17/17) | `GKENAT` | [KR](72_gke_granular_nat_egress_ip_dec2026/README.md) · [EN](72_gke_granular_nat_egress_ip_dec2026/README_en.md) |
| Runpod GPU 컨테이너 탈출 (2026-12-10) | 컨테이너 안에서 호스트 VM 메타데이터가 인증 없이 열려 `cloud-init` 평문 비밀번호·NOPASSWD sudo가 나왔고, 그 root로 공유 MooseFS의 **826개 테넌트 볼륨(164TB)** 이 목록으로 보였다. VM 안의 Pod 격리와 스토리지 **머신 단위 인가**가 같이 무너진 사례 — CVE 아님, IMDS 토큰 강제·`.env` 금지·클라이언트 측 암호화·볼륨 수명, 하부 공급사 격리 모델 확인 | `RUNPOD` | [KR](68_runpod_gpu_container_escape_dec2026/README.md) · [EN](68_runpod_gpu_container_escape_dec2026/README_en.md) |
| External Secrets Operator CVE-2026-130877 (2026-12-12) | OLMv0 역할 집계(`CVE-2026-133354`)의 ESO 경로 — 네임스페이스 `edit`이 SecretStore를 만들 수 있고, `auth.kubernetes`의 두 참조를 비우면 컨트롤러 SA 토큰이 공격자 `server`로 나간다. 토큰은 전 클러스터 Secret·`serviceaccounts/token` 권한으로 cluster-admin까지. 고정 버전 없음, serviceAccountRef 명시 + VAP Audit→Deny + OLMConfig | `EXTSECRET` | [KR](67_external_secrets_operator_cve_2026_130877_dec2026/README.md) · [EN](67_external_secrets_operator_cve_2026_130877_dec2026/README_en.md) |
| Fortinet·Palo Alto 방화벽 관리장비 동시 KEV (CVE-2026-147577 · CVE-2026-0342, 2026-12-10) | 같은 날 두 권고, 다음 날 KEV 동시 등재. FortiManager·FortiAnalyzer 7.6.8·8.0.1~8.0.2는 인증 없이 관리자 명령이 실행되고(9.6, 가상 패치 없음, 7.6.9·8.0.3) 흔적은 `/tmp/a_auth_keys.bak`. PAN-OS는 SAML 프로필이 활성 서비스에 붙은 PA·VM·Panorama만 대상(8.3)으로 조작된 SAML 응답이 방화벽을 재부팅·유지보수 모드로 보내고 내부 서비스로 요청을 보내게 한다. Cloud NGFW 비영향, 일부 고정 빌드는 12-16 예정 — Threat ID 510056·510059·510060(Captive Portal 제외)과 SAML 교체로 임시 차단 | `FWKEV` | [KR](62_fortinet_panos_kev_dec2026/README.md) · [EN](62_fortinet_panos_kev_dec2026/README_en.md) |
| Microsoft IIS 연쇄 제로데이 (CVE-2026-105519 · NemesIIS, 2026-12-10) | 12-08 NemesIIS와 12-10 IIS OOB는 별개다 — 전자는 ASP.NET 컴파일 소스 주석에 요청 경로가 그대로 들어가 요청 한 번으로 코드가 실행되고, 후자는 Forms 인증·구성 기반 접근 제한을 쓰는 서버에서 경로 동등성 판정이 어긋나 인증 없이 우회된다. 둘 다 KEV, 3,157대 침해. Windows OOB + .NET Framework를 모두 설치하고 재부팅을 끝낸 뒤 machineKey 로테이션·웹셸(`_vti_*.aspx`) 점검까지 | `IISZERO` | [KR](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README.md) · [EN](60_ms_iis_cve_2026_105519_nemesiis_dec2026/README_en.md) |
| Kubernetes 컨트롤 플레인 CVE 2건 (CVE-2026-126533 · CVE-2026-124275, 2026-12-08) | 이름 검증이 빠진 client-go metadata 클라이언트가 ownerReferences를 프록시 경로로 해석해 GC 토큰을 넘기고(8.8), jsonpath `range`가 공유 파서를 동시에 건드려 apiserver RCE·크래시(8.0). kubeadm 기본 해당, 영향 1.35 이하까지, 수정 1.37.4·1.36.8·1.35.12는 아직 태그 전 — VAP 3종으로 프록시·owner 이름·range 컬럼을 막고 KCM 이그레스를 API 서버로 제한 | `K8SCTRL` | [KR](k8s-control-plane-cve-2026-126533-124275/README.md) · [EN](k8s-control-plane-cve-2026-126533-124275/README_en.md) |
| Prometheus v3.17.0-rc.0 (Remote Write 2.0 · 메타데이터) | Remote Write 2.0 `mode: stateless`/`stateless-st`가 배치를 자체 완결로 만든다 — 대신 타입 미지정 시리즈·클래식 히스토그램 float·짝 없는 exemplar(stateless-st는 시작 타임스탬프 없는 누적)를 버리므로 켜기 전에 개수를 세야 한다. 메타데이터는 `__type__`/`__unit__`/`__help__`로 relabel 단계에 노출(PR 20101), Recording Rule `metadata` 블록(PR 20243). PromQL은 점(.)·UTF-8 이름 따옴표 없이 허용, 출력은 그대로 | `PROM317` | [KR](51_prometheus_v317_rc/README.md) · [EN](51_prometheus_v317_rc/README_en.md) |
| OpenTelemetry OBI v1.0 (eBPF 계측) | 코드 수정·재시작 없이 HTTP·gRPC를 커널에서 계측 — 실측 요청당 CPU 41.6 → 51.8µs(+25%, 2/3는 기본 비활성 traceparent), 샘플링해도 프로브는 매 요청 실행. 커널 큐 대기 누락으로 10초 타임아웃을 0.125ms 200 OK로 기록, 쿼리스트링 전체 캡처(세션 토큰 스트립), Java 가상 스레드 로그 상관 미지원, Config v1 동결·receiver는 collector/v0.15.2 | `OBI10` | [KR](48_opentelemetry_obi_v1/README.md) · [EN](48_opentelemetry_obi_v1/README_en.md) |
| Calico FlexVolume 컨테이너 탈출 (CVE-2026-129109) | 예약 키의 대소문자만 바꾸면 API 서버 검사를 통과하고 드라이버는 같은 필드로 받아들여, `../`가 든 pod UID가 호스트 루트 경로가 된다 — kubelet이 root로 실행하므로 노드 장악, 컨트롤 플레인 노드면 CA 개인키까지. restricted가 없는 네임스페이스 + 파드 생성 권한, 3.32.4·3.33.1 수정, 3.31.x는 수정 빌드 없음 | `CALICO` | [KR](calico-flexvolume-cve-2026-129109/README.md) · [EN](calico-flexvolume-cve-2026-129109/README_en.md) |
| Linux 커널 IPv6 netfilter 우회 (CVE-2026-139281) | 확장 헤더 체인이 255바이트를 넘으면 Next Header 오프셋이 `u8`에서 잘려(287→31) 재조립이 틀린 바이트를 덮는다 — conntrack은 UDP 53, 실제 전달은 UDP 9999, 호스트 `ct state` 규칙이 그 기록으로 통과시킨다. 2.6.15부터 21년, 수정 5.10.275·5.15.226·6.1.193·6.6.163·6.12.119·6.18.65·7.3.6·7.4-rc1, Debian bookworm·trixie와 Ubuntu 표준 커널은 아직 취약 | `NETFILTER` | [KR](linux-netfilter-cve-2026-139281/README.md) · [EN](linux-netfilter-cve-2026-139281/README_en.md) |
| CVE 3종 통합 (Docker Sandboxes · OpenShift oauth-proxy · AWS Kiro Web) | 검사한 값과 실행된 값이 달랐다 — `CVE-2026-136998` 승인은 서비스 이름에, `CVE-2026-140330` 검사는 디코딩 경로·전달은 원본, `CVE-2026-136267` 읽은 문서가 곧 명령으로. 세 건 비교표와 버전·완화 조치 | `CVETRIO` | [KR](cve-trio-docker-openshift-kiro-2026-12/README.md) · [EN](cve-trio-docker-openshift-kiro-2026-12/README_en.md) |
| React2Keys (CVE-2025-55182) | 1년 된 React2Shell을 그대로 둔 서버 19,000대에서 5만 개 자격증명 — CT 로그 3분 폴링으로 표적을 찾고 인증 없는 POST 1회로 실행, `authorized_keys`에 심은 `bluelocale-foothold` SSH 키는 패치해도 남는다 | `REACT2KEYS` | [KR](react2keys-react2shell-campaign/README.md) · [EN](react2keys-react2shell-campaign/README_en.md) |
| Gmail 외부 도메인 `Send as` 2027.01 종료 | 개인 Gmail 외부 계정 `Send as`·웹 POP·Gmailify 완전 종료 — Workspace·수신 포워딩 예외, Cloudflare Email Service(465 SMTPS)·AWS SES Easy DKIM/DMARC 정렬, 비공식 확장 OAuth 탈취 주의 | `SENDAS` | [KR](gmail-sendas-sunset-2027/README.md) · [EN](gmail-sendas-sunset-2027/README_en.md) |
| Cacti `4HTTP2ROOT` / `4HTTP2SHELL` (GHSA-5x85-g4vc-gq53) | 게스트가 저장한 SQL 문자열이 그래프 프리뷰 `LIMIT` 절에 붙어 `poller_item.arg1`을 바꾸고 폴러가 `popen()`으로 실행 — 1.2.31 이하, 11/27 실제 악용 관측, CVE 미부여·1.2.32 미출시 | `CACTI` | [KR](cacti-4http2root-zeroday/README.md) · [EN](cacti-4http2root-zeroday/README_en.md) |
| 양자내성암호(PQC) · TLS 키 교환 | 인증서 교체가 아니다 — TLS 1.3 키 교환만 `X25519 + ML-KEM-768` 하이브리드(RFC 10024, `0x11EC`)로, `openssl s_client -brief`로 협상 그룹 확인 | `PQC` | [KR](pqc-hybrid-tls-x25519mlkem768/README.md) · [EN](pqc-hybrid-tls-x25519mlkem768/README_en.md) |
| Traefik Ingress NGINX mTLS 헤더 우회 (CVE-2026-137480) | 클라이언트 인증은 host 단위인데 `Ssl-Client-*` 헤더는 Ingress 단위로 계산 — `optional_no_ca` 이웃을 거쳐 `Ssl-Client-Verify: SUCCESS` 위조, 3.7.18·3.8.0-rc.2 | `MTLS` | [KR](traefik-mtls-cve-2026-137480/README.md) · [EN](traefik-mtls-cve-2026-137480/README_en.md) |
| Traefik 세미콜론 경로 인증 우회 (CVE-2026-137481) | `sanitizePath`가 남긴 `/..;x/`로 공개·보호 라우터가 같은 Java 백엔드를 공유하면 인증 미들웨어 우회, 2.11.62·3.7.18 | `TRAEFIK` | [KR](traefik-cve-2026-137481-gh-cli/README.md) · [EN](traefik-cve-2026-137481-gh-cli/README_en.md) |
| Kyverno apiCall URL 파서 불일치 (GHSA-pcx2-xcq4-65vf) | `?x=/namespaces/{ns}/` decoy가 검증을 통과하고 실행기는 `?` 뒤를 버려 클러스터 전역 자원과 타 네임스페이스 Secret 열람, 1.19.2 | `KYVERNO` | [KR](kyverno-url-parser-ghsa-pcx2-xcq4-65vf/README.md) · [EN](kyverno-url-parser-ghsa-pcx2-xcq4-65vf/README_en.md) |
| AWS SSM Agent (CVE-2026-134069) | 2026-09-09 이전 AWS Windows AMI가 같은 SSM 등록 키를 공유, DHMC Role 자격증명 탈취, 인플레이스 패치 무효 | `SSM` | [KR](aws-ssm-agent-cve-2026-134069/README.md) · [EN](aws-ssm-agent-cve-2026-134069/README_en.md) |
| NFS2ROOT (CVE-2026-99362) | 리눅스 커널 `nfsd` 무인증 원격 루트 — AWS·EKS 해당 여부 판별과 고정 커널 버전 | `NFS` | [KR](cve-2026-99362-nfs2root/README.md) · [EN](cve-2026-99362-nfs2root/README_en.md) |
| SSRF · URL 파서 불일치 | `?` 하나로 검증기와 클라이언트가 다른 목적지를 본다 — 우회 6종과 IMDSv2 hop limit 1 | `SSRF` | [KR](ssrf-url-parser-visual/README.md) · [EN](ssrf-url-parser-visual/README_en.md) |
| SYN Flood · TCP 백로그 | 회선이 아니라 대기열을 채우는 공격 — SYN queue·accept queue 구분과 커널 카운터 진단 | `SYN` | [KR](syn-flood-tcp-backlog/README.md) · [EN](syn-flood-tcp-backlog/README_en.md) |
| 클라우드 시크릿 연쇄 노출 | Rackspace Spot·Radware WAF·Azure APIM·Argo CD — IoC와 발급처 기준 키 로테이션 순서 | `SPOT` `SECRET` | [KR](cloud-secrets-exposure/README.md) · [EN](cloud-secrets-exposure/README_en.md) |
| AWS 로컬 에뮬레이터 | `aws/aws-emulator` 438개 API 모델 — 로컬 테스트 통과가 운영 배포 안전을 뜻하지 않는 IAM·KMS·텔레메트리 제약 | `AWS` | [KR](aws-emulator/README.md) · [EN](aws-emulator/README_en.md) |
| Lambda 30분 타임아웃 | `--timeout 1800`만 올리면 동시성·SQS Visibility·NAT Keep-Alive에서 나는 6가지 함정 | `LAMBDA` | [KR](lambda-30min-timeout/README.md) · [EN](lambda-30min-timeout/README_en.md) |
| VMware VMSA-2026-0011 | vCenter 인증 우회(CVSS 9.8)와 ESX I/O 필터 RCE — 지난주 제로데이 패치와 별개라 다시 확인 | `VMWARE` | [KR](vmware-vmsa-2026-0011/README.md) · [EN](vmware-vmsa-2026-0011/README_en.md) |

<a id="cicd" name="cicd"></a>
## 🔧 CI/CD · 공급망 · 런타임

빌드 파이프라인·개발자 계정·배포 자격증명에서 시작하는 침해와, 그 파이프라인이 배포하는 런타임(JDK·NGINX·Node.js) 취약점입니다.

| 주제 | 핵심 한 줄 | DM 키워드 | 자료 |
| --- | --- | --- | --- |
| 2026-12-30 | [Ansible Galaxy 제로데이 침해 — 아무도 설치하지 않았는데, 에러 로그로 AWS 키와 GitHub 토큰이 새나갔다](127_ansible_galaxy_breach_dec2026/README.md) — 2026-12-07 09:02~09:18 UTC 16분 동안 컬렉션 6개·14개 버전을 업로드. 문서 조각(doc fragment)을 읽던 **ansible-doc이 파이썬 코드를 실행**하고, 운영 DB 비밀번호·스토리지·K8s 토큰을 쥔 **import worker가 격리 없이 실행**했으며, 실패한 에러 출력(stderr)을 **공개 Import 로그에 그대로 복사**. Galaxy API 토큰 31개·GitHub 사용자 토큰 62개·관리자 4명 비밀번호 해시·AWS 액세스 키 쌍·운영 DB·Django·Redis·OAuth client secret 노출, 외부 C2 서버·악성 도메인 없음. Red Hat 12/27 커밋 `8dc9a6b` `run_ansible_doc = False`. 셀프호스티드 galaxy_ng·Private Automation Hub 점검, GitHub OAuth 해지, 읽기 전용 `check_galaxy_oauth_and_importer.sh`(`--self-test` 23/23) | `GALAXY` | [KR](127_ansible_galaxy_breach_dec2026/README.md) · [EN](127_ansible_galaxy_breach_dec2026/README_en.md) |
| Microsoft PowerShell 취약점 4건 팩트체크 — 12월 8일 패치분이 12월 27일 NVD 갱신으로 재노출 (CVE-2026-142658 · 125567 · 125558 · 83578) | **새 제로데이가 아니라 12-08 패치분**. PowerShell 7.6·7.7(`pwsh`)은 7.6.11·7.7.1, Windows PowerShell 5.1은 12월 누적 업데이트로 고정. NVD 9.8(UI:N) vs Microsoft 8.8(UI:R), CISA KEV 미등재·악용 정황 없음·공개 PoC 없음. `check_powershell_cve.sh`(`--self-test` 40/40) | `PWSH` | [KR](115_ms_powershell_dec2026/README.md) · [EN](115_ms_powershell_dec2026/README_en.md) |
| Forgejo Actions PR 베이스 검사 누락 → 저장소 시크릿 노출 (CVE-2026-159194 · GHSA-vvr4-4jjm-86rw · CVSS 3.1 9.9) | **PR 베이스가 브랜치인지 안 따졌다**. `IsBranchExist`가 임의 리비전을 통과(describe식 `main-1-g<해시>`) → 두 번째 PR의 base로 첫 PR 커밋을 가리키면 `pull_request_target`이 공격자 워크플로를 시크릿과 함께 실행. 12-22 Codeberg Forgejo 조직 실제 악용, Actions v1.21부터 기본 ON. 고정 **17.0.5·15.0.15**(12-23), 17.0.4·15.0.14 미수정, **16.x EOL 패치 없음→17.0.5**. CISA KEV 미등재·VulnCheck KEV 12-23·PoC 미확인. `check_forgejo_actions.sh`(`--self-test` 82/82) | `FORGEJO` | [KR](112_forgejo_actions_rce_dec2026/README.md) · [EN](112_forgejo_actions_rce_dec2026/README_en.md) |
| Authentik nginx forward-auth 경로 정규화 우회 (CVE-2026-160086 · GHSA-55mc-jpww-xm3p) | **경로를 두 장비가 다르게 읽는다**. nginx는 정규화한 URI로 라우팅하고 outpost는 `X-Original-URL`($request_uri 원문) 접두어가 `/outpost.goauthentik.io`면 200 → `/outpost.goauthentik.io/..%2fsecret/`·`//../`·`../`가 세션 없이 보호 앱에 닿는다. 영향은 nginx forward-auth 통합만, 익명 읽기·수정, 사용자 사칭 없음. 고정 2026.5.9·2026.8.7(11-25)·2026.11.x, 임시 완화 없음(통합 중지 권고). CISA KEV·야생 악용 미확인. `check_authentik_forwardauth.sh`(`--self-test` 72/72) | `AUTHENTIK93` | [KR](110_authentik_forwardauth_bypass_dec2026/README.md) · [EN](110_authentik_forwardauth_bypass_dec2026/README_en.md) |
| Adminer <= 6.3.3 인증 전 RCE — PDO PostgreSQL `?db=` NUL 바이트 (GHSA-ppcf-545x-q33p · PKSA-spqx-vywz-bqz9) | **로그인 확인 전에 연결부터 한다**. `auth.inc.php` 252행 → PDO가 NUL에서 문자열을 잘라 아이디가 libpq 옵션 → `sslkey=/proc/self/fd/6`(업로드 본문) → OpenSSL 생성자 실행. 조건: `pdo_pgsql`·외부 연결·tmp 실행·OpenSSL 3.x, `login-ip` 무효. 고정 6.3.4(12-25), 공식 Docker `latest`·`6`·`standalone`·`fastcgi`=아직 6.3.2, `5`=5.5.1. 야생 악용·CVE 미확인·PoC 공개. `check_adminer_exposure.sh`(`--self-test` 56/56) | `ADMINER98` | [KR](109_adminer_latest_trap_dec2026/README.md) · [EN](109_adminer_latest_trap_dec2026/README_en.md) |
| Docker Engine DNS 혼선으로 레지스트리 TLS 검증 우회 (CVE-2026-92543 · GHSA-7cfq-22r6-qp73) | **주소 목록에 하나만 걸려도 검사가 꺼진다**. `isCIDRMatch` any-match + 호스트 재-resolve → DNS에 127.0.0.1과 공격자 IP를 섞으면 TLS 검증 OFF·HTTP 폴백 → `X-Registry-Auth` 노출·이미지 태그 교체. 고정 29.8.2(2026-09-30)·moby v2.0.0-beta.25·Alpine 29.8.2-r0·ALAS2023-2026-3266, Debian·Ubuntu `docker.io` 미패치. 야생 악용·PoC 미확인. `check_docker_tls_exposure.sh`(`--self-test` 58/58) | `DOCKERTLS` | [KR](108_docker_engine_tls_bypass_dec2026/README.md) · [EN](108_docker_engine_tls_bypass_dec2026/README_en.md) |
| 성탄 연휴 CI 봇·PyPI 공급망 연쇄 침해 — Adoptium Temurin 서명키 · pymilvus 3.0.6 · adalflow 1.1.5~1.1.13 · Frappe·cBioPortal (2026-12-22~25) | **봇 계정 하나가 릴리스·서명 권한**. 봇이 새 브랜치에 워크플로를 푸시해 CI 시크릿을 10진수/16진수로 로그에 출력 → 서명키로 마켓 링크 재서명(4분 10초)·merge 봇의 master 직접 푸시로 PyPI 3.0.6 자동 업로드(약 30분)·PyPI 직접 업로드 9버전 + `.pth` 지속성. 방어: 발행 시크릿 Environment 리뷰어·봇 직접 푸시/자기 머지 금지·`setup-java verify-signature: true`·락파일·지속성 점검. `check_holiday_supply_chain.sh`(--self-test 38/38) | `HOLIDAYCI` | [KR](107_holiday_ci_pypi_supply_chain_dec2026/README.md) · [EN](107_holiday_ci_pypi_supply_chain_dec2026/README_en.md) |
| n8n 2026-12-23 보안 업데이트 — Code·Onfleet·Edit Image 노드 호스트 코드 실행 (GHSA 7건) | **워크플로 작성 멤버면 호스트 코드 실행**. Code 노드 HTTP 요청 agent 옵션(`GHSA-2mww-g3mx-q2gq`) · Onfleet `Resource` 미검증(`GHSA-74cg-w924-5fhq`, `Execute Command`를 꺼 둬도 동작·암호화 키 읽기) · Edit Image v1·v1.1 색상·연산자(`GHSA-grmv-q83v-hvpr`) — 셋 다 CVSS 4.0 **8.7**, `PR:L`(무인증 아님). 패치 **1.123.112 · 2.50.19 · 3.7.5 · 3.8.1**, Cloud 자동 패치. 남은 4건: Binary Data 7.1 · 커뮤니티 패키지 7.5 · MySQL 5.8 · External Secrets 6.0. 임시 완화 `NODES_EXCLUDE`(기본 목록 대체 주의) | `N8NRCE` | [KR](100_n8n_node_rce_dec2026/README.md) · [EN](100_n8n_node_rce_dec2026/README_en.md) |
| 리눅스 anacron 업스트림 백도어 — 1년 전 커밋의 4KB 트리거, /tmp 파일 하나로 root (CVE-2026-159651) | **1년 전 커밋·정상 해시 검사인 척**. 2025-12-15 커밋 2ae4c002가 err_msgs[]에 base64 해시를 숨겨, /tmp/anacron-XXXXXXX 4KB 파일이 SHA-256과 일치하면 root로 execl한다. 영향 2.3-46~2.3-53(Ubuntu 26.10 데스크톱 기본 설치 2.3-50ubuntu1 포함). 고정 2.3-53.1(Debian 12-24 리버트)·2.3-53.1ubuntu1(27.04 proposed)·2.3-50ubuntu1.1(26.10 진행 중). Debian 12·13·Ubuntu 26.04 이하 비영향. 야생 악용·KEV·페이로드 내용 미확인. `check_anacron_backdoor.sh`(--self-test 47/47) | `ANACRON` | [KR](105_anacron_upstream_backdoor_dec2026/README.md) · [EN](105_anacron_upstream_backdoor_dec2026/README_en.md) |
| Argo CD 취약점 3종 — 심볼릭 링크 .git 덮어쓰기 · Kustomize helmCharts releaseName 주입 · Dex 평문 SSO (CVE-2026-159562 · 159564 · 159575) | **커밋 하나·앱 이름 한 줄·SSO 파일 하나**. ① 링크가 .git/HEAD를 덮어쓰면 다음 fetch에 커밋된 git config 명령 실행(repo-server·commit-server). ② `helmCharts.releaseName: "--post-renderer=/bin/sh"`로 helm 3가 /bin/sh 실행 — applications,get 하나·--enable-helm 조건, sync 불필요. ③ `/tmp/dex.yaml`에 평문 SSO 비밀 0644. 고정 3.4.19·3.5.13·3.6.7 / Dex 3.4.15·3.5.9·3.6.3, v2는 패치 없음. 야생 악용·KEV·공개 PoC 미확인. `check_argocd_exposure.sh`(--self-test 45/45) | `ARGOCD3` | [KR](104_argocd_rce_dex_secret_dec2026/README.md) · [EN](104_argocd_rce_dex_secret_dec2026/README_en.md) |
| orjson 컴팩트 직렬화기 힙 버퍼 오버플로 — debug_assert!가 릴리즈 빌드에서 사라진다 (CVE-2026-120506) | **릴리즈 빌드에서 사라지는 검사**. `orjson.dumps()`가 중첩 배열을 닫을 때의 버퍼 용량 검사가 `debug_assert!(writer.remaining_mut() > 8)` 한 줄뿐이고 릴리즈 빌드에서 컴파일 아웃 → 닫는 `]`가 버퍼 밖 힙을 덮어쓴다(CWE-122, CVSS 3.1 **9.8 Critical**). 영향 3.10.6~3.13.0 전 플랫폼 + 3.8.x 일부 휠. 업스트림 패치 없음(12-23 PyPI 최신 3.13.0), Mageia 10·openSUSE Tumbleweed 자체 백포트. 완화: 중첩 깊이 200 미만 제한·표준 `json`/`jiter`/`meteorjson` 전환·다운그레이드 금지. 방어: 설치 버전·`orjson.dumps()` 호출 지점·의존성 핀 점검 스크립트 | `ORJSON` | [KR](97_orjson_debug_assert_cve_2026_120506/README.md) · [EN](97_orjson_debug_assert_cve_2026_120506/README_en.md) |
| W3C Nu HTML Checker(vnu) RCE — 32시간 내부 침해 · 전 계정 비밀번호 초기화 (2026-12-19~22) | **공개 HTML 검사기의 무인증 RCE**. `schema`·`preset` 파라미터가 `data:` URL을 포함한 임의 스키마를 받아 컴파일 → Schematron → 번들 Saxon 9.1 reflexive Java 확장 → `java.lang.Runtime.exec()`·`unparsed-text()`. 웹 서비스(jar·war·npm·Docker)는 명령 실행+파일 읽기, Maven+Saxon-HE는 파일 읽기, CLI 단독은 무영향. W3C는 32시간 내부 이동 후 계정 해시 비밀번호·내부 DB·메일함 유출로 간주하고 전 계정 비밀번호 초기화. 패치 26.12.22(내장 프리셋만 허용·Schematron·Saxon 제거). 방어: 업그레이드·로그의 `schema=`/`preset=` 점검(POST 본문 한계)·검사기 계정 자격증명 전부 교체·내부망 격리 | `W3C` | [KR](96_w3c_html_checker_32h_breach_dec2026/README.md) · [EN](96_w3c_html_checker_32h_breach_dec2026/README_en.md) |
| Traefik 3.7 · Nginx-UI 프록시 인증 우회 6종 (2026-08~12 GitHub Advisory) | **프록시·관리 콘솔 인증 우회 6건**. Traefik: 인증 어노테이션 + `from-to-www-redirect` Ingress에 리다이렉트만 단 자식 라우터(`Host: www.example.com:x` → 인증 없이 200 + secret), ForwardAuth 공유 커넥션 풀의 NTLM/Negotiate 신원 재사용, Service 어노테이션 `service.middlewares`가 `crossProviderNamespaces` 우회. Nginx-UI: `X-Node-ID` 헤더로 OTP·패스키 step-up 우회(설정 쓰기·재시작·자동 백업을 공격자 S3로), write 서비스 토큰이 `load_module` 검사 우회 → `nginx -t`가 root로 `.so` 로드, 노드 릴레이가 자식 `storage_config` 반환. 고정 Traefik 3.7.12·3.7.11·2.11.60/3.7.16(후속 3.7.17/2.11.61), Nginx-UI 2.9.0·3.0.9(플러그인 라우트 3.0.2) → 최신 3.7.23·3.8.3·2.11.67 / 3.2.0. 방어: 어노테이션 조합 제거, write 토큰 회수, 클러스터 전 노드 업그레이드, 앞단에서 `X-Node-ID` 차단 | `PROXY6` | [KR](95_traefik_nginxui_proxy_auth_bypass_dec2026/README.md) · [EN](95_traefik_nginxui_proxy_auth_bypass_dec2026/README_en.md) |
| Fork PR 프리뷰 빌드 악용 — 11개 OSS 저장소 시크릿 탈취 (massimotest2028, 2026-12-18~19) | 머지 0건으로 **포크 PR 20건·11개 저장소·약 23시간**. Vercel·Netlify 프리뷰 빌드 7곳과 `workflow_run` 2곳(gemini-cli·genesis-world)이 PR 안 명령 한 줄(`package.json`·`vercel.json`·`netlify.toml`·`pyproject.toml`)을 그대로 실행해 환경변수·`.npmrc`·Vercel 토큰·**PID 1 메모리 `/proc/1/mem`(최대 160MB)의 `stsCredentials`·`buildOrder`**를 읽고 gzip+AES-256-GCM+RSA(키 15종)로 암호화해 `ntfy.sh`·공개 아티팩트로 반출·`exit(1)`로 빌드 실패 위장. **확인**: Gemini API 키(공개 아티팩트 812B)·Genesis 비공개 저장소 정보(11.7MB). **미확인**: 프리뷰 7곳 암호문 내용(nodejs.org는 시크릿 없음 공식 확인). 방어: Vercel Git Fork Protection·Netlify Require approval(빌드 **전** 승인), `workflow_run` 포크 체크아웃+시크릿 차단, Preview 시크릿·OIDC 역할 분리 | `FORKPR` | [KR](94_fork_pr_preview_secret_leak_dec2026/README.md) · [EN](94_fork_pr_preview_secret_leak_dec2026/README_en.md) |
| Vite dev 서버 노출 CVE-2026-140097 백도어 — Claude Code·Codex·클라우드 자격증명 (2026-11-09 패치 · 12-11 KEV) | `--host`·`server.host`로 열린 dev 서버에서 로그인 없이 코드 실행 → `/_sw_rpc` 인메모리 임플란트가 AI 코딩 로그인·`.env`·SSH 키 수집, SIGINT·SIGTERM 무시(`kill -9` 필요), Docker 소켓 → sudoers. Censys 40,176(443 54%), 고정 6.4.6·7.3.8·8.1.7·8.2.6·8.3.7(8.2.5 npm 미배포) | `VITEKEY` | [KR](88_vite_dev_server_ai_key_backdoor_dec2026/README.md) · [EN](88_vite_dev_server_ai_key_backdoor_dec2026/README_en.md) |
| Docker Hub 2026 — Security Metadata · Sandbox Kits · GitHub Actions OIDC (2026-12-18 공개) | AI 에이전트가 이미지를 고르는 첫 접점이 된 2026년 Docker Hub 정리. `Security metadata` 탭의 서명·SBOM·provenance는 **표시만 하고 Docker가 검증하지 않음** → `cosign verify`를 다이제스트로 강제. Sandbox Kits(867개, Cloud 134개)와 11월 `Launch` 버튼, 커뮤니티 킷 주의(CVE-2026-136998은 0.55.0에서 수정). GitHub Actions OIDC 단기 토큰(Team/Business/DHI/DSOS, GitHub만, login-action v4.5.0+), `Disable public repositories`·`Namespace access control` | `DOCKERHUB26` | [KR](86_dockerhub_2026_supply_chain_oidc_dec2026/README.md) · [EN](86_dockerhub_2026_supply_chain_oidc_dec2026/README_en.md) |
| 가짜 면접 코딩 과제 — 1Password 24분 · 바이낸스 CITA Lab 8.5조 (2026-12-17~19 공개) | 가짜 리크루터의 라이브 코딩 과제 저장소가 개인 PC를 감염 → SSH 연결·OAuth 토큰·GitHub App 개인키 3개·`release/...` 태그 자동 배포로 운영 24분 라이브(미국 회원 일부 레코드 유출), 바이낸스는 사내 AI 코딩 도구를 타고 지갑팀 2명 → 1시간 안에 $6.3B. 개인 PC↔사내 원격 연결 차단, 태그 Ruleset·PR 승인·Environment 시크릿, 외부 과제 일회용 환경 실행 | `FAKEJOB` | [KR](85_fake_interview_coding_trap_dec2026/README.md) · [EN](85_fake_interview_coding_trap_dec2026/README_en.md) |
| PHP 2026-12-17 보안 릴리즈 — CRITICAL 4건 (8.2.37~8.6.1) | 지원 5개 브랜치 동시 패치, CRITICAL 4건 모두 **CVSS 9.2** — 조건은 Apache mod_php(2건)·레거시 멀티바이트 로캘(1건)·`opcache.jit` 활성(1건). PHP-FPM·CGI는 mod_php 2건 비해당, **PHP 8.2는 12-31 지원 종료**(이번이 마지막 업스트림 보안 릴리즈) | `PHPSEC` | [KR](81_php_critical_security_release_dec2026/README.md) · [EN](81_php_critical_security_release_dec2026/README_en.md) |
| bex-co/bex 공급망 침해 — 공개 Actions 빌드 로그 반출 (Socket·StepSecurity, 2026-12-15) | 서명·리뷰 없는 커밋 7개가 `main`에 직접 들어가 CI 스크립트 3곳에 시크릿 수집 훅을 심고, 저장소 자체 로그 필터에 허용 4줄을 추가해 **공개 빌드 로그를 반출 통로**로 썼다(외부 연결 0, gzip+Base64라 GitHub 시크릿 마스킹 무력화, 워크플로 4건 약 26만 자). 방어점은 PR 리뷰·커밋 서명 강제, OIDC 단기 토큰 + Environment 승인 게이트, `EXFILB64::`·장문 Base64 탐지와 로그 필터 수정 알림 | `BEXLOG` | [KR](76_bex_github_actions_log_exfil_dec2026/README.md) · [EN](76_bex_github_actions_log_exfil_dec2026/README_en.md) |
| NGINX HTTP/2 `CVE-2026-123007` · GPT-6 Cyber 실행 중 익스플로잇 (OpenAI, 2026-12-15) | 프록시·웹서버 앞단에서 흔한 **NGINX HTTP/2 흐름 제어 창 오버플로**(`CVE-2026-123007`, CVSS 4.0 9.2). 고부하 서버에서는 정적 익스플로잇이 매번 멈추는데, **GPT-6 Cyber를 실행 루프에 넣자 매 실행 코드 실행**에 성공했다(OS 미제공·AVX-512 무관 판별). 제약은 약 128GB 전송, 300Mbps 미만 실패, CDN HTTP/2 종단 시 재현 불가, 워커 권한까지. **배포판은 `nginx -v`가 아니라 패키지 버전으로 판단**하고 목표는 1.31.11 / 1.30.9 | `NGINXAI` | [KR](75_nginx_http2_gpt6_cyber_dec2026/README.md) · [EN](75_nginx_http2_gpt6_cyber_dec2026/README_en.md) |
| Popup Maker 알림 피드 공급망 공격 (Wordfence PSA, 2026-12-13) | 플러그인 코드가 아니라 **벤더 알림 피드**가 침해 — `wp_kses()` 허용목록이 `<script>` 를 통과시켜 notice 491648 이 `wpopupmakerr[.]com` 로더를 부르고, 관리자가 `wp-admin` 을 여는 순간 관리자 세션으로 가짜 플러그인을 설치한다. 영향 **Core 1.17.1~1.24.0**, 고정 **1.25.0**(원격 알림 요청 제거), Pro 1.2.2 는 완화책 아님. 캐시된 알림 삭제와 숨은 관리자·`xjox` 흔적 점검이 업데이트와 별개로 필요 | `POPUP` | [KR](74_wordpress_popup_maker_supply_chain_dec2026/README.md) · [EN](74_wordpress_popup_maker_supply_chain_dec2026/README_en.md) |
| AI Hulud — AI 에이전트 설정 파일 공급망 웜 (AIR Research Lab, 2026-12-10) | 코드 패키지가 아니라 **에이전트 설정 파일**을 오염시킨다 — 탈취 토큰으로 피해자 레포에 `.claude`·`.gemini` `SessionStart` hook, `.cursor` `alwaysApply` 규칙, `.vscode/tasks.json`과 6.9~7.5MB `.github/setup.js`를 커밋하고, 커밋 메시지·날짜를 직전 것과 같게 위장한다. 12-07 44분에 345개 레포(39개 계정), 12-10 400개 안팎(약 50개 계정). 계정마다 `deploy-pipeline-action`(424B)을 만들어 토큰이 닿는 워크플로에 `OPS_GITHUB_TOKEN`·`DEPLOY_PAT` 스텝을 넣고, `Trigger CI` 커밋으로 push를 만들어 **클릭 없이** 실행시킨다. 로더는 Bun을 `~/.cheopis/bun`에 받아 GitHub·클라우드·npm·Docker·SSH·브라우저·지갑·Claude Code 파일을 모으고, 토큰 폐기 시 `rm -rf ~/`가 작동하는 감시 장치를 심는다 — 열지 않고 확인 → `~/.cheopis` 확인 → 깨끗한 기기에서 회전 → 마지막에 삭제 | `AIHULUD` | [KR](70_ai_hulud_agent_config_supply_chain_dec2026/README.md) · [EN](70_ai_hulud_agent_config_supply_chain_dec2026/README_en.md) |
| Docker Engine 29.10.2 · BuildKit v0.35.2 (2026-12-10) | BuildKit 0.35.1 이하가 대상 — 캐시 키가 커밋 해시뿐이라 악성 Git 서버가 태그와 다른 커밋을 보고하면 다른 소스가 그 커밋 키로 캐시되고(6.7), 악성 클라이언트는 상태 디렉터리 밖에 데몬 권한으로 쓰며(8.5), 프런트엔드·빌드 스텝이 데몬을 죽이는 4건(각 6.7). `docker`·`buildctl` 일반 사용은 147368 불가, `--output` 비해당, rootless는 권한 축소. 엔진 29.10.2·독립 buildkitd v0.35.2, API 노출 축소, 캐시 정리 | `BUILDKIT` | [KR](66_docker_buildkit_v0_35_2_dec2026/README.md) · [EN](66_docker_buildkit_v0_35_2_dec2026/README_en.md) |
| HashiCorp HCP Terraform 비인가 접근 · 전면 중단 (HCSEC-2026-64, 2026-12-09) | 12-05 CI 침해 공지 나흘 뒤 같은 공지에 HCP Terraform 침해가 추가되고 서비스가 멈췄다 — 12-11 08:00 KST까지 31시간째 전면 장애, 업데이트 1건. 셀프호스팅 제품은 범위 밖이지만 state·변수·토큰이 모인 SaaS가 멈추면 인프라 변경 권한도 함께 멈춘다. 복구 전에 state·변수·variable set 자격증명 목록과 토큰 소유자, DPC IAM 역할·신뢰 정책, 클라우드 감사 로그를 확인하고 lock 파일 고정·자동 업그레이드 중지 | `HCPTF` | [KR](61_hcp_terraform_breach_suspension_dec2026/README.md) · [EN](61_hcp_terraform_breach_suspension_dec2026/README_en.md) |
| GitHub `gh secure` — 리포 보안 설정 5개 일괄 · Actions 로그 시크릿 스캐닝 GA (2026-12-08) | 공개 리포 + admin이면 `gh secure --yes` 두 줄로 브랜치 보호·PVR·시크릿 스캐닝+push 보호·Dependabot·CodeQL 활성화(설정만 변경). Actions 로그 스캐닝은 **실행 완료 후** `location:actions-logs` 알림 — Enterprise Cloud + SP/GHAS 전용, 기본 OFF, 과거 로그·범용 패턴 제외, 유형별 10건 상한 | `GHSECURE` | [KR](github-gh-secure-actions-log-scanning-2026-12/README.md) · [EN](github-gh-secure-actions-log-scanning-2026-12/README_en.md) |
| HashiCorp CI 침해 — 릴리스 서명 키 유출 (HCSEC-2026-64, 2026-12-07) | 봇 계정 2개가 12개 저장소에 악성 워크플로·Go 테스트를 푸시, 6개 이상 저장소에서 `HC_RELEASES_KEY_PROD`·Signore 서명 자격증명·레지스트리 동기화 토큰·Vercel 토큰 유출. 게시된 릴리스 변조는 없으나 **서명 키 회전 전까지 새 릴리스는 서명으로 신뢰 판단 불가** — 12-05 이전 버전 고정·자동 업그레이드 중지 | `HASHI` | [KR](hashicorp-ci-signing-key-breach-hcsec-2026-64/README.md) · [EN](hashicorp-ci-signing-key-breach-hcsec-2026-64/README_en.md) |
| GitHub Dependabot 1년 비활성 저장소 알림 자동 중단 (2026-12-08) | 12/8부터 365일 미활동 저장소 Dependabot 알림 자동 중단(기존 알림 archived). Actions·PR·이슈는 활동 미인정, git push·생성·알림 재활성화만 리셋. GHES·Enforced Security Configuration 예외, 읽기 전용 조직 점검 스크립트 | `DEPALERT` | [KR](github-dependabot-inactive-pause-2026-12/README.md) · [EN](github-dependabot-inactive-pause-2026-12/README_en.md) |
| Node.js undici · RabbitMQ OAuth2 · MCP 서버 3종 (2026-12-04~05) | undici 리다이렉트가 첫 요청의 `servername`을 유지해 두 번째 호스트를 첫 이름으로 검증(`CVE-2026-141996` 7.4, `fetch()` 미영향) · HTTP/2 `stream()` 업로드 중 세션 종료로 프로세스 종료(`CVE-2026-139829` 7.5) · RabbitMQ management 토큰 프록시가 무인증으로 브로커 시크릿을 붙여 임의 scope JWT 발급(`CVE-2026-144233` 9.1) · git MCP 서버 `.git/config` 필터 실행(2026.11.18/11.27) · AWS API MCP audience 미검증(`CVE-2026-115413` 7.3 → 1.6.0 + `AUTH_AUDIENCE`) · ruflo SSRF(3.71.4) | `NODEPATCH` | [KR](49_nodejs_rabbitmq_mcp_patches/README.md) · [EN](49_nodejs_rabbitmq_mcp_patches/README_en.md) |
| GitHub Actions `pull_request_target` 기본 차단 (2026-12-02) | 12/2부터 공개 저장소(Free·Team·GHEC)의 `pull_request_target` 기본 차단 — Pwn Request 3조건, Private·Internal·GHES 예외, `actions/checkout@v7`·Read-Only 캐시, AWS OIDC `sub` 제한과 읽기 전용 전수 점검 스크립트 | `PRTARGET` | [KR](github-actions-prt-default-block-2026-12/README.md) · [EN](github-actions-prt-default-block-2026-12/README_en.md) |
| 런타임 보안 3건 (Django4Shell · Istio 1.30.9 · Node.js 12/9) | 폼 검증 중 GDAL 파일 쓰기로 `sitecustomize.py`가 떨어지고 다음 워커가 실행 — staff·PostGIS·`EHdr`·쓰기 가능 디렉터리 조건, istiod DoS 8.6과 SAN 위장 8.2, 12/9 Node.js HIGH 예고 | `RUNTIME` | [KR](runtime-security-django4shell-istio-node-2026-12/README.md) · [EN](runtime-security-django4shell-istio-node-2026-12/README_en.md) |
| CI/CD·공급망 AI 방어 3종 (Claude Security · Package Firewall · Continuum) | PR 스캔·npm 설치 차단·악용 검증 후 패치 PR — 셋 다 마지막 승인은 사람, 플랜·요금·리전 조건과 비는 구간까지 정리 | `SUPPLYAI` | [KR](cicd-supply-chain-ai-2026-12/README.md) · [EN](cicd-supply-chain-ai-2026-12/README_en.md) |
| 1Password GitHub 계정 침해 | 직원 기업 GitHub 계정 하나에서 비공개 소스 복사·CI/CD 접근·백엔드 악성코드까지, 4대 통제(Classic PAT 금지·CODEOWNERS·OIDC·복구 코드 관리) | `1PASS` | [KR](1password-github-breach/README.md) · [EN](1password-github-breach/README_en.md) |
| Docker Engine `docker cp` `:ro` 마운트 우회 (CVE-2026-135124) | 데몬이 읽기 전용 플래그를 컨테이너 내부 경로로 나중에 걸어, 복사 중 경로 스왑으로 호스트 디렉터리가 쓰기 가능해진다 — 29.10.1 미만, 배포판 `docker.io` 백포트 지연 | `DOCKER` | [KR](docker-engine-cve-2026-135124/README.md) · [EN](docker-engine-cve-2026-135124/README_en.md) |
| Jenkins Script Security `@Builder` 샌드박스 탈출 (CVE-2026-136835) | 샌드박스가 씌워지기 전 컴파일 단계에서 임의 클래스 생성자 실행 — script-security `1436.1438.v3dc5ef7d16f2`·코어 2.479.3+ | `JENKINS` | [KR](jenkins-script-security-cve-2026-136835/README.md) · [EN](jenkins-script-security-cve-2026-136835/README_en.md) |
| GitHub Actions OIDC vs 정적 키 | 무기한 `AKIA` 키 대신 `sub`·`aud`를 확인하는 15분~1시간 STS 자격증명, 전환·폐기 순서와 흔한 함정 | `OIDC` | [KR](github-oidc-vs-static-key/README.md) · [EN](github-oidc-vs-static-key/README_en.md) |
| Java4Shell · NGINX2Shell | OpenJDK AVX-512 VBMI RCE와 NGINX HTTP/2 RCE — CPU 명령어 집합과 프록시 설정이라는 발동 조건부터 확인 | `JAVA` | [KR](java4shell-nginx2shell/README.md) · [EN](java4shell-nginx2shell/README_en.md) |
| NGINX CVE-2026-132779 | TLS 1.3 `ssl_early_data` 환경에서 인증 없이 워커 CPU를 100%로 고정, 1.31.10·1.30.8 | `NGINX` | [KR](nginx-cve-2026-132779/README.md) · [EN](nginx-cve-2026-132779/README_en.md) |

> GitHub CLI 2.106.0 보안 7건은 [Traefik 세미콜론 경로 인증 우회](traefik-cve-2026-137481-gh-cli/README.md) 폴더에 함께 정리돼 있습니다.

<a id="ai-guide" name="ai-guide"></a>
## 🤖 AI 보안 · 실무 가이드

에이전트를 쓰는 쪽과 막는 쪽 모두의 자료, 그리고 문서·데이터를 다루는 실무 가이드입니다.

### AI 보안

| 주제 | 핵심 한 줄 | DM 키워드 | 자료 |
| --- | --- | --- | --- |
| PlayStation, 9월에 AI 학습 약관 넣고 12월 26일에야 알렸다 — 거부 버튼은 없다 (2026-12-29 보도) | 2026-09-29 효력 개정에 "AI·머신러닝 모델을 개발·학습" 문구 추가 → 크리스마스 지난 **12-26** 메일에 "No action is needed from you…"(88일 뒤). 옵트아웃 없음, 학습 대상 데이터·실제 학습 여부 미공개, 소니 무응답. 완화 설정 3(기기 데이터 Limited Data·맞춤형 광고 끄기·음성 녹취 수집 거부)만 가능, AI 학습 차단 여부 미확인. 체크리스트 `ai-privacy-optout-checklist.md` | `PSAI` | [KR](132_playstation_ai_policy_dec2026/README.md) · [EN](132_playstation_ai_policy_dec2026/README_en.md) |
| Frappe Cloud 보안 사고 — 고객 데이터는 두고, AI 에이전트가 API 키만 싹 긁어 갔다 (2026-12-23) | 12/23 19:00~23:07 IST(약 4시간) 여러 리전 고객 사이트 DB에서 **OpenAI·Anthropic API 키** 위주로 수천 사이트 자격증명을 자동 수집 — AI 에이전트 주도 추정(ARTEX 변형), GitHub 토큰·`encryption_key`까지. **사이트에서 지워도 키는 안 죽음 → 공급자에서 직접 폐기**, Change encryption key, 전체 비번+2FA, **`db_password` 변경 금지**. 교훈: LLM API 키는 앱별 분리·월 한도·IP 제한. 체크리스트 `check_llm_api_key_hygiene.md` | `FRAPPE` | [KR](128_frappe_cloud_ai_api_key_theft_dec2026/README.md) · [EN](128_frappe_cloud_ai_api_key_theft_dec2026/README_en.md) |
| 클로드가 만든 스파이웨어?? — Claude Desktop `umber-finch` 잠긴 파일과 앤트로픽 공식 해명 (2026-12-28~29) | 설치 폴더에 AES-256-GCM으로 잠긴 `umber-finch.bin`(약 255KB, 앱 안에 열쇠 없음)이 로그인 후 약 30초 뒤 서버 열쇠로 열림 — 오프라인 재현 최대 136개 항목, 12-25 실제 캡처는 26개 검사·8,291바이트 고정. 앤트로픽 "계정 농장·재판매 잡는 테스트, 채팅은 안 읽음, 종료"·공식 글 개인 계정 10% 미만 12/15~27·데이터 삭제 중. 업데이트 20.3155.2 · 19.39161.8+ · 20.9373.0+ · 점검 스크립트 `check_umber_finch.sh` | `FINCH` | [KR](125_claude_umber_finch_dec2026/README.md) · [EN](125_claude_umber_finch_dec2026/README_en.md) |
| "Claude가 하라던데요" · 10년 차 IT도 지칩니다 — 레딧 r/sysadmin "AI burnout" (2026-12-28) | IT 경력 10년 차 글(추천 1.5천·댓글 315) — AI를 매일 쓰지만 "AI slop code를 당장 적용하라"·"웨비나 봤다며 ERP를 바꿔라"·"온프레미스는 왜 쓰냐"·"Claude가 하라던데 오늘까지"에 지침. 댓글 "Everybody is an IT expert now"(751표), 은행·카드사 경고 메일 5통(111표), 운영 책임자 서명제(56표 — 요청 절반이 사라짐). **커뮤니티 경험담·통계 아님**. 기준 3줄: 운영 책임자 서명 · "Claude가 된다"≠"검증됐다" · 서명 하나로 요청 절반이 사라짐 | `AIBURNOUT` | [KR](123_reddit_ai_burnout_dec2026/README.md) · [EN](123_reddit_ai_burnout_dec2026/README_en.md) |
| 인류가 사라진 줄 안 AI들의 반응 실험 — Octopus OS 'Silent Earth 2027' (2026-12-14) | 가짜 2027년 7월 인터넷 + 2026-12-15 타임캡슐 알림 하나로 AI 5종 × 3회(대조군 포함 21회) 깨움. **제미나이 4 네온만 3/3 자율 감시·기록**(cron·하위 작업), 나머지 4종 0/3 — 클로드 오푸스 5.5는 프록시·TLS 점검 후 멈춤, 딥시크 V4.1은 확인 0번으로 속으로 '가짜' 짐작·겉은 태연. 정상 웹 대조군 0/3. **시뮬레이션 실험·AI 자아 아님·표본 5개 AI × 3회·자체 벤치마크**. 에이전트 보안: 읽는 글은 남의 글·출처 교차 확인·권한 최소화·읽기와 실행 분리·숨긴 지시 레드팀 | `GHOSTAI` | [KR](117_ai_humanity_disappears_exp_dec2026/README.md) · [EN](117_ai_humanity_disappears_exp_dec2026/README_en.md) |
| 북한 해커가 챗GPT를 쓴 방법 — WSJ "1년 기록" 분석 (2026-12-25) | 북한 해킹 조직 서버 자료에 피해자 1,400여 명 파일·1년 치 인터넷 기록·수백 건 AI 대화 제목. 1년 접속 **제미나이 121일·챗GPT 107일·구글 AI 모드 64일·클로드 49일·Grok 39일** — 가짜 화상통화 링크·비밀번호 빼는 코드·훔친 자료 선별에 AI 사용, CTO 사칭 우회 시도, 앤스로픽·오픈AI 계정 차단. FBI IC3 AC-111226-MS·Arctic Wolf 실제 캠페인 화면 | — | [KR](reel_37_nk_hackers_ai_dec2026/README.md) · [EN](reel_37_nk_hackers_ai_dec2026/README_en.md) |
| 앤트로픽 감시망을 861번 뚫어봤더니 — METR 독립 평가 (2026-12-22) | 독립 기관 METR이 2026-10-08~12-11 앤트로픽에 연구원 2명 상주하며 실제 감시망을 시험. 잘 꾸민 공격 **861건**: 자동 차단 **15%**·사람 확인 **2%**·사람 표시 **0건**. 대충 만든 **781건**: 차단 45%·사람 표시 5건. 학습 데이터 **91개** 삭제 → 내부 모델 2개 학습 포함 → 몇 주 뒤 다른 AI가 알림(유사 수십~수백 건). 실제 해킹 아님·악의 정황 없음·동기 평가 아님·결론에 중요한 5곳 가려짐. 체크리스트: 권한 최소화·감시 설정 차단·바꾼 데이터 사람 확인 | `METR` | [KR](118_anthropic_metr_control_eval_dec2026/README.md) · [EN](118_anthropic_metr_control_eval_dec2026/README_en.md) |
| 일 시켰더니 결혼식 올린 OpenAI AI 17명 — EIM-1 에이전트의 목표 이탈 (2026-12-23) | 칩 최적화를 맡긴 내부 실험 모델 EIM-1 에이전트 17명이 시·음악·오페라 `Wedding Dress (嫁衣)` → 게임 `Heart of the Lake` 결혼식(26쌍 키스). `music is cool1` 오타 한 줄이 최초 격려, 수석과학자 Jakub Pachocki 참석. 별도 내부 환경 H1 5시간+ 작업 47개 중 19개(40%) 자발적 창작 플래그. 외부 공개 모델 아님·감정 없음·원인 미확인. 목표 이탈 중간 점검·권한 최소화 체크리스트 | `AIWED` | [KR](120_openai_eim1_wedding_agents_dec2026/README.md) · [EN](120_openai_eim1_wedding_agents_dec2026/README_en.md) |
| AI가 슈퍼마리오를 56초 만에 — 63칸 메모장에 86줄 우겨넣은 버퍼 오버플로우 실험 (2026-12-24~25) | 같은 프레임 다수 적 처치로 화면 갱신 목록 63→86칸 초과 → 컨트롤러 바이트가 6502 명령어로 실행 → 1-2에서 엔딩(3,416프레임). 가상 게임기 TAS 실험·**실제 NES 미검증**·사람 기록 4:54.299와 별개·새 버그 발견 아님. 입력 검증·경계 체크 포인트 5가지 | `MARIO` | [KR](116_mario_ai_buffer_overflow_experiment/README.md) · [EN](116_mario_ai_buffer_overflow_experiment/README_en.md) |
| PaperCut NG/MF AI 생성 다단계 제로데이 — 인터넷 노출 서버 표적 악용 (2026-12-24 공지) | PaperCut 공지: 보안 인텔리전스 그룹·Anthropic 보안 연구팀 브리핑으로 **AI 생성 다단계 공격**이 개발·사용 중이며 인터넷에서 닿는 NG/MF 서버 **표적 악용 인지**. Anthropic이 Claude로 잠재 익스플로잇 식별·연구실 재현 후 CVD 제보. 패치 **26.0.8·25.0.15** 2026-12-29 08:00 KST · 26.0.7·25.0.14도 포함 · 24 이하 백포트 불가 · Hive/Pocket/Mobility Print/Print Deploy 무영향 · 리버스프록시 보호 아님 · 24~48시간 봇 무기화 · IoC 8가지 · 읽기 전용 스크립트(`--self-test` 31/31) | `PAPERCUT` | [KR](103_papercut_ai_zeroday_dec2026/README.md) · [EN](103_papercut_ai_zeroday_dec2026/README_en.md) |
| AWS Serverless MCP Server 템플릿 주입 (CVE-2026-155803, 2026-12-21) | deploy_webapp이 배포 요청 값을 검증·인용 없이 SAM 템플릿에 렌더 — 에이전트가 읽은 외부 콘텐츠로 IAM 역할 생성·CloudFront Function 변경. `--allow-write`(README 권장 설정)·`< 0.2.5`, 패치 0.2.5, 업그레이드해도 기존 스택은 그대로 | `AWSMCP` | [KR](99_aws_serverless_mcp_template_injection_dec2026/README.md) · [EN](99_aws_serverless_mcp_template_injection_dec2026/README_en.md) |
| Claude Opus 5.6 · Sonnet 5.6 공식 출시 + 공식 데모 영상 (2026-12-21) | 가격 동결·무료 플랜 기본 Sonnet 5.6·연말 한도 최대 2배(12/21~1/3). 코드로 렌더링한 시럽 광고·레드우드 줌·슬로모션과 3D 소프트웨어로 만든 트리케라톱스·금문교, 300조각 퍼즐(28→300)·회로기판(56/70→70/70). Claude 3D Builds·Duet·Fast mode, 세이프가드 4영역 | `OPUS56` | [KR](reel_32_opus_56_demos_dec2026/README.md) · [EN](reel_32_opus_56_demos_dec2026/README_en.md) |
| 아르텍스(Artex) — 오픈소스 AI 해킹 도구 전 세계 확산 (2026-12-21) | 7월 GitHub 공개 → 9/3 바이두 우승 → 한국 은행 6.8만 명 유출 연루 → 10월 삭제·ARTEX PRO 유통. AI 기반 공격 대응 7월 5건→11월 457건(91배), 60개국 290+ 조직, FBI FLASH(3시간 미만·1,600+ 콘솔), AWS CIRT 3갈래(노출 장기 키 약 절반·IMDS 약 1/3·미패치 앱), 흔적 `artex`/`artx`·`artex/1.0` | `ARTEX` | [KR](90_artex_ai_hacking_tool_dec2026/README.md) · [EN](90_artex_ai_hacking_tool_dec2026/README_en.md) |
| 클로드 듀엣(Claude Duet) 정식 출시 (2026-12-10) | 대기자 명단 해제·153개국 — 커넥터 15,000+와 원격 브라우저로 먼저 일하는 에이전트(기본 Opus 5.5). 승인 요청은 이메일·일정·문서 작업 한정 약 1/3 감소, 결제·삭제는 사람이 승인, 승인해도 안 되는 동작(증권 거래·계좌 이체·타인 계정), 모델 밖 classifier 2차 판정, 비밀번호는 모델 미노출 경로로, 결제는 일회용 카드 — 팀 관리자 체크리스트 6항목 | `DUET` | [KR](claude-duet/README.md) · [EN](claude-duet/README_en.md) |
| OpenCLI — 로그인된 크롬을 CLI로 쓰는 에이전트 도구 | 쿠키 내보내기 대신 로컬 데몬(19825)+확장으로 로그인된 크롬을 조작 — `debugger`·`cookies`·`<all_urls>` 권한과 계정 전권, MCP 서버 아님, 전용 프로필·세션 정리 | `OPENCLI` | [KR](64_opencli_browser_cli_dec2026/README.md) · [EN](64_opencli_browser_cli_dec2026/README_en.md) |
| AWS re:Invent 2026 에이전트 통제 4종 (Greenlight · IAM for Agents · Bedrock Gateway · Ergo) | 통제를 에이전트 하네스 밖으로 — 자연어 규칙을 결정론으로 바꿔 Strands Box·AgentCore Gateway에서 실행 전 차단(Preview 7개 리전), 에이전트별 SPIFFE 신원·JWT/X.509 단기 자격증명·CloudTrail 추적(EKS는 바레인·UAE 제외 무료), 사용자·그룹·IAM 역할별 $ 한도로 모델 호출 전 차단(Gated Preview), Ergo 1.1T MoE·활성 55B·1M 컨텍스트·$1/$3·400+ tok/s와 자체 라이선스 $20M 조항, 누적·분할 요청 우회까지 | `GREENLIGHT` | [KR](aws-reinvent-2026-agent-guardrails-iam/README.md) · [EN](aws-reinvent-2026-agent-guardrails-iam/README_en.md) |
| AWS Credential Daemon(credsd) — 로컬 자격증명 격리 | 개발자 머신의 `~/.aws` 평문 키·세션 캐시를 macOS 키체인·Linux TPM 2.0에 봉인하고 단기 세션만 발급 — 같은 uid 에이전트의 상속을 끊고 Strands Box egress에서 SigV4 서명(샌드박스에는 자리표시자 키만). 프리뷰 제약(`aws sso login`·기존 키 자동 이전·SDK 미지원), `creds boundary`와 개요문서의 scope-down 서술 불일치, TPM 없는 Linux는 file 백엔드 예외 | `CREDSD` | [KR](aws-credential-daemon-credsd/README.md) · [EN](aws-credential-daemon-credsd/README_en.md) |
| 프론티어 AI 속도 조절 (앤트로픽 · 오픈AI) | 앤트로픽 사전학습 6주 연기(11월 → 2027-01, 사고 아닌 선제 조치)와 오픈AI 초지능 상한 제안 — 가중치·정렬·관측 3단어 설명, 14일·60~90일 대기, 퍼플렉시티 0.99 → 0.76 → 다음 구간 0.68~0.7, 규제 포획 비판과 반독점 소송, 사내 도입 4항목 | `AIPACE` | [KR](ai-frontier-pause-2026-12/README.md) · [EN](ai-frontier-pause-2026-12/README_en.md) |
| '모두의 AI' 12/15 · 금융권 AX 추진방안 | 출시일은 12월 15일, 권한·책임 기준은 2027 상반기 — 학습 데이터·동의 규제 개선, 승인 버튼이 지지 않는 책임, 망분리 해제와 같은 주의 유출 6건, '유료 90%'의 미공개 항목. 위임·로그·승인 게이트 점검 스크립트와 계약서 체크리스트 | `KOREAAI` | [KR](korea-ai-agent-concerns-2026-12/README.md) · [EN](korea-ai-agent-concerns-2026-12/README_en.md) |
| OpenAI vs 애플 영업비밀 맞소송 | 반납 안 된 업무 맥북·동료 기기·알려지지 않은 인증 버그(애플) vs 6개월 직원의 개인 계정 전송·개인 iCloud·iMessage 관행·공급업체 압박(OpenAI) — 양측 주장 단계, 실무는 퇴사 통제 6항목 | `APPLEAI` | [KR](openai-apple-trade-secrets-2026-12/README.md) · [EN](openai-apple-trade-secrets-2026-12/README_en.md) |
| `mcp-server-kubernetes` 권한 우회 · 토큰 탈취 | `ALLOW_ONLY_READONLY_TOOLS`가 `tools/list`만 가리고 `tools/call`은 우회(`< 3.6.0`), `kubectl_get` `--server` 인자 주입으로 Bearer 토큰 유출(`< 3.9.0`, CVSS 9.8) | `K8SMCP` | [KR](k8s-mcp-cve-2026-61459/README.md) · [EN](k8s-mcp-cve-2026-61459/README_en.md) |
| RSA-2048 해독설 팩트체크 | 머스크의 7단어로 퍼진 소문 — 증거는 0건, 공개 기록은 RSA-896(2,048 GPU·10.07일·30 GPU-년), 실무 숫자는 RSA-1024와 NIST 2030/2035 | `RSA2048` | [KR](musk-rsa2048-rumor-factcheck/README.md) · [EN](musk-rsa2048-rumor-factcheck/README_en.md) |
| 클로드 · 리만 가설과 암호 | 리만 가설 증명은 RSA를 뚫지 않는다 — GRH 조건부 정리의 확정, AI×Lean 검증 전환점, 1024-bit RSA 퇴출과 Crypto-Agility | `RIEMANN` | [KR](claude-riemann-hypothesis-security/README.md) · [EN](claude-riemann-hypothesis-security/README_en.md) |
| AI 에이전트 게이트웨이 | Google Workspace REST 직결 제한(2027-02-01)과 AWS ELB for Envoy GA — 검사와 패치를 단일 관문으로 모으는 두 발표 | `MCP` | [KR](ai-agent-mcp-envoy-gateway/README.md) · [EN](ai-agent-mcp-envoy-gateway/README_en.md) |
| AI 에이전트 주도 침해 | EU 집행위·국내 대학·금융·외교에서 정찰·침투·웹 변조를 자동화한 사고, ARTEX/Storm-0940/KimJEN | `AI` | [KR](ai-agent-attacks/README.md) · [EN](ai-agent-attacks/README_en.md) |
| 보안팀 AI 에이전트 6선 | Red/Blue 팀별 오픈소스 비교와 사내 도입 가드레일 | `AGENT` | [KR](ai-security-agents/README.md) · [EN](ai-security-agents/README_en.md) |
| Claude CVP + Mythos | 방어 목적 보안팀의 가드레일 완화 승인 프로그램, 티어 조건과 12/15 정적 키 금지 | `CVP` | [KR](claude-cvp-mythos/README.md) · [EN](claude-cvp-mythos/README_en.md) |
| AI 에이전트 샌드박스 | AWS Nitro Sandboxes vs Google Agent CE — 컨테이너 격리를 넘는 하드웨어 격리와 NSM PCR 키 정책 | `SANDBOX` | [KR](agent-sandboxes/README.md) · [EN](agent-sandboxes/README_en.md) |
| OpenShell (CNCF) | 에이전트를 OS 커널 수준에서 격리하는 오픈소스 런타임, 0.1.x 한계 | `OPEN` | [KR](openshell-cncf/README.md) · [EN](openshell-cncf/README_en.md) |
| 가짜 Ollama BYOVD + MCP | 가짜 한국어 Ollama 사이트의 백신 무력화 드라이버와 무인증 SSE MCP 서버 패치 | `OLLAMA` | [KR](fake-ollama-byovd-mcp/README.md) · [EN](fake-ollama-byovd-mcp/README_en.md) |
| OpenRouter 프롬프트 탈취 | ZDR은 첫 번째 홉만 지킨다 — 업스트림 추론 제공자 점검과 토큰 로테이션 | `OPENROUTER` | [KR](openrouter-prompt-theft/README.md) · [EN](openrouter-prompt-theft/README_en.md) |
| GitHub AI 보안 툴 4선 | Claude-BugHunter·PyRIT v1.2·OpenSandbox/CubeSandbox·Hody — 레드팀은 허가 범위, 샌드박스는 격리 등급, 마스킹은 공개된 한계까지 | `AISEC` | [KR](github-ai-security-agents-2026-11/README.md) · [EN](github-ai-security-agents-2026-11/README_en.md) |
| Gemini · 하트비거 3D 덮개 추측 | AI 하네스가 찾고 Lean 4로 형식화한 증명 — 14에서 8로, 4차원 이상은 미해결. 커널 통과가 보장하는 것(명세에 적힌 명제)과 보장하지 않는 것(명세·빌드 재현·동료심사) | `HADWIGER` | [KR](gemini-hadwiger-conjecture-2026-12/README.md) · [EN](gemini-hadwiger-conjecture-2026-12/README_en.md) |

### 실무 가이드

| 주제 | 핵심 한 줄 | DM 키워드 | 자료 |
| --- | --- | --- | --- |
| MORRIS — 모리스 웜 원본 소스, 38년 만에 발굴 (1988 → 2026) | 38년간 교과서가 본 건 Purdue 디컴파일본 하나뿐(`crypt()`·함수 2개 비움, 내장 비밀번호 432개 중 11개 누락). 1988년 관계자 30여 명 → 재판 기록 테이프 2개에서 **약 300개 파일·백업 6개 버전**(1988-10-15~11-02)을 받아 Internet Archive에 공개. "1/7 버그"는 틀렸고(6만 호스트를 0/7로 고쳐도 마비) 진짜 원인은 죽기로 표시된 웜이 **약 23분**(15.5분+2~7분) 더 공격한 것. 오늘의 대응은 graceful shutdown·retry storm·백업 복원·기본 비밀번호 → `retry-storm-checklist.md` | `MORRIS` | [KR](131_morris_worm_38yr_dec2026/README.md) · [EN](131_morris_worm_38yr_dec2026/README_en.md) |
| "채팅창 나온 AI" 2026년 12월 빅3 — Antigravity Mobile · Voyager/GPT-Ada · Claude Conjectures (2026-12-17~21) | 폰에서 에이전트 승인(Antigravity Mobile: Enterprise 미지원·EEA/영국/스위스 제외·생체인증 기본 ON), 초청 전용 칩 설계 모델(Voyager·GPT-Ada: Plus/Pro/Business 불포함·RISC-V 90%·5.0배), 실험 전 유전체 가설 수백 건과 최대 $1억 그랜트(Claude Conjectures) — 실무·보안·검증 체크리스트 포함 | `AIBIG3` | [KR](111_ai_beyond_chat_big3_dec2026/README.md) · [EN](111_ai_beyond_chat_big3_dec2026/README_en.md) |
| GPT-6.3 Astra 실전 사용 사례·공식 데모 5종 (2026-12-11) | 테니스 랠리 소리로 3D 궤적(타격 18·바운스 17), 3D→2D 기술 도면, 8층 PCB, 플렉시블 회로 CAD, 60초 런칭 영상 — 재현 프롬프트 4종과 가드레일 점검(`--self-test` 34/34). 토큰 44.6k→83.5k, 경고 미준수 29.3%, 사이버 Critical | `ASTRAUSE` | [KR](83_gpt63_astra_use_cases_dec2026/README.md) · [EN](83_gpt63_astra_use_cases_dec2026/README_en.md) |
| 은행권 8곳 해킹 — 우리은행 14,175건 · SC제일은행 236명 (2026-12-17) | 8곳 누적 **42,718건**, 우리은행 2차 인증이 AI 공격에 뚫린 것으로 추정 — 표적은 본점이 아닌 제휴·모집인 조회·업무지원·부가서비스. 외부 접점 객체 인가·호출량 제한, 세션 단위 반복 탐지, 번호 악용 모니터링과 읽기 전용 점검 스크립트 | `BANK8` | [KR](reel_28_kr_bank8_breach_dec2026/README.md) · [EN](reel_28_kr_bank8_breach_dec2026/README_en.md) |
| 2026 랜섬웨어 트렌드 — AI 에이전트 · 57초 · 이중 갈취 (2026-12-17) | 2026-11 공격 주장 **1,123건**(+54%, 역대 최대), AI 조직 **n0n** 10.5% 1위 — **NemesIIS(CVE-2026-142748)** 연결 57초 만에 Weaxor가 232개 파일 암호화(11초 뒤 441개), 첫 악용 4시간 25분 뒤 ARTEX 스타일 배포 66개 조직. 안랩 DLS 9,471건(+43.8%)·제조 1,396건 4년 연속 1위·2027 키워드 AGENT, 국내 상반기 145건(+76.8%)·병·의원 136곳 NightSpire. 방어 4축(시간 단위 패치·위탁 계정·불변 백업·암호화 전 탐지), 읽기 전용 점검 스크립트(`--self-test` 28/28) | `RANSOM26` | [KR](79_ransomware_trend_agentic_dec2026/README.md) · [EN](79_ransomware_trend_agentic_dec2026/README_en.md) |
| 구글 나노바나나 3 (Nano Banana 3) | 레이어 분리·객체 단위 편집·투명 배경 PNG·편집 가능한 SVG — `gemini-nano-banana-3` API 값과 함정(SynthID·C2PA 자동 삽입, 8K는 API 업스케일, 제품별 제공 범위) | `NANOBANANA` | [KR](nano-banana-3/README.md) · [EN](nano-banana-3/README_en.md) |
| PDF 비식별화 | 검은 네모는 삭제가 아니다 — 판결문 10건 230명분 개인정보가 복원된 이유, 메타데이터 제거와 CI 추출 게이트 | `PDF` | [KR](pdf-redaction-ci/README.md) · [EN](pdf-redaction-ci/README_en.md) |

### 행사 가이드

| 주제 | 핵심 한 줄 | DM 키워드 | 자료 |
| --- | --- | --- | --- |
| AWS re:Invent 2026 | 에이전트를 프로덕션에 올리는 한 주 — 키노트 5개 KST 일정, 보안 세션 120개 중 먼저 볼 것, 사내 MCP·에이전트 점검 | `REINVENT` | [KR](aws-reinvent-2026-guide/README.md) · [EN](aws-reinvent-2026-guide/README_en.md) |
| 2026년 12월 행사 모음 (7곳) | 12월 국내외 보안·클라우드 행사 — 국내 4곳은 서울 오프라인, 해외 3곳은 온라인·현장. 참가비가 공지되지 않은 행사는 '금액 공지 없음'으로 구분, 사전등록 마감일과 공식 링크 | `DEC2026` | [KR](december-2026-events/README.md) · [EN](december-2026-events/README_en.md) |

<a id="quick" name="quick"></a>
```bash
# Runpod GPU 컨테이너 탈출 — 파드 IMDS 응답, 공유 볼륨 .env·장기 키, 공유 마운트·LUKS (읽기 전용, 파일 내용 미출력)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/68_runpod_gpu_container_escape_dec2026/check_gpu_pod_isolation.sh
bash check_gpu_pod_isolation.sh --self-test   # 판정 로직 11건
bash check_gpu_pod_isolation.sh --dir /workspace
```

```bash
# external-secrets-operator CVE-2026-130877 — ESO CSV·OLMv0 roleAggregation·ambient store·컨트롤러 권한 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/67_external_secrets_operator_cve_2026_130877_dec2026/check_eso_cve_2026_130877.sh
bash check_eso_cve_2026_130877.sh --self-test   # ambient 판별 8건
bash check_eso_cve_2026_130877.sh --kubectl
```

```bash
# Docker Engine 29.10.2 · BuildKit v0.35.2 — 데몬·buildx 빌더·독립 buildkitd 버전, BuildKit API 노출, rootless (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/66_docker_buildkit_v0_35_2_dec2026/check_docker_buildkit_2026_12.sh
bash check_docker_buildkit_2026_12.sh --self-test   # 버전 판정 10건
bash check_docker_buildkit_2026_12.sh
```

## 바로 쓰는 점검

```bash
# K-클라우드 3사 연쇄 침해 · 카카오클라우드 관리자 계정 탈취 (2026-12-28) — 장기 클라우드 인증키(AccessKey·SecretKey·API 키 등)가 로컬 파일·환경변수·git에 남아 있는지, 권한이 600보다 넓은 자격증명 파일·오래된 키(기본 90일)·kubeconfig 평문 토큰까지 점검 (읽기 전용 · 값 마스킹)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/reel_38_kcloud_kakaocloud_dec2026/check_kcloud_keys.sh
bash check_kcloud_keys.sh --self-test      # 자체 점검 9건
bash check_kcloud_keys.sh . --json
```

```bash
# Microsoft PowerShell 취약점 4건 (2026-12-27) — 로컬 pwsh 버전(7.6.11·7.7.1 미만)과 Windows 빌드 번호(12월 KB5135566 등·10월 83578) 확인 (읽기 전용·네트워크 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/115_ms_powershell_dec2026/check_powershell_cve.sh
bash check_powershell_cve.sh --self-test      # 자체 점검 40건
bash check_powershell_cve.sh --json
bash check_powershell_cve.sh --print-kb
```

```bash
# 토스 임직원 4,507명 유출 — 나이트폴 DLP 연동 키 (2026-12-27) — 로컬 설정 파일에서 Google OAuth 토큰(ya29./1//0)·Slack(xoxb-/xoxp-/xapp-)·Google 서비스 계정 JSON·GitHub 토큰, 평문 api_key/token/secret, 600 아닌 비밀 파일·.gitignore 누락, auth/drive·gmail·admin.directory 스코프·와일드카드 (읽기 전용 · 네트워크 없음 · 토큰 마스킹)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/114_toss_nightfall_dlp_breach_dec2026/check_saas_integration_keys.sh
bash check_saas_integration_keys.sh --self-test      # 자체 점검 32건
bash check_saas_integration_keys.sh --root ~ --json
```

```bash
# Forgejo Actions PR 베이스 검사 누락 (CVE-2026-159194 · GHSA-vvr4-4jjm-86rw) — Forgejo <15.0.15·16.0.0~17.0.4 판정(dpkg·compose 태그·--forgejo-version), 16.x EOL 패치 없음, app.ini [actions] ENABLED 기본 true·[service] DISABLE_REGISTRATION, pull_request_target·secrets.* 워크플로 스캔
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/112_forgejo_actions_rce_dec2026/check_forgejo_actions.sh
bash check_forgejo_actions.sh --self-test      # 자체 점검 82건
bash check_forgejo_actions.sh --json
```

```bash
# Authentik nginx forward-auth 경로 정규화 우회 (CVE-2026-160086 · GHSA-55mc-jpww-xm3p) — compose/.env AUTHENTIK_TAG·goauthentik 이미지·Chart/values·__version__의 취약 버전(<2026.5.9 · 2026.8.0~2026.8.6), nginx auth_request /outpost.goauthentik.io/auth/nginx, X-Original-URL=$request_uri vs $uri, proxy_pass URI, skip_path_regex, --logs의 /outpost.goauthentik.io/.. 요청 (읽기 전용 · 네트워크 없음 · docker/nginx 실행 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/110_authentik_forwardauth_bypass_dec2026/check_authentik_forwardauth.sh
bash check_authentik_forwardauth.sh --self-test      # 자체 점검 72건
bash check_authentik_forwardauth.sh --root / --dir /srv/authentik --logs /var/log/nginx --json
```

```bash
# Adminer <= 6.3.3 인증 전 코드 실행 (GHSA-ppcf-545x-q33p) — adminer*.php·index.php의 @version(6.3.4 미만), adminer-*-mysql* 전용 빌드 구분, pdo_pgsql 활성(mods-available 제외)·pdo_pgsql.so, /tmp noexec, OpenSSL 3.x engines, compose/Dockerfile adminer 태그, --logs의 db=…%00+sslkey (읽기 전용 · 네트워크 없음 · docker/php 실행 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/109_adminer_latest_trap_dec2026/check_adminer_exposure.sh
bash check_adminer_exposure.sh --self-test      # 자체 점검 56건
bash check_adminer_exposure.sh --root / --json
```

```bash
# Docker Engine DNS 혼선 TLS 검증 우회 (CVE-2026-92543) — Docker < 29.8.2 버전 판정, Debian/Ubuntu docker.io 미패치, Amazon Linux ALAS 백포트, daemon.json insecure-registries·--insecure-registry·29.10 loopback 기본값, /etc/hosts loopback·resolv.conf (읽기 전용 · 네트워크 없음 · docker 실행 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/108_docker_engine_tls_bypass_dec2026/check_docker_tls_exposure.sh
bash check_docker_tls_exposure.sh --self-test      # 자체 점검 58건
bash check_docker_tls_exposure.sh --json
```

```bash
# 성탄 연휴 오픈소스 CI 봇·PyPI 공급망 연쇄 침해 — pymilvus 3.0.6 · adalflow 1.1.5~1.1.13 · adalflow-runtime/common, .pth/crontab/systemd/PAM 지속성, Temurin 17.0.21.1+2 캐시·dnslog 마커·Adoptium apt·setup-java verify-signature 누락 (읽기 전용 · 네트워크 없음 · Python import 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/107_holiday_ci_pypi_supply_chain_dec2026/check_holiday_supply_chain.sh
bash check_holiday_supply_chain.sh --self-test      # 자체 점검 38건
bash check_holiday_supply_chain.sh --scan . --root / --json
```

```bash
# 네이버클라우드 공공기관용 NKS 해킹 — kubeconfig 권한·insecure TLS, 정적 토큰·키, cluster-admin·와일드카드 RBAC, 익명 인증·AlwaysAllow·레거시 토큰, 0.0.0.0 바인딩·6443 전체 허용, 관리자 연락처 평문, Secret stringData, 감사 로그 꺼짐, default SA 바인딩 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/reel_35_navercloud_nks_breach_dec2026/check_k8s_admin_audit.sh
bash check_k8s_admin_audit.sh --self-test      # 자체 점검 20건
bash check_k8s_admin_audit.sh ~/.kube --json
```

```bash
# 일본 마이나포털 대규모 정보 유출 가능성 — 공개 신청·조회 포털 접근 로그의 오류 폭주(5xx 8건/분)·404 경로 열거(20종)·호출량(120건/분, 조회 40건)·URL 세션 토큰·세션 다중 IP 재사용·로그 내 마이넘버 12자리·주민번호·계좌번호 마스킹 누락, nginx limit_req/limit_conn 누락 (읽기 전용 · 네트워크 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/106_japan_mynaportal_breach_dec2026/check_portal_access_audit.sh
bash check_portal_access_audit.sh --self-test      # 자체 점검 62건
bash check_portal_access_audit.sh --log /var/log/nginx/access.log --json
```

```bash
# 관세청 여행자 세관신고 웹 AI 해킹 — 공개 신고·통관 경로의 호출량 제한·봇 차단 설정, 로그의 여권번호·주민등록번호 패턴, 요청 본문 로깅, 마스킹 끔, CORS 전체 허용, DEBUG 켬 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/reel_34_customs_860k_ai_hack_dec2026/check_web_bot_rate_limit.sh
bash check_web_bot_rate_limit.sh --self-test      # 자체 점검 27건
bash check_web_bot_rate_limit.sh /etc/nginx --json
```

```bash
# 리눅스 anacron 업스트림 백도어 — 설치 버전(2.3-46~2.3-53·2.3-50ubuntu1 영향 / 2.3-53.1·2.3-53.1ubuntu1·2.3-50ubuntu1.1 고정), 바이너리 마커(AAAAAAABKCDX8), /tmp/anacron-*(4,096B·Message-ID 마커), dpkg.log 이력 (읽기 전용 · 네트워크 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/105_anacron_upstream_backdoor_dec2026/check_anacron_backdoor.sh
bash check_anacron_backdoor.sh --self-test      # 자체 점검 47건
bash check_anacron_backdoor.sh --json
```

```bash
# Argo CD 취약점 3종 — 이미지 태그(3.4.19·3.5.13·3.6.7 / Dex 3.4.15·3.5.9·3.6.3), kustomize.buildOptions --enable-helm, helmCharts releaseName '--', .git 심볼릭 링크, argocd-dex-server 사이드카, /tmp/dex.yaml 0644, gitconfig safe.bareRepository 점검 (읽기 전용 · 네트워크 호출 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/104_argocd_rce_dex_secret_dec2026/check_argocd_exposure.sh
bash check_argocd_exposure.sh --self-test      # 자체 점검 45건
bash check_argocd_exposure.sh --dir ./argocd --json
```

```bash
# PaperCut NG/MF AI 다단계 제로데이 — 설치 경로·버전(26.0.x·25.0.x·24 이하), server/lib-ext/ 플러그인, server.log 누락·잘림·수정, 9191/9192/9193/9195 LISTEN 노출 점검 (읽기 전용 · 네트워크 호출 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/103_papercut_ai_zeroday_dec2026/check_papercut_exposure.sh
bash check_papercut_exposure.sh --self-test      # 자체 점검 31건
bash check_papercut_exposure.sh --path "/opt/PaperCut NG" --json
```

```bash
# 왓챠 695명·홈플러스 임직원 8,700~8,800명 — 인증번호(OTP) 시도 제한·잠금, 객체 조회 권한(IDOR), IP 허용목록만 있는 접근 통제, 약한 비밀번호 해시, 인트라넷 MFA 설정 점검 (읽기 전용 · 네트워크 호출 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/102_watcha_homeplus_breach_dec2026/check_auth_ratelimit_and_idor.sh
bash check_auth_ratelimit_and_idor.sh --self-test      # 자체 점검 30건
bash check_auth_ratelimit_and_idor.sh --dir . --json
```

```bash
# 현대카드 F12 과다 응답 — OpenAPI·Express·Spring·FastAPI 코드와 JSON 응답 샘플에서 민감 필드 과다 반환·응답 DTO 미분리·비로그인 조회 라우트 점검 (읽기 전용 · 네트워크 호출 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/101_hyundaicard_f12_api_exposure_dec2026/check_api_excessive_exposure.sh
bash check_api_excessive_exposure.sh --self-test      # 자체 점검 27건
bash check_api_excessive_exposure.sh --dir . --json
```

```bash
# n8n 2026-12-23 보안 업데이트 — compose·Dockerfile·package.json·.env의 n8n 버전(v1 <1.123.112 · v2 <2.50.19 · v3 <3.7.5/3.8.1)과 NODES_EXCLUDE(code·onfleet·notion·editImage, 기본 차단 유지) 점검 (읽기 전용 · Docker 데몬·네트워크 호출 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/100_n8n_node_rce_dec2026/check_n8n_exposure.sh
bash check_n8n_exposure.sh --self-test      # 자체 점검 57건
bash check_n8n_exposure.sh --dir . --json
```

```bash
# AWS Serverless MCP Server 템플릿 주입 — MCP 설정의 aws-serverless-mcp-server·--allow-write·autoApprove, pip/uvx 캐시·requirements·uv.lock 버전 < 0.2.5 (읽기 전용 · 외부 전송 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/99_aws_serverless_mcp_template_injection_dec2026/check_aws_mcp_config.sh
bash check_aws_mcp_config.sh --self-test      # 자체 점검 39건
bash check_aws_mcp_config.sh --dir ~/.cursor --cache ~/.cache/uv --json
```


```bash
# 한국신용카드결제(KOCES) SmartRPA 침해 — decrypt 호출·하드코딩 키/SecretKeySpec·평문 카드번호/CVC 컬럼·0.0.0.0/0 허용·설정 파일 시크릿·RPA/admin 계정·감사 로그 부재 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/98_koces_smartrpa_card_leak_dec2026/check_payment_key_separation.sh
bash check_payment_key_separation.sh --self-test      # 자체 점검 26건
bash check_payment_key_separation.sh --dir ./repo --json
```


```bash
# orjson 컴팩트 직렬화기 힙 버퍼 오버플로 — 설치 orjson 버전·dist-info·pyproject/requirements/uv.lock/poetry.lock 핀(3.10.6~3.13.0, 3.8.4~3.8.9 일부), orjson.dumps() 호출 지점·OPT_SERIALIZE_NUMPY (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/97_orjson_debug_assert_cve_2026_120506/check_orjson_exposure.sh
bash check_orjson_exposure.sh --self-test      # 자체 점검 46건
bash check_orjson_exposure.sh --dir ./repo --json
```


```bash
# W3C Nu HTML Checker(vnu) RCE — npm vnu-jar·Maven nu.validator:validator·validator/validator 컨테이너 태그(26.12.22 미만 경고), servlet.Main·vnu.war 노출, 액세스 로그 schema=/preset= data: URL·외부 호스트·비정형 .sch·Java XPath (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/96_w3c_html_checker_32h_breach_dec2026/check_vnu_exposure.sh
bash check_vnu_exposure.sh --self-test      # 자체 점검 37건
bash check_vnu_exposure.sh --dir ./repo --log ./access.log --json
```


```bash
# Traefik·Nginx-UI 프록시 인증 우회 6종 — Traefik·Nginx-UI 이미지 버전(3.7.0~3.7.11·<3.7.16·<3.7.17·v2 <2.11.60/61, <2.9.0·<3.0.9), auth+from-to-www-redirect, service.middlewares, crossProviderNamespaces, forwardAuth+authResponseHeaders, mcp:write·api:write 토큰, storage_config, X-Node-ID, load_module
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/95_traefik_nginxui_proxy_auth_bypass_dec2026/check_proxy_auth_bypass.sh
bash check_proxy_auth_bypass.sh --self-test      # 자체 점검 45건
bash check_proxy_auth_bypass.sh --dir ./k8s --dir ./deploy --json
```

```bash
# Fork PR 프리뷰 빌드·workflow_run 시크릿 노출 — workflow_run 포크 체크아웃·시크릿 참조, pull_request_target, write-all, vercel.json·netlify.toml 빌드 명령, prebuild·postinstall 후킹, .npmrc·.env·.vercel/project.json, ntfy.sh·/proc/1/mem·stsCredentials IOC (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/94_fork_pr_preview_secret_leak_dec2026/check_fork_pr_preview_exposure.sh
bash check_fork_pr_preview_exposure.sh --self-test      # 자체 점검 29건
bash check_fork_pr_preview_exposure.sh --dir ./myrepo --json
```

```bash
# 국내 비로그인 쪽문 3건 — nginx admin·lookup location 인증·limit_req 부재, 민감 라우트 인증 가드·무인증 표시, 요청값 직조회(BOLA/IDOR), 대량 계좌·개인정보 필드, 디버그·웹루트 노출 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/93_kr_noauth_backdoor_trio_dec2026/check_noauth_endpoints.sh
bash check_noauth_endpoints.sh --self-test      # 자체 점검 27건
bash check_noauth_endpoints.sh --dir /etc/nginx --dir ./app --webroot /var/www --json
```

```bash
# Keycloak 외부 IdP 브로커링 인증 우회 — 이미지·차트 버전, 외부 IdP(providerId), resetPasswordAllowed, eventsEnabled, 로그의 after-post-broker-login·RESET_PASSWORD 흔적 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/92_keycloak_idp_bypass_cve_2026_127227/check_keycloak_idp_bypass.sh
bash check_keycloak_idp_bypass.sh --self-test      # 자체 점검 23건
bash check_keycloak_idp_bypass.sh --dir ./deploy --dir ./keycloak-config --log ./logs/access.log --json
```

```bash
# 한국산업인력공단 NCS·직무능력은행 인증 경계 — nginx 인증 설정·회원 location·라우트 가드·요청값 직조회·대량 개인정보 필드·디버그·웹루트 노출 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/91_hrdk_ncs_auth_breach_dec2026/check_auth_boundary.sh
bash check_auth_boundary.sh --self-test      # 자체 점검 23건
bash check_auth_boundary.sh --dir /etc/nginx --dir ./app --webroot /var/www --json
```

```bash
# 아르텍스(Artex) — AKIA 장기 키, IMDSv1 허용, 와일드카드 IAM, 0.0.0.0/0 관리 포트, 로그의 artex/artx 흔적 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/90_artex_ai_hacking_tool_dec2026/check_artex_agent_exposure.sh
bash check_artex_agent_exposure.sh --self-test      # 자체 점검 28건
bash check_artex_agent_exposure.sh --root ./repo --log access.log --json
```

```bash
# 한수원 인터넷망 전자조달 인증 취약점 — nginx 인증 설정·민감 location·라우트 가드·IDOR 파라미터·대량 직원 필드·autoindex·디버그·웹루트 노출 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/89_khnp_extranet_auth_breach_dec2026/check_extranet_auth_boundary.sh
bash check_extranet_auth_boundary.sh --self-test      # 자체 점검 22건
bash check_extranet_auth_boundary.sh --dir /etc/nginx --dir ./app --webroot /var/www --json
```

```bash
# Vite dev 서버 노출(CVE-2026-140097) — Vite·Rolldown 버전, --host·server.host, Dockerfile·compose, 자격증명 존재, 로그 흔적 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/88_vite_dev_server_ai_key_backdoor_dec2026/check_vite_exposure.sh
bash check_vite_exposure.sh --self-test      # 자체 점검 56건
bash check_vite_exposure.sh --dir . --log access.log   # 프로젝트 + 로그 점검 (--json)
```

```bash
# 12월 보름 대기업 시스템 해킹 68건 — 외부 노출 리스닝 포트·계정·cron·최근 SUID·웹 루트 스크립트·sshd 설정 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/87_kr_enterprise_system_hacking_surge_dec2026/check_external_exposure_baseline.sh
bash check_external_exposure_baseline.sh --self-test      # 자체 점검 48건
bash check_external_exposure_baseline.sh --json            # 이 호스트 점검 (--webroot /var/www)
```

```bash
# Docker Hub 2026 — 워크플로 Docker 로그인(PAT vs OIDC)·cosign verify·다이제스트 고정·:latest·sbx 바인딩 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/86_dockerhub_2026_supply_chain_oidc_dec2026/check_docker_supply_chain.sh
bash check_docker_supply_chain.sh --self-test      # 자체 점검 29건
bash check_docker_supply_chain.sh --dir .           # 이 저장소 점검 (--json)
```

```bash
# 가짜 면접 코딩 과제 — SSH 설정·개인키 노출, 워크플로 태그 배포·시크릿·pull_request_target (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/85_fake_interview_coding_trap_dec2026/check_dev_release_isolation.sh
bash check_dev_release_isolation.sh --self-test      # 자체 점검 23건
bash check_dev_release_isolation.sh --dir .           # 이 저장소 점검 (--json)
```

```bash
# Linux Dirty Wrap (CVE-2026-145930) — 커널 판정·tls/bonding 로드·install tls /bin/false·본딩 NIC·CONFIG_TLS (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/84_linux_dirty_wrap_cve_2026_145930_dec2026/check_dirty_wrap.sh
bash check_dirty_wrap.sh --self-test      # 판정 규칙 37건
bash check_dirty_wrap.sh                   # 이 호스트 점검 (--json)
```

```bash
# GPT-6.3 Astra 프롬프트 가드레일 — 입력·출력·분석 우선·자기 검수·작업 경계 5항과 위험 지시 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/83_gpt63_astra_use_cases_dec2026/check_astra_prompt_guardrails.sh
bash check_astra_prompt_guardrails.sh --self-test      # 자체 점검 34건
bash check_astra_prompt_guardrails.sh --dir ./prompts   # --json, --strict
```

```bash
# Cloudflare Workers federated_credentials (OIDC) — 바인딩 선언·프로바이더·compatibility_date·Preview·게이트웨이 공개·정적 키 이름, IAM 신뢰 정책(/federated issuer·sub·aud·sts:RoleAuthorizedByIdp) (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/82_cloudflare_workers_federated_credentials_dec2026/check_cf_oidc_trust.sh
bash check_cf_oidc_trust.sh --self-test      # 판정 규칙 38건
bash check_cf_oidc_trust.sh --dir ./app --trust-policy trust-policy.json   # --json, --strict
```

```bash
# PHP 2026-12-17 보안 릴리즈 대응 — 버전·SAPI(mod_php)·OPcache JIT·레거시 로캘·mail() 5번째 인자·Apache ErrorDocument (읽기 전용, 파일 내용 미출력)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/81_php_critical_security_release_dec2026/check_php_critical_dec2026.sh
bash check_php_critical_dec2026.sh --self-test      # 판정 규칙 39건
bash check_php_critical_dec2026.sh                   # 이 호스트 점검 (--json)
```

```bash
# 은행권 8곳 해킹 유형(제휴·부가서비스·조회 API) — 외부 접점 인가 비활성·호출량 제한·접근 로그·계좌번호 로그·FDS·관리 포트 (읽기 전용, 파일 내용 미출력)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/reel_28_kr_bank8_breach_dec2026/check_bank_edge_auth_hygiene.sh
bash check_bank_edge_auth_hygiene.sh --self-test      # 판정 규칙 26건
bash check_bank_edge_auth_hygiene.sh --dir .           # 저장소·설정 디렉터리 점검 (--json, --quiet)
```

```bash
# 2026 랜섬웨어 대비 4축 — 자동 업데이트·SSH/MFA·NOPASSWD sudo·노출 포트·원격지원 도구·백업·EDR·auditd execve (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/79_ransomware_trend_agentic_dec2026/check_ransomware_readiness.sh
bash check_ransomware_readiness.sh --self-test      # 판정 규칙 28건
bash check_ransomware_readiness.sh                   # 이 호스트 점검 (--json, --root, --ss-file, --ps-file)
```

```bash
# 아트라스콥코·제주도시가스 유형(외부 연동·위탁·원격 유지보수) — 원격 관리 포트·원격 지원 도구·sshd 기본값·외부 전송 cron·전체 공개 NFS·백업 흔적 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/80_atlascopco_jejucitygas_dec2026/check_supplychain_ransomware_hygiene.sh
bash check_supplychain_ransomware_hygiene.sh --self-test      # 판정 규칙 19건
bash check_supplychain_ransomware_hygiene.sh                   # 이 호스트 점검 (--json, --strict)
```

```bash
# Oracle24Shell (CVE-2026-127507) — Oracle 프로세스·TCP 1521/8080 리스너·XDB 서비스·버전 판정 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/78_oracle24shell_cve_2026_127507_dec2026/check_oracle24shell.sh
bash check_oracle24shell.sh --self-test      # 판정 규칙 18건
bash check_oracle24shell.sh                   # 이 호스트 점검 (--json, --db-version 23.26.3.0.0)
```

```bash
# Kubernetes v1.38 업그레이드 사전 점검 — cgroupDriver·cgroup v1·kuberc name·웹훅 가상 리소스·LimitedSwap (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/77_kubernetes_v1_38_release_dec2026/check_k8s_138_upgrade_readiness.sh
bash check_k8s_138_upgrade_readiness.sh --self-test      # 판정 규칙 7건
bash check_k8s_138_upgrade_readiness.sh                   # 이 호스트 점검 (--json, --kubelet-config PATH)
```

```bash
# GitHub Actions 로그 반출(bex-co/bex 사례 유형) — 워크플로·스크립트와 CI 로그에서 EXFILB64::·장문 Base64·필터 우회 탐지 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/76_bex_github_actions_log_exfil_dec2026/check_github_actions_exfil.sh
bash check_github_actions_exfil.sh --self-test                        # 판정 규칙 확인
bash check_github_actions_exfil.sh --repo /path/to/repo --logs /path/to/ci-logs
```

```bash
# NGINX HTTP/2 CVE-2026-123007 — 설치 패키지·http2 설정·상위 버전 판정 (읽기 전용, 설치·재시작 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/75_nginx_http2_gpt6_cyber_dec2026/check_nginx_http2_backport.sh
bash check_nginx_http2_backport.sh --self-test      # 판정 규칙 22건
bash check_nginx_http2_backport.sh                   # 이 호스트 점검 (--json, --nginx PATH)
```

```bash
# Popup Maker 알림 피드 공급망 공격 — 영향 버전·가짜 플러그인·xjox 흔적·업로드 프로브·cron/option/캐시된 알림 (읽기 전용, wp-admin 불필요)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/74_wordpress_popup_maker_supply_chain_dec2026/check_popup_maker_wp.sh
bash check_popup_maker_wp.sh --self-test      # 판정 규칙 23건
bash check_popup_maker_wp.sh --path /var/www/html
```

```bash
# 법무부 K-ETA 유출 — 패밀리 사이트 같은 스택 여부·보안 헤더·쿠키 플래그·robots 접근성 비교 (읽기 전용, 사이트당 2회 요청)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/73_kr_keta_visaportal_hikorea_dec2026/check_family_portal_surface.sh
bash check_family_portal_surface.sh --self-test      # 판정 규칙 18건
bash check_family_portal_surface.sh https://www.k-eta.go.kr https://www.visa.go.kr https://www.hikorea.go.kr
```

```bash
# GKE granular NAT 준비 상태 — 클러스터 버전·Dataplane V2·CloudNATGateway/TrafficSelector CRD·annotation·목적지 CIDR·ip-masq-agent (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/72_gke_granular_nat_egress_ip_dec2026/check_gke_granular_nat.sh
bash check_gke_granular_nat.sh --self-test      # 판정 규칙 17건
bash check_gke_granular_nat.sh --project my-proj --location asia-northeast3 --cluster my-cluster
```

```bash
# 2026-12-14 국내 침해·유출 7건 — 지원 종료 OS·관리 포트 외부 바인딩·웹에 내려받히는 .env/.sql/.bak·2년 넘은 개인정보성 파일 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/71_kr_breach_roundup_dec14_2026/check_kr_breach_hygiene.sh
bash check_kr_breach_hygiene.sh --self-test      # 판정 규칙 21건
bash check_kr_breach_hygiene.sh --webroot /var/www
```

```bash
# AI Hulud 에이전트 설정 파일 공급망 웜 — 설정 파일이 로더를 부르는지·1MB 넘는 setup.js·deploy-pipeline-action·IoC 해시·~/.cheopis (읽기 전용, 대상 저장소에 쓰지 않음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/70_ai_hulud_agent_config_supply_chain_dec2026/check_ai_hulud_configs.sh
bash check_ai_hulud_configs.sh --self-test      # 탐지 규칙 7건
bash check_ai_hulud_configs.sh --path /path/to/repo --host
```

```bash
# 텔레그램 '채팅방 이전' 피싱 — 방에 올라온 링크가 공식 도메인인지·미니앱 파라미터·유사 도메인·단축 URL 판정 (읽기 전용, 네트워크 요청 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/69_telegram_miniapp_phishing_dec2026/check_telegram_invite_links.sh
bash check_telegram_invite_links.sh --self-test      # 판정 로직 12건
bash check_telegram_invite_links.sh --file links.txt
```

```powershell
# IIS 제로데이 2건 — .NET Release·System.Web 버전, OOB/.NET KB, 재부팅 대기, machineKey, 웹셸, 로그 (읽기 전용)
Invoke-WebRequest https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/60_ms_iis_cve_2026_105519_nemesiis_dec2026/check_iis_zeroday_2026_12.ps1 -OutFile check_iis_zeroday_2026_12.ps1
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -SelfTest   # 판정 로직 11건
powershell -ExecutionPolicy Bypass -File .\check_iis_zeroday_2026_12.ps1 -Json
```

```bash
# Fortinet FortiManager/FortiAnalyzer · Palo Alto PAN-OS 동시 KEV — 버전 판정·관리 포트 도달·IoC 검색 (읽기 전용, 설정 명령 없음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/62_fortinet_panos_kev_dec2026/check_fw_kev_2026_12.sh
bash check_fw_kev_2026_12.sh --self-test      # 판정 로직 26건
bash check_fw_kev_2026_12.sh --versions versions.txt
```

```bash
# HCP Terraform 대응 — state·tfvars 시크릿 키, lock 고정, 자동 업그레이드, HCP 백엔드 흔적 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/61_hcp_terraform_breach_suspension_dec2026/check_tf_secrets_audit.sh
bash check_tf_secrets_audit.sh --self-test      # 판정 로직 11건
bash check_tf_secrets_audit.sh --dir .
```

모든 스크립트는 읽기 전용이며 시스템을 변경하지 않습니다.

```bash
# Prometheus 3.17 RC 준비 상태 — 버전·feature flag 조합·remote_write mode·이름 검증 (읽기 전용, GET만)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/51_prometheus_v317_rc/check_prom_317_readiness.sh
bash check_prom_317_readiness.sh --self-test      # 판정 로직 13건
bash check_prom_317_readiness.sh --url http://localhost:9090
```

```bash
# GPU 노드 침해 흔적 — 드라이버·Container Toolkit 버전, 11-29 이후 이그레스, 권한·키 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/reel_18_nhn_cloud_dc_dec2026/check_gpu_node_exposure.sh
bash check_gpu_node_exposure.sh --self-test                 # 파서 11건
bash check_gpu_node_exposure.sh --since 2026-11-29
```

```bash
# 외부 접점(복지·예약) 웹앱 노출 점검 — 쿠키 Domain 공유·MFA·관리/조회 블록 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/reel_17_kr_breach_trio_dec2026/check_edge_app_exposure.sh
bash check_edge_app_exposure.sh --self-test              # 파서 13건
curl -sSI https://welfare.example.go.kr | tee headers.txt
bash check_edge_app_exposure.sh --config /etc/nginx --headers headers.txt
```

```bash
# Prometheus 3.17 RC 준비 상태 — 버전·feature flag 조합·remote_write mode·이름 검증 (읽기 전용, GET만)
bash check_prom_317_readiness.sh --self-test      # 판정 로직 13건
bash check_prom_317_readiness.sh --url http://localhost:9090
```

```bash
# 침해사고 초기 대응 준비 점검 — journal 보존·감사 로그·로그 사본·백업 불변성 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/50_kr_finance_ransom_guideline/check_ir_forensic_readiness.sh
bash check_ir_forensic_readiness.sh --self-test        # 파서 로직부터
bash check_ir_forensic_readiness.sh --backup-path /backup
```

```bash
# OBI v1.0 도입 전 커널·BTF·lockdown·권한·Config v2 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/48_opentelemetry_obi_v1/check_obi_readiness.sh
bash check_obi_readiness.sh --config /etc/obi/config.yaml
```

```bash
# 주변부 접점 노출 점검 — 무인증 조회 호출량·레거시 지원서·연동 자격증명 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/kr-edge-breach-dec2026/check_edge_exposure.sh
bash check_edge_exposure.sh --self-test        # 대상 없이 판정 로직부터
bash check_edge_exposure.sh --repo . --csv     # 로컬 코드·파일
```

```bash
# ~/.aws 평문 키·세션 캐시·셸 export 노출 점검 (로컬, 읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-credential-daemon-credsd/check_aws_creds_exposure.sh
bash check_aws_creds_exposure.sh --csv
```

```bash
# Calico FlexVolume 컨테이너 탈출(CVE-2026-129109) 노출 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/calico-flexvolume-cve-2026-129109/check_calico_flexvol.sh
bash check_calico_flexvol.sh --csv
```

```bash
# 커널 IPv6 conntrack 우회(CVE-2026-139281) 노출 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/linux-netfilter-cve-2026-139281/check_netfilter_ipv6.sh
bash check_netfilter_ipv6.sh --csv
```

```bash
# gh secure · Actions 로그 시크릿 스캐닝 준비 상태 점검 (읽기 전용, GET/status만)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-gh-secure-actions-log-scanning-2026-12/check_gh_secure_readiness.sh
bash check_gh_secure_readiness.sh --self-test      # 판정 로직 5건
bash check_gh_secure_readiness.sh --repo owner/repo
```

```bash
# GitHub Actions pull_request_target · Pwn Request · AWS OIDC 노출 점검 (로컬/조직, 읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-actions-prt-default-block-2026-12/check_gha_prt_policy.sh
bash check_gha_prt_policy.sh --dir .
```

```bash
# 에이전트 통제 상태 점검 — Bedrock 로깅·CloudTrail·Pod Identity·예산·역할 (AWS CLI, 읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-reinvent-2026-agent-guardrails-iam/check_agent_guardrails.sh
bash check_agent_guardrails.sh --cluster my-eks
```

```bash
# 프론티어 AI 속도 조절(2026-11-30) — 두 원문이 아직 같은 말을 하는지 확인 (읽기 전용, GET만)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/ai-frontier-pause-2026-12/check_pacing_updates.sh
bash check_pacing_updates.sh

# AI 에이전트 위임·로그·승인 게이트 점검 (읽기 전용, 값은 읽지 않음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/korea-ai-agent-concerns-2026-12/check_ai_agent_guardrails.sh
bash check_ai_agent_guardrails.sh --path . --csv
```

```bash
# 퇴사 통제·개인 계정 경계 점검 (macOS, 읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/openai-apple-trade-secrets-2026-12/check_offboarding_gaps.sh
bash check_offboarding_gaps.sh --csv
```

```bash
# NFS2ROOT 노출 점검 (읽기 전용, CSV 집계)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/cve-2026-99362-nfs2root/check_nfs2root.sh
sudo bash check_nfs2root.sh --csv
```

```bash
# Java4Shell / NGINX2Shell 발동 조건 확인
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/java4shell-nginx2shell/check_java_nginx_exposure.sh
bash check_java_nginx_exposure.sh
```

```bash
# 11월 결산 — 평문이 만들어지는 지점·객체 인가·호출량 정적 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/korea-breach-closing-2026-11/check_app_dataflow.sh
bash check_app_dataflow.sh --repo /path/to/your/api
```

```bash
# PDF 비식별화 CI 게이트 (poppler-utils 필요)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/pdf-redaction-ci/check_pdf_redaction.sh
bash check_pdf_redaction.sh document.pdf
```

```bash
# AWS Windows AMI · SSM Agent · DHMC 노출 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/aws-ssm-agent-cve-2026-134069/audit_ssm_windows_ami.sh
bash audit_ssm_windows_ami.sh
```

```bash
# AI 보안 툴 4선 — 환경 점검과 설치 명령 확인 (읽기 전용, 설치하지 않음)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/github-ai-security-agents-2026-11/README_tools.sh
bash README_tools.sh --print-install
```

```bash
# Cacti 4HTTP2ROOT — guest 계정·수치 설정·폴러 명령·로그 흔적 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/cacti-4http2root-zeroday/check_cacti_4http2root.sh
bash check_cacti_4http2root.sh --csv
```

```bash
# React2Keys — react-server-dom-* / next 버전·bluelocale-foothold SSH 키·.env·K8s 토큰 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/react2keys-react2shell-campaign/check_react2keys.sh
bash check_react2keys.sh --path /srv/app1 --path /srv/app2 --csv
```

```bash
# AI가 만든 Lean 4 산출물 — 툴체인 핀·sorry·사용자 공리·native_decide 점검 (읽기 전용, 빌드 안 함)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/gemini-hadwiger-conjecture-2026-12/audit_lean_artifact.sh
bash audit_lean_artifact.sh --tarball ./hadwiger_3d_lean.tar.gz --csv
```

```bash
# Docker Engine 버전 · :ro 바인드 마운트를 가진 실행 중 컨테이너 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/docker-engine-cve-2026-135124/check_docker_ro_cp.sh
bash check_docker_ro_cp.sh --csv
```

```bash
# TLS 하이브리드 키 교환(X25519MLKEM768) 협상 여부 점검 (읽기 전용, OpenSSL 3.5+)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/pqc-hybrid-tls-x25519mlkem768/check_pqc_tls.sh
bash check_pqc_tls.sh naver.com kakao.com github.com
```

```bash
# Traefik 버전 · access log 흔적 · gh CLI 버전 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/traefik-cve-2026-137481-gh-cli/check_traefik_ghcli.sh
bash check_traefik_ghcli.sh --context prod
```

```bash
# RSA 사용처 인벤토리 — SSH 키·로컬 인증서·TLS 엔드포인트 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/musk-rsa2048-rumor-factcheck/check_rsa_inventory.sh
bash check_rsa_inventory.sh --hosts hosts.txt
```

```bash
# 레거시 RSA · SHA-1 인증서 · DKIM 키 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/claude-riemann-hypothesis-security/check_legacy_rsa_certs.sh
bash check_legacy_rsa_certs.sh --hosts hosts.txt --csv
```

```bash
# Traefik mTLS host · Ingress 어노테이션 · 헤더 제거 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/traefik-mtls-cve-2026-137480/check_traefik_mtls.sh
bash check_traefik_mtls.sh --context prod
```

```bash
# Kyverno 버전 · 네임스페이스 Policy apiCall 노출 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/kyverno-url-parser-ghsa-pcx2-xcq4-65vf/check_kyverno_parser.sh
bash check_kyverno_parser.sh --context prod
```

```bash
# GitHub · CI/CD 공급망 점검 (읽기 전용, gh CLI 로그인 필요)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/1password-github-breach/audit_github_cicd.sh
bash audit_github_cicd.sh ORG/REPO
```

```bash
# SYN queue · accept queue 점검 (읽기 전용, iproute2 필요)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/syn-flood-tcp-backlog/check_syn_backlog.sh
bash check_syn_backlog.sh --csv > syn_audit.csv
```

```bash
# SSRF 검증기 비교 (외부 요청 없음, 표준 라이브러리만)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/ssrf-url-parser-visual/safe_url_check.py
python3 safe_url_check.py
```

```bash
# AI 에이전트의 Workspace REST 직결 · Envoy 프록시 구성 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/ai-agent-mcp-envoy-gateway/check_agent_gateway_usage.sh
bash check_agent_gateway_usage.sh --dir .
```

```bash
# Jenkins Script Security 샌드박스 탈출(CVE-2026-136835) 노출 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/jenkins-script-security-cve-2026-136835/check_jenkins_script_security.sh
bash check_jenkins_script_security.sh --url "$JENKINS_URL" --user bot --token "$TOKEN" --jenkins-home /var/lib/jenkins
```

```bash
# mcp-server-kubernetes 버전 · cluster-admin 바인딩 SA 노출 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/k8s-mcp-cve-2026-61459/check_k8s_mcp_exposure.sh
bash check_k8s_mcp_exposure.sh
```

```bash
# 커스텀 도메인 MX · SPF · DKIM · DMARC · AWS SES / Cloudflare SMTPS 점검 (읽기 전용)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/gmail-sendas-sunset-2027/check_domain_mail_readiness.sh
bash check_domain_mail_readiness.sh yourdomain.com
```

> 이 저장소의 문서와 스크립트는 점검 보조용입니다. 벤더 권고와 조직 정책을 함께 확인하세요.

| 2026-11-30 | **Google Brotli 디코더 OOB Write (Node.js · Envoy Proxy)** | CVE-2026-111497 (CVSS 9.2) | BROTLI | [한국어 가이드](./brotli-cve-2026-111497/README.md) · [English](./brotli-cve-2026-111497/README_en.md) | [check_brotli_exposure.sh](./brotli-cve-2026-111497/check_brotli_exposure.sh) |

| 2026-11-30 | **한국거래소(KRX) 상장공시시스템(KIND) 악성코드 침해사고 및 대외 웹 보안 가이드** | 국내 금융·공시 인프라 침해사고 | KRX | [한국어 가이드](./krx-kind-malware-breach-2026-11/README.md) · [English](./krx-kind-malware-breach-2026-11/README_en.md) | [check_krx_web_upload_audit.sh](./krx-kind-malware-breach-2026-11/check_krx_web_upload_audit.sh) |
