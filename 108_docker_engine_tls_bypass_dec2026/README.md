# Docker Engine DNS 혼선으로 레지스트리 TLS 검증이 꺼지는 취약점 — CVE-2026-92543 / GHSA-7cfq-22r6-qp73 (Docker Engine < 29.8.2)

[한국어](README.md) | [English](README_en.md)

Docker Engine은 레지스트리 호스트 이름을 `insecure`로 판정할 때 **DNS 답변 중 하나라도** 내부 CIDR(`127.0.0.0/8`, `::1/128`)에 들어가면 그 호스트 전체를 insecure로 봤습니다. 그런데 실제 연결은 CIDR에 걸린 주소가 아니라 **호스트 이름을 다시 풀어서(dial)** 맺어졌습니다. 그래서 DNS 응답에 `127.0.0.1`과 공격자 IP를 함께 넣으면, Docker는 레지스트리를 insecure로 분류해 **인증서 검증을 끄고 HTTP 폴백까지 허용**하고, 실제 연결은 공격자 호스트로 갑니다. 결과적으로 `X-Registry-Auth` 레지스트리 자격증명이 노출되거나, 신뢰하던 이미지 태그가 공격자 manifest·레이어로 바뀔 수 있습니다.

> 한 줄 요약: **Docker Engine 29.8.2(2026-09-30)에서 고쳤지만, 2026-12-26 기준 Debian `docker.io`(bookworm·trixie·sid)와 Ubuntu `docker.io`/`docker.io-app`은 아직 패치가 없습니다. 야생 악용과 공개 PoC는 확인되지 않았고, 조건은 경로상 DNS 응답을 바꿀 수 있어야 하는 것입니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| CVE / GHSA | **CVE-2026-92543** (CNA Docker Inc., 2026-10-07 공개) · **GHSA-7cfq-22r6-qp73** (moby/moby, 2026-10-01) |
| 이름 | Docker Engine insecure-registry fallback via malicious DNS responses |
| 심각도 | **CVSS 4.0 7.6 High** (`CVSS:4.0/AV:N/AC:H/AT:P/PR:N/UI:P/VC:H/VI:H/VA:N/SC:N/SI:N/SA:N`) · **CVSS 3.1 7.4 High** (Red Hat·Amazon Linux, `AV:N/AC:H/PR:N/UI:N/S:U/C:H/I:H/A:N`, Important) · CWE-295 / CWE-319 |
| 영향 버전 | Docker Engine `< 29.8.2` · `github.com/moby/moby/v2 < v2.0.0-beta.25` · `github.com/docker/docker <= 28.5.2`(이 모듈 라인은 패치 없음) |
| 패치 | **Docker Engine 29.8.2** (2026-09-30) · `v2.0.0-beta.25` · 수정 커밋 `db9f143`(master) / `fa42933`(체리픽) |
| 원인 | `isCIDRMatch()` any-match(하나라도 걸리면 true) + 전송 계층이 호스트 이름을 다시 resolve |
| 영향 | `X-Registry-Auth` 자격증명 유출 · 이미지 태그 바꿔치기(로컬 이미지 저장소의 manifest·레이어 교체) |
| 배포판 | Debian `docker.io` **unfixed**(bookworm·trixie·sid vulnerable) · Ubuntu `docker.io`/`docker.io-app` **Needs evaluation** · Alpine `29.8.2-r0` 패치 · Amazon Linux `ALAS2023-2026-3266` 패치 |
| 악용 상황 | 야생 악용·CISA KEV 미등재(2026-12-25 확인) · 공개 PoC 확인 안 됨 · EPSS 0.087%(0백분위) |
| 제보 | Adam Korczynski (ADA Logics) |
| 점검 스크립트 | 읽기 전용 `check_docker_tls_exposure.sh` (`--self-test` **58/58**, `--json`, `--quiet`, 종료 코드 0/1/2, 네트워크 호출 없음) |
| DM 키워드 | `DOCKERTLS` |

## 1. 무슨 일인가 — 원리

GHSA-7cfq-22r6-qp73 설명(원문 요약):

- `loadInsecureRegistries()`가 `insecure-registries` 설정이 없어도 **기본값으로 `127.0.0.0/8`과 `::1/128`을 insecure CIDR에 넣습니다**(v2.0.0-beta.24 `daemon/pkg/registry/config.go` L142–146).
- `isCIDRMatch()`는 호스트 이름의 **모든 IP를 resolve한 뒤 하나라도** insecure CIDR에 들면 `true`를 반환했습니다(any-match, L256–258).
- 그런데 HTTP 전송 계층은 CIDR과 일치한 주소가 아니라 **호스트 이름을 다시 dial**합니다.
- 따라서 DNS 답변 집합에 **루프백 IP 하나 + 비루프백(공격자) IP 하나**만 들어가면, Docker는 그 레지스트리를 insecure로 분류해 **TLS 인증서 검증을 끄고 HTTP 폴백을 켭니다**. 실제 연결은 공격자 호스트로 맺어집니다.

**일상 비유**: 같은 집 주소에 "본인 집"과 "도둑 집"을 같이 적어 뒀더니, 경비원이 주소 목록에 본인 집이 하나 있단 이유로 **신분증 검사를 아예 꺼버린** 셈입니다. 문은 결국 도둑 집으로 열립니다.

### 수정 내용 (커밋 `db9f143`, 2026-09-07, 29.8.2에 반영)

> `daemon/pkg/registry: require all resolved addresses to be insecure`
> "Only consider a registry insecure through CIDR matching when **all** of its resolved IP addresses match a configured insecure subnet."

`isCIDRMatch()`가 이제 **모든** resolve 결과가 insecure CIDR 안에 있을 때만 `true`를 반환합니다. 하나라도 바깥 주소가 있으면 그 레지스트리는 secure로 취급합니다.

### 29.10.0의 기본값 변경 (같은 취약점은 아니지만 운영에 영향)

Docker Engine **29.10.0**(2026-11-16, moby/moby#53868)부터는 `insecure-registries`를 **명시적으로 설정하면** loopback 주소를 자동으로 insecure로 보지 않습니다. `"insecure-registries": []`로 두면 기본 loopback 허용 자체를 끕니다. (설정을 아예 넣지 않으면 이전처럼 loopback이 기본 insecure입니다.)

## 2. 영향

- **레지스트리 자격증명 노출**: `docker pull`·`push` 때 `X-Registry-Auth`로 전달되는 자격증명이 유효하지 않은 인증서를 가진 공격자 호스트로 전송될 수 있습니다.
- **이미지 태그 바꿔치기**: 신뢰하던 태그가 공격자가 조작한 manifest·레이어로 로컬 이미지 저장소에 들어갈 수 있습니다.
- **신뢰한 CA·사내 TLS로도 막히지 않음**: 호스트 이름이 loopback으로도 풀리는 순간 Docker 설정이 "인증서 검증 없는 연결 허용" 상태가 되기 때문입니다(advisory Workarounds).
- **`insecure-registries` 항목 삭제로는 부족**: `127.0.0.0/8`·`::1/128`이 기본으로 insecure에 들어가므로 설정을 비워도 그대로입니다.
- **임시 조치**: ① 신뢰하는 DNS 또는 `/etc/hosts`로 레지스트리 이름을 실제 주소에 고정(loopback으로도 풀리지 않게) ② Docker 데몬의 아웃바운드를 신뢰하는 레지스트리로만 제한. ③ 이미지는 가능하면 **digest**로 참조(바꿔치기 방어용 심층 대비책일 뿐, 자격증명 노출은 막지 못함).

## 3. 발동 조건과 예외

- **성립 조건**: 공격자가 Docker 데몬의 레지스트리 이름 해석 경로에서 DNS 응답을 바꿀 수 있어야 합니다(DNS 변조·캐시 포이즈닝·하이재킹·악성 리졸버 등). CVSS의 `Attack Complexity: High`, `Attack Requirements: Present`가 이 조건을 반영합니다.
- **CVSS 4.0 기준**: `AV:N / AC:H / AT:P / PR:N / UI:P / VC:H / VI:H / VA:N` — 사용자 상호작용(이미지 pull 등)이 수동적으로 필요합니다.
- **해당 환경**: Docker Engine `< 29.8.2`(Docker CE 28.x 포함) — 컨테이너 런타임으로 Podman·CRI-O만 쓰는 호스트는 Docker Engine 데몬이 아니므로 해당 없음(Red Hat Statement). 다만 Moby 클라이언트 로직을 포함한 일부 플랫폼 유틸리티는 영향받을 수 있습니다.
- **미해당으로 보이는 경우**: `github.com/moby/moby/v2` Go 모듈을 v2.0.0-beta.25 이상으로 쓰는 임베디드 사용, 29.8.2 이상으로 업그레이드한 호스트.

## 4. 버전·배포판 패치 현황 (2026-12-26 조회)

| 대상 | 상태 | 고정 버전 / 비고 |
| --- | --- | --- |
| Docker Engine (Docker CE) | 패치 | **29.8.2** (2026-09-30) 이상. 최신 29.10.2 (2026-12-10) |
| `github.com/moby/moby/v2` (Go) | 패치 | `v2.0.0-beta.25` 이상 |
| `github.com/docker/docker` (Go) | 패치 없음 | 영향 `<= 28.5.2`, 이 모듈 라인은 패치가 없고 `moby/moby/v2`로 이동 |
| **Debian `docker.io`** | **미패치** | bookworm `20.10.24+dfsg1-1+deb12u1` vulnerable · trixie `26.1.5+dfsg1-9+deb13u1` vulnerable(`<no-dsa> Minor issue`) · forky/sid `28.5.2+dfsg4-5` vulnerable · unstable **unfixed** · Debian 버그 `#1156387`(2026-12-04 등록) |
| **Ubuntu `docker.io` · `docker.io-app`** | **미패치** | 16.04~26.10 전 릴리스 `Needs evaluation` (2026-10-17 갱신) |
| Alpine `docker` | 패치 | `29.8.2-r0` (edge-community, 3.24-community) |
| Amazon Linux 2023 `docker` | 패치(백포트) | `ALAS2023-2026-3266` · `docker 25.0.18-1.amzn2023.0.1` (2026-10-26) |
| Amazon Linux 2 / 2027 Preview | 패치(백포트) | `ALAS2DOCKER-2026-152`, `ALAS2ECS-2026-148`, `ALAS2NITRO-ENCLAVES-2026-124`, `ALAS2027-2026-237`/`-305` · `nerdctl`은 Not Affected |
| Red Hat | Impact: Important (CVSS 3.1 7.4) | 코어 런타임은 Podman/CRI-O, Moby 클라이언트 로직을 쓰는 일부 유틸리티만 노출 |

> 배포판 확인 방법: `apt policy docker.io docker-ce` · `docker version --format '{{.Server.Version}}'` · `apk info -v docker` · `rpm -q docker`.

## 5. 지금 할 일

```bash
# 1) 내 도커 버전 확인 (서버·클라이언트)
docker version --format 'client={{.Client.Version}} server={{.Server.Version}}'
# 배포판 패키지라면
dpkg-query -W -f='${Package} ${Version}\n' docker.io docker.io-app docker-ce docker-ce-cli 2>/dev/null
apk info -v docker 2>/dev/null
rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}\n' 2>/dev/null | grep -iE '^docker|^moby'

# 2) 데몬 설정·DNS 경로 확인
cat /etc/docker/daemon.json 2>/dev/null
grep -R -- '--insecure-registry' /etc/systemd/system/docker*.service /etc/systemd/system/docker.service.d/ /etc/default/docker /etc/sysconfig/docker 2>/dev/null
cat /etc/hosts; cat /etc/resolv.conf
```

1. **Docker Engine을 29.8.2 이상으로 업그레이드**(최신 29.10.2). Ubuntu/Debian `docker.io`를 쓰면 아직 패치가 없으니 Docker 공식 저장소의 `docker-ce`로 전환하거나, 아래 임시 조치를 먼저 적용합니다.
2. **임시 조치**: 레지스트리 호스트 이름이 loopback으로 풀리지 않도록 신뢰하는 DNS 또는 `/etc/hosts`에 고정하고, 데몬 아웃바운드를 신뢰하는 레지스트리로만 제한합니다. `insecure-registries`를 비우거나 사내 CA를 넣는 것으로는 막히지 않습니다.
3. **이미지는 digest로 고정**하고, 노출 가능성이 있는 레지스트리 자격증명은 교체합니다.
4. **29.10 이상**이면 `daemon.json`에 `"insecure-registries": []`를 두어 기본 loopback 허용을 끌 수 있습니다(로컬 HTTP 레지스트리를 쓴다면 필요한 주소만 명시).

## 6. 점검 스크립트 — `check_docker_tls_exposure.sh`

읽기 전용 · 네트워크 없음 · `docker` 실행 없음. 패키지 DB(dpkg/apk/rpm 목록 파일)와 `/etc/docker/daemon.json`, systemd 유닛, `/etc/hosts`, `/etc/resolv.conf`만 읽습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/108_docker_engine_tls_bypass_dec2026/check_docker_tls_exposure.sh
bash check_docker_tls_exposure.sh --self-test          # 58/58
bash check_docker_tls_exposure.sh --json               # 현재 호스트
bash check_docker_tls_exposure.sh --engine-version 29.8.1
bash check_docker_tls_exposure.sh --root /mnt/host --quiet
```

- 종료 코드: `0` HIGH/WARN 없음 · `1` HIGH/WARN 발견 · `2` 잘못된 옵션/루트 없음
- 주요 점검 ID:

| ID | 심각도 | 내용 |
| --- | --- | --- |
| `PKG-DOCKER-VULN` | HIGH | Docker Engine `< 29.8.2` 설치(또는 `--engine-version`) |
| `PKG-DISTRO-UNPATCHED` | HIGH | Debian/Ubuntu `docker.io`·`docker.io-app` — 배포판 패키지 미패치 |
| `PKG-DOCKER-FIXED` | INFO | 29.8.2 이상 |
| `PKG-AMZN-BACKPORT` | INFO | Amazon Linux 2023 `25.0.18-1.amzn2023.0.1+` 백포트 |
| `PKG-NOT-FOUND` | INFO | 패키지를 못 찾음 — `--engine-version` 안내 |
| `CFG-INSECURE-REGISTRIES` | WARN | `daemon.json`의 `insecure-registries`가 비어 있지 않음 |
| `CFG-INSECURE-FLAG` | WARN | 데몬 실행 인자에 `--insecure-registry` |
| `CFG-LOOPBACK-DEFAULT` | INFO | 29.10.0+인데 `insecure-registries` 키가 없어 loopback 기본 허용 상태 |
| `DNS-HOSTS-LOOPBACK` | WARN | `/etc/hosts`에서 localhost가 아닌 이름이 127.x/::1로 매핑 |
| `DNS-RESOLV-LOOPBACK` | INFO | `/etc/resolv.conf`가 로컬 리졸버(127.0.0.53 등)를 가리킴 |

> RPM 계열 오프라인 점검: `rpm -qa --qf '%{NAME} %{VERSION}-%{RELEASE}\n' | grep -iE 'docker|moby' > <root>/var/lib/rpm/packages.list`

## 7. 확인된 것 · 미확인

**확인**
- GHSA-7cfq-22r6-qp73(moby/moby, 2026-10-01) · CVE-2026-92543(CNA Docker Inc., 2026-10-07) · NVD(CVSS 4.0 7.6 High, 2026-10-07 등재) · GitHub Advisory Database 등재 2026-12-21 · EUVD 2026-12-21
- CVSS 4.0 7.6 High / Red Hat·Amazon Linux CVSS 3.1 7.4 High
- 영향 `< 29.8.2`, 패치 `29.8.2`(2026-09-30 릴리스), `moby/moby/v2` `v2.0.0-beta.25`, 수정 커밋 `db9f143`·`fa42933`
- Debian `docker.io` unfixed(버그 `#1156387`, 2026-12-04) · Ubuntu `Needs evaluation`(2026-10-17) · Alpine `29.8.2-r0` · ALAS2023-2026-3266
- 29.10.0(2026-11-16)의 loopback insecure 기본값 변경(moby/moby#53868)

**미확인**
- 야생 악용 사례(2026-12-25 기준 CISA KEV 미등재)
- 공개 PoC·익스플로잇 코드
- 실제 피해 사례·국내 노출 규모
- CVSS 4.0 벡터가 소스마다 미세하게 다름(GitHub Advisory DB는 `AC:L`, Docker CNA·NVD는 `AC:H` — 점수는 모두 7.6)

## 8. 출처

- moby/moby GHSA-7cfq-22r6-qp73 — https://github.com/moby/moby/security/advisories/GHSA-7cfq-22r6-qp73
- CVE.org CVE-2026-92543 — https://www.cve.org/CVERecord?id=CVE-2026-92543
- NVD — https://nvd.nist.gov/vuln/detail/CVE-2026-92543
- GitHub Advisory Database — https://github.com/advisories/GHSA-7cfq-22r6-qp73
- 수정 커밋 `db9f143` — https://github.com/moby/moby/commit/db9f143dae0692f11ee7a2d32cdc9066049a673b
- Docker Engine 29.8.2 릴리스 — https://github.com/moby/moby/releases/tag/docker-v29.8.2 · https://docs.docker.com/engine/release-notes/29/
- Docker Engine 29.10.0 릴리스 노트(loopback 기본값 변경) — https://docs.docker.com/engine/release-notes/29/
- Debian 보안 트래커 — https://security-tracker.debian.org/tracker/CVE-2026-92543 · 버그 #1156387 — https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1156387
- Ubuntu — https://ubuntu.com/security/CVE-2026-92543
- Alpine — https://security.alpinelinux.org/vuln/CVE-2026-92543
- Amazon Linux — https://explore.alas.aws.amazon.com/CVE-2026-92543.html · ALAS2023-2026-3266
- Red Hat — https://access.redhat.com/security/cve/cve-2026-92543
- Upwind 분석 — https://www.upwind.io/blog/threat-post/cve-2026-92543-docker-engine-insecure-registry-any-match-dns-check-enables-tls-bypass-and-http-fallback

## 9. 참고

점검 스크립트는 로컬 파일만 읽고 아무것도 변경하지 않습니다. 배포판 패치 상태는 2026-12-26 기준이며 이후 변경될 수 있으니 배포판 트래커를 다시 확인하세요. 이 문서는 보안 권고가 아닌 실무 정리이며, 조치는 조직의 변경 관리 절차에 따라 적용하세요.
