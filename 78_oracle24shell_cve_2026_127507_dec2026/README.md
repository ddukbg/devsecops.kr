# Oracle24Shell (CVE-2026-127507) — Oracle Database XML DB 인증 전 원격 코드 실행 (2026-12-16)

[한국어](README.md) | [English](README_en.md)

Oracle Database의 **기본 설정**에서 인증 없이 원격 코드 실행이 가능한 취약점 **CVE-2026-127507**이 공개됐습니다. 별칭은 **Oracle24Shell**입니다. 2002년 Oracle Database **9.2.0.1**에 들어온 결함이 2026년 **23.26.3.0.0**까지 약 24년 동안 남아 있었습니다. 한국 보안기업 **티오리(Theori)** 의 자율형 AI 보안 플랫폼 **Xint(진트)** 연구팀(윤태식, Taisic Yun)이 발견해 **ZDI**(`ZDI-26-1268`, `ZDI-CAN-36322`)를 통해 제보했고, Oracle은 **2026-12-15(UTC)** 12월 정기 보안 업데이트(CSPU)로 패치했습니다.

인스타그램 카드뉴스 78편의 상세 정리본입니다. 댓글에 `ORACLE24`를 남기면 이 문서와 점검 스크립트를 DM으로 보냅니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 취약점 | **CVE-2026-127507** · 별칭 **Oracle24Shell** · CWE-191 (정수 언더플로 → OOB 쓰기) |
| 점수 | **CVSS 3.1 9.8 Critical** — `AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H` (Oracle·cve.org·ZDI 동일) |
| 원인 | Oracle XML DB(XDB)가 HTTP `Authorization` 헤더를 **인증 검증 전에** `qmhParseAuth`로 파싱 |
| 도달 | 기본 **TCP/1521** Oracle Net 리스너에 `(PRESENTATION=HTTP)(SERVICE_NAME=<DB이름>XDB)` — Free 기본값 `FREEXDB` |
| 필요한 것 | 네트워크 도달 + **DB 이름**. DB 계정·비밀번호·서명 검증·별도 웹 포트는 필요 없음 |
| 영향 | `19.3–19.32` (19c) · `21.3–21.24` (21c) · `23.4.0–23.26.3` (23ai / Free 포함) |
| 고정 | **`19.33+`**, **`23.26.4+`**, 21c는 **2026-12 CSPU**(My Oracle Support Doc ID `CPU465`) |
| 발견·제보 | Xint (Theori) · Taisic Yun · ZDI `ZDI-26-1268` · 2026-10-28 벤더 보고, 2026-12-15 공개 |
| 악용 상태 | 2026-12-16 기준 **야생 악용 미확인** · CISA KEV 미등재 · 익스플로잇 코드 미공개(write-up·데모만) |
| 점검 | `check_oracle24shell.sh` (읽기 전용, `--self-test` 18/18) |

## 왜 생겼나 — 인증보다 먼저 헤더를 읽는다

Oracle Database로 들어오는 외부 연결은 Oracle Net 리스너가 받습니다. 일반 SQL 연결은 로그인 뒤 세션이 열리지만, 데이터베이스에 내장된 **Oracle XML DB(XDB)** 는 HTTP와 WebDAV를 처리하는 별도 워커를 갖고 있습니다. 이 워커가 HTTP `Authorization` 헤더를 **사용자 자격증명을 확인하기 전에** 파서(`qmhParseAuth`)로 읽습니다. 취약 코드는 바로 이 이른 파싱 단계에 있습니다.

23.26.3.0.0의 연결 정보는 이렇습니다(Xint 원문).

```text
Connect info: (PRESENTATION=HTTP)(SERVICE_NAME=FREEXDB)

TCP/1521
  -> Oracle Net listener
  -> XDB shared-server worker
  -> HTTP Authorization header
  -> qmhParseAuth
```

- 별도 HTTP 포트를 열 필요가 없습니다. 현재 버전은 **기본 TCP/1521 리스너**에 `PRESENTATION=HTTP`를 붙여 XDB 워커로 들어갑니다.
- XDB 서비스 이름은 `<DB이름>XDB` 형식입니다(DB가 `PROD`면 `PRODXDB`). Oracle Database Free의 기본값은 `FREEXDB` 입니다. 즉 **DB 이름만 알면** 됩니다.
- 9.2·10.2 시절에는 표준 설치 + 리스너 기동만으로 XDB HTTP/WebDAV가 **TCP/8080에 기본 노출**됐습니다.

## 1바이트에서 명령 실행까지

`qmhParseAuth`의 `aws` 분기는 `"<username>":<credential>` 형태를 기대합니다. 여기서 여는 따옴표 바로 뒤에 콜론이 오면, 사용자 이름 길이가 `-1`로 계산됩니다. 이 값이 16비트 unsigned integer에 저장되며 **`0xffff`로 언더플로**하고, 파서는 그 길이를 그대로 인덱스로 써서 **`username[0xffff]`에 NUL 1바이트를 씁니다**(입력 버퍼에서 약 64KiB 떨어진 곳).

```text
정상 헤더:    Authorization: aws "A":credential   -> username = "A" (길이 1)
공격 헤더:    Authorization: aws ":credential     -> 길이 -1 -> 0xffff
```

그 한 바이트를 코드 실행으로 바꾸는 흐름은 이렇습니다(Xint 분석, Oracle Database Free **23.26.3.0.0 x86-64**에서 검증).

1. 같은 크기의 정상 요청 두 개를 같은 연결에서 먼저 처리해, authorization 버퍼와 현재 요청 객체의 간격을 일정하게 맞춥니다.
2. 다음 악의적 요청의 NUL 쓰기가 요청 객체 안의 **stream 포인터**에 떨어지게 합니다(절대 힙 주소를 추측하는 대신 두 객체의 거리를 이용).
3. 포인터의 마지막 바이트가 0이 되며, 그 포인터가 현재 네트워크 패킷의 **수신 버퍼**를 가리키게 됩니다. 버퍼에는 콜백 정보와 명령 문자열이 함께 들어 있습니다.
4. XDB 오류 처리기 `qmh_error`가 콜백을 부르고, Oracle 실행 파일 안의 기존 코드가 명령 문자열을 **`system()`** 에 넘깁니다. 쉘코드를 주입하지 않습니다.
5. 결과적으로 **`oracle` 운영체제 계정 권한**으로 명령이 실행됩니다. 포인터의 마지막 바이트는 연결마다 달라서 연결을 여러 개 미리 열어 두고 하나씩 시도합니다. 준비 요청·악의적 요청·콜백 데이터를 같은 패킷에 넣기 때문에 힙 상태 초기화나 DB 재시작 같은 전제 조건이 없습니다.

23.26.3 바이너리에는 `Basic`과 `aws` 두 인증 분기가 모두 남아 있고 같은 언더플로를 갖고 있습니다. 기본 설정에서는 Basic 경로가 취약 계산 전에 막히지만, **`aws` 분기는 요청 대상과 서명 유효성은 나중에 판단하고 파싱은 먼저 하므로** 인증이 성공하지 못해도 취약 코드까지 도달합니다. 오래된 버전은 Basic 입력으로, 21.3·23.x는 aws 형식 입력으로 같은 결함에 닿습니다.

## 24년을 건너온 같은 결함

| 시점 | 버전 | 내용 |
| --- | --- | --- |
| 2002 | `9.2.0.1` | XDB 추가. 표준 설치 + 리스너 기동 시 **TCP/8080에 HTTP/WebDAV 기본 노출**. Basic 인증 경로에 같은 OOB 쓰기 |
| 2002~ | `9.2` · `10.2` | 같은 OOB 쓰기가 Basic 인증 경로에 그대로 존재 |
| 2021~ | `21.3` · `23.x` | 같은 결함이 **aws 인증 경로**에도 존재 |
| 2026 | `23.26.3.0.0` (Free) | 기본 설정에서 **TCP/1521 `(PRESENTATION=HTTP)`** 로 도달, `oracle` 계정 권한 명령 실행 확인 |

Xint는 9.2.0.1 바이너리에서도 같은 취약 코드를 확인했다고 밝혔습니다. XDB의 HTTP Authorization 파서라는, Oracle Database의 보통 로그인 경로 바깥에 있었기 때문에 24년간 연구가 덜 닿았다는 설명입니다.

## 영향 버전과 고정 버전

Oracle Critical Security Patch Update Advisory — **December 2026 (2026-12-15 UTC)** 기준입니다.

| 릴리스 | 영향 버전 | 고정 버전 · 패치 |
| --- | --- | --- |
| 19c | `19.3 – 19.32` | **`19.33` 이상** |
| 21c | `21.3 – 21.24` | **2026년 12월 CSPU** (My Oracle Support Doc ID `CPU465`) |
| 23ai · Free | `23.4.0 – 23.26.3` | **`23.26.4` 이상** |

- 같은 12월 CSPU에 Oracle Database Server 패치 3건이 들어 있습니다. `CVE-2026-127506`(Oracle Text, CVSS **9.9**, Create Session 권한 필요, Oracle Net)과 `CVE-2026-127508`(XML Database, CVSS **7.1**, Create Session 권한 필요, Oracle Net)입니다. **인증 없이 원격에서 악용 가능한 것은 127507 하나**입니다(Risk Matrix의 "Remote Exploit without Auth? = Yes").
- 수정된 파서는 여는 따옴표 뒤의 사용자 이름 시작이 콜론보다 앞에 있는지 검증하고, 콜론 바로 앞에 별도의 닫는 따옴표를 요구하며, NUL 쓰기 전에 계산된 사용자 이름 길이가 `0xffff`를 넘는지 거부합니다. 이 검사가 Basic과 aws 두 분기에 모두 들어갔다고 Xint는 정리했습니다.
- **정확한 패치 빌드 번호는 공개 권고에 없습니다.** 벤더 고객용 패치 문서(My Oracle Support)에 제품·플랫폼별로 적혀 있어, 버전 배너만으로는 패치 설치 여부를 확정할 수 없습니다. `opatch lsinventory`의 패치 이력과 MOS 패치 문서를 함께 보세요.
- Oracle Credit: *Taisic Yun of Xint working with Trend Micro Zero Day Initiative*.

## 지금 상태 — 악용·공개 범위

2026-12-16 기준으로 확인한 내용입니다.

- **야생 악용 미확인.** Xint는 자사가 아는 악용 사례가 없다고 밝혔고, 미국 정부 평가도 알려진 악용 없음을 기록했습니다. CISA KEV 카탈로그에도 없습니다.
- **익스플로잇 코드 미공개.** Xint는 기술 write-up과 데모 영상을 공개했지만 무기화한 익스플로잇 코드는 공개하지 않았습니다.
- 검증은 **Oracle Database Free 23.26.3.0.0 x86-64 Linux** 기준입니다. 이 빌드는 비-PIE라 코드 주소가 고정돼 있어 RCE 체인의 Oracle 주소가 빌드에 종속됩니다. 다른 빌드·플랫폼에서의 재현은 이 문서의 확인 범위 밖입니다.
- 공개 PoC 저장소나 제3자 재현은 이 문서에서 검증하지 않았습니다.

## 지금 할 일

### 1) 패치 — 1순위

- `19.33+`, `23.26.4+`로 올리고, 21c는 **12월 2026 CSPU(MOS Doc ID `CPU465`)** 를 적용합니다.
- 패치 문서(README)의 재시작 요구사항을 확인합니다. DB 인스턴스를 재시작해야 적용되는 패치입니다.

### 2) 당장 패치할 수 없다면 — 노출 경로부터 좁힙니다

- Oracle 공식 안내(oracle24shell.com 「If you cannot patch immediately」): **TCP/1521을 신뢰 클라이언트로 제한**하고, 쓰지 않는 **`(PRESENTATION=HTTP)` XDB 경로를 비활성화하거나 차단**합니다.
- **WAF는 대체가 아닙니다.** 트래픽이 HTTP가 아니라 Oracle Net(TCP/1521) 리스너로 들어가므로 WAF가 이 트래픽을 보지 못할 수 있습니다.
- **9.2·10.2**를 아직 쓴다면 TCP/8080의 XDB HTTP/WebDAV도 함께 확인하고, 그 서비스를 쓰는 클라이언트를 먼저 확인한 뒤 접근을 제한합니다.

### 3) 흔적 점검 — DB 로그인 로그가 아닙니다

취약 코드가 **자격증명 검증 전에** 실행되기 때문에 **DB 로그인 감사 기록에는 남지 않습니다**. 대신 다음을 봅니다.

- **TCP/1521 리스너 연결 기록** (리스너 로그·방화벽·보안그룹 플로우 로그)
- **호스트 프로세스 로그** (`oracle` 계정으로 실행된 예상 밖의 프로세스·명령)
- `lsnrctl services` 출력에서 `<DB이름>XDB` 서비스와 HTTP presentation 등록 여부

```bash
# 읽기 전용 점검 (이 호스트에서 Oracle 프로세스·리스너·XDB 서비스·버전을 확인)
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/78_oracle24shell_cve_2026_127507_dec2026/check_oracle24shell.sh
bash check_oracle24shell.sh --self-test      # 판정 규칙 18건
bash check_oracle24shell.sh                   # 이 호스트 점검 (--json, --db-version 23.26.3.0.0)
```

## 점검 스크립트 — `check_oracle24shell.sh`

읽기 전용입니다. 패키지 설치·서비스 중지·재시작·방화벽 변경을 하지 않습니다.

| 옵션 | 설명 |
| --- | --- |
| `--self-test` | 판정 규칙 18건 검증(버전 판정 13건 + 리스너·XDB·프로세스 탐지 5건) |
| `--db-version X` | 버전 문자열을 직접 지정해 판정 (예: `23.26.3.0.0`, `19.32`, `21.24`) |
| `--ss-file PATH` / `--ps-file PATH` / `--lsnrctl-file PATH` | `ss -lnt`, `ps -eo user,args`, `lsnrctl services` 출력을 파일로 넣어 오프라인 점검 |
| `--json` | 결과를 JSON으로 출력 |
| 종료 코드 | `0` 점검 완료(경고 유무와 무관), `2` 사용법 오류 |

확인 항목:

1. Oracle 프로세스(`ora_pmon_*`, `tnslsnr`)
2. TCP 1521 리스너가 모든 인터페이스(`0.0.0.0`, `[::]`, `*`)에 열려 있는지, 8080이 열려 있는지
3. `lsnrctl services` 출력에 XDB 서비스가 보이는지
4. 버전 판정 — `19.3–19.32` / `21.3–21.24` / `23.4.0–23.26.3` 이면 경고, `19.33+`·`23.26.4+`는 정보, 9.2~12.2는 레거시 경고
5. 21c는 버전만으로 CSPU 적용 여부를 가릴 수 없어 `CSPU_REQUIRED`(정보·경고)로 표시하고 `opatch lsinventory`·MOS 확인을 안내합니다.

검증: `bash -n` 통과, `--self-test` **18/18**, 가짜 `ps`·`ss`·`lsnrctl services` 픽스처로 취약 버전(23.26.3.0.0)·고정 버전(23.26.4.0.0)·21.24·19.32 경로와 JSON 출력을 확인했습니다. 이 환경에 Oracle Database가 없어 실제 Oracle 호스트 실행은 하지 못했습니다(스크립트는 버전을 자동 판독하지 못하면 `sqlplus`/`lsnrctl` 안내를 남깁니다).

## 확인하지 못한 것

- My Oracle Support 고객 패치 문서의 정확한 패치 빌드 번호(공개 권고에 없음)
- 제3자 독립 재현, 다른 빌드·플랫폼에서의 악용 가능성
- 실제 인터넷에 노출된 Oracle Database 인스턴스 수
- 국내 도입 환경의 12월 CSPU 적용 현황

## 출처

- Xint Blog — *Oracle24Shell: A 24-Year-Old Pre-Authentication RCE in Oracle Database's Default Configuration* (2026-12-16): https://xint.io/blog/oracle24shell-remote-code-execution
- Oracle24Shell 특설 사이트: https://www.oracle24shell.com/
- Oracle Critical Security Patch Update Advisory — December 2026: https://www.oracle.com/security-alerts/cspudec2026.html (Text Form: https://www.oracle.com/security-alerts/cspudec2026verbose.html)
- ZDI-26-1268: https://www.zerodayinitiative.com/advisories/ZDI-26-1268/
- CVE Record CVE-2026-127507: https://www.cve.org/CVERecord?id=CVE-2026-127507
- GitHub Advisory GHSA-vq44-xm2j-h6g2: https://github.com/advisories/GHSA-vq44-xm2j-h6g2
- The Hacker News (2026-12-16): https://thehackernews.com/2026/12/24-year-old-oracle24shell-database-flaw.html
- SecurityOnline (2026-12-16): https://securityonline.info/oracle24shell-oracle-database-rce-cve-2026-127507/
- 연합뉴스 (2026-12-16): https://www.yna.co.kr/view/AKR20261216134200017
- 바이라인네트워크 (2026-12-16): https://byline.network/2026/12/16-760/
