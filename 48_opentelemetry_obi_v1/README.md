# OpenTelemetry OBI v1.0 — 코드 없는 eBPF 추적과 실측 CPU 비용

[English](README_en.md) | [한국어](README.md)

2026-10-30 OpenTelemetry eBPF Instrumentation(OBI) v1.0.0이 나왔습니다. Grafana Beyla 기증에서 시작한 프로젝트이고, 애플리케이션 코드를 고치지 않고 Linux 커널에서 HTTP·gRPC 요청을 계측합니다. 이 문서는 1.0 릴리즈 노트와 실사용 측정 글을 합쳐, **도입 전에 확인할 숫자와 조건**만 정리했습니다.

- 확인 기준일: 2026-12-06 (KST)
- 공식 자료: [OpenTelemetry 블로그 2026-10-30](https://opentelemetry.io/blog/2026/obi-v1-release/) · [GitHub v1.0.0 릴리즈](https://github.com/open-telemetry/opentelemetry-ebpf-instrumentation/releases/tag/v1.0.0) · [CNCF 2026-12-02 (STCLab SRE팀)](https://www.cncf.io/blog/2026/12/02/lessons-from-production-scaling-opentelemetry-and-measuring-ebpf-overhead/) · [OTel trace-log correlation 2026-10-06](https://opentelemetry.io/blog/2026/obi-trace-log-correlation/)

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 릴리스 | v1.0.0, 2026-10-30 17:50 UTC (첫 안정판) |
| 계측 방식 | eBPF + 런타임별 계측. 소스 수정·재시작 없이 프로세스 외부에서 관측 |
| 배포물 | Linux amd64·arm64 바이너리와 컨테이너 이미지, Cosign 서명·CycloneDX SBOM·SHA256SUMS |
| 설정 계약 | Config v2 (v0.11.0부터). Config v1은 하위 호환용으로 남고 **동결**(버그 수정·신규 기능 없음) |
| Collector receiver | 별도 모듈 `go.opentelemetry.io/obi/collector`, 별도 v0 라인(`collector/v0.15.2`) |
| 권한 | 상승된 권한 필요(sudo 또는 capability). 로그 상관(enricher)은 `CAP_SYS_ADMIN`·커널 lockdown 해제 상태 필요 |
| 실측 비용 | 요청당 CPU 41.6 → 51.8µs (**+25%**), 2,400 req/s, C 데몬·운영 CPU 한도 |
| 저트래픽 실사용 | 워크로드 cgroup 기준 CPU 한도의 **약 1%** (1주 스테이징 후 상시 적용) |

## 1.0이 약속한 것 / 약속하지 않은 것

**약속(호환 계약)**

- 루트 모듈 `go.opentelemetry.io/obi`의 공개 Go API (소스 수준 호환)
- Config v2와 생성 스키마, 지원되는 선언적 설정 하위 집합
- 문서화된 CLI 플래그·환경변수·릴리스 바이너리·컨테이너 이미지 동작
- `stable`로 분류된 텔레메트리 항목의 OTLP·Prometheus 표현
- 지원 환경·업그레이드·폐기 규칙(지원표·v1 버저닝 정책)

**약속하지 않은 것**

- development/alpha/beta/RC로 분류된 텔레메트리 (예: 런타임 메트릭은 experimental)
- 네트워크 플로 속성 이름 (시맨틱 컨벤션 정렬 전까지 제외)
- 프로세스별 선언적 설정의 완전한 동등성(parity)은 후속 작업
- 지원 프로토콜·런타임 자체 — 지원표에 적힌 범위만 동작

## 실측: 요청당 CPU 25% 증가

STCLab SRE팀이 트래픽 제어 코어(C로 만든 데몬)를 개발용 복제본에서 운영과 같은 CPU 한도로 두고, OBI를 껐다 켜며 컨테이너 cgroup 카운터로 쟀습니다.

| 항목 | 값 | 비고 |
| --- | --- | --- |
| 요청당 CPU 시간 | 41.6µs → 51.8µs | **+25%** |
| 측정 부하 | 약 2,400 req/s | 부하가 커지면 증가폭도 커짐 |
| 부수 효과 | 최대 처리량 감소 | CPU 한도에 먼저 닿음 |
| 헤더 추적 비중 | 약 2/3 | W3C `traceparent` 읽기 비용, **기본 비활성** |
| 샘플링 효과 | 프로브 비용 감소 없음 | 익스포트만 줄고 eBPF 프로브는 매 요청 실행 |
| 전체 계측 비용 | 약 1% (저트래픽) | 1주 스테이징 후 측정한 값 |

측정은 앱의 cgroup 안에서 해야 합니다. 프로브가 앱 스레드에서 돌기 때문에 에이전트 자체 CPU로 재면 실제 비용이 가려집니다.

## OBI가 놓치는 것

| 구분 | 내용 | 실무 처리 |
| --- | --- | --- |
| 커널 큐 대기 | 시작 시각을 소켓 읽기에서 재므로, `SIGSTOP`으로 13초 멈춘 요청을 클라이언트는 10초에 타임아웃했지만 OBI와 액세스 로그는 `0.125ms 200 OK`로 기록 | 큐 대기는 다른 신호(클라이언트 타임아웃, liveness 실패, 스로틀링)로만 보임. 타임아웃률과 함께 해석 |
| 쿼리스트링 전체 캡처 | URL 전체를 잡으므로 세션 토큰이 쿼리에 있으면 그대로 저장될 수 있음 | Collector에서 저장 전 스트립. URL에 비밀값을 두지 않는 것이 우선 |
| Java 가상 스레드 | 로그-트레이스 상관(trace-log correlation)이 가상 스레드를 아직 보강하지 못함 | 플랫폼 스레드 워크로드는 영향 없음. 가상 스레드 서비스는 SDK 로그 연동 검토 |
| 로그 상관 전제 | `write()` 경로 보강은 Linux 6.0 이상, `CAP_SYS_ADMIN`·lockdown 해제 필요. 8KiB 초과 write는 쪼개져 일부만 보강 | 로그 수집 파이프라인에서 NUL 자리표시자 필터 필요, 큰 로그 라인은 사전 측정 |
| 서비스 식별 | 포트 기반 탐색이 헬퍼·포트포워더를 워크로드로 잡을 수 있음 | 같은 포트를 여러 프로세스가 열면 실행경로·컨테이너·Kubernetes 셀렉터 사용 |

릴리스 노트에 적힌 v1.0 운영 제약도 그대로 남아 있습니다.

- **Pod 시작·재시작 후 메트릭 누락**: OBI를 재시작할 때까지 앱 메트릭이 간헐적으로 비어 있을 수 있음. 원인 미확인, 카나리에서 워크로드 재시작 후 방출 확인.
- **스팬 타임스탬프 역전**: 자식 스팬이 부모보다 먼저 시작하는 경우가 같은 노드 트레이스에서도 발생. 원인·우회법 미문서화.
- **서비스 그래프**: 메타데이터가 없으면 `outgoing` 목적지나 Kubernetes·OTel 신원이 분리되어 보일 수 있음. 여러 OBI 인스턴스의 Prometheus 서비스 그래프 시리즈를 합칠 때 `instance` 라벨 유지.

## 배포 규칙 (실사용 팀 기준)

1. **고트래픽 코어에는 상시 적용하지 않는다.** 핫패스에 25%를 더하는 판단은 별도 근거가 필요합니다. 이 팀은 Hubble(L3/L4)만 전 클러스터에 상시로 두었습니다.
2. **저트래픽 워크로드에 상시 적용한다.** API 호출용 워크로드 2개에 cgroup CPU 한도의 약 1%로 1주 스테이징을 거쳐 적용했습니다.
3. **장애 때만 넓힌다.** OBI 확장은 2시간 한시 PR로 하고, 60초 TCP 트레이서 같은 별도 수단을 함께 씁니다.
4. **토큰과 권한을 먼저 정리한다.** 쿼리스트링 스트립, `CAP_SYS_ADMIN` 부여 범위, 커널 lockdown 정책, 노드 커널 버전(6.0+)을 배포 전에 확인합니다.
5. **업그레이드는 Config v2 기준으로 한다.** `obi config validate` → `obi config migrate` → 카나리 비교 → 전체 반영. 환경변수로 넣던 설정도 v2에 명시적으로 연결해야 합니다.

## 점검 스크립트

읽기 전용입니다. 아무것도 바꾸지 않고, 확인한 값과 판단만 출력합니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/48_opentelemetry_obi_v1/check_obi_readiness.sh
bash check_obi_readiness.sh
```

옵션

```bash
bash check_obi_readiness.sh --config /etc/obi/config.yaml   # Config v2 · 캡처 설정 확인
bash check_obi_readiness.sh --obi /usr/local/bin/obi        # 바이너리 버전·capability 확인
bash check_obi_readiness.sh --kubectl                     # DaemonSet 재시작·메트릭 누락 단서 확인
```

확인 항목

- 커널 버전(로그 상관 `write()` 경로는 6.0+, eBPF 기본은 5.8+)과 BTF(`/sys/kernel/btf/vmlinux`) 존재
- 커널 lockdown 상태(`/sys/kernel/security/lockdown`)
- OBI 바이너리 버전과 파일 capability(`getcap`) — root 실행 여부
- Config v2 여부(`version: '2.0'`), `traceparent` 전파·쿼리스트링 캡처 설정
- Collector receiver 버전 참조(`collector/v0.15.2`)
- Kubernetes 사용 시 OBI DaemonSet 재시작 횟수

## 업그레이드 체크리스트

- [ ] `obi config validate`가 통과하는 Config v2 파일을 준비했다
- [ ] `obi config migrate`로 v1 설정을 옮기고, 환경변수 오버라이드를 v2에 명시적으로 연결했다
- [ ] Collector receiver를 쓴다면 `collector/v0.15.2`와 코어 `v1.0.0`을 함께 지정했다
- [ ] 카나리에서 워크로드 재시작 후 메트릭 방출을 확인했다
- [ ] 부모-자식 스팬 시간 역전이 대시보드·알림 계산에 영향을 주는지 확인했다
- [ ] 쿼리스트링에 세션 토큰이 없는지, 있다면 Collector에서 스트립하는지 확인했다
- [ ] 트래픽이 많은 워크로드에 상시 적용하지 않기로 결정했다(또는 근거를 남겼다)

## 출처

- OpenTelemetry, "OpenTelemetry eBPF Instrumentation reaches v1.0.0", 2026-10-30 — https://opentelemetry.io/blog/2026/obi-v1-release/
- GitHub, `open-telemetry/opentelemetry-ebpf-instrumentation` v1.0.0 릴리스 노트 — https://github.com/open-telemetry/opentelemetry-ebpf-instrumentation/releases/tag/v1.0.0
- CNCF, "Lessons from production: Scaling OpenTelemetry and measuring eBPF overhead" (STCLab SRE팀), 2026-12-02 — https://www.cncf.io/blog/2026/12/02/lessons-from-production-scaling-opentelemetry-and-measuring-ebpf-overhead/
- OpenTelemetry, "Zero-code trace-log correlation with OBI", 2026-10-06 — https://opentelemetry.io/blog/2026/obi-trace-log-correlation/
- OpenTelemetry, "Run OBI as a standalone process" — https://opentelemetry.io/docs/zero-code/obi/setup/standalone/
- Elastic Observability Labs, "Four ways to run OpenTelemetry in Java without changing a line of code", 2026-12-04 — https://www.elastic.co/observability-labs/blog/opentelemetry-java-auto-instrumentation

> 이 문서는 점검 보조용입니다. 버전·설정은 배포 시점에 `obi --version`과 지원표로 다시 확인하고, 조직의 보안 정책을 따르세요.
