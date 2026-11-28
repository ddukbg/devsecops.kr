# 양자내성암호(PQC)와 TLS 키 교환 — 인증서는 그대로, `X25519MLKEM768`

[한국어](README.md) | [English](README_en.md)

양자컴퓨터가 오면 HTTPS가 뚫린다는 말은 절반만 맞습니다. **AES-256(대칭키)은 아직 멀쩡하고**, 먼저 흔들리는 쪽은 연결을 시작할 때 세션키를 주고받는 **비대칭 키 교환(X25519·ECDH·RSA)**입니다. 그래서 PQC 전환의 첫 단계는 인증서 교체가 아니라 **TLS 1.3 키 교환을 하이브리드로 바꾸는 것**입니다. 이 문서는 릴스 「양자내성암호(PQC) 실무 가이드」(2026-11-29)의 정리본입니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 바뀌는 구간 | TLS 1.3 **키 교환(세션키 합의)** — 트래픽 암복호화 방식이 아님 |
| 방식 | 고전 `X25519` + 양자내성 `ML-KEM-768` **하이브리드** = `X25519MLKEM768` |
| 표준 | **RFC 10024** (2026-08, Standards Track) · ML-KEM은 **NIST FIPS 203** |
| TLS 코드포인트 | **4588 (`0x11EC`)**, `Recommended: Y` |
| 키 셰어 크기 | 클라이언트 **1,216 B** (ML-KEM 공개키 1,184 + X25519 32) · 서버 **1,120 B** |
| 공유 비밀 | 64 B (ML-KEM 32 + X25519 32) → HKDF → 세션키 |
| 인증서 | **그대로** (RSA/ECDSA). 인증·서명은 아직 클래식 |
| 대칭키 | 그대로 (AES-256, ChaCha20-Poly1305) |
| 확인 | `openssl s_client … -brief` (OpenSSL **3.5+**) 에서 `Negotiated TLS1.3 group: X25519MLKEM768` |

## 1. 왜 키 교환부터인가

- **대칭키**: TLS 1.3에서 실제 트래픽을 암호화하는 키. AES-256은 양자컴퓨터의 Grover 알고리즘을 감안해도 실효 강도가 128비트 수준으로 남습니다. 지금 당장 교체할 대상은 아닙니다.
- **비대칭 키 교환**: TLS 1.3 핸드셰이크에서 세션키를 합의하는 구간입니다. ECDHE(X25519)와 RSA는 양자컴퓨터의 Shor 알고리즘에 취약합니다. 여기가 먼저 뚫립니다.
- **수집 후 복호화(Harvest Now, Decrypt Later)**: 공격자는 지금 암호화된 트래픽을 그대로 저장해 두고, 양자컴퓨터가 실용화된 뒤 세션키를 복원해 과거 트래픽을 열 수 있습니다. 저장된 암호문은 회수할 수 없으므로, 위협 시점이 아니라 **지금** 키 교환을 바꿔야 하는 이유입니다.

키 교환이 하이브리드면 **둘 중 하나만 안전해도 세션키가 지켜집니다.** ML-KEM이 나중에 깨져도 X25519가, X25519가 양자컴퓨터에 뚫려도 ML-KEM이 버팁니다. 그래서 초기 전환은 거의 항상 하이브리드로 갑니다.

## 2. 무엇이 바뀌고, 무엇이 그대로인가

바뀌는 것:

```
ClientHello key_share
 ├─ ML-KEM-768 encapsulation key   1,184 B   (FIPS 203)
 └─ X25519 ephemeral share            32 B
        ↓ 각각 shared secret 32 B씩
 shared secret 64 B  →  HKDF  →  세션키 (AES-256 등)
```

바뀌지 않는 것:

- **인증서와 서명**: 사이트 신원 증명은 여전히 RSA/ECDSA입니다. 공개 웹의 PQC 인증서(ML-DSA)는 아직 실험 단계이고 브라우저 기본 루트에 들어와 있지 않습니다. (Chrome은 X.509 대신 Merkle Tree Certificate 실험을 진행 중)
- **대칭 암호**: AES-256, ChaCha20-Poly1305는 그대로입니다.
- **프로토콜**: TLS 1.3 전용입니다. TLS 1.2 리스너에는 적용되지 않습니다.

즉 이 전환은 "키 교환의 수명을 늘리는" 작업이지, 인증·저장 데이터·자격증명을 한 번에 PQC로 바꾸는 작업이 아닙니다.

## 3. 우리 도메인 확인하기

### 3-1. 터미널 (OpenSSL 3.5+)

```bash
openssl version    # 3.5 이상이어야 X25519MLKEM768 이름을 안다

echo | openssl s_client -connect naver.com:443 -servername naver.com -brief
```

2026-11-29 실제 실행 결과 (OpenSSL 3.5.7):

```
Connecting to 223.130.192.248
CONNECTION ESTABLISHED
Protocol version: TLSv1.3
Ciphersuite: TLS_AES_256_GCM_SHA384
Peer certificate: CN=www.naver.co.kr
Hash used: SHA256
Signature type: ecdsa_secp256r1_sha256
Verification: OK
Negotiated TLS1.3 group: X25519MLKEM768
DONE
```

읽는 법:

| 나온 결과 | 뜻 |
| --- | --- |
| `Negotiated TLS1.3 group: X25519MLKEM768` | 하이브리드 협상 성공 (적용됨) |
| `Protocol version: TLSv1.3`인데 group 줄이 없음 | TLS 1.3이지만 **클래식 그룹(X25519 등)** — 미적용. 취약점은 아님 |
| `Protocol version: TLSv1.2` | 하이브리드는 TLS 1.3 전용 — 해당 없음 |
| 핸드셰이크 실패 | 연결 문제인지 미지원인지 구분 필요 (아래 함정 참고) |

**주의**: `-groups X25519MLKEM768`처럼 하이브리드만 지정하면, 지원하지 않는 서버는 `alert 40 (handshake_failure)`로 끊습니다. 이건 "서버가 깨졌다"가 아니라 **"이 그룹을 모른다"**는 뜻이고, 구형 미들박스가 커진 ClientHello를 버린 경우와 결과가 같습니다. 판정은 기본 그룹 목록으로 연결해 **group 줄이 찍히는지**로 하는 편이 안전합니다.

### 3-2. 브라우저

- **Chrome/Edge**: 개발자도구 → `Security` (최신 버전은 `Privacy and security`) → 해당 origin → **Connection → Key exchange**. `X25519MLKEM768`이면 하이브리드, `X25519`면 클래식입니다. Chrome 131+(2024-11)부터 기본으로 제안합니다.
- **Firefox**: 개발자도구 → Network → 요청 선택 → Security 탭의 Key Exchange Group (`mlkem768x25519`).

자물쇠 아이콘과 TLS 1.3 표기는 PQC와 무관합니다. **키 교환 그룹 이름**만 봐야 합니다.

### 3-3. 2026-11-29 실측 (같은 클라이언트, TLS 종료 지점 기준)

| 도메인 | 결과 |
| --- | --- |
| naver.com | `X25519MLKEM768` (하이브리드) |
| kakao.com | `X25519MLKEM768` |
| google.com | `X25519MLKEM768` |
| cloudflare.com | `X25519MLKEM768` |
| github.com | 클래식 (`X25519`) |
| daum.net | 클래식 (`X25519`) |
| toss.im | TLS 1.2 (하이브리드 대상 아님) |

같은 날 같은 클라이언트로 찍어도 도메인마다 다릅니다. 이 표는 그날의 **TLS 종료 지점** 결과이고, CDN 뒤 오리진 구간·서브도메인·API 엔드포인트는 별개로 봐야 합니다.

## 4. 켜는 방법

### NGINX (OpenSSL 3.5+로 빌드된 경우)

```nginx
server {
    listen 443 ssl;
    http2 on;
    ssl_protocols TLSv1.2 TLSv1.3;
    # ssl_ecdh_curve 미설정 또는 auto → OpenSSL 3.5의 기본 그룹 목록 사용
    #   (X25519MLKEM768 이 첫 번째 tuple에 들어 있다)
}
```

명시하려면 하이브리드를 **맨 앞**에 두고 클래식 그룹을 남깁니다.

```nginx
ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1:secp384r1;
```

확인:

```bash
nginx -V 2>&1 | grep -i openssl      # 실제 링크된 라이브러리 버전
openssl list -tls1_3 -tls-groups     # 그룹 이름을 아는지
nginx -t && systemctl reload nginx
```

OpenSSL 3.5 미만에서 `X25519MLKEM768`을 넣으면 **목록 전체가 거부되어 nginx가 뜨지 않습니다**(`SSL_CTX_set1_curves_list(...) failed`). 반드시 `nginx -t`를 먼저 돌립니다.

### 클라우드

| 서비스 | 상태 |
| --- | --- |
| Cloudflare | `X25519MLKEM768` 기본 적용 |
| CloudFront | 뷰어(클라이언트↔엣지) 구간 자동 적용, 2025-09부터 기존 TLS 정책에도 포함. 오리진 구간은 별개 |
| ALB / NLB | **옵트인**. 리스너에 PQ 정책을 지정해야 켜짐 (2025-11). 콘솔에서 만든 HTTPS 리스너의 기본 정책과 CLI/CloudFormation/CDK 기본값이 다르므로 실제 정책을 확인 |
| API Gateway | REST API + PQ 정책에서만. HTTP API는 TLS 1.2 정책뿐 |

### 클라이언트

Go 1.24+, OpenSSL 3.5+, Chrome/Edge 131+, 최근 Firefox·Safari는 기본으로 제안합니다. `curl`은 링크된 OpenSSL에 따르며 `--curves X25519MLKEM768`로 강제 확인할 수 있습니다.

## 5. 함정

1. **옛 커브 고정 라인**: `ssl_ecdh_curve X25519:prime256v1;` 처럼 고전 그룹만 적어둔 설정은 하이브리드를 **조용히** 지웁니다. 에러가 나지 않습니다. `/etc/letsencrypt/options-ssl-nginx.conf` 같은 include 파일도 같이 봅니다.
2. **커진 ClientHello**: 하이브리드 키 셰어만 1,216 B입니다. ClientHello 전체가 1.2~1.7 KB로 커져 한 TCP 세그먼트를 넘기고, **첫 패킷에 ClientHello가 다 들어온다고 가정한** 구형 방화벽·IPS·로드밸런서가 이를 버리거나 리셋할 수 있습니다. HAProxy를 TCP 모드로 두고 `req.ssl_sni`로 라우팅하는 구성에서 간헐 실패가 보고된 사례가 있습니다(리포터 기준 약 10%). 배포 전에 실제 클라이언트로 테스트하고, 실패율을 로그로 남깁니다.
3. **TLS 1.2 리스너**: 하이브리드는 TLS 1.3 전용입니다. 1.2만 열어둔 서비스는 대상이 아닙니다.
4. **"켰는데 왜 안 보이지"**: 도메인이 CDN을 거치면 브라우저가 보는 종료 지점과 오리진이 다릅니다. 리다이렉트·서브도메인·API 도메인을 각각 확인합니다.
5. **확인 결과의 범위**: 키 교환이 PQ여도 인증서·서명·저장 데이터·자격증명은 그대로입니다. "PQC 적용"은 이 문서에서 **키 교환 한 구간**을 뜻합니다.

## 6. 점검 스크립트

[`check_pqc_tls.sh`](check_pqc_tls.sh) — 도메인 목록을 받아 OpenSSL 3.5+로 협상 그룹을 확인하는 **읽기 전용** 스크립트입니다. 핸드셰이크만 시도하고 대상에 변경을 가하지 않습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/pqc-hybrid-tls-x25519mlkem768/check_pqc_tls.sh
bash check_pqc_tls.sh naver.com kakao.com github.com
bash check_pqc_tls.sh --file hosts.txt --csv > pqc_audit.csv
```

출력 예:

```
HOST                         TLS      GROUP              VERDICT
naver.com                    TLSv1.3  X25519MLKEM768     PQ
github.com                   TLSv1.3  -                  CLASSIC
toss.im                      TLSv1.2  -                  TLS12
nonexistent.invalid          -        -                  FAIL
```

`PQ`는 하이브리드 협상, `CLASSIC`은 TLS 1.3이지만 클래식 그룹, `FAIL`은 연결 실패(미적용과 구분)입니다. OpenSSL 3.5 미만이면 스크립트가 먼저 멈추고 안내합니다.

## 7. 출처

- [RFC 10024 — Post-Quantum Traditional (PQ/T) Hybrid Key Agreement Mechanisms for TLS 1.3](https://www.rfc-editor.org/rfc/rfc10024.html) (2026-08) — 코드포인트 4588, 셰어 크기, 공유 비밀 구성
- [NIST FIPS 203 — ML-KEM](https://doi.org/10.6028/NIST.FIPS.203) (2024-08)
- RFC 9954 — Hybrid Key Exchange in TLS 1.3
- [Google Security Blog — A new path for Kyber on the web](https://security.googleblog.com/2024/09/a-new-path-for-kyber-on-web.html) (Chrome 131, `0x11EC` 전환)
- NGINX 문서 `ssl_ecdh_curve`, OpenSSL 3.5 릴리스 노트
- AWS: CloudFront PQC (2025-09-05) · ELB PQ 정책 (2025-11-21) · PQ readiness 표
- Cloudflare PQC 지원 문서, pq-check 방법론(ClientHello 분할·미들박스)

확인 기준일: **2026-11-29**. 실측값은 그 시점·그 클라이언트·TLS 종료 지점 기준이며, 서버 구성 변경으로 달라질 수 있습니다.
