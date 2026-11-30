# RSA-2048 "해독설" 팩트체크 — 머스크의 7단어와 실제 공개 기록

[한국어](README.md) | [English](README_en.md)

2026년 11월 29일, 일론 머스크가 X에 `I've heard this from a few people`(나도 몇몇 사람에게서 들었다)이라고 7단어를 남겼습니다. "최첨단 AI 연구소가 RSA-2048을 뚫었다"는 소문에 대한 답글이었고, 그 한 줄로 보안업계가 사흘을 술렁였습니다. 이 문서는 **그 소문에서 확인된 것과 확인되지 않은 것을 구분**하고, 실무에서 실제로 할 일만 남긴 정리입니다. 확인 기준일 2026-12-01 (KST).

## 결론 먼저

| 질문 | 답 |
| --- | --- |
| RSA-2048이 뚫렸다는 증거가 있나 | **없습니다.** 연구소 이름, 논문, 소인수분해 결과(두 소수) 모두 공개되지 않았습니다. |
| 확인된 공개 최고 기록은 | **RSA-896 (270자리).** 2026-09-19 앤트로픽 Stephen Weis가 클로드로 CADO-NFS를 GPU에 포팅해 10.07일·약 30 GPU-년으로 풀었습니다. |
| 그럼 2048도 곧 뚫리나 | 그 결과를 낸 **본인이 "실사용 RSA-2048 키 보안에는 영향 없다"**고 명시했습니다. GNFS 알고리즘 자체를 개선한 것도 아닙니다. |
| 지금 실무에서 의미 있는 숫자는 | **RSA-1024.** 같은 저자가 "RSA-1024 키는 데이터센터급 GPU 함대를 가진 여러 조직에 취약하다"고 적었습니다. |
| 그래서 오늘 할 일 | 공포가 아니라 **인벤토리**. ① SSH 키 Ed25519 ② 1024비트 RSA 인증서 찾기 ③ NIST 2030/2035 일정 대조. |

## 무슨 일이 있었나 (UTC)

| 시각 | 사건 | 성격 |
| --- | --- | --- |
| 11-26 | AI 엔지니어 Franz Bruckhoff(`@franzbruckhoff`)가 "최첨단 연구소가 2048비트 RSA를 뚫었다는 소문이 있다"며 대비 10가지(SSH 키 Ed25519 전환, TLS 1.3 + ECDSA 우선 등)를 게시 | 소문의 시작 |
| 11-28 | 같은 계정이 통화 직후 다시 "소문이 여전히 돌고 있다"고 게시 | 재점화 |
| 11-29 17:40 | **일론 머스크 답글 "I've heard this from a few people"** — 연구소 이름, 근거, 이론적 결과인지 실제 공격인지 언급 없음 | 확산 |
| 11-30 | 독일 연방정보보안청(BSI)이 로이터에 "암호 전문가들이 집중 검토 중이며, 검토가 끝나기 전에는 추가 평가를 내지 않는다"고 답변. 독일 IT협회 Bitkom의 보안 책임자 Felix Kuhlenkamp는 "공개 RSA 챌린지를 하나 풀면 증명될 일인데 그런 증거가 없다. 당장 공황할 이유는 없다"고 밝힘 | 첫 정부기관 반응 |

같은 시기 MIT CSAIL·ZKProof의 초청 워크숍(Lattice Frontier, 11/16~17) 프로그램에서 11월 17일 12:00~12:30 패널 제목이 `Understanding the Anthropic results`에서 `Discussion`으로 바뀌었습니다(커밋 `fc671dd`, 11-29 15:33 UTC). 이 한 줄이 "지웠다"는 주장의 근거로 쓰였지만, **변경은 그 바이럴 스레드보다 약 4시간 앞섰고** 사유는 공개되지 않았습니다. 앤트로픽은 이 건에 대해 아무것도 발표하지 않았습니다. 암호학자 21명이 만든 Cryptography Incident Review Group(CIRG)도 앤트로픽 조직이 아니며, 앤트로픽 엔지니어 Weis 본인이 "발표가 아니다"라고 밝혔습니다.

## 숫자로 보는 실제 기록 — RSA-896

Stephen Weis의 연구 노트(`saweis.net/posts/rsa-896`)에 적힌 값입니다.

| 항목 | 값 |
| --- | --- |
| 대상 | RSA-896 (270자리, RSA Factoring Challenge) |
| 공개일 | 2026-09-19 |
| 규모 | 최대 동시 **2,048 GPU** (8×H100 노드 최대 256대, 선점형·유휴 시간) |
| 기간 | **10.07일** (870,124초) |
| 연산량 | 약 **30 GPU-년** (177,929 GPU-시간) |
| 방법 | 클로드로 CADO-NFS(GNFS 구현)를 GPU에 포팅, 클로드가 작업 분배를 조율 |
| 저자 본인 평가 | "GNFS 실행 시간을 의미 있게 개선하지 않았다. **실사용 RSA-2048 키 보안에는 영향 없다.** 다만 **RSA-1024 키는 데이터센터급 GPU 함대를 가진 여러 조직에 취약**하다." |

RSA-2048은 617자리 수입니다. GNFS 난이도는 자릿수에 따라 급격히 커지므로, 896을 풀었다는 사실은 2048에 대한 예고편이 아닙니다. 반대로 1024(309자리)는 이제 "국가급 자원"이 아니라 "GPU 함대를 빌릴 수 있는 조직"의 사거리에 들어왔다는 것이 저자의 판단입니다.

## 무엇이 영향받고, 무엇이 아닌가

| 대상 | RSA-2048 소인수분해와의 관계 | 이유 |
| --- | --- | --- |
| AES-256 · SHA-256 | 무관 | 대칭 암호·해시. 소인수분해가 아니라 키 길이·충돌 문제 |
| 비트코인 서명 (ECDSA/Schnorr) | 무관 | 타원곡선 이산로그. RSA와 다른 수학 |
| TLS 1.3 세션 | 대부분 무관 | 세션 키는 접속마다 새로(순방향 비밀성). 인증서 개인키가 뚫려도 과거 트래픽은 열리지 않음 |
| SSH 접속 | 키 종류에 따라 | RSA 호스트·사용자 키는 영향, Ed25519는 무관 |
| 코드 서명·소프트웨어 업데이트 | 영향 있음 | RSA 서명 위조 가능. 설치 단계의 2차 검증(서명·해시 고정)이 남는 방어선 |
| 저장된 메일·과거 캡처 트래픽 | 영향 있음 | RSA로 세션 키를 감싼 옛 기록은 나중에 열릴 수 있음(수집 후 복호화) |

## 오늘 점검할 세 가지

1. **SSH 키** — RSA 키를 찾아 `ssh-ed25519`로 전환합니다. Bruckhoff의 대비 목록 1번입니다.
   ```bash
   ssh-keygen -l -f ~/.ssh/id_rsa.pub        # 있으면 RSA
   ssh-keygen -t ed25519 -C "me@host"        # 새 키
   ```
2. **인증서 키 길이** — 1024비트 RSA가 있는지 확인합니다. 있으면 지금 교체 대상입니다.
   ```bash
   openssl s_client -connect HOST:443 -servername HOST </dev/null \
     | openssl x509 -noout -text | grep 'Public-Key'
   ```
3. **몇 년 더 쓸지** — NIST IR 8547(2026-10 최종)은 RSA·ECDSA·EdDSA를 **2030년 이후 deprecated, 2035년 이후 disallowed**로 정했습니다. 고위험 연방 시스템은 2030년 키 교환·2031년 서명 전환입니다. 사내 시스템을 이 일정에 대조해 목록을 만듭니다.

### 점검 스크립트

읽기 전용입니다. 키를 만들지도, 옮기지도, 삭제하지도 않습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/musk-rsa2048-rumor-factcheck/check_rsa_inventory.sh
bash check_rsa_inventory.sh                    # SSH 키 + 로컬 인증서
bash check_rsa_inventory.sh --hosts hosts.txt  # 외부 TLS 엔드포인트까지
bash check_rsa_inventory.sh --csv              # CSV
```

`hosts.txt`는 한 줄에 `example.com:443` 형식입니다. 스크립트는 1024비트 이하 RSA를 `HIGH`, 2048비트 이하를 `CHECK`로 표시하고, 아무것도 변경하지 않습니다. 시스템 CA 번들은 기본적으로 건너뛰며(`--all-certs`로 포함), `--path DIR`로 검색 경로를 추가할 수 있습니다.

## 확인과 미확인

- **확인됨**: 머스크 답글 원문과 시각(11-29 17:40 UTC), Bruckhoff 게시물(11-26·11-28), Weis의 RSA-896 결과와 본인 평가, MIT 워크숍 프로그램 커밋 기록, BSI·Bitkom 입장, NIST IR 8547 일정.
- **미확인/추정**: 소문의 최초 발원지, 머스크가 누구에게 들었는지, MIT 패널 제목이 바뀐 이유, "특정 연구소가 뚫었다"는 주장 자체.
- 어떤 AI 연구소도, 정부기관도, 독립 연구자도 RSA-2048 소인수분해 결과를 공개하지 않았습니다. 공개된 소수가 없다는 것이 이 사안의 현재 상태입니다.

## 출처

- X 원문: `@franzbruckhoff` (2026-11-26, 11-28), `@elonmusk` 답글 (2026-11-29 17:40 UTC)
- Stephen A. Weis, "RSA-896" — https://saweis.net/posts/rsa-896 (2026-09, 11-12 갱신)
- Reuters / CNA, "German cybersecurity agency examines claim RSA-2048 encryption was cracked" (2026-11-30)
- MIT CSAIL · ZKProof Lattice Frontier 워크숍 프로그램 저장소 `zkpstandard/latticefrontier` 커밋 `fc671dd` (2026-11-29 15:33 UTC)
- NIST IR 8547, "Transition to Post-Quantum Cryptography Standards" (2026-10) — https://nvlpubs.nist.gov/nistpubs/ir/2026/NIST.IR.8547.pdf
- 보조 보도: India Today(11-30), NDTV Profit(11-30), IBTimes UK(11-30), hacked.com(11-29·11-30 갱신)

> 이 문서는 공개 자료를 정리한 것이며, 패치·키 교체·운영 판단은 소속 조직의 보안 정책을 따르세요.
