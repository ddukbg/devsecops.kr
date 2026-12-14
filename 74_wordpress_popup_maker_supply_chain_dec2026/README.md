# WordPress Popup Maker 알림 피드 공급망 공격 (2026-12-13~14)

[한국어](README.md) | [English](README_en.md)

WordPress 인기 팝업 플러그인 **Popup Maker**가 받아 오는 **공식 알림 피드**가 오염돼, 관리자가 `wp-admin` 대시보드를 열기만 해도 악성 스크립트가 실행되는 사건입니다. Wordfence가 2026-12-13 PSA로 공개하고 BleepingComputer가 12-14 보도했으며, 작성 시점(2026-12-15 08시 KST) 기준 **고정 버전은 1.25.0**입니다.

인스타그램 카드뉴스 74편의 상세 정리본입니다. 댓글에 `POPUP`을 남기면 이 문서와 점검 스크립트를 DM으로 보냅니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 무엇이 뚫렸나 | 플러그인이 아니라 **벤더가 운영하는 알림 피드**(`pum_plugin_notices`)와, 그 응답을 그대로 렌더하는 관리자 화면 |
| 어떻게 실행되나 | 전역 알림(ID `491648`)의 인라인 `<script>`가 `wp_kses()` 허용목록을 통과 → 유사 도메인 `wpopupmakerr[.]com/c-assets/loader.js` 로드 |
| 누가 당하나 | **Popup Maker Core 1.17.1 ~ 1.24.0** 을 쓰는 사이트에서 `manage_options` 권한 사용자가 `wp-admin` 페이지를 열 때 |
| 무엇이 심기나 | 위장 플러그인 **`WP Uploads Manager`**(`wp-content/plugins/wp-uploads-manager`, `xjox-*.php`) — 숨은 관리자, 비밀번호 없는 로그인 URL, 파일 관리, PHP 실행 |
| 규모 | 활성 설치 **60만+**(WordPress.org). BleepingComputer는 1.25 미만이 절반가량이라 **약 30만 사이트 노출**로 추정. **노출 추정치이고 실제 감염 수치는 아님** |
| 고정 | Core **1.25.0** — 원격 커뮤니티 알림 요청 자체가 제거됨 |

## 타임라인

| 시각(UTC) | 사건 |
| --- | --- |
| 2026-12-13 23:02 | 최초로 보고된 악성 플러그인 업로드(Blue Fox Marketing 관측 사이트) |
| 2026-12-14 03:58 | Wordfence 마지막 확인 시점까지 **공식 피드가 여전히 notice 491648을 서빙** |
| 2026-12-13 | Wordfence PSA 공개, WordPress.org 플러그인 팀·벤더에 통보 |
| 2026-12-14 | BleepingComputer 보도. Wordfence는 피드 오염이 **언제 시작됐는지는 아직 모른다**고 밝힘 |

## 왜 대시보드를 열기만 해도 실행되나

1. **알림은 벤더 피드에서 온다.** 사이트가 직접 쓴 공지가 아니라 외부 응답을 관리자 화면에 그립니다. 플러그인 코어 파일은 정품 체크섬과 일치했고(1.20.5·1.21.5 사이트 확인), 침해는 원격 피드로 이뤄졌습니다.
2. **필터가 script를 통과시켰다.** Popup Maker는 알림 본문을 `wp_kses()`로 거르지만, 사용자 정의 허용목록이 `<script>` 요소를 허용했습니다. notice `491648`의 인라인 스크립트가 그대로 살아남았습니다.
3. **전역 알림이라 어디에나 뜬다.** 알림이 global로 표시돼 `wp-admin` 어느 페이지에서든 렌더되고, `manage_options` 세션이 그 페이지를 여는 순간 브라우저에서 실행됩니다. 클릭이나 설치 동의가 필요 없습니다.

## 공격 체인

1. **오염된 전역 알림** — `wppopupmaker.com`(정품 피드) 응답에 notice `491648`
2. **로더 내려받기** — 유사 도메인 `wpopupmakerr[.]com/c-assets/loader.js` (정품 도메인에서 `p`를 하나 빼고 `r`을 붙인 이름)
3. **가짜 플러그인 설치** — 관리자 세션의 플러그인 업로드 토큰을 얻어 ZIP 업로드·교체·활성화 시도. Blue Fox Marketing은 관리자 화면을 연 **3~8초 뒤** 인증된 업로드 요청 6건을 관측
4. **계정·백도어 확보** — 설치된 플러그인의 상태 엔드포인트를 호출해 자격증명과 **비밀번호 없는 로그인 URL**을 공격자에게 전송, 파일 관리 엔드포인트가 있으면 `wp-content/uploads` 아래에 PHP 프로브 기록

성공 조건은 **세션에 플러그인 관리 권한이 있고 사이트 업데이트 설정이 허용할 때**입니다(PSA). 즉 같은 버전이어도 권한·설정에 따라 설치 단계는 실패할 수 있습니다. 다만 실패해도 **악성 알림이 캐시됐다는 사실**과 이후 다른 패키지를 받을 수 있는 경로는 남습니다.

## 영향 버전

| 버전 | 상태 |
| --- | --- |
| Core **1.17.1 – 1.24.0** | 이 원격 알림 경로에 **그대로 노출** |
| Core **1.17.0** | 피드는 받지만 필터링 차이가 이 캠페인의 script를 걸러냄. 다만 **구버전이고 원격 신뢰 경로가 남아 있어** 업데이트 대상 |
| Core **1.25.0** | 이 유통 경로에서 **제외**(원격 커뮤니티 알림 요청 제거) |
| **Pro 1.2.2** | 배포 패키지에 알림 피드 코드와 검토된 캠페인 지표가 **없음**. Core 1.23·1.24와 함께 쓸 수 있지만 **완화책이 아님** — Core 버전을 따로 확인해야 함 |

WordPress.org 통계(2026-12-15 조회)에서 1.25는 **53.3%**, 나머지는 그 아래 버전입니다(1.21 7.8% · 1.20 10.1% · 1.18 6.3% · 기타 22.5%). BleepingComputer가 "절반가량이 1.25 미만"이라고 쓴 근거입니다.

## 침해 지표 (IoC)

| 구분 | 값 |
| --- | --- |
| 악성 호스트·경로 | `wpopupmakerr[.]com/c-assets/loader.js`, `wpopupmakerr[.]com/07ca0686dde1/wp-cron-health.php` |
| 알림·스크립트 마커 | `491648`, `FZ_N10`, `pum-cache-repair-js` |
| 캐시된 알림 | transient `pum_plugin_notices` (`_transient_pum_plugin_notices`) 안의 위 마커 또는 `wpopupmakerr[.]com` — **키 이름 자체는 지표가 아님** |
| 가짜 플러그인 경로 | `wp-content/plugins/wp-uploads-manager`, `xjox-*.php` |
| 영속성 | cron `xjox_hb`, `xjox_[0-9a-f]{6}_cfg` 형태의 option |
| 프로브 파일 | `wp-content/uploads/fz[0-9a-z]{6}.php` |
| 로더 SHA-256 | `b587b7d74b3d09e07f50fa413abdd6d16a73b3724bfac60cebc3cb80bc8f5589` |
| 부정 로그인 IP(사건 특정) | `161.97.157.182`, `120.24.47.192` |

주의할 점 두 가지입니다.

- **로더는 공격자가 고른 패키지를 받습니다.** 보고된 `wp-uploads-manager` 흔적이 없다고 깨끗한 사이트는 아닙니다.
- **악성 알림이 캐시된 것과 실행된 것은 다릅니다.** notice `491648`이 트랜지언트에 있다는 것은 피드가 그 사이트까지 왔다는 뜻이고, 스크립트 실행이나 백도어 설치 성공을 증명하지는 않습니다.

## 지금 할 일

### 1. 대시보드를 열지 말고 1.25.0으로

```bash
wp --skip-plugins --skip-themes plugin update popup-maker --version=1.25.0
```

호스팅 패널의 파일 관리·플러그인 업데이트 기능도 같은 목적을 이룹니다. WordPress.org 기준 최소 요구는 **WordPress 6.7 / PHP 7.4**이며, 맞출 수 없으면 **`wp-admin` 밖에서** 비활성화합니다.

### 2. 캐시된 악성 알림 삭제

```bash
wp --skip-plugins --skip-themes transient delete pum_plugin_notices
```

외부 오브젝트 캐시를 쓰면 `wp_options`에 없을 수 있으니 **오브젝트 캐시도 함께 비웁니다.**

### 3. 관리자·플러그인 목록을 밖에서 확인

```bash
wp --skip-plugins --skip-themes user list --role=administrator
wp --skip-plugins --skip-themes plugin list
```

보고된 백도어는 **관리자 계정과 플러그인을 둘 다 숨깁니다.** 일반 플러그인 화면에서 보이지 않는 계정이 있을 수 있어 DB를 직접 보거나 대응 업체의 도움을 받는 편이 안전합니다.

### 4. 감염 흔적이 있으면

- 악성 계정·플러그인·프로브 파일 제거
- **WordPress·호스팅 자격증명 교체**, `wp-config.php`의 **인증 키·솔트 재발급**
- **활성 세션 전부 폐기**
- 증거는 지우기 전에 보존(웹 서버 로그, `wp_options` 해당 행, 파일 해시)

업데이트는 유통 경로만 끊습니다. **이미 심긴 계정·파일은 업데이트로 사라지지 않습니다.**

## 자동 점검 (읽기 전용)

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/74_wordpress_popup_maker_supply_chain_dec2026/check_popup_maker_wp.sh
bash check_popup_maker_wp.sh --self-test        # 판정 규칙 23건
bash check_popup_maker_wp.sh --path /var/www/html
bash check_popup_maker_wp.sh --path /var/www/html --json
```

이 스크립트가 보는 것:

| 구분 | 내용 |
| --- | --- |
| 버전 | `popup-maker.php` 헤더의 `Version` → 1.17.1~1.24.0이면 HIGH, 1.17.0은 MED, 1.25.0 이상은 INFO |
| 파일 흔적 | `wp-content/plugins/wp-uploads-manager`, `xjox-*.php`, `wp-content/uploads` 아래 `fz` + 6자 프로브 |
| DB 흔적 | wp-cli가 있으면 관리자 목록, cron `xjox_hb`, option `xjox_*_cfg`, transient `pum_plugin_notices`의 캠페인 마커 |

**점검 자체가 플러그인을 로드하지 않도록 모든 wp-cli 호출에 `--skip-plugins --skip-themes`를 붙였습니다.** 악성 피드 요청은 플러그인이 `wp-admin` 안에서 로드될 때 나가므로, 점검 과정에서 그 요청을 새로 만들지 않습니다. 파일을 쓰거나 바꾸지 않고, 격리·삭제·업데이트도 하지 않습니다.

종료 코드는 `0`(HIGH 없음) · `1`(HIGH 있음) · `2`(사용법/환경 오류)입니다. `--self-test`는 임시 폴더(`mktemp -d`)에서만 파일을 만듭니다.

## 손으로 확인할 때

- 플러그인 화면에서 **Popup Maker Core** 버전(Pro가 아니라 Core)
- 플러그인 디렉터리에 **`wp-uploads-manager`** 가 있는지
- `wp-content/uploads` 아래 **`fz` + 영숫자 6자 `.php`**
- DB `wp_options`에서 `xjox_` 로 시작하는 option, `wp_options`의 `cron` 값에 `xjox_hb`
- 최근 **관리자 계정 생성·플러그인 업로드** 기록과 웹 서버 로그(관리자 페이지 요청 직후 `POST /wp-admin/update.php` 계열)
- Wordfence 사용 사이트는 **High Sensitivity** 스캔 유형으로 전체 검사

## 확인된 것 / 미확인

- **확인**: 영향 버전 범위, 악성 도메인·notice ID·IoC, 실행 조건(`manage_options` + `wp-admin` 렌더), 가짜 플러그인 동작, 최초 업로드 관측 시각(12-13 23:02 UTC), 12-14 03:58 UTC까지 피드가 계속 서빙된 사실, 1.25.0의 요청 제거
- **미확인**: 피드 오염 시작 시점, 실제 감염 사이트 수, 공격자 정체, 12월 ExtendThemes/Kubio 사건과의 동일 행위자 여부(Wordfence도 연결 근거 없다고 명시), 공격자가 선택한 패키지의 전체 목록

## 참고

- Wordfence PSA — <https://www.wordfence.com/blog/2026/12/popup-maker-supply-chain-compromise/> (2026-12-13)
- BleepingComputer — <https://www.bleepingcomputer.com/news/security/hackers-poison-popup-maker-plugin-feed-to-backdoor-wordpress-websites/> (2026-12-14)
- WordPress.org 플러그인 통계(Active versions·설치 수) — <https://wordpress.org/plugins/popup-maker/advanced/> (2026-12-15 조회)
- 카드뉴스 원고·캡션 — [`caption.txt`](caption.txt), 슬라이드 — [`slides/`](slides/)
