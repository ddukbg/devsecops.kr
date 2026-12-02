# 런타임 보안 3건 — Django4Shell · Istio 1.30.9 · Node.js 12/9 예고

[English](README_en.md) | 한국어

2026년 12월 2일에 나온 런타임 취약점과 패치 예고 세 건입니다. **Django4Shell(`CVE-2026-124827`)**은 GeoDjango의 `RasterField` 폼 처리에서 서버 파일이 쓰이고 원격 코드 실행까지 이어질 수 있는 문제이고, **Istio 1.30.9**는 7건의 CVE를 고친 보안 릴리스, **Node.js**는 12월 9일로 예고된 보안 릴리스입니다.

확인 기준일: **2026-12-03 (KST)**. Django 7건의 CVSS는 Django 정책상 등급(high·moderate·low)과 외부 집계 점수가 서로 다릅니다. 아래 표에 둘 다 적었고, 다른 값은 `미확인·주의`에 모았습니다.

## 한눈에 보기

| 대상 | 무슨 일이 일어나나 | 조건 | 지금 할 일 |
| --- | --- | --- | --- |
| Django 6.1 / 6.0 / 5.2 | `RasterField`에 넣은 JSON을 GDAL이 받아, 공격자가 정한 이름으로 파일을 씀. 다음 워커 시작 때 `sitecustomize.py`가 import되며 실행 | staff 계정 + PostGIS `RasterField` + Admin·`ModelForm` 노출 + `EHdr` 드라이버 + 쓰기 가능한 작업 디렉터리 | 6.1.4 / 6.0.11 / 5.2.20으로 올리고 폼 노출 여부 확인 |
| Istio 1.30 ~ 1.32 | `istiod`를 인증 없이 종료시키거나, 외부 서명자 구성에서 다른 네임스페이스 TLS 키를 받아감 | 15010 포트 노출(첫 번째), `istio-csr` 같은 외부 서명자(두 번째) | 1.30.9 / 1.31.5 / 1.32.1로 올리고 ambient 정책 재검토 |
| Node.js 22 / 24 / 26 | 12월 9일 보안 릴리스 예고, 최고 심각도 HIGH | 세 라인 모두 해당, EOL 라인은 릴리스 때마다 영향 | 9일 이후 패치본 확인, 지금은 버전만 확인 |

## 1. Django4Shell — `CVE-2026-124827`

- 공개: 2026-12-02, Django weblog(작성 Jacob Walls). 수정본 **6.1.4 · 6.0.11 · 5.2.20**, 영향받는 브랜치는 main · 6.1 · 6.0 · 5.2입니다.
- 이름과 점수: 제보자 Mohammed(K.) Fathy(Robusta Technology Group)가 `Django4Shell`로 명명. Django 정책 등급은 **high**, 외부 집계는 The Hacker News 9.0 · SecurityOnline 8.8입니다. 점수가 갈리는 이유는 공개된 CVSS 벡터가 한 곳뿐이어서입니다.
- 선행 이슈: 2026-08 `CVE-2026-15307`(공간 룩업의 래스터 파싱, 서버 파일 쓰기), 2026-10 `CVE-2026-87890`(같은 모듈 SSRF)를 고친 뒤에도 **`RasterField` 할당 경로에는 같은 검사가 걸리지 않았습니다.**

### 왜 터지나

1. `RasterField`는 `ModelForm`·Admin에서 기본 폼 필드인 `CharField`로 내려갑니다(`editable` 기본값이 True였습니다).
2. 폼 검증 중에 입력 문자열이 그대로 `GDALRaster`로 넘어갑니다. 조회 경로에 붙어 있던 `check_raster_lookup_value()` 같은 검사는 이 경로에서 실행되지 않습니다.
3. GDAL의 기본 `EHdr` 드라이버는 사용자가 정한 `name`으로 파일을 씁니다. 작업 디렉터리(프로젝트 루트)는 웹 서버 사용자에게 쓰기 가능하고 보통 `sys.path`에 들어 있습니다.
4. 이 과정이 **`form.is_valid()` 안에서** 끝납니다. DB에 저장되지 않고 `model.save()`도 호출되지 않습니다.
5. 다음 `runserver` 리로드, gunicorn 워커 fork, cron 실행, subprocess 기동 때 Python이 `sitecustomize.py`를 자동으로 import하면서 웹 서버 OS 사용자 권한으로 실행됩니다. `site-packages`에 `.pth`를 떨어뜨리는 경로도 있습니다.

공격자는 대상 경로, 파일 내용, 파일 이름을 모두 조작할 수 있어 애플리케이션 소스를 덮어쓰거나 정적 디렉터리에 웹셸을 두거나 설정 파일을 망가뜨릴 수 있습니다.

### 실제 발동 조건

| 조건 | 기본값으로 충족되나 | 비고 |
| --- | --- | --- |
| staff 인증 | 필요 | 제보자 표현으로 "주요 요구사항". 슈퍼유저가 아니어도 staff면 됩니다 |
| `django.contrib.gis` + `RasterField` 모델 | 아님 | **`RasterField`는 PostGIS에서만 구현됩니다. `GeometryField`는 영향 없음** |
| Admin 또는 `ModelForm`·쓰기 가능한 serializer 노출 | 거의 항상 | 모델을 admin에 등록하면 자동 생성됩니다 |
| GDAL `EHdr` 드라이버 | 거의 항상 | apt·yum·Homebrew·conda 기본 빌드에 포함 |
| 쓰기 가능한 작업 디렉터리 | 거의 항상 | 프로젝트 루트가 기본 |

2026-12-02 기준 **야생 악용과 무기화된 공개 PoC는 확인되지 않았습니다.** Django도 릴리스 노트에 악용 정황을 적지 않았습니다.

### 수정 내용과 남는 것

- `RasterField`의 `editable` 기본값이 `False`가 되어, 명시적으로 포함하지 않으면 `ModelForm`에서 빠집니다.
- `dict`나 JSON 문자열로 기본이 아닌 드라이버를 지정하면 `GDALException`을 던집니다. 다른 드라이버가 필요하면 `GDALRaster`로 감싸 신뢰하는 값임을 표시해야 합니다.
- 이 예외는 **서버 파일 쓰기만** 막습니다. 신뢰할 수 없는 입력을 `RasterField`에 할당하면 SSRF는 여전히 가능하다고 Django가 명시했습니다.
- 패치 뒤에도 ① 에디터·폼에서 `RasterField`를 직접 노출하는 커스텀 코드가 있는지 ② 웹 서버 사용자에게 애플리케이션 코드 디렉터리가 쓰기 가능한지 확인하는 편이 좋습니다. ②는 이 취약점과 무관하게도 상시 점검 항목입니다.

### 같은 릴리스의 나머지 6건

| CVE | Django 등급 | 외부 점수 | 내용 |
| --- | --- | --- | --- |
| `CVE-2026-132092` | high | 9.8 | `range`·`in` 룩업 SQL 인젝션. `__range`는 우변 값이 3개 이상일 때, `__in`은 양방향 transform일 때. 이번에 `range`는 정확히 2개만 받도록 바뀜 |
| `CVE-2026-115868` | moderate | 6.1 | `truncatechars_html`·`Truncator.chars(html=True)` XSS |
| `CVE-2026-132809` | low | 5.3 | `OGRGeometry.wkb` 4GB 초과 지오메트리 힙 버퍼 오버플로 |
| `CVE-2026-125673` | low | 3.7 | `build_absolute_uri()` 점 세그먼트 정규화로 캐시 포이즈닝. 기존 캐시는 무효화되지 않음 |
| `CVE-2026-119642` | low | 2.7 | admin changelist `pk` 별칭으로 정보 열람 |
| `CVE-2026-127929` | low | 2.7 | admin changelist 역참조로 정보 열람(Django 5.0.3 회귀) |

`CVE-2026-132092`는 외부 집계 점수가 9.8로 Django4Shell보다 높습니다. Django4Shell만 보고 올리면 같은 릴리스에서 이 SQL 인젝션도 함께 닫히니, 어느 쪽이든 업그레이드가 답입니다. 캐시 포이즈닝(`CVE-2026-125673`)은 업그레이드 뒤 영향받은 캐시를 지워야 합니다.

## 2. Istio 1.30.9 — `ISTIO-SECURITY-2026-010`

- 공개: 2026-12-02. 영향 범위는 **1.30.0–1.30.8 · 1.31.0–1.31.4 · 1.32.0**, 수정본은 **1.30.9 · 1.31.5 · 1.32.1**입니다.

| GHSA | CVSS | 무엇을 하나 | 영향 조건 |
| --- | --- | --- | --- |
| `GHSA-r567-vfff-9c27` | 8.6 | 구독한 적 없는 타입에 대한 xDS NACK으로 `istiod`가 nil 참조 후 종료. 반복하면 메시 전체 설정 배포·인증서 발급·주입/검증 웹훅이 멈춤 | **모든 설치가 잠재 영향**. 15010 포트에 자격증명 불필요(15012는 워크로드 신원 필요) |
| `GHSA-jjv7-h974-mjch` | 8.2 | CSR SAN을 복사하는 외부 서명자에서, 잘못 인코딩한 SAN으로 다른 서비스 계정 행세. SDS로 다른 네임스페이스 TLS 개인키, `istio-csr` 구성에서는 mesh CA 서명키까지 | `istio-csr` + cert-manager CA Issuer 같은 외부 서명자 사용 시 |
| `GHSA-vwc3-94w5-r373` | 7.7 | Gateway API 비활성(`PILOT_ENABLE_GATEWAY_API=false`) 상태에서 네임스페이스 권한만으로 `istiod` 크래시 루프 | 해당 설정 + 네임스페이스 단위 권한 사용자 |
| `GHSA-7vw6-2xxx-fch6` | 7.7 | `RequestAuthentication`의 `jwksUri`를 큰 응답 엔드포인트로 돌려 `istiod` OOM | `RequestAuthentication` 생성·수정 권한이 있는 사용자 |
| `GHSA-g435-phf9-7g5m` | 7.7 | 엔드포인트 없는 `DNS`·`DNS_ROUND_ROBIN` `ServiceEntry`로 waypoint 네임스페이스의 `istiod` 종료 | waypoint 사용 + `ServiceEntry` 생성 권한 |
| `GHSA-2crx-44xc-8wq7` | 6.8 | ambient `ztunnel`이 `AuthorizationPolicy`의 `trustDomains`·`notTrustDomains`·`source.trustDomain`을 적용하지 않고 `principals`의 신뢰 도메인 별칭도 확장하지 않음. DENY 미적용, ALLOW가 제외하려던 신원 허용 | ambient 모드 + 해당 필드를 쓰는 정책. 사이드카·waypoint는 미영향 |
| `GHSA-94hp-7c48-x2x3` | 6.4 | 내부 전용 `internal.istio.io/gateway-semantics`·`internal.istio.io/service-account-name` 주석으로 검증 동작 변경·권한 상승 | Istio 리소스를 만들 수 있는 사용자 |

같은 릴리스에서 Istio CA의 `CA_TRUSTED_NODE_ACCOUNTS` 경로가 메시 신뢰 도메인이 아닌 다른 SPIFFE 도메인의 위장 신원을 받아들이던 문제도 함께 고쳤습니다.

### 올리기 전에 볼 것

1. ambient 모드라면 `AuthorizationPolicy`의 `trustDomains`·`principals`를 쓴 정책을 먼저 봅니다. 이번 수정으로 매칭 범위가 달라져 **DENY가 더 넓게 걸릴 수 있습니다**. 올린 뒤 상태를 다시 확인합니다.
2. `RequestAuthentication`의 JWKS 응답이 1MiB를 넘으면 이제 거부됩니다. 넘는 응답을 쓴다면 `PILOT_JWKS_RESOLVER_MAX_RESPONSE_BYTES`를 조정합니다.
3. `internal.istio.io/gateway-semantics`, `internal.istio.io/service-account-name` 주석이 붙은 리소스는 **다음 업데이트 때 검증에 실패**합니다. 미리 제거합니다.

## 3. Node.js — 12월 9일 보안 릴리스 예고

- 원문: nodejs.org vulnerability notice. **2026-12-09(수) 또는 그 직후** 26.x · 24.x · 22.x 릴리스가 나옵니다.
- 세 라인 모두 최고 심각도 HIGH입니다. EOL 라인은 보안 릴리스 때 항상 영향을 받는다고 명시돼 있습니다.
- 예고 단계라 **어떤 취약점인지, CVE 번호가 무엇인지는 아직 공개되지 않았습니다.** 릴리스 노트가 나온 뒤 확인해야 합니다.
- 지금 할 수 있는 일은 ① 운영 중인 런타임이 22·24·26 중 어디인지 ② EOL 라인(20 이하)을 쓰는 워크로드가 있는지 확인하는 것입니다. Docker 이미지 태그, Lambda·Cloud Run 런타임, CI 러너 이미지까지 같이 봐야 합니다.

## 점검 스크립트

`check_runtime_stack.sh`는 읽기 전용입니다. 아무것도 설치·수정·삭제하지 않고 현재 상태만 출력합니다.

```bash
bash check_runtime_stack.sh                  # 현재 디렉터리 기준
bash check_runtime_stack.sh --path /srv/app  # Django 프로젝트 경로 지정
bash check_runtime_stack.sh --csv            # 요약만
```

확인 항목:

- **Django**: `django` 버전, 6.1.4·6.0.11·5.2.20 미만 여부, `RasterField` 사용 위치, `admin.py`·`forms.py`에서의 노출, 웹 사용자 기준 앱 디렉터리 쓰기 가능 여부
- **Istio**: `istioctl` 또는 클러스터의 `istiod` 이미지 태그, ambient `AuthorizationPolicy`의 `trustDomains`·`principals` 사용, `internal.istio.io/*` 주석이 붙은 리소스
- **Node.js**: `node -v`와 라인 판정, 22·24·26 여부와 EOL 여부

이 스크립트는 클러스터에 읽기 권한이 필요합니다(`kubectl`). 권한이 없으면 해당 항목은 `SKIP`으로 남고 나머지는 계속 돕니다.

## 미확인·주의

- Django4Shell의 CVSS는 8.8과 9.0으로 갈립니다. 어느 쪽도 Django 공식 문서에는 점수로 적혀 있지 않고, 정책 등급만 high입니다.
- `CVE-2026-124827`의 실제 익스플로잇 코드는 공개되지 않았습니다. "재현 가능"은 제보자와 분석 기사 기준입니다.
- Istio 1.30.9의 나머지 버그 수정 목록(CNI 체이닝, 멀티클러스터 등)은 이 문서에서 다루지 않았습니다. 릴리스 노트 원문을 보세요.
- Node.js 12월 9일 릴리스의 취약점 내용은 아직 없습니다. 9일 이후 이 문서를 갱신해야 합니다.
- 이 문서의 어떤 내용도 특정 조직의 패치 결정을 대신하지 않습니다. 버전 확인은 실제 환경에서 하세요.

## 출처

- Django: [Django security releases issued: 6.1.4, 6.0.11, and 5.2.20](https://www.djangoproject.com/weblog/2026/dec/02/security-releases/) (2026-12-02)
- Django4Shell 분석: [The Hacker News](https://thehackernews.com/2026/12/new-django4shell-vulnerability-enables.html) (2026-12-02), [SecurityOnline](https://securityonline.info/django4shell-cve-2026-124827-django-rce-explained/) (2026-12-02)
- Istio: [Announcing Istio 1.30.9](https://istio.io/latest/news/releases/1.30.x/announcing-1.30.9/), [ISTIO-SECURITY-2026-010](https://istio.io/latest/news/security/istio-security-2026-010/) (2026-12-02)
- Node.js: [Wednesday, December 9, 2026 Security Releases](https://nodejs.org/en/blog/vulnerability/december-2026-security-releases)
