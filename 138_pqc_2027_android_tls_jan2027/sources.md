# 138편 PQC27 — 출처·원문 대조·범위 주의사항 (터미널 Diff · 코드 포커스형)

- 제작: 2027-01-01 KST
- 상태: **2027-01-01 10:00 KST 정규 슬롯 발행 완료** (인스타그램 10:50 공유 완료 — 1·2차 실패 후 3차 「다시 시도」 성공 · Threads 3타래 10:58~11:04 완료 · GitHub `ddukbg/devsecops.kr/138_pqc_2027_android_tls_jan2027` 커밋 `6aa8a62` → 라이브 URL 반영 커밋)
  - 인스타그램: https://www.instagram.com/p/DhoqdCtoxnZ/ (8장 캐러셀 — 1·3·5번 MP4, 2·4·6·7·8번 PNG, 전 슬라이드 원본 4:5, 게시물 218→219, 팔로워 359, 캡션 497자·`<br>` 8개(빈 줄 4쌍)·해시태그 5개 `#devsecops #devsecopskr #PQC #TLS #양자암호`, AI 레이블·콘텐츠 예약·Threads 동시공유·Facebook 공유 + 고급 설정 4개 총 8개 토글 OFF)
  - Threads: 1/3 https://www.threads.com/@devsecops.kr/post/Dhorepvk2jh (`slide_01.png` 첨부, `Cybersecurity` 주제 태그, 299자) → 2/3 https://www.threads.com/@devsecops.kr/post/DhorrRcnzMy (`slide_03.png` 첨부, 1/3 답글, `Cybersecurity` 태그, 298자) → 3/3 https://www.threads.com/@devsecops.kr/post/Dhorz1OH-lF (`slide_08.png` 첨부, 2/3 답글, `Cybersecurity` 태그, 395자, 폴더명 `138_pqc_2027_android_tls_jan2027` 안내 + `PQC27` CTA · URL 없음이라 자동 미리보기 카드 없음 · 1/3 페이지에서 1/3→2/3→3/3 체인·태그 3곳·이미지 3장 확인, Threads 팔로워 16 · 꼬리 답글 없음)
  - GitHub: https://github.com/ddukbg/devsecops.kr/tree/main/138_pqc_2027_android_tls_jan2027
  - 뉴스픽 파트너스: `partners.newspic.kr/search/searchWord?word=양자암호` → `login?ref=NO_LOGIN` 리다이렉트 — 재시도 없이 스킵(뉴스픽 문구·Threads 꼬리 답글 없음)
  - DM 키워드 `PQC27` → `138_pqc_2027_android_tls_jan2027` 등록 완료(`scheduled-actions/💬-인스타-댓글-확인-및-dm-발송/action.md`)
- 주제: **미국 정부(NIST·CISA 등 5개 기관)가 P-256·Ed25519 등 384비트 미만 타원곡선 전환 기한을 8년 앞당김 + Google Android 12+ 2027년 1월 하이브리드 PQC TLS(X25519MLKEM768) 기본화**
- 검증 방법: 2027-01-01 10:04~10:08 KST, 브라우저(Chrome 원격 세션)로 1차 출처 3곳을 직접 열어 본문을 확인하고 화면 캡처(`evidence/raw/*.png`)와 PDF 인쇄본(`evidence/raw/*.pdf`)을 보관했다. 인용 크롭은 PDF 텍스트를 720dpi로 렌더해 문구를 그대로 잘랐다(`make_crops_138.py`). 보도사진·인물사진·로고·기관 문장(seal) 사용 0건, AI 생성 이미지 0장. 배경·터미널 창·diff는 전부 자체 코드(`build_post_138.py`, `build_motion_138.py`)로 렌더했다.

---

## 0. 슬라이드 ↔ 팩트·원문 대조 (8장)

| 장 | 형식 | 핵심 내용 | 근거 |
|---|---|---|---|
| 01 표지 | MP4 (5.0s) | `Android 12+` · `P-256 · Ed25519` · "기한이 8년 앞당겨졌어요" / diff `- valid_until 2035-12-31` → `+ valid_until 2027-12-31` `8년 앞당김` / `- X25519, P-256, P-384` → `+ X25519MLKEM768, P-384, X25519, P-256` / Android Developers' Blog 실제 헤드라인 스트립 | NIST CSRC 2026-12-30 · The Hacker News 2026-12-31 · Android Developers' Blog 2026-12-29 · 크롭 `01_android_headline.png` |
| 02 ROOT CAUSE | PNG | "오늘 잠근 자물쇠도 열쇠가 나오면 열려요" / HNDL(Harvest Now, Decrypt Later) "지금 저장하고, 나중에 푸는 공격" / 왜 8년 당겼나 ① 양자컴퓨터 진전 ② 미국 프런티어 SI 랩의 수학적 발견(2026년 말 공개) / NIST는 PQC 표준을 계속 신뢰 | NIST CSRC 2026-12-30 · CISA USG 합동 성명 2026-12-30 |
| 03 HANDSHAKE | MP4 (5.0s) | classic X25519: `ClientHello` 1패킷 → LB·WAF·CDN → 200 OK / hybrid X25519MLKEM768: `ClientHello + ML-KEM-768 공개키`가 seg 1/3~3/3로 쪼개져 구형 LB·방화벽·봇·DoS 차단 장비에서 TIMEOUT / Google 권고 3줄(RFC 9846 TLS 1.3, 멀티 패킷 ClientHello·큰 QUIC Initial, 봇 차단·DoS 장비의 키 교환 그룹·서명 알고리즘 지원) | Android Developers' Blog 2026-12-29 원문 |
| 04 NIST SCHEDULE | PNG | NOW: P-256·Ed25519(384비트 미만) deprecated, 유한체 DH·MQV(FIPS 186 방식) 금지 / 2027-12-31 이후: 384비트 미만 곡선 새 서명·키 교환 금지, 이미 보호된 데이터의 서명 검증·키 재계산은 허용 / 2028-12-31 이후: RSA·P-384 이상 deprecated / 2032-12-31 이후: 전반 금지 예정 / SP 800-131A·NIST IR 8547 대체 / **미국 정부 기관 지침(일괄 법 아님)** / csrc.nist.gov 원문 스트립 | NIST CSRC 2026-12-30 원문 · 크롭 `02_nist_after2027.png` · The Hacker News 2026-12-31 |
| 05 ANDROID 12+ | MP4 (5.0s) | diff `- X25519, P-256, P-384` → `+ X25519MLKEM768, P-384, X25519, P-256` (2027년 1월) / Google Play 시스템 업데이트·OS 업그레이드 없이 / 적용 대상 HttpsURLConnection·OkHttp 기본 TLS(Conscrypt 계층) / 이미 적용 Chrome·WebView·Cronet·HttpEngine(2024~2025) / 2027.03 Chrome 전환(3/15) 직후 ECDSA P-256 공개 CA 루트·중간 인증서 신뢰 중단, 리프는 계속 허용 / Android 공식 문장 스트립 | Android Developers' Blog 2026-12-29 원문 · 크롭 `03_android_conscrypt.png` · The Hacker News(Chrome 2027-03-15) |
| 06 WHERE IT LIVES | PNG | P-256: 웹 인증서 체인·패스키·은행 앱 TLS(공개 CA 루트·중간 인증서, WebAuthn) / Ed25519: SSH 키·코드 서명·업데이트 서명(OpenSSH 기본 키, 릴리스·패키지 서명) / 자동 적용: HttpsURLConnection·OkHttp 기본 TLS·HttpEngine, 커스텀 SSLSocketFactory·X509TrustManager 미사용 / 직접 챙김: BoringSSL·OpenSSL 번들, raw TLS 소켓, OkHttp < 3.12(TLS 1.2만), 직접 만든 SSLSocketFactory, P-256 하드코딩 핀(2027년 3월 전 제거) | Android Developers' Blog 2026-12-29 권고 단계 |
| 07 CHECK NOW | PNG | ① `echo | openssl s_client -connect <domain>:443 -servername <domain> -brief`(OpenSSL 3.5+) → `X25519MLKEM768` 표시 확인, 멈추면 `-groups X25519`로 비교 ② ECDSA P-256 루트·중간 체인 → P-384/RSA로, P-256 하드코딩 핀 제거 ③ 멀티 패킷 ClientHello·큰 QUIC Initial에서 끊기지 않는지, 봇·DoS 장비가 바뀐 키 교환 그룹을 막지 않는지 확인 + GitHub 점검 스크립트 안내 | Android Developers' Blog 2026-12-29 · 실무 표준 openssl 사용법 |
| 08 RECAP + CTA | PNG | 3줄 요약(2027-12-31 / 2027년 1월 / 2027년 3월) + `DEVSECOPS.KR` 팔로우 + 댓글 `PQC27` DM CTA + 질문("지금 운영 중인 서버는 X25519MLKEM768 핸드셰이크가 되나요?") | 전체 종합 |

---

## 1. 1차 출처 (원문 직접 확인·캡처)

| # | 출처 | 제목 / 날짜 | URL |
|---|---|---|---|
| A | Android Developers' Blog (Google) | **Securing Android's network connections for the quantum era** — 2026-12-29, Bram Bonné·Sebastian Poreba·Shuaibo Huang | https://developer.android.com/blog/posts/securing-androids-network-connections-for-the-quantum-era?auto_signin=false |
| B | NIST CSRC (Computer Security Resource Center) | **Accelerating Cryptographic Algorithm Transition Timelines** — December 30, 2026 | https://csrc.nist.gov/News/2026/accelerating-cryptographic-algorithm-transition |
| C | CISA (공동 성명) | **USG Follow-Up Joint Statement on Post Quantum Cryptography** — Released December 30, 2026 · ODNI, ONCD, NSA, CISA & NIST | https://www.cisa.gov/news-events/news/usg-follow-joint-statement-post-quantum-cryptography |
| D | The Hacker News | **Google Rolls Out Post-Quantum TLS Protection for Supported Android 12 and Newer Devices** — 2026-12-31, Ravie Lakshmanan | https://thehackernews.com/2026/12/google-rolls-out-post-quantum-tls.html |
| E | The Hacker News | **NSA, CISA Urge Immediate Action on 3 Cryptographic Systems After AI Discoveries** — 2026-12-31, Swati Khandelwal | https://thehackernews.com/2026/12/nsa-cisa-urge-immediate-action-on-3.html |

- 보관: `evidence/raw/android_blog_pqc-2027-01-01-100530.pdf`(10쪽) · `nist_csrc-2027-01-01-100602.pdf`(2쪽) · `cisa_pqc-2027-01-01-100631.pdf`(5쪽) · `thn_android_pqc-2027-01-01-100652.pdf` · `thn_nsa_cisa-2027-01-01-100713.pdf` + 화면 캡처 PNG 5장 + HTML 원문 5개.
- 원문 크롭(`evidence/crops/`): `01_android_headline.png`(블로그 헤드라인 블록) · `02_nist_after2027.png`(NIST 2027-12-31 문단) · `03_android_conscrypt.png`(Android Conscrypt 순서 문장, PDF 원래 줄바꿈 유지) · `04_cisa_list.png`(CISA 4번째 알고리즘 항목 — 카드뉴스에는 미수록, README 참고용).

## 2. 원문 대조표 (슬라이드 문구 ↔ 원문)

### ① NIST 개정 일정 — NIST CSRC (2026-12-30)
- 원문: "ODNI, ONCD, NSA, CISA and NIST have issued a follow-up joint statement on post-quantum cryptography … To support it, NIST has revised its cryptographic algorithm transition schedule and published it on a new web page showing the status of each NIST-approved algorithm and the dates when its status changes."
- 원문: "Continued progress toward a cryptanalytically relevant quantum computer, along with cryptanalytic advances recently disclosed by U.S. frontier SI labs that affect traditional public-key algorithms, has made the migration to PQC more urgent. NIST has assessed the recent research and remains confident in the security of its PQC standards."
- 원문(Now): "elliptic-curve cryptography on curves smaller than 384 bits, including P-256 and Ed25519, is deprecated. NIST recommends migrating off these curves now. Finite-field Diffie-Hellman and MQV with FIPS 186-type parameters are disallowed."
- 원문(2027-12-31 이후): "those elliptic curves are disallowed, except for verifying signatures and recomputing keys for information that is already protected." → 크롭 `02_nist_after2027.png`
- 원문(2028-12-31 이후): "other quantum-vulnerable public-key algorithms, such as RSA and elliptic-curve cryptography on P-384 and larger curves, are deprecated."
- 원문(2032-12-31 이후): "quantum-vulnerable public-key algorithms are planned to be generally disallowed."
- 원문: "Its statuses and dates supersede the transition guidelines in SP 800-131A and NIST IR 8547." → 슬라이드 4 "기존 지침(SP 800-131A · NIST IR 8547)을 대체해요"
- 전환 대상: ML-KEM (FIPS 203), ML-DSA (FIPS 204), SLH-DSA (FIPS 205)

### ② CISA/USG 합동 성명 (2026-12-30)
- 참여 기관: ODNI, ONCD, NSA, CISA, NIST. 2026-12-02 공동 성명의 후속.
- 원문: "the U.S. Government has determined that mathematical discoveries by U.S. frontier SI labs have revealed novel findings that pose a risk to some traditional public key cryptography. Our assessment has not changed, and this call for accelerated Post Quantum Cryptographic (PQC) migration should be treated with an increased sense of urgency and prioritization."
- 이전: Executive Order 14412("Securing the Nation Against Advanced Cryptographic Attacks"), 2026년 6월 서명.
- 즉시 이전 권고 4개: DSA · deprecated DH groups(IKE groups 22, 23, 24) · Elliptic Curve Pairing-based cryptography · **P-384 또는 P-521 이외의 prime-field 타원곡선(EC DH P-256, ECDSA P-256, Ed25519 등)** → 크롭 `04_cisa_list.png`
- "DSA, the deprecated Diffie-Hellman groups, and pairing-based cryptography are the most vulnerable and should be mitigated immediately … Elliptic curve cryptography should be quickly transitioned in accordance with NSA's CSA and guidance from NIST and CISA."
- 국가안보체계는 CNSA 2.0(불가능할 때는 CNSA 1.0).
- 우선순위: 고가치 자산·장기 기밀 데이터·신뢰 기반 키·인터넷 노출·전환에 오래 걸리는 시스템.
- 참고: 2026-12-02 성명은 구체 알고리즘을 지목하지 않았고 "즉각적이고 광범위한 위협은 아니다"라고 평가했었다는 설명(THN).

### ③ Android Developers' Blog (2026-12-29)
- 원문(목표 3줄):
  1. "Roll out hybrid post-quantum key exchange (X25519MLKEM768) as the preferred TLS 1.3 key exchange mechanism on supported Android 12 and higher devices through January 2027 and update the classical fallback order to prefer P-384 ahead of X25519 and P-256"
  2. "Phase out trust in public Certificate Authority (CA) root and intermediate certificates using ECDSA P-256 (leaf certificates remain accepted) shortly after Chrome's transition"
  3. "Add support for private ML-DSA trust anchors in early 2027, and a post-quantum trust store based on Merkle Tree Certificates (MTCs) later in the year"
- 사용자 영향: "Recorded traffic could be decrypted years later ('store now, decrypt later')" · "On supported Android 12 and higher devices, these safeguards roll out automatically without requiring setting changes from users"
- 적용 범위: "WebView, HttpEngine, Cronet, and Chrome rolled out ML-KEM support in 2024-2025 as the preferred key exchange mechanism." · "For Conscrypt-based surfaces like HttpsURLConnection or common third-party embedded HTTP clients like OkHttp in their default TLS configuration, ML-KEM support and P-384 prioritization are targeted to roll out in January 2027 through Google Play system updates."
- 개발자 확인: "servers, CDNs, load balancers, and TLS-terminating endpoints are RFC 9846 (TLS 1.3) compliant and correctly handle multi-packet TLS ClientHello messages (split across multiple TCP segments, as well as larger QUIC Initial packets)" · "verify the servers and firewalls (with focus on bot protection and DoS protection solutions) correctly support changing key exchange groups and signature algorithms."
- 순서 변경: "The default key exchange mechanism order in Conscrypt is planned to change from X25519, P-256, P-384 to X25519MLKEM768, P-384, X25519, P-256 in January 2027." → 크롭 `03_android_conscrypt.png`
- CA 신뢰: "Android plans to distrust public P-256 root and intermediate certificates shortly after Chrome's transition in March 2027." · "ensure that your server certificate chains don't rely on ECDSA P-256 public CA certificates (root or intermediate). Migrate to P-384 ECDSA or RSA chains." · "If you choose P-384 and need compatibility with older devices that don't support it (such as those running Android 7.0), also serve an RSA chain." · "Avoid static certificate or root pinning that blocks CA rotation or future MTCs. ECDSA P-256 leaf certificates remain accepted, but we strongly encourage migrating them to P-384 as well."
- 권장 단계 5개: (1) Google system services public beta 테스트 기기 등록·1월 테스트 (2) 백엔드·CDN과 X25519MLKEM768 배포 (3) HttpEngine 또는 기본 TLS 구성(OkHttp 등) 사용, 커스텀 SSLSocketFactory/X509TrustManager 재정의 회피 (4) 전이 의존성 OkHttp <3.12·TLS 1.2 제한 의존성 제거, 내장 OkHttp·Cronet·Conscrypt 최신화, Android 7~11은 Google Play services ProviderInstaller (5) 인증서 핀·비HTTP TLS 감사: `<pin-set>`, OkHttp CertificatePinner, Cronet public key pins, HttpEngine public key pins — 특히 P-256 체인 핀을 2027년 3월 전 제거·업데이트. BoringSSL/OpenSSL 번들·raw TLS 소켓은 플랫폼 업데이트를 자동으로 못 받음.

### ④ The Hacker News 2건 (2026-12-31)
- "will disallow their use for new digital signatures and new key establishment after December 31, 2027. The cutoff comes eight years earlier than the plan the agency set on October 27." → 슬라이드 1 "8년 앞당김", 4 헤드라인 "8년 당겼어요". 10월 전환 보고서: 2030년 이후 deprecate·2035년 이후 disallow 계획이었다고 설명.
- "Deprecation means the agency now advises moving off the two curves. Nothing already signed is invalidated: verifying existing signatures and recomputing keys for information that is already protected stays permitted after the cutoff as what the schedule calls legacy use."
- "The dates set what the agency approves under its guidelines, not a blanket legal deadline. In practice, whether they bind a given system depends on the laws, contracts, and compliance frameworks that incorporate the agency's guidance." → 슬라이드 4 주의 문구.
- 2027-03-15: "Google plans to stop trusting certificate authority keys that use ECDSA P-256 in Chrome from March 15, 2027, under its distrust plan."
- 영국 NCSC는 자체 일정 유지(Richard Horne: "does not change the calculus on PQC migration", 고가치 데이터·중요 시스템 최우선 작업 완료 목표 2031-01-01). 이번 미국 일정과는 재는 기준이 다름.
- "Neither December statement names the labs or the findings, and neither documents an attack on a deployed system."

## 3. 카드뉴스에 싣지 않았거나 README로 넘긴 내용

- P-384/P-521/Ed448/RSA-2048 이상의 use-specific 표(2028년까지 허용, 2029년 deprecated, 2033년부터 새 서명·키 설정 금지) — THN 정리.
- `ProviderInstaller`(Android 7~11), Google system services public beta 테스트, `<pin-set>`·CertificatePinner·Cronet/HttpEngine public key pins 세부.
- Android 7.0 호환을 위해 P-384와 함께 RSA 체인 병행 제공.
- 다가올 변화: 2027년 초 private ML-DSA trust anchor, 2027년 중 MTC(Merkle Tree Certificates) 기반 양자내성 trust store.
- 영국 NCSC 일정(2031-01-01 최우선 작업 완료 목표), 2026-12-02 공동 성명.

## 4. 미확인·단정하지 않은 것

- "U.S. frontier SI labs"의 구체 기관명과 수학적 발견의 내용: 12월 두 성명 모두 이름을 밝히지 않았고, 배포된 시스템 공격 사례도 문서화되지 않음 → 카드뉴스에는 "미국 프런티어 SI 랩"으로만 표기.
- NIST가 공개한 알고리즘별 상태 페이지(JSON·CSV)의 개별 항목은 이번에 직접 내려받아 확인하지 않음 — 카드뉴스에 싣지 않음.
- Chrome 2027-03-15 전환 세부는 The Hacker News 보도 기준(Google Chrome 블로그 링크는 Android 블로그에서 인용).
- "8년"은 NIST 10월 보고서의 2035년 disallow 계획과 이번 2027-12-31 disallow를 비교한 THN 표현을 그대로 따름.
- 2027년 1월 Android 12+ 배포는 Google의 예정(targeted)이며, 기기·통신사별 도달 시점은 다를 수 있음.
- "P-256: 웹 인증서 체인·패스키·은행 앱 TLS", "Ed25519: SSH 키·코드 서명·업데이트 서명"은 일반적으로 널리 쓰이는 용례(공개 표준·기본값) 기준으로, 특정 서비스 조사는 아님.

## 5. 파일

- `slides/` — `slide_01.png`~`slide_08.png`(1080×1350) + `slide_01.mp4`·`slide_03.mp4`·`slide_05.mp4`(각 5.0초·30fps·150프레임·H.264 High·yuv420p·무음·faststart)
- `caption.txt`(497자, 해시태그 5개 `#devsecops #devsecopskr #PQC #TLS #양자암호`) · `threads.txt`(3타래 299/298/395자, `Cybersecurity` 태그) · `bgm.txt`(수동 삽입용 2곡)
- `check_pqc_readiness.sh` — 읽기 전용 점검 스크립트(OpenSSL 3.5+ 호스트 협상 확인 + Android 저장소 핀·커스텀 TLS·OkHttp 버전 스캔, `--self-test`)
- `qa/qa.md` — 자체 검수 94/100 · `qa/contact_sheet.png` · `qa/phone_all_390.png` · `qa/mp4_frames_138.png` · `qa/metrics_138.json`
- `evidence/` — 원문 캡처·PDF·크롭 (로컬)
- 빌드 코드: `build_post_138.py`, `build_motion_138.py`, `make_crops_138.py`, `make_qa_138.py` (로컬)
