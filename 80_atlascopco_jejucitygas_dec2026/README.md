# 아트라스콥코 사이버 사고 · 제주도시가스 랜섬웨어 — 본체가 아니라 외부 연동 접점이 뚫린 두 사고 (2026-12-17)

[한국어](README.md) | [English](README_en.md)

2026년 12월 둘째·셋째 주에 붙어 나온 두 사고를 함께 정리했습니다. 스웨덴 산업장비 기업 **아트라스콥코(Atlas Copco Group)** 는 12월 14일 그룹 안에서 진행 중인 사이버 보안 사고를 감지하고 **인터넷에서 접근되는 애플리케이션 연결을 일시 차단**했습니다. 같은 주 **제주도시가스**는 12월 10일 밤 **위탁 운영 서버**가 랜섬웨어로 뚫려 고객 성명·생년월일·자동이체 계좌번호까지 유출 가능 항목에 올랐습니다. 두 사고의 공통점은 **본체(팹·내부 업무망)가 아니라 밖과 이어 둔 시스템**에서 시작됐다는 점입니다.

인스타그램 카드뉴스 80편의 상세 정리본입니다. 댓글에 `ATLASJEJU`를 남기면 이 문서와 점검 스크립트를 DM으로 보냅니다.

## 한눈에

| 항목 | 아트라스콥코 | 제주도시가스 |
| --- | --- | --- |
| 성격 | 진행 중인 사이버 보안 사고(**원인·공격자 미공개**) | **랜섬웨어**에 의한 불법 접근, 개인정보 유출 **가능성** |
| 시점 | **2026-12-14 07:00 CET** 사고 감지·수습 착수 | **2026-12-10 22:00경** 침입 → 위탁업체 발견 → **12-11** 회사 확인 |
| 첫 조치 | **인터넷 노출 애플리케이션 연결 일시 차단**, 관계 당국 통보 | **공격 IP 차단·감염 시스템 격리**, 개인정보보호위원회·KISA 신고 |
| 고객 안내 | 해당 없음(고객 서비스 영향 미공개) | **12-11** 홈페이지 공지, **12-14** 고객 문자 |
| 규모 | 미공개 | **미공개** — 기술적 한계로 고객별 유출 항목 특정 불가 |
| 유출 여부 | **미확인**(초기 분석에서 유출 흔적 없다는 언론 인용, 확정 아님) | 실제 유출 규모·항목 **미확인** |

**아트라스콥코**: 임직원 약 **5만 6,000명** 규모의 스웨덴 산업장비 기업으로, 반도체 진공펌프·가스처리장치의 **에드워드(Edwards)** 와 반도체 공정용 유해가스 처리장치 **CSK** 를 산하에 두고 있습니다. 에드워드는 충남 **천안·아산** 등 국내 생산시설에서 진공펌프와 가스처리장치를 만들고, 주요 고객사는 **삼성전자·SK하이닉스·인텔·마이크론·TSMC** 입니다. 2026-12-09에는 부산의 압력제어 밸브 업체 **노바센(Novasen)** 인수를 완료해 Vacuum Technique 사업영역의 Semiconductor Chamber Solutions에 편입했습니다(직원 약 40명 합류, 2025년 매출 약 35.3억 원).

**제주도시가스**: 12월 10일 22시경 **외부 인프라와 연동해 운영하던 정보시스템**에 외부인이 랜섬웨어로 접근했습니다. 회사가 서버 운영을 맡긴 **위탁업체가 먼저 발견해 회사에 통보**했고, 회사는 12월 11일 비정상 접근을 확인했습니다. 유출 **가능** 항목은 성명(상호)·생년월일·성별·연락처·주소·이메일·고객(수용가)번호·사업자·법인등록번호, 자동이체 고객의 은행명·계좌번호·예금주명·예금주 생년월일·연락처, 그리고 사용량·사용금액·결제기록입니다. 제주 가구는 2025년 6월 기준 약 **5.7만**(제민일보 보도 인용)이지만 피해 가구 수는 공개되지 않았습니다.

## 왜 두 사고를 같이 보나

- **아트라스콥코**: 팹에 들어간 설비는 내부망에서만 동작하도록 구축돼 외부에서 직접 침투할 경로가 막혀 있습니다(업계 관계자, 뉴스1). 그런데 에드워드는 장비를 **24시간 모니터링**하고 고객의 운영시스템·공정관리 소프트웨어와 **연동**하며, SMARTLINK 같은 원격 모니터링을 제공합니다. 연구개발·장비 성능 개선·기술지원·고장 원인 분석 과정에서는 국내 고객이 준 정보가 **해외 모기업·계열사와 공유**될 수 있습니다. 팹을 분리해도 이 길은 남습니다.
- **제주도시가스**: 침입 지점이 회사 본체가 아니라 **위탁 운영 서버**였습니다. 발견도 회사가 아니라 위탁업체가 먼저 했습니다. 계좌번호와 요금·결제기록이 함께 있을 수 있어, 유출 시 **요금 미납·환급·안전점검을 사칭한 피싱·방문 사기**의 재료가 됩니다(가능성).
- 두 회사가 사고 뒤 가장 먼저 한 일도 같습니다. **밖으로 열린 연결을 닫는 것**이었습니다.

## 실무에서 오늘 확인할 3가지

1. **외부에 열린 앱·원격 유지보수 접점 목록**: 인터넷에서 닿는 고객 포털·모니터링·원격 도구를 세고, 원격 관리 포트(22·3389·5900·5985·5986)가 와일드카드 바인드로 열려 있는지 봅니다. 협력사가 쓰는 원격 지원 도구(TeamViewer·AnyDesk·RustDesk·VNC 등)는 **누가·언제·어디로** 붙는지 목록이 있어야 합니다.
2. **협력사·해외 관계사와 주고받는 데이터 범위·권한**: 계정 수명·키 등록·MFA, 공유 범위를 최소화합니다. 공용 계정과 전체 공개 NFS/SMB export는 먼저 정리합니다.
3. **감지 → 차단 → 무결성 검증 → 재개 런북**: 감지한 날 바로 끊고, 백업이 오프라인·불변인지 확인하고, 검증한 뒤 통제된 순서로 되돌립니다. 감사 로그(auditd)와 원격 로그 전달이 없으면 침입 경로 추적이 어렵습니다.

## 점검 스크립트 — `check_supplychain_ransomware_hygiene.sh`

읽기 전용입니다. 시스템을 바꾸지 않고 명령 출력만 읽습니다.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/80_atlascopco_jejucitygas_dec2026/check_supplychain_ransomware_hygiene.sh
bash check_supplychain_ransomware_hygiene.sh --self-test      # 판정 규칙 19건
bash check_supplychain_ransomware_hygiene.sh                    # 이 호스트 점검
bash check_supplychain_ransomware_hygiene.sh --json             # JSON 출력
bash check_supplychain_ransomware_hygiene.sh --strict           # WARN 있으면 종료코드 1
```

| ID | 보는 것 | 판정 |
| --- | --- | --- |
| H1 | `ss -lntp`의 `0.0.0.0`·`[::]` 바인드 중 22·3389·5900·5985·5986 | WARN |
| H2 | 실행 중인 원격 유지보수 도구(TeamViewer·AnyDesk·RustDesk·Splashtop·VNC 등) | WARN |
| H3 | `sshd_config` PasswordAuthentication·PermitRootLogin (미설정이면 기본값 yes로 경고) | WARN/PASS |
| H4 | 최근 로그인 출발 IP (`last -i`, 루프백 제외) | INFO |
| H5 | 대화형 셸을 가진 일반 계정(UID≥1000, nologin 제외) | INFO/PASS |
| H6 | 예약 작업의 외부 전송(rclone·rsync·scp·curl -T·ftp·sftp·nc) | WARN |
| H7 | 전체 공개(`*`) NFS export | WARN |
| H8 | 백업 도구 흔적(borg·restic·kopia)과 ro 마운트 | INFO/WARN |
| H9 | auditd 실행 여부 | PASS/INFO |

검증용으로 `--ss-file`·`--ps-file`·`--passwd-file`·`--last-file`·`--cron-file`·`--sshd-config`·`--exports-file`·`--mounts-file`·`--audit-status` 로 입력을 바꿔 넣을 수 있습니다(내장 `--self-test`가 같은 경로로 19개 판정을 확인합니다).

## 확인하지 못한 것

- 아트라스콥코: **어떤 애플리케이션이 끊겼는지, SMARTLINK 등 고객 서비스 영향, 공격 유형·공격자, 데이터 유출 여부, 복구 일정**. 회사 보도자료에 없고, 관계 당국 이름도 공개되지 않았습니다.
- 제주도시가스: **실제 유출 규모·항목, 침입 경로, 위탁업체명, 공격 조직**. "공격자가 유출 정보를 공개하겠다"는 **협박 보도**(개인정보호뉴스 2026-12-16)는 단독 보도로, 회사 공지·당국 발표에는 없습니다.
- 제주도시가스 가스앱: 12-11 공지에는 "가스앱 등 서비스 계정, 동일한 비밀번호를 사용하는 다른 사이트의 비밀번호 변경" 안내가 있었지만, 12-16 보도본에는 "출처가 불분명한 문자 속 링크를 누르지 말라"만 남았습니다. 회사가 문구를 고쳤는지, 가스앱이 이번 사고와 무관한지는 **확인되지 않았습니다**. 가스앱은 에스씨지랩이 운영하고 PASS 본인인증으로 가입하는 별개 서비스입니다.
- 경찰 수사 의뢰: 12-15 보도는 "의뢰 예정", 12-16 보도는 "의뢰"로 표기가 갈립니다.

## 출처

1. Atlas Copco Group, "Cyber security incident remediation actions have been activated" (2026-12-14) — https://www.atlascopcogroup.com/en/media/press-releases/2026/20261214-cyber
2. Atlas Copco Group, "South Korean vacuum valve company has become part of Atlas Copco Group" (2026-12-09) — https://www.atlascopcogroup.com/en/media/press-releases/2026/2026-novasen-closing
3. 뉴스1, "삼성·SK 장비 공급사 모기업 사이버 사고…공급망 보안 '경고등'" (2026-12-17 06:30, 황진중) — https://www.news1.kr/industry/general-industry/6389228
4. The Next Web, "Atlas Copco pulls internet-facing apps offline amid ongoing cyberattack" (2026-12-14) — https://thenextweb.com/news/atlas-copco-cyberattack-apps-offline
5. gasworld, "Atlas Copco disconnects systems amid cybersecurity incident" (2026-12-14) — https://www.gasworld.com/story/atlas-copco-disconnects-systems-amid-cybersecurity-incident/2266331.article/
6. CyberSIXT, "Atlas Copco cyberattack: internet-facing apps taken offline" (2026-12-14) — https://cybersixt.com/originals/atlas-copco-cyberattack
7. ebuildersecurity, "Atlas Copco Cyberattack Forces Internet-Facing Apps Offline" (2026-12-14) — https://ebuildersecurity.se/en/cyber-news/atlas-copco-cyberattack-internet-facing-apps-offline/
8. 제주도시가스, 「개인정보 유출(가능성) 안내 및 사과말씀」 (2026-12-11, 홈페이지 공지)
9. 제주매일, "제주도시가스 '랜섬웨어' 추정 접근 확인" (2026-12-14) — https://www.jejumaeil.net/news/articleView.html?idxno=407735
10. 뉴스1, "제주도시가스 랜섬웨어 공격 받아…'고객 개인정보 유출 가능성'" (2026-12-15, 2026-12-16 14:29 업데이트, 홍수영) — https://www.news1.kr/local/jeju/6387033
11. 뉴시스, "제주도시가스 '개인정보 유출 가능성…고객별 확인 어려워'" (2026-12-15 09:10, 오영재) — https://www.newsis.com/view/NISX20261215_0003908995
12. KBS 뉴스, "제주도시가스 랜섬웨어 공격…고객 개인정보 유출 가능성" (2026-12-14 22:12)
13. 개인정보보호뉴스, "제주도시가스 랜섬웨어 공격으로 고객 계좌번호·생년월일 유출" (2026-12-16, 백남정)
14. 알려줘닷컴, 제주도시가스 공지 전문 정리 (2026-12-14) — https://www.alryujo.com/934
15. Skylance, "Jeju City Gas: Media report claims ransomware attack, customer data possibly exposed (unconfirmed)" (2026-12-14) — https://skylancesecurity.com/briefings/global-2026-12-14-jeju-city-gas-ransomware

보도·벤더 공지 기준으로 정리했고 확인 기준일은 **2026-12-17 09:20 KST** 입니다. 패치·차단·운영 판단은 소속 조직의 보안 정책을 따르세요.
