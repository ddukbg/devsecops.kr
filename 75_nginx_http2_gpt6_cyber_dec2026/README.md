# NGINX HTTP/2 흐름 제어 창 오버플로 `CVE-2026-123007` — 그리고 AI가 실행 중에 다시 고르는 익스플로잇 (2026-12-16)

[한국어](README.md) | [English](README_en.md)

NGINX `ngx_http_v2_module`의 HTTP/2 흐름 제어 창이 허용 한도를 넘어 힙 버퍼 오버플로로 이어지는 `CVE-2026-123007`과, OpenAI가 2026-12-15 공개한 **동적 위어드 머신 프로그래밍**(dynamic weird machine programming) 실험을 함께 정리했습니다. 정적 익스플로잇이 고부하 서버에서 매번 멈추던 조건에서 `GPT-6 Cyber`를 실행 루프에 넣자 매 실행 코드 실행에 성공했다는 발표입니다.

인스타그램 카드뉴스 75편의 상세 정리본입니다. 댓글에 `NGINXAI`를 남기면 이 문서와 점검 스크립트를 DM으로 보냅니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 취약점 | `CVE-2026-123007` — HTTP/2 흐름 제어 창 오버플로 → 힙 버퍼 오버플로(CWE-191, CWE-787). 워커 세그폴트, ASLR이 꺼졌거나 우회되면 워커 권한 RCE |
| 점수 | CVSS v3.1 **8.1** (`AV:N/AC:H/PR:N/UI:N/S:U/C:H/I:H/A:H`), F5 CVSS v4.0 **9.2 Critical** |
| 영향(Open Source) | **1.9.5 – 1.30.6**, **1.31.0 – 1.31.8** |
| 영향(NGINX Plus 등) | Plus `37.1.0-37.2.0.1`, `37.0.0-37.0.7.1`, `R34-R36` · Instance Manager `2.19.0-2.24.1` · F5 WAF for NGINX `5.9.0-5.16.1` · Gateway Fabric `2.0.0-2.8.1` · Ingress Controller `2026-lts-r1~r10`, `5.0.0-5.7.1` |
| 최초 수정 | `1.31.9` / `1.30.7` (2026-11-18) |
| 지금 목표 | **`1.31.11` / `1.30.9`** (2026-12-09) — 같은 날 추가된 CVE 6건까지 포함 |
| AI 실험 | GPT-6 Cyber를 실행 루프에 넣은 익스플로잇이 **매 실행** RCE. OS를 사전에 알려주지 않은 상태 |
| 야생 악용 | **미확인** — F5는 2026-12-02 "보도는 인지, 기술 증거·텔레메트리 없음". CISA KEV 미등재 |

## 왜 "공격 복잡도 높음(AC:H)"이었나

`CVE-2026-123007`은 원격에서 인증 없이 닿지만, 성공 조건이 런타임 상태에 묶여 있었습니다.

1. **빌드와 복사 루틴에 의존** — Rapid7의 PoC는 x86-64 glibc가 런타임에 고르는 EVEX/YMM `memcpy` 구현(`avx512f`, `avx512vl`)에 기대 RCE까지 갑니다. 다른 빌드·다른 복사 루틴에서는 즉시 폴트가 날 수 있습니다.
2. **힙 레이아웃이 트래픽에 따라 바뀝니다** — 실제 서버는 다른 클라이언트의 요청으로 객체가 계속 할당·해제됩니다. 랩에서 100% 성공하던 익스플로잇이 바쁜 서버에서는 같은 코드로도 실패합니다.
3. **정적 스크립트는 전제가 틀리면 멈춥니다** — OpenAI 팀의 후속 익스플로잇은 HTTP/2 버그가 준 라이브 메모리 리더로 힙 객체를 찾아냈지만, 고치려던 객체에서 예상 밖 바이트를 만나자 "계속하면 워커가 죽는다"는 판단으로 스스로 중단했습니다.

## OpenAI가 바꾼 것

| | 정적 익스플로잇 | GPT-6 Cyber 루프 |
| --- | --- | --- |
| 익스플로잇 작성 | 사람이 미리 완성 | 실행 중에 완성 |
| 대상 파악 | 사전 리버싱·가정 | 라이브 리더가 읽은 바이트 + NGINX 소스 대조 |
| 예상 밖 상태 | 중단 | 다른 객체를 골라 우회 |
| 결과(부하 테스트) | 매 실행 중단 | **매 실행 코드 실행** |

- 모델이 `무엇을 살필지 → 결과를 어떻게 해석할지 → 다음에 무엇을 할지`를 실행 중에 정합니다. 소스 코드를 함께 주어 라이브 리더가 돌려준 바이트를 객체·코드에 연결합니다.
- 공개 보고서는 AVX-512가 있는 환경을 전제했지만, OpenAI 실험에서는 **AVX-512 유무와 무관하게** 정보 유출과 RCE가 가능함을 런타임에 판별했습니다.
- OpenAI는 이 결과를 **자사 통제 환경(Rocky Linux, 부하 상태)** 기준으로 밝혔습니다. 제3자 독립 검증과 실전 야생 악용은 별개입니다.

## 배포판 백포트 함정 — `nginx -v`만 보면 틀립니다

Debian·Ubuntu·RHEL은 업스트림 번호를 올리지 않고 패치만 백포트합니다. 그래서 배너는 `1.18.0`, `1.22.1`, `1.24.0`, `1.26.3` 그대로인데 실제로는 패치된 상태일 수 있습니다.

| 배포판 | 확인 명령 | `CVE-2026-123007` 고정 패키지 |
| --- | --- | --- |
| Ubuntu 26.10 | `dpkg -l nginx` | `1.30.4-7ubuntu1.2` |
| Ubuntu 26.04 LTS | `dpkg -l nginx` | `1.28.3-2ubuntu1.13` |
| Ubuntu 24.04 LTS | `dpkg -l nginx` | `1.24.0-2ubuntu7.20` |
| Ubuntu 22.04 LTS | `dpkg -l nginx` | `1.18.0-6ubuntu14.23` |
| Ubuntu 20.04 / 18.04 / 16.04 | `dpkg -l nginx` | Ubuntu Pro ESM (`1.18.0-0ubuntu1.7+esm5` 등) |
| Debian 13 trixie | `dpkg -l nginx` | `1.26.3-3+deb13u12` (security) |
| Debian 12 bookworm | `dpkg -l nginx` | `1.22.1-9+deb12u12` (security) |
| RHEL 10 | `rpm -q nginx` | `2:1.26.3-16.el10_3.3` (`RHSA-2026:100744`) |
| RHEL 8·9 | `rpm -q nginx` | `RHSB-2026-019` — 모듈 스트림별 수정 패키지 확인 |

> **주의**: 위 배포판 고정본은 `CVE-2026-123007` 기준입니다. 2026-12-09에 공개된 다음 6건(`CVE-2026-137663`, `141128`, `141132`, `141133`, `141135`, `141138`)은 `1.31.11` / `1.30.9`에서 막힙니다. 배포판 패키지가 이 6건까지 백포트했는지는 배포판 보안 공지를 따로 확인해야 합니다.

## 지금 할 일 (읽기 전용 3분 점검)

```bash
# 1) 실제 설치 패키지 버전 (배너가 아니라 패키지)
dpkg -l nginx | grep ^ii
rpm -q nginx

# 2) HTTP/2가 켜져 있는지
nginx -T | grep -n "http2"

# 3) 목표 버전으로 올리고 워커 재시작
#    1.31.11 (mainline) / 1.30.9 (stable)
sudo systemctl reload nginx     # 새 워커가 패치된 코드를 씁니다
```

이 저장소의 `check_nginx_http2_backport.sh`는 위 판단을 자동화한 **읽기 전용** 스크립트입니다. 아무것도 설치·변경하지 않습니다.

```bash
bash check_nginx_http2_backport.sh            # 이 호스트 점검
bash check_nginx_http2_backport.sh --self-test # 판정 로직 자체 시험
```

## 패치 전 임시 차단과 그 한계

- `http2 off;`(NGINX 1.25+) 또는 `listen` 지시문에서 `http2` 파라미터 제거 후 reload → HTTP/1.1 폴백. `CVE-2026-123007`과 `CVE-2026-123633`은 막힙니다.
- **막지 못하는 것**: 12-09 추가 6건을 포함한 다른 모듈 버그, 그리고 이미 HTTP/2를 강제하는 클라이언트에 대한 성능·기능 영향.

## 실제 제약 (야생 공격 난이도)

- **약 128GB 전송** — Rapid7 기준 평문 약 119GiB(52GiB + 104GiB `WINDOW_UPDATE` + 약 15GiB 요청 헤더). TLS·네트워크 오버헤드로 실제 회선 사용량은 약 128GB.
- **대역폭·시간 한도** — 10Gbps 2분, 1Gbps 17분, 약 300Mbps 미만은 NGINX 기본 1시간 연결 한도를 넘겨 실패합니다.
- **프록시 앞단** — CDN·프록시가 HTTP/2 연결을 종단하고 재인코딩하면 공격자가 만든 프레임이 그대로 전달되지 않아 재현되지 않습니다.
- **권한 범위** — 실행은 `nginx` **워커 프로세스 권한**입니다. master·root 권한 상승은 확인되지 않았습니다.
- **확인/미확인** — 확인: OpenAI 통제 환경 매 실행 성공, Rapid7 PoC(1.31.8, 약 2분 30초), F5의 "야생 악용 보도 인지" 성명. 미확인: 제3자 독립 검증, 실제 야생 악용 표본, CISA KEV 등재.

## 관련 기사

- 이데일리, 「11년간 숨은 웹서버 'nginx' 보안 구멍…韓 AI가 찾았다」 (2026-11-19) — https://im.newspic.kr/vc3ARKj
  - [안내] 뉴스픽 파트너스 활동으로 링크 클릭 시 일정액의 수수료를 제공받을 수 있습니다.

## 참고 링크

- OpenAI, 「Dynamic Weird Machine Programming」 (Dave Aitel, 2026-12-15) — https://openai.com/index/dynamic-weird-machine-programming/
- nginx.org security advisories — https://nginx.org/en/security_advisories.html
- F5 `K000163926` (2026-11-18, 12-02 갱신) — https://my.f5.com/manage/s/article/K000163926
- CVE 기록 — https://www.cve.org/CVERecord?id=CVE-2026-123007
- Rapid7 분석·PoC (Stephen Fewer, 2026-11-18, 12-13 갱신) — https://www.rapid7.com/blog/post/ve-cve-2026-123007-critical-nginx-http-2-integer-underflow-leads-to-rce-fixed/
- Ubuntu 보안 트래커 — https://ubuntu.com/security/CVE-2026-123007
- Debian 보안 트래커 — https://security-tracker.debian.org/tracker/CVE-2026-123007
- Red Hat `RHSB-2026-019` — https://access.redhat.com/security/vulnerabilities/RHSB-2026-019
- Red Hat `RHSA-2026:100744` — https://access.redhat.com/errata/RHSA-2026:100744

## 확인·미확인 정리

- 확인(2026-12-16 06:00 KST 직접 조회): nginx.org 권고의 버전 범위, cve.org의 CVSS 3.1 8.1 / 4.0 9.2 / CWE-191·787, F5 권고의 제품·버전표와 12-02 성명, Rapid7의 트래픽·대역폭·AVX-512 조건, OpenAI 블로그 본문과 두 Figure, Ubuntu·Debian·Red Hat 고정 패키지.
- 미확인: OpenAI 발표의 제3자 재현, 실전 야생 악용, CISA KEV 등재, 국내 통신사·클라우드의 HTTP/2 노출 현황.
- 참고: `CVE-2026-123007`의 CVE 기록 크레딧에는 Ikotas Labs가 `GPT-6 Astra` 사용으로, OpenAI 글에는 취약점 발견에 Codex를 썼다고 적혀 있습니다. 익스플로잇 자동화 실험에 쓴 모델은 `GPT-6 Cyber`입니다.
