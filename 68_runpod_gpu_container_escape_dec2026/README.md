# Runpod GPU 컨테이너 탈출 — 컨테이너에서 호스트 VM, 그리고 테넌트 볼륨 164TB

[한국어](README.md) | [English](README_en.md)

> 2026-12-10 Lava Security 공개 · Runpod 보안 공지 2026-12-13 · 정리 기준일 2026-12-14

## 한 줄 요약

Runpod에서 H100 GPU 파드를 빌리면, 파드 안에서 **호스트 VM의 OpenStack 메타데이터 서비스(IMDS)** 가 인증 없이 응답했습니다. 그 응답에 든 `cloud-init` 설정에는 **`ubuntu` 계정 평문 비밀번호 · 비밀번호 없는 `sudo` · SSH 비밀번호 로그인 허용**이 들어 있었고, 연구팀은 이 조합으로 **호스트 VM의 root**를 얻었습니다. 호스트에서 접근 가능한 공유 **MooseFS** 스토리지는 **378TB 중 164TB 사용, 테넌트 볼륨 디렉터리 826개**를 담고 있었습니다.

특정 소프트웨어의 CVE가 아니라 **클라우드 배포 설정과 스토리지 인가 구조의 결함**입니다. CVE가 부여되지 않았고 CISA KEV에도 오르지 않았습니다.

## 무슨 일이 있었나

### 1. 구조 — 컨테이너 안의 컨테이너

Runpod Pod는 베어메탈이 아니라 **QEMU/KVM 가상머신 안의 Docker 컨테이너**이고, 그 VM은 OpenStack Nova가 프로비저닝합니다. 사용자와 옆 테넌트 사이에는 경계가 두 개(컨테이너, VM) 있고, 그 뒤에 테넌트끼리 공유하는 스토리지가 한 겹 더 있습니다. 이 구조에서 실제로 무너진 것은 두 번째 경계였습니다.

### 2. 탈출 — 인증 없는 메타데이터

| 단계 | 내용 |
| --- | --- |
| 파드 접속 | `ssh root@<pod> -p 17132` (Runpod이 발급한 공인 IP·포트) |
| 메타데이터 조회 | 파드 안에서 `http://169.254.169.254/latest/user-data` 가 **인증 없이 200** |
| 얻은 것 | `ubuntu` 계정 **평문 비밀번호**, `sudo: ALL=(ALL) NOPASSWD:ALL`, `ssh_pwauth: true` |
| 호스트 장악 | 호스트 VM의 SSH는 **인터넷에서도 도달 가능**. 위 자격 증명으로 root 확보 |

### 3. 확산 — 머신 단위로 인가하는 공유 스토리지

파드 안에서는 자기 네트워크 볼륨만 보였지만, VM의 root에서는 **공유 MooseFS 파일시스템의 루트**가 보였습니다. 권한은 테넌트가 아니라 머신에 붙어 있었습니다. 그 결과:

- **164TB** (전체 378TB) 사용 중, **테넌트 볼륨 디렉터리 826개**가 목록으로 노출
- 연구팀은 소수 볼륨의 **디렉터리 항목과 파일명만** 확인(`.env` 등)했고, **내용은 열지 않았습니다**
- 호스트에서 **인접 GPU 노드와 데이터센터 관리망**에도 도달
- 호스트 운영 자격증명: **Nebula VPN 개인키·서명 인증서**, **AWS IAM 장기 키·임시 세션 자격증명**, **Datadog API 키**(root crontab), **VictoriaMetrics remote-write 자격증명**(모니터링 컨테이너 인자) — Runpod은 AWS·Datadog·VictoriaMetrics 키는 쓰기 위주 제한 권한이라고 설명했습니다
- 프로비저닝 패키지(`aws-ssm-agent`, `moosefs-client`)로 보이는 파일이 **삭제·교체 가능한 권한**으로 놓여 있었습니다. 실제 프로비저닝에 쓰이는지, 무결성 검증이 있는지는 **미확인**(연구팀이 시험하지 않음)
- 호스트 Docker에 **이전 테넌트 캐시 이미지 86개(약 451GB, 가장 오래된 것 2023-11-08)**, `overlay2` 레이어 디렉터리 **1,792개(약 1.4TB)**. 이미지 목록에서 **사용자명·프로젝트명·사설 레지스트리 호스트명**이 드러났습니다

### 4. 대응 — 1시간, 그리고 남은 것

| 날짜 | 내용 |
| --- | --- |
| 2026-09-19 | Lava 제보. Runpod이 **1시간 안에** 초기 경로 차단(메타데이터 접근 차단, 영향 호스트 계정 잠금, 외부 SSH 차단) |
| 2026-09-19 | Runpod이 발견 사실을 확인하고 추가 격리 조치 착수 |
| 2026-09-28 | Runpod이 개선 완료와 추가 보안 통제 적용을 확인 |
| 2026-12-10 | Lava 리서치 공개 |
| 2026-12-13 | Runpod 공지(CTO Brennen Smith): **EUR-IS-3** 한 곳, **플릿 0.4%**(Lava 글에는 "1% 미만"), 최근 **90일 호스트 센서 로그에서 연구팀 외 사용 흔적 없음**, 상세 경위는 **12-23 공개 예정** |

닫힌 것은 그 경로입니다. **스토리지 인가를 머신 단위에서 테넌트 단위로 바꾸는 작업**과, 브랜드와 실제 하부 인프라 공급사가 다른 **네오클라우드 공급망 구조**는 그대로 남습니다.

## 확인된 것 / 확인되지 않은 것

| 구분 | 내용 |
| --- | --- |
| 확인 | 메타데이터 무인증 접근, `cloud-init` 평문 자격 증명, 호스트 VM root, 공유 MooseFS 루트 접근, 826개 볼륨 디렉터리 목록, `.env` 파일명, 운영 자격증명 존재, 잔여 이미지 86개·overlay2 1,792개 |
| 미확인 | 다른 테넌트 **파일 내용**, 실제 **유출량**, 연구팀 외 **악용 여부**(Runpod은 90일 로그 기준 없음이라고 발표), 프로비저닝 패키지의 실제 사용·무결성 검증, 나머지 99.6% 플릿의 하부 공급사별 격리 차이 |

## 실무 체크리스트

임대 GPU(또는 공유 스토리지를 쓰는 어떤 멀티테넌트 플랫폼)에 고객 데이터를 올리기 전에:

1. **파드에서 메타데이터 서비스가 막혀 있는지** — `169.254.169.254` 가 응답하면 이 사고와 같은 경로가 열린 환경입니다. AWS처럼 IMDSv2(토큰)를 강제하거나, 파드 네트워크에서 링크로컬 169.254.169.254를 차단합니다.
2. **공유 볼륨에 `.env`·장기 키를 두지 않기** — 시크릿 매니저와 **단기 토큰**(태스크 범위)으로 바꿉니다. 연구팀이 본 것이 바로 남의 볼륨에 놓인 `.env` 파일명입니다.
3. **민감 데이터는 쓰기 전에 직접 암호화** — 플랫폼 관리 키는 호스트가 뚫리면 호스트가 플랫폼에 키를 요청할 수 있습니다. 고객이 보관하는 키로 **클라이언트 측 암호화**를 하고, 안 되면 그 플랫폼은 공개 구역으로 취급합니다.
4. **볼륨 수명 관리** — 영속 볼륨은 파드보다 오래 남습니다. 안 쓰는 볼륨을 지우고, 지워졌는지 확인합니다.
5. **계약 전에 물어보기** — 테넌트 컨테이너에서 메타데이터에 토큰이 필요한가 / 스토리지 인가는 테넌트 단위인가 호스트 단위인가 / 하부 인프라 공급사가 어디이고 그곳의 격리 모델이 같은가 / 테넌트별 암호화 키를 쓸 수 있는가.

## 점검 스크립트

읽기 전용입니다. 시스템을 바꾸지 않고 get/list/stat만 합니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/68_runpod_gpu_container_escape_dec2026/check_gpu_pod_isolation.sh
bash check_gpu_pod_isolation.sh --self-test   # 판정 로직 11건
bash check_gpu_pod_isolation.sh --dir /workspace
```

- IMDS 응답 여부(HTTP 코드·본문 길이로 OPEN/TOKEN/CLOSED 판정, `user-data` 추가 확인)
- 작업 디렉터리·볼륨의 `.env`·키 파일·`*.tfstate`·`*.tfvars` **파일명만** 수집(내용 미출력)
- AWS·GitHub·OpenAI·HuggingFace 장기 키 패턴이 있는 파일명 수집
- `fuse`·`nfs`·`cifs`·`9p`·`virtiofs` 마운트와 쓰기 가능 여부, LUKS 존재 여부
- 종료 코드: `0` 조치 없음 / `1` 조치 필요 / `2` 판별 불가

## 참고

- Lava Security, *Cross-Tenant Escape in Neoclouds: From One GPU to 164 TB of Data in Runpod* (2026-12-10) — https://lava.security/blog/runpod-security-vulnerability
- Runpod, *Security notice: configuration issue at EUR-IS-3* (2026-12-13, CTO Brennen Smith) — https://www.runpod.io/blog/security-notice-eur-is-3
- Secure in Seconds, *Runpod's GPU container escape: the tenant-isolation checklist for rented GPU cloud* (2026-12-14) — https://www.secureinseconds.com/blog/2026-12-14-runpod-gpu-tenant-isolation-checklist

정리: [@devsecops.kr](https://www.instagram.com/devsecops.kr/) · 댓글 키워드 `RUNPOD`
