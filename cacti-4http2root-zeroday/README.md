# Cacti `4HTTP2ROOT` / `4HTTP2SHELL` — 게스트 계정에서 4번의 요청으로 RCE

[English](README_en.md)

- **확인 기준일**: 2026-11-30 KST
- **영향**: Cacti Core **1.2.31 이하** (`<= 1.2.31`)
  - Guest 계정이 활성화된 경우: **비인증** 원격 명령 실행
  - Guest 계정이 꺼져 있어도: 기본 **Normal User** 권한(View Graphs + Update Profile) 계정이면 동일한 SQL 인젝션 → 관리자 탈취 (`GHSA-5x85-g4vc-gq53`)
- **상태**: **CVE 미부여 · CISA KEV 미등재 · 정식 1.2.32 미출시**
  - 2026-11-28: Cacti가 `1.2.31` 유지보수 브랜치(PR #9013, 커밋 `8910e2a`)·`1.2.x`(#9014, `49fd19b`)·`develop`(#9015, `e23470d`)에 수정 병합
  - 2026-11-29: `GHSA-5x85-g4vc-gq53` 공개 (CVSS v3.1 **8.8**, 인증 사용자 경로 기준)
- **악용**: 2026-11-27 watchTowr가 Attacker Eye로 실제 악용을 포착, 11-29 FAQ에 `Exploitation: In The Wild` 반영. Previdian은 11-27 자사 Cacti 허니팟에서 단일 IP의 time-based SQL 인젝션 프로브 22건을 기록(성공한 RCE는 미확인). 공격자·피해자는 비공개.
- **점검 스크립트**: [`check_cacti_4http2root.sh`](check_cacti_4http2root.sh) (읽기 전용)

---

## 1. 4번의 요청으로 벌어지는 일

| 단계 | 요청 | 무슨 일이 일어나는가 |
| --- | --- | --- |
| 1 | `GET /cacti/auth_profile.php?tab=general` | 게스트 세션 쿠키와 CSRF 토큰을 받는다. 자격증명은 보내지 않는다 |
| 2 | `POST /cacti/auth_profile.php?tab=general&action=update_data` (`name=preview_graphs_per_page`, `value=1;UPDATE poller_item …`) | 프로필 AJAX 저장 경로는 **설정 이름만 확인하고 값을 검증하지 않는다** → SQL 문자열이 `settings_user`에 그대로 저장 |
| 3 | `GET /cacti/graph_view.php?action=preview&clear=1` | 저장된 값이 `graphs` 요청 변수의 **기본값**이 되고, 요청 필터(`FILTER_VALIDATE_INT`)를 타지 않은 채 `LIMIT 0,1;UPDATE …` 로 조립된다. PDO가 다중 구문을 허용해 `poller_item.arg1`이 셸 명령으로 바뀐다 |
| 4 | `GET /cacti/graph_realtime.php?action=init` | 실시간 폴러가 `POLLER_ACTION_SCRIPT` 항목의 `arg1`을 `exec_poll()` → `popen()` 으로 실행한다 |

응답은 네 번 모두 200이고 화면도 정상이다. 남는 흔적은 PHP 로그의 `non-numeric` 경고 한 줄이다.

## 2. 왜 이렇게 됐나 (근본 원인 4개)

1. **값 검증 없음** — `auth_profile.php?action=update_data` → `api_auth_update_user_setting()`은 설정 이름이 존재하는지만 확인한다. 일반 폼 경로(`save_user_settings()`)가 하는 비수치 값 초기화와 `is_view_allowed('graph_settings')` 검사를 AJAX 경로는 건너뛴다.
2. **저장값이 요청 필터를 우회** — `validate_store_request_vars()`는 요청에 없는 변수를 기본값으로 채우는데, 그 기본값은 `FILTER_VALIDATE_INT`를 거치지 않는다.
3. **문자열로 조립되는 LIMIT** — `graph_view.php`가 `LIMIT` 절을 문자열로 만들고 `get_allowed_graphs()`가 준비된 구문이 아닌 쿼리에 그대로 넣는다. `lib/database.php`가 `PDO::ATTR_EMULATE_PREPARES=false`·`PDO::MYSQL_ATTR_MULTI_STATEMENTS=false`를 설정하지 않아 두 번째 문장까지 실행된다.
4. **DB에 저장된 명령을 폴러가 실행** — `poller_item.arg1`은 allowlist 없이 `popen()`으로 전달된다. 그 행을 쓸 수 있는 주체는 셸을 얻는다.

## 3. 발동 조건과 예외

- **필수(비인증 경로)**: Guest 계정 활성. Cacti는 `0.8.7`부터 기본 비활성이므로, 게스트를 켠 구성만 해당한다.
- **인증 경로**: Guest를 꺼도 `View Graphs`(realm 7) + `Update Profile`(realm 20) 권한이 있는 계정 — 기본 `Normal User` 권한 세트에 포함 — 이면 같은 SQL 인젝션이 성립한다. 추가 설정은 필요 없다.
- **권한 수준**: 연구자 랩은 웹/폴러를 root로 돌려 root 셸을 시연했지만, 일반 배포에서는 `www-data`/`apache` 등 웹 서버 계정 권한이다. 셸 획득 자체는 배포 방식과 무관하다.
- **버전 확인**: 연구자·Cacti 권고 모두 `<= 1.2.31`을 영향 범위로 본다. 상세 검증은 1.2.31에서 이뤄졌다.
- **Cacti 서버가 중요한 이유**: SNMP 커뮤니티 문자열, 장비 로그인, 폴러 SSH 키, `include/config.php` DB 계정, 메일 릴레이 계정을 들고 있고, 관리망에 닿는 위치에 있는 경우가 많다. 한 번 뚫리면 감시 서버가 피벗이 된다.

## 4. 지금 할 일

1. **Guest User → No User**: `Console > Configuration > Settings > Authentication`. 그래프 공유가 필요하면 게스트 대신 읽기 전용 계정 + VPN/MFA, 또는 정적 이미지·Grafana 스냅샷으로 대체한다.
2. **웹 UI를 관제망·VPN으로 제한**: `cacti.conf`의 `Require all granted`를 지우고 `Require ip <관리망 CIDR>`만 남긴다.
3. **1.2.31 수동 패치 적용** (정식 1.2.32 전까지):
   ```bash
   curl -fsSLO https://github.com/Cacti/cacti/commit/8910e2aa42bf30d313bdce91c562cb377f3442eb.patch
   cd /path/to/cacti
   patch -p1 < 8910e2aa42bf30d313bdce91c562cb377f3442eb.patch
   ```
   Cacti 팀은 운영 반영 전 랩 테스트를 권고한다. 패치는 게스트의 프로필·그래프 설정 저장을 막고 그래프 설정 검증을 추가한다.
4. **권한·흔적 정리**: 폴러를 root로 돌리고 있다면 `cacti` 계정으로 분리한다. 변조 흔적이 있던 서버는 `poller_item` 원복 → 서버 격리 → **SNMP v2c/v3 문자열·장비 SSH 키·`include/config.php` DB 비밀번호**를 일괄 교체한다.

## 5. 3분 점검 (읽기 전용)

```bash
# 1) 수치 설정에 문자열이 저장된 흔적 (같은 계열 6개 설정을 함께 본다)
mysql cacti -e "SELECT user_id,name,value FROM settings_user
  WHERE name IN ('preview_graphs_per_page','treeview_graphs_per_page','realtime_interval',
                 'min_tree_width','max_tree_width','page_refresh')
    AND value NOT REGEXP '^[0-9]+$';"

# 2) 폴러 명령 변조
mysql cacti -e "SELECT local_data_id,arg1 FROM poller_item
  WHERE arg1 REGEXP '[;&|\$]|/bin/|bash|curl|wget|nc ';"

# 3) 4단계 연쇄 요청
grep -E "auth_profile\.php.*update_data|graph_realtime\.php\?action=init" \
  /var/log/httpd/*access* /var/log/nginx/*access* 2>/dev/null | tail -50

# 4) PHP 경고
grep -i "non-numeric" /var/log/php* /var/log/httpd/*error* 2>/dev/null | tail -30
```

스크립트로 한 번에:

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/cacti-4http2root-zeroday/check_cacti_4http2root.sh
bash check_cacti_4http2root.sh            # 사람이 읽는 출력
bash check_cacti_4http2root.sh --csv      # CSV
bash check_cacti_4http2root.sh --strict   # 흔적이 있으면 종료코드 1
```

모두 읽기 전용이며 시스템을 변경하지 않는다. `--web`(Cacti 경로), `--db`(DB 이름), `--root`(chroot/이미지 마운트)로 경로를 지정할 수 있다.

## 6. 타임라인

| 날짜 (UTC) | 사건 |
| --- | --- |
| 2026-11-19 | `@amdadulbari`가 프로필 설정 SQL 인젝션을 Cacti에 비공개 제보 (훗날 GHSA-5x85-g4vc-gq53) |
| 2026-11-26 | `ek0ms savi0r`이 `4HTTP2ROOT` 공개 (PoC·write-up·영상). 저장소 `Sad-Girls-0day-Club` |
| 2026-11-27 | 저장소가 `4HTTP2SHELL`로 개칭. Previdian 허니팟 프로브 22건. watchTowr Attacker Eye가 실제 악용 포착 |
| 2026-11-28 | Cacti, 1.2.31·1.2.x·develop 브랜치에 수정 병합. BleepingComputer·The Hacker News에 확인 답변 |
| 2026-11-29 | `GHSA-5x85-g4vc-gq53` 공개(CVSS 8.8, No known CVE). watchTowr FAQ `Exploitation: In The Wild` 갱신 |
| 2026-11-30 | 정식 `1.2.32` 여전히 미출시 (본 문서 기준일) |

## 7. 출처

- watchTowr — 4HTTP2ROOT Cacti Zero-Day FAQ (2026-11-26 발행, 11-29 갱신): https://watchtowr.com/intelligence/4http2root-cacti-zero-day-faq/
- Cacti — `GHSA-5x85-g4vc-gq53` (2026-11-29): https://github.com/Cacti/cacti/security/advisories/GHSA-5x85-g4vc-gq53
- 공개 PoC 저장소: https://github.com/ekomsSavior/Sad-Girls-0day-Club/tree/main/4http2shell
- BleepingComputer (2026-11-27, 11-28 수정): https://www.bleepingcomputer.com/news/security/unpatched-cacti-zero-day-with-public-poc-gives-remote-code-execution/
- The Hacker News (2026-11-27): https://thehackernews.com/2026/11/unpatched-cacti-zero-day-enables-rce-in.html
- 1.2.31 유지보수 패치: https://github.com/Cacti/cacti/commit/8910e2aa42bf30d313bdce91c562cb377f3442eb.patch

수치·버전·패치 상태는 확인 기준일 이후 바뀔 수 있습니다. 운영 판단은 소속 조직의 보안 정책을 따르세요.
