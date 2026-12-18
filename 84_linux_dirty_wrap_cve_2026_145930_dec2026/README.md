# Linux Dirty Wrap (CVE-2026-145930) — kTLS 페이지 캐시 변조로 로컬 root · 컨테이너 탈출

[한국어](README.md) | [English](README_en.md)

인스타그램 카드뉴스 84편의 상세 정리본입니다. 댓글에 `DIRTYWRAP`을 남기면 이 문서와 읽기 전용 점검 스크립트를 DM으로 보냅니다.

리눅스 커널의 **kTLS**(TLS 암호화를 커널로 넘기는 모듈, `net/tls/tls_sw.c`)에서 **읽기 전용 파일의 페이지 캐시(메모리 사본)를 덮어쓸 수 있는** 취약점입니다. 계정 하나만 있으면 `/bin/su`의 메모리 사본을 바꿔 root가 되고, `tls` 모듈이 이미 올라간 Ubuntu 22.04·24.04 호스트에서는 **기본 Docker 컨테이너에서 호스트 root 탈출**까지 확인됐습니다. 디스크 파일은 바뀌지 않고 재부팅하면 원복됩니다. 2026-12-16 **Juan Agustin Niccolini**가 공개했습니다.

## 한눈에

| 항목 | 내용 | 확인 기준 |
| --- | --- | --- |
| 이름·CVE | **Dirty Wrap** · `CVE-2026-145930` | agus.red · oss-security 2026-12-16 |
| CVSS | **3.1 7.8** (`AV:L/AC:L/PR:L/UI:N/S:U/C:H/I:H/A:H`) · CWE-787 | cve.org · Red Hat |
| 위치 | `net/tls/tls_sw.c` — kTLS `sk_msg` 링 버퍼 | 패치 diff `80a141905909` |
| 도입·수정 | **v4.20**(2018-12-23, `d829e9c4112b`) 도입 · **v7.4-rc6**(`80a141905909`) 수정 | kernel.org CVE 공지 |
| 영향 커널 | **4.20 ~ 7.3.8, 7.4-rc5 이하** · RHEL 8/AlmaLinux 8의 4.18은 백포트로 영향 | 공개 문서 · 배포판 공지 |
| 결과 | 로컬 계정 → **root** · Ubuntu 22.04·24.04/SLES 16.1(AWS)은 **기본 Docker → 호스트 root** | 연구자 테스트 |
| 공개 PoC | 있음 — `github.com/agusnicco/DirtyWrap` (`DirtyWrap.py`) | 페이지 |
| 야생 악용 | 공유 호스팅에서 **익스플로잇 파일 탐지**(12-17~) · **성공 실행은 미확인** · CISA KEV 미등재 | CloudLinux 상태 페이지 · heise |
| 패치 | 업스트림 12-14 · Debian·AlmaLinux 완료 · **Ubuntu·RHEL 미패치**(12-19 06:00 KST) | 각 배포판 추적 페이지 |
| 점검 | `check_dirty_wrap.sh` — 읽기 전용, `--self-test` **37/37**, `--json` | 이 저장소 |

## 원인 — 왜 읽기 전용 파일이 메모리에서 바뀌나

> 도서관에서 읽기 전용으로 빌린 책 페이지 위에 내 메모를 끼워 넣었더니, 다음 사람이 펼 때도 내 메모가 원본처럼 실행되는 버그(페이지 캐시 변조).

1. kTLS는 TCP 소켓의 TLS 암호화를 커널이 대신하는 기능입니다. 소켓으로 보내는 데이터는 **TLS 레코드**로 묶여 `sk_msg` **링 버퍼**에 들어갑니다. 각 슬롯은 메모리 조각(`send()`가 복사할 버퍼 또는 파일 페이지) 하나를 가리킵니다.
2. `send()`는 데이터를 레코드 소유 메모리에 **복사**합니다. `splice()`는 복사하지 않고 **파일 페이지 캐시의 페이지를 참조만 걸어** 레코드에 넣습니다. 읽기 권한만 있으면 됩니다.
3. 취약한 이유는 **복사 커서(`sg.curr`)** 에 있습니다. `splice()`는 커서를 `sg.end`(첫 빈 슬롯)로 옮깁니다. 그 직후 `send()`의 복사 공간이 마지막 슬롯과 **정확히 맞닿으면**, `sk_msg_clone()`은 새 슬롯을 추가하지 않고 기존 슬롯을 늘립니다. `sg.end`는 움직이지 않아 커서는 **빈 슬롯**에 남습니다.
4. `send()`의 복사 루프는 커서에서 출발해 `sg.end`를 지나쳐 링을 한 바퀴 돌고(`wrap`), **slot 0** — 처음에 `splice()`로 넣은 파일 페이지 캐시 — 부터 덮어씁니다.
5. PoC는 `/bin/su`의 진입점부터 **34바이트**를 `splice()`하고, socket pair로 보낸 **16바이트**(태그 공간과 정확히 맞는 크기)를 `splice()`한 뒤, 34바이트 `send()` 페이로드로 `setuid(0)` 셸 코드를 페이지 캐시에 씁니다. 그다음 `su`를 실행하면 커널이 변조된 페이지를 실행해 root가 됩니다.

- 디스크의 `/bin/su`는 변하지 않습니다. **재부팅 또는 `echo 3 > /proc/sys/vm/drop_caches`** 로 페이지를 버리면 원본으로 돌아옵니다. 그래서 파일 무결성 검사로는 잡히지 않습니다.
- `splice`와 `send` 사이에 커서를 고친 것이 2023년 `CVE-2024-0646` 수정(`c5a595000e26`, v6.7)이었지만, `sk_msg_clone()` 단축 경로가 남긴 **wrap**이 그대로 남아 있었습니다. 이번 수정(`80a141905909`)은 `send()`가 복사 전에 커서를 직접 설정하도록 바꿉니다.

## 발동 조건과 영향 범위

- **로컬 계정 하나**로 `/bin/su` 페이지 캐시를 덮어써 root. **6.5+ 커널은 결정론적으로 1초 안에** 성공하고, 구커널(5.x·6.1 등 `splice_to_socket()` 이전)은 레이스 컨디션(약 1초 이내 시도, 져도 무해).
- **커널 4.20 ~ 7.3.8 / 7.4-rc5** 전체. 5.15·5.10·5.4·7.2 등 EOL 라인은 업스트림 수정이 없습니다(벤더 백포트 필요).
- **배포판 백포트**: RHEL 8.10의 `4.18.0-553.191.1.el8_10`, AlmaLinux 8의 4.18도 취약 코드를 백포트해 갖고 있어 취약합니다. RHEL 7.9(3.10), SLES 12 SP5(4.12)는 업스트림 코드가 없어 미영향.
- **테스트된 기본 설정** (연구자, 비권한 사용자):

| 배포판 | 커널 | 경로 | 결과 |
| --- | --- | --- | --- |
| Ubuntu 24.04.5 | 7.0.0-1021-aws | deterministic | root |
| Ubuntu 22.04 (AWS) | 6.8.0-1070-aws | deterministic | root |
| Ubuntu 22.04 (GA) | 5.15.0-1125-gcp | race | root |
| Debian 13 | 6.12.121+deb13-cloud-amd64 | deterministic | root |
| Debian 12 | 6.1.0-57-cloud-amd64 | race | root |
| RHEL 10.3 | 6.12.0-264.22.1.el10_3 | deterministic | root |
| RHEL 9.9 | 5.14.0-741.29.1.el9_9 | race | root |
| RHEL 8.10 | 4.18.0-553.191.1.el8_10 | race | root |
| SLES 16.1 | 6.12.0-160100.9-default | deterministic | root |
| Amazon Linux 2023 | 6.18.65-133.195.amzn2023 | deterministic | root |
| Fedora 45 | 7.3.8-300.fc45 | deterministic | root |

- **컨테이너 탈출**: 익스플로잇은 권한 없는 `socket`·`pipe`·`splice` 호출만 씁니다(Docker 기본 seccomp가 모두 허용). 기본 컨테이너는 `tls` 모듈을 직접 올릴 수 없지만, **호스트가 스스로 `tls`를 로드하는 경우** 그 컨테이너에서 취약점을 쓸 수 있습니다. 연구자는 **Ubuntu 22.04·24.04**(AWS)와 SLES 16.1이 부팅·로그인 시 `tls`를 로드한다고 보고했고, Ubuntu 22.04·24.04에서 **마운트·권한 추가 없는 기본 Docker 컨테이너 → 호스트 root** 탈출을 재현했습니다.
- **차단되지 않는 것**: SELinux enforcing, Ubuntu AppArmor 제한, CloudLinux CageFS·LVE. (CageFS 안에서 익스플로잇 파일 탐지 보도.)
- **야생 악용(확인/미확인)**: CloudLinux Imunify가 **2026-12-17 12:25 UTC**부터 공유 호스팅 고객 서버의 CageFS 안에서 공개 익스플로잇 파일을 탐지했습니다. **성공 실행은 미확인**, CISA KEV 미등재.

## 패치 현황 (2026-12-19 06:00 KST 직접 확인)

| 대상 | 상태 | 고정 버전 / 비고 |
| --- | --- | --- |
| 업스트림 | 패치됨 (12-14) | `6.1.195` · `6.6.165` · `6.12.122` · `6.18.68` · `7.3.9` · mainline `7.4-rc6` (`80a141905909`) |
| Debian | 패치됨 | 13 `6.12.122-1` (DSA-6716-1) · 12 `6.1.195-1` (DLA-4991-1) · sid/forky `7.3.9-1` |
| AlmaLinux | 패치됨 (12-17) | 8 `4.18.0-553.200.2.el8_10` · 9 `5.14.0-741.37.2.el9_9` · 10 `6.12.0-264.27.2.el10_3` (production repo) |
| Ubuntu | **미패치** | 20.04·22.04·24.04·26.04·26.10 `linux` 모두 Vulnerable (26.10·26.04는 work in progress) · 우선순위 High · USN 없음 (페이지 12-18 갱신) |
| RHEL | **미패치** | RHEL 8·9·10 `kernel`·`kernel-rt` Affected · Important · errata 없음 (12-18) |
| Rocky Linux / Oracle Linux | 미패치 | RHEL 소스 기반 — RHEL 수정 대기 |
| CloudLinux | 부분 | KernelCare livepatch 12-18 기준 **test feed**(일부만) · CloudLinux 8·7 Hybrid 고정 커널 Beta |
| SUSE | 취약 표기 | heise 12-18 기준 SUSE가 affected로 표기 (전용 추적 페이지는 이 정리에서 직접 확인하지 않음 — `[미확인]`) |

> 배포판 커널의 `uname -r`은 업스트림 버전과 다릅니다(Debian `6.12.0-xx` ABI 이름, RHEL 백포트). **각 배포판 공지와 함께 대조**하세요.

## 3분 점검과 임시 완화

```bash
uname -r                  # 커널 릴리스 확인
lsmod | grep -w tls       # tls 모듈이 로드돼 있으면 출력
```

`check_dirty_wrap.sh`는 위 두 가지와 `/etc/modprobe.d`의 `install tls /bin/false` 설정, `bonding` 로드·본딩 인터페이스, `CONFIG_TLS=` 상태를 읽기 전용으로 점검합니다.

```bash
bash check_dirty_wrap.sh            # 사람이 읽는 결과 (종료 코드 0/1/2)
bash check_dirty_wrap.sh --json     # JSON
bash check_dirty_wrap.sh --self-test
```

### 패치 전 임시 완화 (본딩·kTLS를 쓰지 않는 호스트, 유지보수 창에서만)

```bash
echo "install tls /bin/false" | sudo tee /etc/modprobe.d/dirtywrap.conf
sudo modprobe -r bonding tls
lsmod | grep -w tls    # 출력이 없어야 정상
```

- **`blacklist tls`는 부족합니다** — `bonding` 모듈이 의존성으로 `tls`를 끌어올 수 있어 `blacklist`가 막지 못합니다.
- 비특권 user namespace 제한은 `tls`를 사용자가 직접 올리는 경로만 막습니다. **Ubuntu 22.04·24.04(AWS)·SLES 16.1은 호스트가 스스로 `tls`를 로드**하므로 이 제한으로는 막지 못합니다.
- **⚠️ NIC 본딩(LACP) 서버에서는 네트워크가 끊깁니다.** 이 설정은 `bonding`이 의존성으로 `tls`를 끌어오는 것도 막기 때문에, `bonding`을 쓰는 서버에서 `modprobe -r bonding tls`를 실행하면 본딩 링크가 내려가고 **`dirtywrap.conf`가 남아 있는 동안 다시 올라오지 않습니다.** 본딩·kTLS 호스트는 **패치 커널로 바로 올라가세요.** (CloudLinux도 본딩 업링크 서버에 검증된 완화책이 없다고 안내)
- 이 설정은 kTLS를 쓰는 프로그램(웹 서버·NFS over TLS 등)도 끕니다. `CONFIG_TLS=y`(빌트인) 커널은 `lsmod`에 안 보이고 이 모듈 차단 완화가 적용되지 않으므로 패치 커널이 답입니다.
- 패치 후 제거: `sudo rm /etc/modprobe.d/dirtywrap.conf`
- 이미 실행됐다고 의심되면: 변조된 페이지는 메모리에 남습니다. 패치 커널로 **재부팅**하면 지워지고, 재부팅 전이라면 root로 `echo 3 | sudo tee /proc/sys/vm/drop_caches`로 디스크에서 다시 읽게 할 수 있습니다. (완전한 침해 조사·정리는 별개입니다.)

## 확인과 미확인

- **확인**: CVE·CVSS 7.8·도입/수정 커밋, 연구자 재현(6개 배포판 기본 설정 root), Ubuntu 22.04·24.04 기본 Docker → 호스트 root, SELinux enforcing 미차단, 업스트림 12-14 고정 릴리스, Debian·AlmaLinux 고정 패키지, Ubuntu·RHEL 미패치(12-19), CloudLinux Imunify의 공유 호스팅 익스플로잇 파일 탐지(12-17~).
- **미확인**: 실제 침해 성공 사례(CloudLinux "successful runs are not confirmed"), CISA KEV 등재 여부(미등재), Rocky/Oracle/SUSE 전용 추적 페이지의 최신 상태, KernelCare livepatch의 production 배포 시점.
- 성공 여부와 무관하게 야생에서 탐지된 것은 **공개 PoC 파일**이고, 변경된 익스플로잇은 Imunify 차단을 우회할 수 있다고 CloudLinux가 안내했습니다.

## 출처

- 연구자 페이지: `https://agus.red/DirtyWrap` · PoC `https://github.com/agusnicco/DirtyWrap`
- oss-security 공개: `https://openwall.com/lists/oss-security/2026/12/16/3`
- kernel.org CVE 공지: `https://lore.kernel.org/linux-cve-announce/2026121619-CVE-2026-145930-41d3@gregkh/`
- cve.org: `https://www.cve.org/CVERecord?id=CVE-2026-145930`
- 수정 커밋: `https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=80a141905909`
- 도입 커밋: `https://git.kernel.org/pub/scm/linux/kernel/git/torvalds/linux.git/commit/?id=d829e9c4112b`
- Debian 보안 트래커: `https://security-tracker.debian.org/tracker/CVE-2026-145930` (DSA-6716-1 · DLA-4991-1)
- AlmaLinux 공지(2026-12-17): `https://almalinux.org/blog/2026-12-17-dirtywrap-cve-2026-145930/`
- Ubuntu CVE 페이지(2026-12-18 갱신): `https://ubuntu.com/security/CVE-2026-145930`
- Red Hat CVE 페이지: `https://access.redhat.com/security/cve/cve-2026-145930`
- CloudLinux 상태 페이지 / 권고: `https://cloudlinux.statuspage.io/` · `https://cloudlinux.zendesk.com/hc/en-us/articles/32647222344732`
- heise online (2026-12-18): `https://www.heise.de/en/news/Dirty-Wrap-Linux-flaw-grants-root-access-11566020.html`

> 이 문서는 2026-12-19 06:00 KST 기준으로 공개·공식 페이지를 직접 확인해 정리했습니다. 패치 상태는 하루 단위로 바뀌므로 실제 적용 전 각 배포판 공지를 다시 확인하세요. 뉴스픽 파트너스 관련 기사는 이 주제로 확인되지 않아 포함하지 않았습니다.
