# 리눅스 anacron 업스트림 백도어 — 1년 전 커밋에 숨은 4KB 열쇠, /tmp 파일 하나로 root 실행 (CVE-2026-159651, 2026-12-25 기준)

[한국어](README.md) | [English](README_en.md)

리눅스 작업 스케줄러 **anacron**의 Debian 패키지 소스에서 2025년 12월 커밋에 들어간 백도어가 2026-12-24 공개됐습니다. Google Security의 Charlie Schaezlein이 `oss-security` 메일링 리스트에 올렸고(2026-12-24 07:59 UTC), **CVE-2026-159651**(CNA MITRE, CVSS 3.1 **7.0 High**, CWE-506 Embedded Malicious Code)로 등록됐습니다. anacron **2.3-46부터 2.3-53까지**(Ubuntu 26.10의 **2.3-50ubuntu1** 포함)에 백도어가 들어 있으며, `/tmp/anacron-XXXXXXX` 형태의 **정확히 4KB(4,096바이트)** 파일이 소스에 숨겨진 SHA-256 해시와 일치하면 그 내용을 **root 권한으로 실행**합니다. 현재 26.10 데스크톱(Ubuntu)에는 이 버전이 기본 설치됩니다.

> 한 줄 요약: **anacron 2.3-46 ~ 2.3-53(2.3-50ubuntu1 포함)이면 백도어 포함. Debian은 2.3-53.1(2026-12-24)에서 커밋을 되돌렸고, Ubuntu 26.10은 2.3-50ubuntu1.1을 준비 중입니다. Ubuntu 26.04 LTS 이하·Debian 12·13은 백도어 이전 빌드라 영향이 없습니다. 야생 악용·CISA KEV 등재는 2026-12-25 기준 미확인입니다.**

## 한눈에 보기

| 항목 | 내용 |
| --- | --- |
| CVE / GHSA | **CVE-2026-159651** ([CVE.org](https://www.cve.org/CVERecord?id=CVE-2026-159651) · [NVD](https://nvd.nist.gov/vuln/detail/CVE-2026-159651)) · [GHSA-C8JF-MR46-QV4X](https://github.com/advisories/GHSA-C8JF-MR46-QV4X) (GitHub Advisory Database, High 7.0, Unreviewed, 패키지 미지정) |
| 심각도 | CVSS 3.1 **7.0 High** — `CVSS:3.1/AV:L/AC:H/PR:L/UI:N/S:U/C:H/I:H/A:H` · CWE-506 |
| 영향 | anacron **2.3-46 ~ 2.3-53** (Ubuntu **2.3-50ubuntu1** 포함) — Debian testing, Ubuntu 26.10 데스크톱, Kali rolling, Raspbian testing |
| 고정 | **2.3-53.1** (Debian, 2026-12-24 리버트) · **2.3-53.1ubuntu1** (Ubuntu 27.04 proposed) · **2.3-50ubuntu1.1** (Ubuntu 26.10, 진행 중) |
| 비영향 | Debian 12(2.3-36) · Debian 13(2.3-43) · Ubuntu 26.04 LTS(2.3-45ubuntu1) · 24.04(2.3-39ubuntu2) · 22.04(2.3-31ubuntu2) |
| 발동 조건 | 로컬에서 `/tmp`에 파일을 만들 수 있고, SHA-256 `d7f2db3b224f3a5fe4365534d3c64bbf893f5329beabd698d3c65fb93964d01d`와 일치하는 4KB 페이로드를 가질 때 (내용 미공개 → 사실상 작성자만 보유) |
| 공개 | `oss-security` 2026-12-24 07:59 UTC · 제보는 2026-12-23 Debian security 팀 |
| 점검 스크립트 | 읽기 전용 `check_anacron_backdoor.sh` (`--self-test` **47/47**, `--json`, `--quiet`, `--root`, `--dpkg-version`, 종료 코드 0/1/2, 네트워크 호출 없음) |
| DM 키워드 | `ANACRON` |

## 1. 무슨 일이 있었나

- **커밋**: `add support for checking scripts` — Debian salsa 저장소 커밋 [`2ae4c0027845700e4ac8a9031c1804a0b318c8eb`](https://salsa.debian.org/debian/anacron/-/commit/2ae4c0027845700e4ac8a9031c1804a0b318c8eb). 2025-12-15 작성(Henri P), 2025-12-16 커밋(Lance Lin). Debian 버그 [#1120956](https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1120956)("anacron: Add support for checking scripts", 2025-11-18 Henri P 제출)를 닫기 위한 기능 패치였고, **11개 파일 +1,668줄**이 추가됐습니다.
- **릴리스**: anacron **2.3-46** (2025-12-18 22:17 +0700). 이 커밋이 들어간 2.3-46 ~ 2.3-53이 Debian unstable을 거쳐 Ubuntu 26.10(2.3-50ubuntu1)·Kali rolling·Raspbian testing으로 퍼졌습니다.
- **공개**: 2026-12-24 07:59 UTC, Charlie Schaezlein(Google Security)이 `oss-security`에 공개([2026/12/24/12](https://www.openwall.com/lists/oss-security/2026/12/24/12)). 12-23 `security@debian.org`에 먼저 알렸습니다. 같은 날 06:18 UTC Debian이 2.3-53.1을 올렸고, 22:38 UTC Shmulik Cohen(Apiiro)이 트리거 파일 흔적·기본 설치 배포판을 덧붙였습니다([2026/12/24/24](https://www.openwall.com/lists/oss-security/2026/12/24/24)).
- **CVE**: CNA MITRE, CVE-2026-159651. NVD 2026-12-25 게시(Status Received), CVSS 3.1 7.0 High, CWE-506.

## 2. 백도어는 어떻게 동작하나 (oss-security 원문 기준)

1. **오류 메시지에 숨긴 해시** — `readtab.c`의 `err_msgs[]` 배열에 76자 base64 문자열
   `AAAAAAABKCDX8ts7Ik86X-Q2VTTTxku_iT9TKb6r1pjTxl-5OWTQHS91c3Ivc2Jpbi9hbmFjcm9u`
   이 끼워져 있습니다. 디코드하면 8바이트 접두부 + **32바이트 SHA-256** + 문자열 `/usr/sbin/anacron`입니다(해시 `d7f2db3b…964d01d`).
2. **이름 예측** — anacron은 시작할 때 `/tmp/anacron-XXXXXXX`(영숫자 7자) 임시 파일 이름을 만듭니다. 이름이 시작 시각(초)을 시드로 만들어져 **미리 계산할 수 있습니다**(공개된 트리거 PoC도 `srandom(t)`로 30초치 이름을 미리 만들어 둡니다).
3. **4KB 판정** — 그 이름의 파일이 있고 **정확히 4,096바이트**면, `read_tab()`이 숨긴 해시를 꺼내 `sen_job_rec`이라는 숨은 작업을 `first_job_rec`에 복사합니다(`env_hash_line` → `check_hash_env`). `main.c`의 `fake_jobs()`·`explain_intentions()`는 `while (job_array[j] != &sen_job_rec)`로 바뀌어 이 작업을 로그에 남기지 않습니다.
4. **해시 일치 → root 실행** — `launch_job()`이 `setup_mail()` → `message_id_header()`에서 파일 해시를 검사합니다. 일치하면 이 파일 내용을 "mailer command"로 삼아 `run_job`을 fork하고 **`execl`로 root 권한 실행**합니다. 다른 프로세스가 그 파일에 잠금(fcntl)을 잡았다가 놓는 타이밍이 필요합니다.
5. **페이로드는 하나** — SHA-256 `d7f2db3b224f3a5fe4365534d3c64bbf893f5329beabd698d3c65fb93964d01d`와 맞는 파일만 실행됩니다. **그 내용은 공개되지 않았습니다**(스테이저로 추정).
6. **검증** — Google은 취약한 바이너리의 숨긴 해시를 자기 문자열로 바꿔 `id > /tmp/backdoor`가 `uid=0(root)`로 실행되는 것을 로컬에서 확인했습니다.
7. **실행 흔적** — Shmulik Cohen: 해시가 맞으면 anacron이 그 파일에 메일 헤더와 **`Message-ID:1_LbOyJPOl_kNlU008ZLv4k_Uym-q9aY08ZfuTlk0B0=`** 줄(해시의 base64url), 페이로드 텍스트를 덧붙여 파일이 **약 4,300바이트**로 커집니다. 페이로드가 출력을 내면 파일 앞부분이 덮여 4,096바이트 해시가 깨질 수 있습니다. 검색:

```bash
sudo grep -laF 'Message-ID:1_LbOyJPOl_kNlU008ZLv4k_Uym-q9aY08ZfuTlk0B0=' /tmp/anacron-*
```

일치하면 페이로드가 root로 실행된 것입니다(격리·재설치). 파일은 공격자가 지울 수 있어 **일치 없음이 안전을 보장하지는 않습니다.**

## 3. 어느 배포판이 영향받나 (2026-12-25 14:00 KST 확인)

| 배포판 | anacron 버전 | 상태 |
| --- | --- | --- |
| **Debian unstable (sid)** | 2.3-53.1 | 고정 — 2026-12-24 06:18 UTC 업로드(커밋 리버트) |
| **Debian testing (forky)** | 2.3-53.1 | 고정 — 2026-12-25 04:39 UTC testing 반영 |
| **Ubuntu 26.10 (Stonking)** | 2.3-50ubuntu1 | **영향** — 데스크톱 기본 설치. 고정 2.3-50ubuntu1.1 **진행 중**(In Progress) |
| **Ubuntu 27.04 (Tenacious, 개발)** | 2.3-50ubuntu1 | **영향** — 2.3-53.1ubuntu1이 proposed에 게시(Fix Committed), 12-25 00:17 UTC |
| **Kali rolling** | 2.3-53 | **영향** — 2.3-53.1이 Kali pool에 있음(tracker는 2.3-53) |
| **Raspbian testing** | 2.3-53 (armhf) | **영향** — 고정 패키지 없음 |
| Debian 12 (bookworm) / 13 (trixie) | 2.3-36 / 2.3-43 | 비영향 |
| Ubuntu 26.04 LTS / 24.04 LTS / 22.04 LTS | 2.3-45ubuntu1 / 2.3-39ubuntu2 / 2.3-31ubuntu2 | 비영향 |
| Fedora · RHEL · Arch | — | 공지·발표 **미확인**(권고에 언급 없음) |

- **Ubuntu 26.10 데스크톱**은 `ubuntu-desktop-minimal`이 anacron에 의존해 기본 설치됩니다(26.10 desktop manifest·27.04 daily desktop manifest에 2.3-50ubuntu1). 26.10 라이브 서버 이미지 manifest에는 anacron이 없습니다.
- **Ubuntu Launchpad [#2194102](https://bugs.launchpad.net/ubuntu/+source/anacron/+bug/2194102)** "backdoor shipped in stonking and tenacious" (Dimitri John Ledkov): Resolute(26.04 LTS) **Invalid**, Stonking(26.10) **In Progress**, Tenacious(27.04) **Fix Committed**. 패치 `anacron_2.3-50ubuntu1.1.debdiff` 첨부, 테스트 통과 뒤 security pocket으로 복사 예정이며 riscv64 빌드를 기다리는 상태라고 적혀 있습니다.
- Ledkov는 `oss-security`([2026/12/25/1](https://www.openwall.com/lists/oss-security/2026/12/25/1), 01:01 UTC)에서 "Resolute 26.04 LTS와 그 이하는 영향 없음, 개발 시리즈 업로드는 완료, 26.10 백포트 준비 중"이라고 밝혔습니다.
- **Debian**: 2.3-53.1은 Sébastien Delafond의 Security Team NMU(`urgency=high`, 2026-12-24 07:18:56 +0100)로 `Revert "add support for checking scripts"` — 커밋 `1a02eb9a1b1adfa23c789dfcfadab5324d498ad7`. Salvatore Bonaccorso가 리버트를 확인했습니다.

## 4. 지금 할 일 (체크리스트)

| 순서 | 할 일 | 확인 방법 |
| --- | --- | --- |
| 1 | **버전 확인** | `dpkg-query -W -f='${Version}\n' anacron` — 2.3-46~2.3-53·2.3-50ubuntu1이면 영향, 2.3-45 이하면 비영향, 2.3-53.1·2.3-53.1ubuntu1·2.3-50ubuntu1.1이면 고정 |
| 2 | **바이너리 마커 확인** (버전 번호가 백포트로 속일 수 있음) | `strings /usr/sbin/anacron \| grep -c AAAAAAAABKCDX8` — 1이면 백도어 코드 포함 |
| 3 | **고정으로 업그레이드** | `sudo apt update && sudo apt install --only-upgrade anacron` — Debian 2.3-53.1 · Ubuntu 27.04 2.3-53.1ubuntu1 · Ubuntu 26.10은 `apt policy anacron`으로 2.3-50ubuntu1.1 확인 |
| 4 | **고정이 없으면 임시로 멈춤** | `sudo systemctl disable --now anacron.timer` — `/etc/cron.d/anacron`이 부를 수 있음을 기억. 데스크톱은 `ubuntu-desktop-minimal` 의존이라 제거 전 `apt`가 지울 목록 확인 |
| 5 | **실행 흔적 확인** | `sudo grep -laF 'Message-ID:1_LbOyJPOl_kNlU008ZLv4k_Uym-q9aY08ZfuTlk0B0=' /tmp/anacron-*` · `ls -l /tmp/anacron-*`(4,096B=후보, ~4,300B=실행) — 일치하면 격리·재설치 |
| 6 | **패치 후** | 패치는 이미 실행된 페이로드를 되돌리지 못합니다. 의심 호스트는 디스크를 떠서 `--root`로 검사 |

```bash
# 1) 받아서 자체 점검
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/105_anacron_upstream_backdoor_dec2026/check_anacron_backdoor.sh
bash check_anacron_backdoor.sh --self-test        # 47 checks

# 2) 이 머신 점검
bash check_anacron_backdoor.sh
bash check_anacron_backdoor.sh --json

# 3) 마운트한 디스크·오프라인 검사
sudo mount /dev/sdX1 /mnt/disk
bash check_anacron_backdoor.sh --root /mnt/disk

# 4) 특정 바이너리·tmp 디렉터리·버전 문자열 지정
bash check_anacron_backdoor.sh --dpkg-version 2.3-50ubuntu1 --bin ./anacron --tmp ./tmp
```

## 5. 점검 스크립트 — `check_anacron_backdoor.sh`

로컬 dpkg 데이터(`dpkg-query` 또는 `--root` 아래 `var/lib/dpkg/status`), anacron 바이너리, `/tmp/anacron-*` 파일, `dpkg.log`만 읽는 **읽기 전용** 스크립트입니다. 아무것도 바꾸지 않고, anacron을 실행하지 않으며, 네트워크 호출이 없습니다.

- **버전 판정**: 2.3-46 ~ 2.3-52, 2.3-53, 2.3-50ubuntu1 → `vuln` · 2.3-53.1 / 2.3-53.1ubuntu1 / 2.3-50ubuntu1.1 → `fixed` · 2.3-45 이하 → `not-affected` · 그 외 → `unknown`.
- **바이너리 마커**: `AAAAAAABKCDX8` 접두 문자열 검색 → `ANACRON-BACKDOOR-CODE`(HIGH).
- **트리거 파일**: `/tmp/anacron-*`에서 `Message-ID:1_LbOy…` 마커 → `ANACRON-TRIGGER-RAN`(HIGH) · 정확히 4,096바이트 → `ANACRON-TRIGGER-FILE`(WARN) · 그 외 임시 파일 → INFO.
- **이력**: `dpkg.log`에서 영향 버전 설치·업그레이드 라인 → `ANACRON-HISTORY-AFFECTED`(INFO).
- **종료 코드**: `0` 조치 없음(고정·비영향·anacron 없음) · `1` 조치 필요(HIGH/WARN) · `2` 판단 불가(버전 문자열 분류 불가·바이너리 읽기 실패).
- **옵션**: `--root DIR` · `--bin PATH` · `--tmp DIR` · `--dpkg-log FILE` · `--dpkg-version VER` · `--json` · `--quiet` · `--self-test`(47 checks).
- 한계: 실행 중 커널/메모리 상태, 컨테이너 내부 파일시스템(별도로 `--root` 필요), 로테이션으로 사라진 로그, 공격자가 지운 파일은 보지 못합니다. 버전 판정은 Debian/Ubuntu 버전 문자열 기준입니다.

## 6. 확인 / 미확인

**확인 (2026-12-25 14:10~14:16 KST 원문 직접 조회·캡처)**
- `oss-security` 2026/12/24/12 원문: Google Security(Charlie Schaezlein) 공개, 커밋 `2ae4c002`, `err_msgs[]` base64 해시, 4KB `/tmp/anacron-XXXXXXX`, `sen_job_rec` 로그 숨김, `execl` root 실행, 페이로드 SHA-256 `d7f2db3b…964d01d`, 실험실 재현.
- `oss-security` 2026/12/24/24 (Shmulik Cohen, Apiiro): 실행 후 파일 ~4,300바이트·`Message-ID` 마커, 검색 명령, Ubuntu 26.10·27.04 desktop manifest의 2.3-50ubuntu1 기본 설치, Raspbian testing 2.3-53 armhf.
- Debian changelog 2.3-53.1 (`Revert "add support for checking scripts"`, 2026-12-24 07:18:56 +0100 = 06:18 UTC) · Salvatore Bonaccorso 리버트 확인 · testing watch 2026-12-25 04:39 UTC 2.3-53 → 2.3-53.1.
- Launchpad #2194102: Resolute Invalid · Stonking In Progress · Tenacious Fix Committed, 패치 `anacron_2.3-50ubuntu1.1.debdiff`, 27.04 proposed 2.3-53.1ubuntu1(12-25 00:17 UTC), Ledkov `oss-security` 12-25 01:01 UTC 답변.
- CVE.org·NVD(CNA MITRE, 2026-12-24/25): CVSS 3.1 7.0 High, CWE-506, affected `2.3-46 < 2.3-53.1`, fixed 2.3-53.1 · GHSA-C8JF-MR46-QV4X (High 7.0, Unreviewed, 2026-12-25).
- 비영향: Debian 12(2.3-36)·13(2.3-43), Ubuntu 26.04 LTS(2.3-45ubuntu1)·24.04(2.3-39ubuntu2)·22.04(2.3-31ubuntu2).

**미확인 / 이 문서에서 확인하지 않은 것**
- 백도어를 넣은 사람의 **정체·동기**(커밋 작성자 계정 Henri P는 이름일 뿐 신원은 확인되지 않음).
- 실제 페이로드 내용(SHA-256만 공개) · 그 페이로드가 실행됐는지 여부.
- **야생 악용 사례 · CISA KEV 등재**(2026-12-23 카탈로그에는 없음, CVE 공개 이전) · 공식 USN·DSA·Kali 보안 공지(발견하지 못함).
- 국내 노출 대수 · Ubuntu 26.10 고정 패키지 실제 배포 시점 · Raspbian 고정 패키지.
- Fedora·RHEL·Arch 등 그 밖의 배포판 영향 여부(권고에 이름이 없음).

**출처**
- CVE.org — https://www.cve.org/CVERecord?id=CVE-2026-159651 · NVD — https://nvd.nist.gov/vuln/detail/CVE-2026-159651
- GitHub Advisory Database — https://github.com/advisories/GHSA-C8JF-MR46-QV4X
- oss-security 공개 — https://www.openwall.com/lists/oss-security/2026/12/24/12 · 후속 — https://www.openwall.com/lists/oss-security/2026/12/24/24 · Ubuntu 답변 — https://www.openwall.com/lists/oss-security/2026/12/25/1
- Debian 커밋(백도어 추가) — https://salsa.debian.org/debian/anacron/-/commit/2ae4c0027845700e4ac8a9031c1804a0b318c8eb · 리버트 — https://salsa.debian.org/debian/anacron/-/commit/1a02eb9a1b1adfa23c789dfcfadab5324d498ad7
- Debian changelog 2.3-53.1 — https://tracker.debian.org/media/packages/a/anacron/changelog-2.3-53.1 · testing watch — https://tracker.debian.org/news/1842923/anacron-23-531-migrated-to-testing/
- Debian 버그 #1120956 — https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1120956
- Ubuntu Launchpad #2194102 — https://bugs.launchpad.net/ubuntu/+source/anacron/+bug/2194102

> **뉴스픽 파트너스**: 이번 편은 제휴 링크를 넣지 않았습니다(파트너스 검색 로그인 `NO_LOGIN`).
