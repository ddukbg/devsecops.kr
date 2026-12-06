# Prometheus v3.17.0-rc.0 — Remote Write 2.0 모드 2개 · 메타데이터 리라벨링 · PromQL UTF-8

[English](README_en.md) | [한국어](README.md)

2026-12-01 공개된 **Prometheus `v3.17.0-rc.0`**(태그 이름은 `2026-11-30`, 릴리스 페이지 공개 시각 2026-12-01 14:55 UTC)을 실무 관점으로 정리했습니다. RC(pre-release)라서 그대로 프로덕션에 올리는 릴리스가 아니고, 그래서 이 문서는 "무엇이 바뀌는가"보다 **"켜기 전에 무엇을 확인해야 하는가"**에 맞춰 순서를 잡았습니다.

- 확인 기준일: 2026-12-06 (KST)
- 원문: [Release v3.17.0-rc.0](https://github.com/prometheus/prometheus/releases/tag/v3.17.0-rc.0) · [Full changelog v3.16.0...v3.17.0-rc.0](https://github.com/prometheus/prometheus/compare/v3.16.0...v3.17.0-rc.0)
- 태그 시점 문서: [`docs/configuration/configuration.md`](https://github.com/prometheus/prometheus/blob/v3.17.0-rc.0/docs/configuration/configuration.md) · [`docs/querying/basics.md`](https://github.com/prometheus/prometheus/blob/v3.17.0-rc.0/docs/querying/basics.md)
- 프로토콜: [Prometheus Remote-Write 2.0 스펙](https://prometheus.io/docs/specs/prw/remote_write_spec_2_0/)

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| 버전 | `v3.17.0-rc.0` — **pre-release**. 릴리스 노트 첫 줄도 "out for testing" |
| 규모 | PR 188개 · 파일 362개 · `+41,942 / -20,606`줄. 릴리스 노트 표현으로 **최근 다섯 번의 마이너 릴리스 중 가장 큰 코드 변경**. 기여자 71명(첫 기여 36명) |
| Remote Write 2.0 | `remote_write.mode`에 실험값 `stateless`, `stateless-st` 추가 (#20098). 배치 안 exemplar 병합(#20070), 필드별 메타데이터 전송 지표(#20107), `type-and-unit-labels` 켤 때 WAL 메타데이터 폴백(#20223) |
| 메타데이터 | `--enable-feature=metadata-relabeling`으로 `__type__`·`__unit__`·`__help__`를 metric relabel 단계에 노출(#20101). Recording Rule `metadata` 블록(#20243), 자동 추론(#20274), 알림에서 예약 스키마 라벨 제거(#20407) |
| PromQL | 점(.)·UTF-8 이름을 **따옴표 없이 기본 허용**(#20169 #20345). 비트 연산자 `bitand`·`bitor`·`bitxor`(#19827). NHCB를 클래식 히스토그램으로 조회하는 플래그(#18048). `OpenMetricsText2.0.0-rc` 스크레이프 지원(#20091) |
| 보안 | Go 1.26.10(`CVE-2026-111943`, #20156), `golang.org/x/net` v0.62.0(`CVE-2026-78661` / `CVE-2026-97045`, #20211), `/graph` 오픈 리다이렉트(`..` 세그먼트, #20055) |
| 성능 | `rate`·`increase`·`resets`·`changes`의 슬라이딩 윈도 증분 스캔(#20353), 단항 float 평가 인플레이스(#20355), `scrapeCache` 메모리 축소(#20316·#20318·#20319·#20321·#20322), XOR·히스토그램 청크 쓰기(#20404) |

## 1. Remote Write 2.0 — `mode: stateless | stateless-st`

`remote_write` 블록에 실험 필드 `mode`가 생겼습니다(#20098). 이 필드는 **`protobuf_message: io.prometheus.write.v2.Request`일 때만** 동작합니다. 기본값은 `none`(지금과 같은 동작)입니다.

| 값 | 요구 사항 | 동작 |
| --- | --- | --- |
| `none` (기본) | 없음 | 기존 Remote Write 2.0. 필드 구성에 제약 없음 |
| `stateless` | `--enable-feature=metadata-wal-records` **또는** `--enable-feature=type-and-unit-labels` | Content-Type에 `;mode=stateless`를 붙이고, 배치를 자체 완결로 만든다. `send_native_histograms` 기본 true. **클래식 히스토그램 float 시리즈, `Metadata.type`이 비어 있는 시리즈, 같은 샤드 배치에 짝이 없는 exemplar는 버린다** |
| `stateless-st` | 위 조건 + `--enable-feature=st-storage` | `stateless` 규칙 전부 + **시작 타임스탬프가 없는 누적(counter·histogram·summary `_sum`/`_count`) 시리즈를 버린다** |

출처는 태그 시점 `docs/configuration/configuration.md`의 `<remote_write>` 주석과 [Remote-Write 2.0 스펙 Modes](https://prometheus.io/docs/specs/prw/remote_write_spec_2_0/#modes)입니다. 스펙은 `stateless`를 "모든 TimeSeries 메시지를 자체 완결·타입 지정 상태로 만드는 모드"(exemplar를 샘플·히스토그램에 붙이고, 클래식 히스토그램을 NHCB로 바꾸고, `Metadata.type`을 항상 채움)로, `stateless-st`를 "누적 타입에 `start_timestamp` 요구를 더한 모드"로 정의합니다. 모드를 모르는 수신자는 **415 Unsupported Media Type으로 먼저 거절**할 수 있습니다.

```yaml
remote_write:
  - url: https://receiver.example/api/v1/write
    protobuf_message: io.prometheus.write.v2.Request
    mode: stateless
```

### 같은 릴리스의 Remote Write 변경

- **배치 안 exemplar 병합**(#20070): 배치 안에서 같은 시리즈의 `io.prometheus.write.v2.TimeSeries`에 exemplar를 붙입니다. `none`·`stateless`·`stateless-st` 모든 모드에 적용되고, `stateless`·`stateless-st`에서 exemplar 전송이 가능해진 이유입니다. `none` 모드에서 짝이 없는 exemplar는 버리지 않고 detached로 보냅니다.
- **필드별 메타데이터 지표**(#20107): `prometheus_remote_storage_samples_metadata_total`, `prometheus_remote_storage_histograms_metadata_total`에 `field`(`type`/`unit`/`help`) 라벨이 붙습니다. 실제로 어떤 메타데이터가 실려 나가는지 확인하는 지표입니다.
- **WAL 메타데이터 폴백**(#20223): `type-and-unit-labels`가 켜져 있고 `__type__`·`__unit__` 라벨이 비어 있으면 캐시된 WAL 메타데이터로 대체합니다.

## 2. 메타데이터 엔드투엔드

| 기능 | 플래그·조건 | 무슨 일이 일어나나 |
| --- | --- | --- |
| 메타데이터 리라벨링 (#20101) | `--enable-feature=metadata-relabeling` | `metric_relabel_configs`에서 `__type__`·`__unit__`·`__help__`를 읽고 고칠 수 있다. 빈 값으로 replace하면 해당 필드를 지운다. `labeldrop`·`labelkeep`으로는 메타데이터가 지워지지 않는다 |
| Recording Rule `metadata` (#20243) | `metadata-wal-records` 또는 `type-and-unit-labels` | 룰에 `metadata: {help, type, unit}` 블록을 쓰고, 켜져 있으면 그 값이 함께 기록된다 |
| 자동 추론 (#20274) | `--enable-feature=auto-recording-metadata` | Recording Rule 결과의 시리즈 메타데이터를 자동으로 추론 |
| 알림 라벨 정리 (#20407) | 기본 동작 | `Alert.Labels`·`ALERTS`·`ALERTS_FOR_STATE`에서 예약어 `__type__`·`__unit__`을 제거. 룰·그룹 `labels`에 직접 적어도 제거된다 |

```yaml
metric_relabel_configs:
  # 타입이 counter인 시리즈만 남기기
  - source_labels: [__type__]
    regex: counter
    action: keep
  # 타입 지정이 없는 시리즈에 counter를 채워 넣기
  - target_label: __type__
    replacement: counter
```

주의할 점 두 가지입니다.

1. `__type__`·`__unit__`·`__help__`를 **임시 라벨 이름으로 이미 쓰고 있었다면** 이 기능을 켜는 순간 동작이 달라집니다(릴리스 노트가 직접 경고합니다).
2. `metadata-relabeling`만 켜면 이 라벨들은 **relabel 단계에서만** 보이고 TSDB에는 저장되지 않습니다. 시리즈 라벨로 남기려면 `type-and-unit-labels`가 따로 필요합니다. `__help__`는 그 플래그를 켜도 메타데이터로만 남습니다.

## 3. PromQL과 히스토그램

### 점(.)·UTF-8 이름 (기본 허용)

```promql
# 3.16까지 (따옴표 셀렉터)
{"http.server.request.duration", "service.name"="api"}

# 3.17 (같은 시리즈를 고르는 같은 표현)
http.server.request.duration{service.name="api"}
```

| 이름 | 첫 글자 | 이후 글자 |
| --- | --- | --- |
| 메트릭 | Unicode letter, `_`, `:` | Unicode letter, ASCII 숫자, `_`, `:`, `.` |
| 라벨 | Unicode letter, `_` | Unicode letter, ASCII 숫자, `_`, `.` |

- 점은 **그냥 이름 문자**입니다. `resource.k8s.namespace`, `target.info`에 네임스페이스·필드 접근 같은 의미는 없습니다. 연속·끝 점(`foo..bar`, `foo.`)도 허용됩니다.
- 맨 앞이 점이나 숫자인 이름(`.5`), 결합 문자, 비ASCII 숫자, 이모지, 공백, 그 밖의 구두점은 **따옴표가 필요**합니다.
- `Inf`·`NaN`·`5m`은 여전히 숫자·기간 리터럴입니다. 이런 이름은 `{"Inf"}`, `{"NaN"}`, `{"5m"}`처럼 따옴표로 골라야 하고, `Inf.total`·`NaN.total`은 메트릭 이름입니다.
- 이름은 정규화·대소문자 접기 없이 그대로 유지됩니다(Latin `a`와 Cyrillic `а`는 다른 이름, precomposed `ö`는 따옴표 없이 가능하지만 `o`+결합 다이어레시스는 따옴표 필요).
- **출력은 여전히 따옴표가 기본**입니다. `--enable-feature=promql-unquoted-utf8-names`는 *출력만* 바꾸고 입력 허용과는 무관합니다. 저장된 룰 파일이 갑자기 바뀌지 않게 하려는 선택입니다(3.x 호환).
- **저장·수집 검증·텍스트 exposition·메트릭 이름 변환은 바뀌지 않습니다.** 넓어진 건 쿼리 문법입니다.

### 나머지

- **비트 연산자**(#19827): `bitand`, `bitor`, `bitxor`가 이항 연산자로 추가됐습니다.
- **NHCB 클래식 조회**(#18048): `--enable-feature=promql-native-histograms-as-classic`을 켜면 custom bucket 네이티브 히스토그램을 클래식 히스토그램처럼 조회합니다.
- **OpenMetrics 2.0 RC 스크레이프**(#20091): `--enable-feature=openmetrics2`를 켜면 `application/openmetrics-text;version=2.0.0-rc`를 받습니다.
- **성능**(#20353 등): `rate`·`increase`·`resets`·`changes`가 슬라이딩 윈도를 증분으로 스캔하고, `matrixIterSlice`의 스텝별 float 슬라이스 이동이 사라집니다. 값은 그대로지만 넓은 범위 쿼리의 비용이 줄어드는 종류의 변경입니다.

## 4. 업그레이드 체크리스트 (RC)

1. **프로덕션은 3.16 유지.** `v3.17.0-rc.0`은 pre-release이고 릴리스 노트도 테스트용이라고 적습니다. 스테이징에서만 켭니다.
2. **플래그 조합을 먼저 고정.** `metadata-relabeling` / `metadata-wal-records` / `type-and-unit-labels` / `st-storage` / `promql-native-histograms-as-classic` / `openmetrics2` / `promql-unquoted-utf8-names` 중 무엇이 켜져 있는지에 따라 전송 필드와 라벨 노출이 달라집니다.
3. **`mode`는 `protobuf_message`가 v2일 때만.** 기본값 `prometheus.WriteRequest`인 채로 `mode`를 넣으면 기대한 동작이 나오지 않습니다.
4. **버려지는 데이터를 먼저 센다.** `stateless`는 클래식 히스토그램 float·타입 미지정 시리즈·짝 없는 exemplar를, `stateless-st`는 시작 타임스탬프 없는 누적 시리즈를 버립니다. 켜기 전과 후의 시리즈 수를 비교하세요.
5. **수집 이름 검증을 확인.** `metric_name_validation_scheme: legacy`면 점·UTF-8 이름이 그대로 저장되지 않습니다. OTel 계열 이름을 그대로 쓰려면 `utf8`이어야 합니다.
6. **룰·대시보드 diff를 본다.** 쿼리 입력은 넓어졌지만 출력은 따옴표 기본이라, 기존 룰 파일을 다시 저장했을 때 diff가 나오면 그건 다른 이유입니다.
7. **전송 상태를 지표로 확인.** `prometheus_remote_storage_samples_metadata_total{field="type"}` 같은 지표로 실제 전송을 봅니다(#20107).

```bash
# 실행 중인 Prometheus에서 바로 확인 (읽기 전용 GET)
bash check_prom_317_readiness.sh --url http://localhost:9090

# 설정 파일만으로 확인
bash check_prom_317_readiness.sh --config /etc/prometheus/prometheus.yml
```

## 5. 점검 스크립트

`check_prom_317_readiness.sh`는 **읽기 전용**입니다. Prometheus를 바꾸지 않고, `/api/v1/status/buildinfo`·`/flags`·`/config`를 GET하거나 넘겨받은 설정 파일을 읽습니다.

- 버전과 pre-release 여부
- 관련 feature flag 상태와 조합 경고(`stateless`인데 메타데이터 플래그가 없음, `stateless-st`인데 `st-storage`가 없음)
- `remote_write.mode` 값과 `protobuf_message` 일치 여부
- 수집 이름 검증 방식(`legacy`/`utf8`)

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/51_prometheus_v317_rc/check_prom_317_readiness.sh
bash check_prom_317_readiness.sh --self-test      # 판정 로직 13건
bash check_prom_317_readiness.sh --url http://localhost:9090
```

`--self-test`는 네트워크 없이 픽스처로 13개 판정(버전 비교, 플래그 조합, 모드·v2 불일치, legacy 검증)을 확인합니다. 2026-12-06 기준 13/13 통과했습니다.

## 6. 사실 확인 표

| 항목 | 값·조건 | 출처 |
| --- | --- | --- |
| 공개 시각 | 태그 이름 `2026-11-30`, 릴리스 페이지 공개 `2026-12-01 14:55 UTC`, `prerelease: true` | GitHub Releases API |
| 규모 | PR 188 · 파일 362 · `+41,942/-20,606` · "최근 다섯 번의 마이너 중 최대" · 기여자 71(첫 기여 36) | 릴리스 노트 본문 |
| `mode` 필드 | `none`/`stateless`/`stateless-st`, v2 Request에서만, 기본 `none` | `docs/configuration/configuration.md` `<remote_write>` 주석, #20098 |
| `stateless` 요구 | `metadata-wal-records` 또는 `type-and-unit-labels` | 같은 주석 |
| `stateless-st` 요구 | 위 + `st-storage` | 같은 주석 |
| `stateless`가 버리는 것 | 클래식 히스토그램 float 시리즈, 타입 미지정 시리즈, 배치 안에서 짝이 없는 exemplar | 같은 주석 |
| 모드 정의 | 자체 완결 TimeSeries(type·exemplar·NHCB), `stateless-st`는 누적 타입 `start_timestamp` 요구, 모르는 모드는 415 | Remote-Write 2.0 스펙 Modes |
| 메타데이터 리라벨링 | `--enable-feature=metadata-relabeling`, `__type__`·`__unit__`·`__help__`, 빈 값 replace로 삭제, `labeldrop`/`labelkeep`은 메타데이터 미삭제 | `docs/configuration/configuration.md` `<metric_relabel_configs>` |
| Recording Rule metadata | `metadata: {help, type, unit}`, `metadata-wal-records` 또는 `type-and-unit-labels` 필요 | #20243 릴리스 노트 |
| 알림 라벨 | `Alert.Labels`·`ALERTS`·`ALERTS_FOR_STATE`·룰/그룹 `labels`에서 `__type__`·`__unit__` 제거 | #20407 |
| PromQL 이름 규칙 | 첫 글자/이후 글자 표, 따옴표 필요한 경우, `Inf`·`NaN`·기간 리터럴 예외, 정규화 없음 | `docs/querying/basics.md` "Metric and label names" |
| 출력 기본값 | 따옴표 유지, `promql-unquoted-utf8-names`는 출력만 | 같은 문서, 커밋 `a3bd20c` "restore conservative name printing by default" |
| 보안 | Go 1.26.10(`CVE-2026-111943`), x/net v0.62.0(`CVE-2026-78661`/`CVE-2026-97045`), `/graph` 오픈 리다이렉트 | 릴리스 노트 `[SECURITY]` 3건 |

### 확인하지 못한 것

- 이 릴리스에 대한 독립 언론·블로그 보도를 교차 확인하지 않았습니다(검색 API가 응답하지 않았습니다). 위 표의 값은 모두 1차 소스(릴리스 노트·태그 시점 문서·프로토콜 스펙)만으로 확인한 것입니다.
- `stateless` 모드에서 exemplar가 실제로 얼마나 붙는지는 실환경 측정값이 없습니다. #20107 지표로 직접 재야 합니다.
- 3.17.0 정식 릴리스 일정은 공개되지 않았습니다.
