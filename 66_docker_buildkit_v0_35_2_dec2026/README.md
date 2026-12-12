# Docker Engine 29.10.2 · BuildKit v0.35.2 — BuildKit CVE 9건, 빌드 캐시 오염과 상태 디렉터리 탈출

2026-12-10에 Docker Engine **29.10.2**와 BuildKit **v0.35.2**가 나왔습니다. 엔진 릴리스의 Security 항목에는 BuildKit CVE **9건**, Windows 정션 경로 탈출 **CVE-2026-115540**, **Docker CLI의 하이브리드 PQC 키 교환 기본 활성화**가 함께 들어갔습니다.

- 확인 기준: **2026-12-13 06:05~06:30 KST** (moby 릴리스 페이지·GHSA·cve.org 레코드·CISA KEV 카탈로그 직접 조회, 2차 매체 교차 확인)
- Docker로 이미지를 빌드하는 **CI 러너·공유 빌드 서버** 담당자를 위한 자료입니다.

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| Docker Engine | `docker-v29.10.2` · 2026-12-10 21:46 UTC · 태그 커밋 `d47b472` |
| BuildKit | `v0.35.2` · 2026-12-10 16:03 UTC · 커밋 `44bd848` |
| 영향 범위 | **BuildKit v0.35.1 이하**, **Docker Engine 29.10.1 이하**(내장 BuildKit이 0.35.1) |
| BuildKit CVE | 9건 — 상태 디렉터리 밖 쓰기 2 · 빌드 캐시 오염 3 · 데몬 크래시 4 |
| 최고 점수 | **CVE-2026-147368 8.5** (CVSS 4.0, CNA Docker Inc.) |
| 함께 온 수정 | Windows 정션 `CVE-2026-115540`, `golang.org/x/net` `CVE-2026-97044`·`97047`, Go 1.27.5, gRPC 1.85.1, containerd 2.4.3, RootlessKit 3.4.0 |
| CLI 기본값 변경 | **하이브리드 PQC TLS 키 교환 기본 활성화** (docker/cli#7581) |
| CISA KEV | 2026-12-11 카탈로그(1,826건) **미등재**, CISA ADP SSVC `Exploitation: none` |
| 공개 PoC·야생 악용 | 확인된 것 없음 (조회한 출처 기준) |

## 왜 캐시가 문제인가

BuildKit은 빌드 결과를 **커밋 해시를 키로** 캐시에 넣고, 같은 `buildkitd`를 쓰는 다음 빌드가 그 캐시를 그대로 재사용합니다. 여기에 저장소 구분이 없습니다.

1. **태그가 가리키는 커밋을 서버 응답으로만 판단했다** — 악성 Git 서버가 태그 실제 내용과 다른 커밋을 보고하면, BuildKit은 태그의 실제 내용을 **보고된 커밋 키로** 캐시에 저장했습니다. 이후 같은 인스턴스에서 그 커밋을 빌드하면 다른 저장소든 같은 키의 잘못된 내용을 받습니다. 서명 검증도 보고된 커밋으로 이뤄져, 체크아웃한 내용과 검증한 커밋이 달라질 수 있었습니다(`CVE-2026-147366`).
2. **짧은 ref가 이전 빌드의 ref로 풀렸다** — 같은 원격의 로컬 Git 저장소를 빌드끼리 공유하므로, 짧은 ref 이름이 앞선 빌드가 남긴 낡은 ref로 해석될 수 있었습니다(`CVE-2026-147365`).
3. **그래서 경계는 저장소가 아니라 데몬** — 외부 PR 빌드와 신뢰 빌드가 같은 러너를 쓰면, 캐시가 두 저장소 사이를 오갑니다. provenance에는 원래 커밋이 남아도 결과물은 다른 소스일 수 있습니다.

두 번째 갈래는 **상태 디렉터리 탈출**입니다. `buildkitd`는 기본적으로 `/var/lib/buildkit` 아래에만 쓰는데, 로컬 소스 전송의 root 엔트리를 조작하면 그 밖에, **데몬 권한으로** 파일을 만들 수 있었습니다(`CVE-2026-147368` 8.5, `CVE-2026-147367` 7.3).

## 9건 — 무엇이 어떻게 망가지는가

점수는 모두 **CVSS 4.0**, CNA는 Docker Inc.입니다. GHSA 자체는 High/Moderate/Low 등급만 적고 점수는 CVE 레코드에 있습니다.

| CVE | 점수 | 공격자 위치 | 내용 | 조건·예외 |
| --- | --- | --- | --- | --- |
| `CVE-2026-147368` | **8.5** | BuildKit API에 접근하는 악성 클라이언트 | 로컬 소스 전송의 잘못된 root 엔트리로 상태 디렉터리 밖에 데몬 권한으로 쓰기 (CWE-59) | `docker`·`buildctl` 같은 일반 클라이언트로는 트리거되지 않음. rootless면 데몬 사용자 권한 파일로 한정 |
| `CVE-2026-147367` | **7.3** | 악성 클라이언트 또는 조작된 로컬 빌드 컨텍스트 | 임시 파일 쓰기가 상태 디렉터리 밖으로 나감 | **무작위로 생성되는 임시 파일명과 일치**해야 해서 보통 많은 시도가 필요. `--output` 클라이언트 내보내기는 해당 없음 |
| `CVE-2026-147366` | 6.7 | 악성 Git 서버 | 태그 메타데이터 불일치로 캐시 오염·서명 검증 오판 | 같은 인스턴스에 **먼저** 그 서버로 빌드를 돌려야 함 |
| `CVE-2026-147365` | 5.6 | 악성 저장소(짧은 ref) | 모호한 Git ref로 다른 저장소 커밋 키에 내용이 캐시됨 | 그 저장소로 **앞선 빌드**가 같은 인스턴스에 있어야 함 |
| `CVE-2026-148832` | 1.8 | 서명된 태그에 텍스트 덧붙임 | 서명 뒤에 붙인 미서명 텍스트를 검증이 통과시킴 | 체크아웃 소스는 정상. **KeepGitDir + 빌드 중 `git`으로 태그 메시지를 읽는 경우**(릴리스 노트·라벨)만 해당 |
| `CVE-2026-147362` | 6.7 | 외부 프런트엔드 | 잘못된 소스 정책 요청으로 `buildkitd` 크래시 | 데몬의 **모든 빌드**가 중단됨 |
| `CVE-2026-147363` | 6.7 | 외부 프런트엔드 | 잘못된 protobuf 맵 엔트리가 든 LLB 정의·빌드 결과로 크래시 | 동일 |
| `CVE-2026-147364` | 6.7 | **빌드 스텝** | 빌드 컨테이너에 마운트된 트레이싱 소켓으로 잘못된 OpenTelemetry 데이터를 보내 크래시 | 동일 |
| `CVE-2026-147369` | 6.7 | 외부 프런트엔드 | 잘못된 LLB 마운트 연산으로 패닉·종료 | 동일 |

> 크래시 4건은 `buildkitd`가 죽으면 **그 데몬에서 돌던 남의 빌드까지 끊깁니다**. 공유 러너에서 외부 PR 빌드를 받는다면 이 4건이 곧 가용성 문제이고, 147364는 프런트엔드가 아니라 **빌드 스텝**이 트리거라는 점이 다릅니다.

## 예외 — 해당되지 않는 경우

- `CVE-2026-147368`은 **BuildKit API에 붙을 수 있는 악성 클라이언트**가 필요합니다. 일반 `docker`·`buildctl` 사용자는 로컬 컨텍스트에 신뢰할 수 없는 파일이 섞여 있어도 트리거할 수 없습니다.
- `CVE-2026-147367`은 `docker buildx build --output` 처럼 **클라이언트 쪽 디렉터리 내보내기**와 무관합니다.
- **rootless** 모드는 상태 디렉터리 밖 쓰기를 데몬 사용자 권한 파일로 한정합니다. 위험이 사라지는 것은 아니지만 호스트 루트 장악으로 이어지지 않습니다.
- 크래시 4건은 대부분 **외부(서드파티) 프런트엔드**가 필요합니다. 평범한 Dockerfile 빌드는 해당되지 않지만, `# syntax=` 로 외부 프런트엔드 이미지를 쓰는 빌드는 그 이미지가 공격자 것이 될 수 있습니다.

## 함께 온 변경 (같은 릴리스)

| 항목 | 내용 |
| --- | --- |
| Windows 정션 `CVE-2026-115540` | `moby/sys/symlink` **v0.3.1** 로 `FollowSymlinkInScope` 의 Windows 경로 탈출(디렉터리 정션이 해석되지 않을 때) 수정. 같은 릴리스에서 `docker/cli#7599` 로 빌드 컨텍스트 정션 처리도 복구 |
| CLI PQC 기본값 | `docker/cli#7581` — Go 1.26 호환 기본값 적용으로 **X25519MLKEM768·SecP256r1MLKEM768·SecP384r1MLKEM1024** 하이브리드 그룹이 CLI 연결에서 기본 제안됨. 인증서 교체가 아니고, 상대가 지원할 때만 협상 |
| `golang.org/x/net` v0.64.0 | `CVE-2026-97044`(유니코드 호스트명 ASCII 변환 CPU 고갈), `CVE-2026-97047`(HTTP/2 트레일러 처리 CPU 고갈) |
| 그 외 | Go **1.27.5**, `x/crypto` 0.60.0, gRPC **1.85.1**(서버측 tap 핸들러 자원 누수), containerd **2.4.3**, RootlessKit **3.4.0** |

## 3분 점검

```bash
# 1) 데몬 버전
docker version --format 'server={{.Server.Version}}'
# 2) buildx 빌더의 BuildKit 버전
docker buildx inspect --bootstrap | grep -i 'buildkit version'
# 3) 독립 빌더
buildkitd --version
# 4) BuildKit API가 네트워크에 열려 있는지
ss -lntp | grep -E ':(1234|1235)\b'
```

- **29.10.2 미만 / v0.35.2 미만**이면 대상입니다.
- 29.10.0(11-16)은 BuildKit 0.35.0, 29.10.1(11-24)은 0.35.1을 내장했습니다. 엔진을 올리면 내장 BuildKit도 함께 올라갑니다.
- 독립 `buildkitd`(예: `buildx`의 `remote` 드라이버용)를 따로 운영하면 **그 데몬은 별도로** v0.35.2로 올려야 합니다.
- 배포판 `docker.io` 패키지는 백포트가 늦습니다. `apt policy docker.io docker-ce` 로 실제 후보 버전을 확인하세요.

## 올린 다음 할 일

1. **엔진 29.10.2 / BuildKit v0.35.2** 로 업그레이드. CI 러너와 공유 빌드 서버를 먼저 올립니다.
2. **BuildKit API 노출 축소.** `buildkitd`를 `tcp://0.0.0.0:1234` 로 열어 두었다면 TLS·mTLS와 사설망으로 제한합니다. GHSA가 말하는 완화책도 "신뢰하지 않는 클라이언트에게 API를 주지 말 것"입니다.
3. **캐시 정리.** 147365·147366은 **캐시에 결과가 남아 있으면 패치 후에도 재사용**될 수 있습니다. 오염이 의심되는 러너는 `docker buildx prune -a` 또는 `buildctl prune --all` 로 비우고 신뢰 빌드를 다시 돌립니다.
4. **외부 프런트엔드 고정.** `# syntax=docker/dockerfile:1.x` 를 쓰는 빌드는 태그가 아니라 **다이제스트**로 고정합니다.

## 점검 스크립트

`check_docker_buildkit_2026_12.sh` — 조회만 하는 읽기 전용 스크립트입니다.

```bash
bash check_docker_buildkit_2026_12.sh             # 사람이 읽는 출력
bash check_docker_buildkit_2026_12.sh --json      # {"need_action":..,"unknown":..,"output":".."}
bash check_docker_buildkit_2026_12.sh --self-test # 버전 비교 10/10
```

확인 항목: docker CLI·데몬 버전, buildx 빌더의 BuildKit 버전, 독립 `buildkitd`/`buildctl`, tcp 1234/1235 리스닝과 `--addr tcp://` 실행 여부, rootless 여부, 배포판 패키지 경로. 종료 코드는 `0`(대상 아님) · `1`(조치 필요) · `2`(판별 불가)입니다.

## 확인하지 못한 것

- **공개 PoC·익스플로잇 코드**: 확인된 것이 없습니다. GHSA에도 PoC 언급이 없습니다.
- **야생 악용**: CISA KEV 2026-12-11 카탈로그에 없고, 조회한 2차 매체도 악용 보고를 전하지 않습니다. "없다"는 확인이 아니라 **"확인된 보고가 없다"** 입니다.
- **배포판별 반영 시점**: Debian·Ubuntu·RHEL의 `docker.io`/`docker-ce` 백포트 일정은 이번에 확인하지 않았습니다.
- **147367의 임시 파일명 추측 난이도**: GHSA는 "보통 많은 시도가 필요"한다고만 적고 구체적 성공률은 밝히지 않습니다.
- **147368의 실제 영향 범위**: 데몬 권한으로 쓸 수 있는 경로 전체인지, 특정 경로로 제한되는지는 advisory에 명시가 없습니다.

## 출처

- Docker Engine 29.10.2 릴리스: <https://github.com/moby/moby/releases/tag/docker-v29.10.2>
- 엔진 릴리스 노트(29.10.2 / 29.10.1): <https://docs.docker.com/engine/release-notes/29/>
- BuildKit v0.35.2 릴리스: <https://github.com/moby/buildkit/releases/tag/v0.35.2>
- GHSA: `GHSA-vwjg-v86h-w7hx`(147368) · `GHSA-43mw-2ggh-m759`(147367) · `GHSA-9524-c648-7r6j`(147366) · `GHSA-2mhm-hpgm-wp93`(147365) · `GHSA-q3w6-f9jc-6rqw`(148832) · `GHSA-5xgc-gv33-27m7`(147362) · `GHSA-jhrp-65gh-wmqg`(147363) · `GHSA-8xhm-pfx2-vgm2`(147364) · `GHSA-629v-58qm-3gw6`(147369) · `GHSA-336h-j2jj-g2qg`(115540)
- CVE 레코드(CVSS 4.0): <https://www.cve.org/CVERecord?id=CVE-2026-147368> 외 8건
- CISA KEV 카탈로그 2026.12.11: <https://www.cisa.gov/known-exploited-vulnerabilities-catalog>
- CLI PQC: <https://github.com/docker/cli/pull/7581> · Windows 정션: <https://github.com/moby/moby/pull/54427>
- 2차 매체: wakewill.blog(2026-12-12), s-edv.com(2026-12-12), newsinformatique.com(2026-12-11)
