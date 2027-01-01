# 138편 PQC27 — P-256·Ed25519 기한 8년 앞당김 & Android 12+ 양자내성 TLS (2027년 1월)

[한국어](README.md) | [English](README_en.md)

> **2027-01-01 10:00 KST 슬롯 발행 완료** (인스타그램 10:50 공유 완료 · Threads 3타래 10:58~11:04) — Instagram: <https://www.instagram.com/p/DhoqdCtoxnZ/> (8장 캐러셀, 1·3·5번 MP4) · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/Dhorepvk2jh) → [2/3](https://www.threads.com/@devsecops.kr/post/DhorrRcnzMy) → [3/3](https://www.threads.com/@devsecops.kr/post/Dhorz1OH-lF) (`Cybersecurity` 태그 3곳) · GitHub 커밋 `6aa8a62` → 라이브 URL 반영 커밋

> NIST CSRC 2026-12-30 · CISA/USG 합동 성명 2026-12-30 · Android Developers' Blog 2026-12-29 · The Hacker News 2026-12-31
> 정리: @devsecops.kr · 138편 · 원문 확인 2027-01-01 KST
> 카드뉴스(터미널 Diff · 코드 포커스형)는 `slides/` 8장(1080×1350)과 5초 무음 모션 3개(1·3·5번)로 구성된다. 아래 원문 인용은 브라우저로 인쇄한 공식 페이지 PDF에서 문구 그대로 발췌했다.

## 한눈에

- **미국 NIST가 일정을 8년 앞당겼다.** 384비트 미만 타원곡선(**P-256·Ed25519 포함**)은 **지금 deprecated**, **2027년 12월 31일 이후 금지**(새 서명·새 키 설정), 2028년 12월 31일 이후 RSA·P-384 이상도 deprecated, 2032년 12월 31일 이후 전반 금지 예정.
- **단, 일괄 법이 아니다.** 미국 정부 기관 지침이며 실제 의무는 법·계약·컴플라이언스 프레임워크에 따라 갈린다. 이미 보호된 정보의 **서명 검증·키 재계산**은 기한 뒤에도 허용된다(legacy use).
- **Google은 2027년 1월부터 Android 12+의 기본 TLS 1.3 키 교환 순서를 `X25519MLKEM768` 우선으로 바꾼다.** Google Play 시스템 업데이트로 적용된다(OS 업그레이드 아님).
- **2027년 3월 Chrome 전환(3/15) 직후**, Android는 공개 CA의 **ECDSA P-256 루트·중간 인증서** 신뢰를 중단한다. **리프 인증서는 계속 허용**되지만 P-384 이전을 권장한다.
- 오늘 확인할 것 3가지: ① `openssl s_client`로 서버가 `X25519MLKEM768`을 협상하는지 ② ECDSA P-256 루트·중간 체인과 하드코딩 핀이 남았는지 ③ 구형 LB·방화벽·봇/DDoS 차단 장비가 멀티 패킷 ClientHello·큰 QUIC Initial에서 끊기지 않는지.
- 읽기 전용 점검 스크립트: [`check_pqc_readiness.sh`](check_pqc_readiness.sh) (`--self-test` 내장).

## 1. NIST 개정 일정 (NIST CSRC, 2026-12-30)

| 시점 | 상태 (원문 요지) |
| --- | --- |
| **지금 (Now)** | **384비트 미만 타원곡선(P-256, Ed25519 포함)은 deprecated** — 지금 옮기라고 권고. 유한체 Diffie-Hellman·MQV(FIPS 186-type 파라미터)는 **금지** |
| **2027-12-31 이후** | 해당 타원곡선 **금지**. 예외: 이미 보호된 정보에 대한 **서명 검증(verifying signatures)과 키 재계산(recomputing keys)** |
| **2028-12-31 이후** | RSA, P-384 이상 타원곡선 등 다른 양자 취약 공개키 알고리즘 **deprecated** |
| **2032-12-31 이후** | 양자 취약 공개키 알고리즘 **일반 금지 예정** |

- 전환 대상: **ML-KEM (FIPS 203)**, **ML-DSA (FIPS 204)**, **SLH-DSA (FIPS 205)**.
- NIST는 "양자컴퓨터 진전"과 "미국 frontier SI labs가 최근 공개해 전통적 공개키 알고리즘에 영향을 주는 암호분석적 진전"을 함께 근거로 들었다. 최근 연구를 검토한 뒤에도 PQC 표준의 안전성은 계속 신뢰한다고 밝혔다.
- 이 일정·상태는 **SP 800-131A와 NIST IR 8547의 기존 전환 지침을 대체**한다.
- **8년 앞당김**: 2026년 10월 전환 보고서는 2030년 이후 deprecate·2035년 이후 disallow를 계획했다(The Hacker News 2026-12-31). 이번 2027-12-31 금지로 기한이 8년 당겨졌다.
- THN 정리에 따르면 P-384·P-521·Ed448·RSA 2048비트 이상은 2028년까지 허용, 2029년 deprecated, 2033년부터 새 서명·키 설정 금지로 use-specific 표가 나뉜다. DSA 서명은 이미 금지 상태다.
- 참고: 이 날짜는 기관이 "승인하는 알고리즘 상태"의 기준이지 일괄 법적 마감일이 아니다(THN 원문: "not a blanket legal deadline").

### 개정 배경: 5개 기관 합동 성명 (CISA, 2026-12-30)

ODNI·ONCD·NSA·CISA·NIST가 2026-12-02 공동 성명의 후속으로 낸 성명이다. "미국 정부는 미국 frontier SI labs의 수학적 발견이 일부 전통 공개키 암호에 위험을 주는 새로운 결과를 드러냈다고 판단했다"며 "이전 평가는 변하지 않았고, 가속 전환은 더 큰 긴급성과 우선순위로 다뤄야 한다"고 했다. (2026년 6월 서명된 Executive Order 14412 "Securing the Nation Against Advanced Cryptographic Attacks"를 언급.)

**즉시 조치가 필요한 3종**
- DSA (Digital Signature Algorithm)
- Deprecated Diffie-Hellman groups (IKE groups 22, 23, 24 등)
- Elliptic Curve Pairing-based cryptography

**가속 전환이 필요한 4번째 그룹**
- P-384 또는 P-521 이외의 **prime-field 타원곡선 암호** — 예: EC DH P-256, ECDSA P-256, Ed25519

기타: 국가안보체계는 CNSA 2.0(여건상 그때까지 CNSA 1.0). 우선순위는 고가치 자산, 장기 기밀 데이터, 신뢰 기반 키·인증, 인터넷 노출 시스템, 전환에 오래 걸리는 배포 순으로 잡으라고 권고한다.

## 2. Android 12+ — 2027년 1월부터 바뀌는 것 (Android Developers' Blog, 2026-12-29)

### 계획 3가지
1. **하이브리드 PQC 키 교환(X25519MLKEM768)을 TLS 1.3 기본 키 교환으로** — 지원되는 **Android 12 이상** 기기에서 2027년 1월까지 배포, 클래식 폴백 순서는 X25519·P-256보다 P-384를 앞세움.
2. **ECDSA P-256 공개 CA 루트·중간 인증서 신뢰 단계적 중단**(리프 인증서는 계속 허용) — Chrome 전환 직후.
3. 2027년 초 **private ML-DSA trust anchor** 지원, 2027년 후반 **Merkle Tree Certificates(MTC) 기반** 양자내성 trust store.

### Conscrypt 기본 키 교환 순서
```
- X25519, P-256, P-384
+ X25519MLKEM768, P-384, X25519, P-256   (2027년 1월)
```
- 원문: "The default key exchange mechanism order in Conscrypt is planned to change from X25519, P-256, P-384 to X25519MLKEM768, P-384, X25519, P-256 in January 2027."
- 적용 경로: **Google Play 시스템 업데이트** (OS 업그레이드 없이).
- 대상: `HttpsURLConnection`, 기본 TLS 설정의 `OkHttp` 같은 **Conscrypt 기반 계층**. `Chrome`·`WebView`·`Cronet`·`HttpEngine`은 2024~2025년에 이미 ML-KEM이 기본 키 교환으로 들어갔다.

### 서버·네트워크 장비에서 확인할 것
- 서버·CDN·로드밸런서·TLS 종단이 **RFC 9846(TLS 1.3)**을 지키고 **멀티 패킷 TLS ClientHello**(여러 TCP 세그먼트로 쪼개진 메시지, 더 큰 QUIC Initial 패킷)를 올바르게 처리하는지.
- **방화벽**(특히 **봇 보호·DoS 보호** 솔루션)이 바뀐 키 교환 그룹·서명 알고리즘을 제대로 지원하는지.
- 실패 양상: 여러 패킷을 못 이어 붙이면 핸드셰이크가 멈추거나 끊기고, TLS 지문이 바뀌면 봇 차단 규칙에 걸릴 수 있다.

### 2027년 3월: P-256 공개 CA 루트·중간 신뢰 중단
- Chrome 전환은 **2027-03-15**(THN). Android는 그 직후 공개 P-256 루트·중간 인증서를 신뢰하지 않을 계획.
- 서버 체인이 **ECDSA P-256 공개 CA 인증서(루트 또는 중간)**에 기대면 안 된다 → **P-384 ECDSA 또는 RSA 체인**으로 이전.
- P-384를 쓰면서 Android 7.0처럼 P-384를 지원하지 않는 구기기 호환이 필요하면 **RSA 체인도 함께 제공**.
- CA 순환·향후 MTC를 막는 **정적 인증서/루트 고정은 피할 것**. **ECDSA P-256 리프 인증서는 계속 허용**되지만 P-384로 옮기는 걸 권장.

### Google 권장 단계 5가지
1. Google system services public beta에 테스트 기기를 등록하고 1월 광범위 배포 전에 TLS 변경을 테스트.
2. 백엔드·CDN 담당자와 **X25519MLKEM768 키 교환 배포**(서버·클라이언트 양쪽 지원 필요).
3. **HttpEngine** 또는 Android 기본 TLS 구성(예: OkHttp)을 쓰고, **커스텀 `SSLSocketFactory` / `X509TrustManager` 재정의**나 키 교환·인증 알고리즘 맞춤 변경은 피할 것.
4. 의존성 점검: **전이 의존성 `OkHttp < 3.12`**(TLS 1.2 전용)와 TLS 1.2 제한 의존성 제거. 내장 OkHttp·Cronet·Conscrypt 최신화 또는 플랫폼 관리 대안으로. 해당되면 Android 7~11과 누락 기기에서 **Google Play services `ProviderInstaller`** 호출.
5. **인증서 핀·비HTTP TLS 감사**: `<pin-set>`, OkHttp `CertificatePinner`, Cronet public key pins, HttpEngine public key pins — 특히 체인에 P-256을 쓰는 핀을 **2027년 3월 전** 제거·갱신. **BoringSSL/OpenSSL 번들·raw TLS 소켓**은 플랫폼 업데이트를 자동으로 받지 못하므로 따로 업데이트·테스트.

## 3. 자동 보호 vs 직접 챙김

| 구분 | 자동으로 받나 | 비고 |
| --- | --- | --- |
| `HttpsURLConnection`, 기본 설정 `OkHttp`, `HttpEngine` | 예 (Android 12+) | Conscrypt 계층 — 2027년 1월 Google Play 시스템 업데이트 |
| `Chrome`, `WebView`, `Cronet` | 이미 적용 | 2024~2025 ML-KEM 기본화 |
| 커스텀 `SSLSocketFactory` / `X509TrustManager` | 아님 | 직접 업데이트·테스트 |
| `BoringSSL` / `OpenSSL` 번들, raw TLS 소켓 | 아님 | 플랫폼 업데이트 대상 아님 |
| `OkHttp < 3.12` (TLS 1.2만) | 아님 | 전이 의존성 제거·최신화 |
| P-256 하드코딩 핀 | 아님 | 2027년 3월 전 제거·갱신 |
| Android 7~11 | 조건부 | `ProviderInstaller` 호출(Google Play 시스템 업데이트 누락 기기) |

- P-256은 웹 인증서 체인(공개 CA 루트·중간·리프), 패스키(WebAuthn), 은행·금융 앱 TLS 등에 널리 쓰인다.
- Ed25519는 OpenSSH 기본 키, 코드·릴리스·패키지 서명 등에 널리 쓰인다.

## 4. 지금 할 일 (3단계)

### ① 서버가 X25519MLKEM768을 협상하는지 확인 (OpenSSL 3.5+)
```bash
echo | openssl s_client -connect <domain>:443 -servername <domain> -brief
```
- 출력의 `Negotiated TLS1.3 group: X25519MLKEM768` 줄을 본다.
- 연결이 멈추거나 실패하면 같은 명령에 `-groups X25519`를 붙여 비교한다(서버·중간 장비가 멀티 패킷 ClientHello를 못 다루는지 가늠).
- 2027-01-01 KST 이 환경에서 확인한 예: `www.cloudflare.com`, `www.google.com` 모두 `TLSv1.3` · `Negotiated TLS1.3 group: X25519MLKEM768`. (확인 결과는 서버·네트워크에 따라 다르며 보장이 아니다.)

### ② 인증서 체인과 하드코딩 핀 확인
- 체인이 ECDSA P-256 루트·중간 CA에 기대면 → **P-384 ECDSA 또는 RSA 체인**으로 이전. Android 7.0 호환이 필요하면 RSA 체인 병행.
- `<pin-set>`, OkHttp `CertificatePinner`, Cronet/HttpEngine public key pins 중 **P-256**을 포함한 핀을 2027년 3월 전에 제거·갱신.
- ECDSA P-256 **리프** 인증서는 계속 허용되지만 P-384로 옮기는 걸 권장.

### ③ 구형 방화벽·LB·봇/DDoS 차단 장비 테스트
- 멀티 패킷 ClientHello(여러 TCP 세그먼트)와 큰 QUIC Initial 패킷에서 끊기지 않는지.
- 봇 보호·DoS 보호 규칙이 바뀐 키 교환 그룹·서명 알고리즘을 막지 않는지.
- Android 12+ 실기기를 Google system services public beta로 1월 변경을 미리 테스트.

## 5. 점검 스크립트 — `check_pqc_readiness.sh`

읽기 전용 스크립트다. 호스트에 TLS로 접속해 협상 그룹·체인을 **읽기만** 하고, `--path`로 준 로컬 Android 저장소에서 핀·커스텀 TLS·OkHttp 버전 문자열을 **검색만** 한다. 파일을 바꾸지 않는다.

```bash
# 자체 점검(네트워크 없음) — 내장 케이스 39개
bash check_pqc_readiness.sh --self-test

# 호스트 확인 (OpenSSL 3.5+ 필요)
bash check_pqc_readiness.sh example.com www.example.org
bash check_pqc_readiness.sh --hosts-file hosts.txt --json

# Android 저장소 정적 스캔 (선택)
bash check_pqc_readiness.sh --path ./android-app example.com
```

- 옵션: `--hosts-file FILE`(한 줄에 호스트 하나, `host:port` 허용), `--path DIR`, `--json`, `--timeout N`(기본 8초), `--no-chain`(체인 검사 생략), `--self-test`, `-h/--help`.
- 종료 코드: `0` 경고 없음 · `1` 경고/실패 있음 · `2` 사용법·도구 오류.
- 판정: 연결 실패·TLS 1.3 미만은 FAIL, `X25519MLKEM768` 미협상·제시된 체인에 P-256 중간 인증서는 WARN, 리프 P-256·기타 항목은 INFO.
- `--path` 스캔 항목: `<pin-set`·`CertificatePinner`(하드코딩 핀), `X509TrustManager`·`SSLSocketFactory`(커스텀 TLS), `BoringSSL`/`OpenSSL` 의존성, `OkHttp < 3.12`, `ProviderInstaller`·`minSdk` 참고 표시.
- 한계: 루트 인증서는 서버가 보내지 않으므로 제시된 체인(리프·중간)만 본다. `--path` 스캔은 문자열 패턴 기반이라 오탐·누락이 있을 수 있다. 실제 배포 판단은 소속 조직 정책과 실제 트래픽 테스트로 확정한다.

## 6. 확인되지 않은 것 / 주의

- **"U.S. frontier SI labs"의 구체 기관명과 수학적 발견의 내용**은 12월 두 성명 모두 밝히지 않았고, 배포된 시스템 공격 사례도 문서화되지 않았다. 카드뉴스에는 "미국 프런티어 SI 랩"으로만 표기했다.
- NIST의 알고리즘별 상태 페이지(JSON·CSV) 개별 항목은 이번에 직접 내려받아 확인하지 않았다.
- Chrome 2027-03-15 전환은 The Hacker News 보도 기준이다.
- "8년"은 THN이 NIST 10월 보고서(2030 deprecate·2035 disallow)와 이번 2027-12-31 금지를 비교한 표현이다.
- 2027년 1월 Android 12+ 배포는 Google의 예정(targeted)이며 기기·통신사별 도달 시점은 다를 수 있다.
- 카드뉴스 6번의 "P-256/Ed25519가 쓰이는 곳"은 공개 표준·기본값 기준의 일반 용례이며 특정 서비스 조사가 아니다.
- 영국 NCSC는 자체 일정(고가치 데이터·중요 시스템 최우선 작업 완료 목표 2031-01-01)을 유지한다고 밝혔다(THN). 이번 미국 일정과 재는 기준이 다르다.

## 7. 출처

| # | 출처 | 제목 / 날짜 | URL |
| --- | --- | --- | --- |
| A | Android Developers' Blog | Securing Android's network connections for the quantum era — 2026-12-29 | https://developer.android.com/blog/posts/securing-androids-network-connections-for-the-quantum-era |
| B | NIST CSRC | Accelerating Cryptographic Algorithm Transition Timelines — 2026-12-30 | https://csrc.nist.gov/News/2026/accelerating-cryptographic-algorithm-transition |
| C | CISA (ODNI·ONCD·NSA·CISA·NIST) | USG Follow-Up Joint Statement on Post Quantum Cryptography — 2026-12-30 | https://www.cisa.gov/news-events/news/usg-follow-joint-statement-post-quantum-cryptography |
| D | The Hacker News | Google Rolls Out Post-Quantum TLS Protection for Supported Android 12 and Newer Devices — 2026-12-31 | https://thehackernews.com/2026/12/google-rolls-out-post-quantum-tls.html |
| E | The Hacker News | NSA, CISA Urge Immediate Action on 3 Cryptographic Systems After AI Discoveries — 2026-12-31 | https://thehackernews.com/2026/12/nsa-cisa-urge-immediate-action-on-3.html |

### 핵심 원문 발췌

- NIST CSRC: "Now: elliptic-curve cryptography on curves smaller than 384 bits, including P-256 and Ed25519, is deprecated. … After December 31, 2027: those elliptic curves are disallowed, except for verifying signatures and recomputing keys for information that is already protected. … After December 31, 2028: other quantum-vulnerable public-key algorithms, such as RSA and elliptic-curve cryptography on P-384 and larger curves, are deprecated. … After December 31, 2032: quantum-vulnerable public-key algorithms are planned to be generally disallowed."
- CISA: "Cryptography based on Prime Field Elliptic Curves other than P-384 or P-521 (such as EC DH P-256, EC DSA P-256, or Ed25519)"
- Android Developers' Blog: "The default key exchange mechanism order in Conscrypt is planned to change from X25519, P-256, P-384 to X25519MLKEM768, P-384, X25519, P-256 in January 2027."
- Android Developers' Blog: "correctly handle multi-packet TLS ClientHello messages (split across multiple TCP segments, as well as larger QUIC Initial packets)"
- The Hacker News: "The cutoff comes eight years earlier than the plan the agency set on October 27." · "The dates set what the agency approves under its guidelines, not a blanket legal deadline."

## 8. 이 폴더 구성

- `README.md` (국문) · `README_en.md` (영문)
- `slides/` — `slide_01.png`~`slide_08.png` (1080×1350) + `slide_01.mp4`·`slide_03.mp4`·`slide_05.mp4` (각 5.0초·30fps·150프레임·H.264 High·yuv420p·무음·faststart)
- `check_pqc_readiness.sh` — 읽기 전용 점검 스크립트 (`--self-test` 39/39 · 종료 코드 0/1/2)
- `sources.md` — 슬라이드별 팩트 대조·1차 출처·미확인 항목
- `caption.txt` — 인스타그램 캡션(497자, 해시태그 5개) · `threads.txt` — Threads 3타래(299/298/395자) · `bgm.txt` — 수동 삽입용 BGM 2곡
- 자체 검수 94/100(`qa/qa.md`) · 콘택트 시트·폰 시트·MP4 프레임 시트는 로컬 자산 폴더(`downloads/post_138_pqc27_android_tls_20270101/qa/`)에 보관
