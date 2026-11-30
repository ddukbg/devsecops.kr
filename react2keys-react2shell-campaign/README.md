# React2Keys — React2Shell(CVE-2025-55182)로 5만 개 자격증명 탈취

[한국어](README.md) | [English](README_en.md)

2026-11-30 CloudSEK TRIAD가 공개한 **React2Keys** 캠페인 정리입니다. 1년 전 공개된 React Server Components RCE(**React2Shell, CVE-2025-55182, CVSS 10.0**)를 그대로 둔 서버를 자동으로 훑어 자격증명을 수집한 사건이고, 핵심은 **“패치만으로는 끝나지 않는다”**는 점입니다.

- 확인 기준일: **2026-12-01 08:30 KST**
- 1차 출처: CloudSEK TRIAD 보고서(2026-11-30) · CloudSEK 노출 모니터 · react.dev 보안 공지(2025-12-03, 2026-01-26 갱신) · BleepingComputer(2026-11-30)
- 이 문서의 버전·날짜는 위 출처에서 확인한 값만 적었고, 확인하지 못한 항목은 `[미확인]`으로 표시했습니다.

---

## 1. 한 줄 요약

React2Shell로 뚫린 **19,000대 이상의 호스트, 400개 이상 조직**에서 **50,000개 이상의 자격증명**(AWS·Azure·GCP, AI API 키, Claude Code OAuth, GitHub·Slack·Telegram, PostgreSQL·Redis·MongoDB, 비밀 시크릿 금고)이 탈취됐습니다. 공격자는 훔친 키를 자동 검증·순위화해 **피해자 계정으로 AI 추론을 돌리고 스캔 서버를 증설**했습니다.

## 2. 사건 타임라인

| 시각 (UTC) | 사건 |
| --- | --- |
| 2025-11-29 | Lachlan Davidson이 React 취약점 신고(Meta 버그바운티) |
| 2025-12-03 | React 팀 공개, `react-server-dom-*` 19.0.1 / 19.1.2 / 19.2.1 배포 |
| 2025-12-05 | CISA KEV 등재 |
| 2026-01-26 | React 공지 갱신 — 후속 취약점(CVE-2025-55183 소스 노출 5.3, CVE-2025-55184·67779 DoS 7.5, CVE-2026-23864 DoS 7.5) 반영 |
| 2026-11-09 18:21 | 캠페인 시작(스캔 큐 가동) |
| 2026-11-09 ~ 11-18 | 대량 악용 구간 — 이 구간 스캔 산출물 **782,643개** |
| 2026-11-19 06:39 | 마지막 파일 기록 |
| 2026-11-30 | CloudSEK 보고서·노출 모니터 공개 |

캠페인 기간 표기: CloudSEK 원문 타임라인은 위 시각을, BleepingComputer는 “11월 9~19일 열흘”로 보도합니다.

## 3. 공격 방식 (원문 방법론)

1. **발견**: 공개 CT(인증서 투명성) 로그 6종을 **3분 주기**로 폴링. 새로 발급된 인증서의 도메인을 중복 제거한 뒤, 이미 감염된 서버의 네트워크에서 Next.js 지문을 확인. 통과율은 약 **3%**. Cloudflare 뒤에 가려진 원본 서버를 찾기 위해 실패 패턴으로 IP 대역을 추론하는 모듈도 있습니다.
2. **초기 접근**: Server Action에 도달 가능한 경로로 **인증 없는 POST 한 번**. 악성 React Flight 객체를 담은 멀티파트 본문이 프로토타입 오염을 거쳐 실행 중인 Node.js 프로세스에서 공격자 JavaScript를 실행합니다. 실행 결과는 던져진 Error의 `digest` 필드로 돌아오므로, Next.js의 프로덕션 에러 처리 자체가 유출 채널이 됩니다. 리다이렉트 홉마다 본문을 다시 보내 인증 미들웨어 뒤 앱을 “패치됨”으로 오판하지 않게 합니다.
3. **수집**: 런타임 지문(Kubernetes 파드, Lambda, ECS Fargate, PM2, 일반 컨테이너)을 확인하고 환경변수 전부를 자격증명 패턴과 대조. `.env*`, 클라우드 자격증명 파일, SSH 키, **Kubernetes 서비스 계정 토큰**을 읽고 비표준 `.env.*` 파일까지 훑습니다.
4. **확장**:
   - AWS: 컨테이너 메타데이터 엔드포인트 조회, **EKS Pod Identity/IRSA 토큰을 임시 AWS 자격증명으로 교환**(정적 키가 없어도)
   - Azure: IMDS에서 관리 ID 토큰 탈취 / GCP: 서비스 계정 키로 OAuth 토큰 발급 후 Firebase 앱·키 인벤토리
   - DB: PostgreSQL·Redis·MongoDB 드라이버를 런타임에 설치해 피해자 DB에 직접 접속
   - 소스: git 저장소 전체 이력(Infrastructure as Code 포함) 반출, 탈취한 GitHub 토큰으로 조직 전체 코드 검색
   - 금고: 환경에 있던 게이트웨이 자격증명으로 **Infisical 금고의 모든 시크릿** 반출
5. **지속성**: 피해 계정 `authorized_keys`에 공격자 SSH 키를 추가. **패치해도 접근이 남습니다.**
6. **재투자**: 탈취한 클라우드 토큰으로 스캔 서버(Hetzner)·Lambda 워커 증설. 텔레그램 봇 토큰 9개 중 8개가 피해자 것이었습니다.

### 자격증명 처리 방식
추정 금액으로 점수를 매기고 실제로 검증합니다. 키 상태를 `live / no-credit / quota-capped / organization-disabled / workspace-scoped / dead / rate-limited` 7가지로 나눠, 잔액이 없는 키도 버리지 않고 추적합니다. AI 키는 약 10개 LLM 제공자에 대해 실제 요청으로 검증했고, AWS Bedrock 사용 사례 폼도 훔친 자격증명으로 제출해 게이트를 우회했습니다.

## 4. 침해 지표(IoC)

가장 확실한 단일 지표는 `authorized_keys`에 추가된 SSH 공개키입니다.

```
ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINiNfAw552VRo+E3mBu/MHaVsRDc0BMGuVCjgIyHbb3   # 키 본문
bluelocale-foothold                                                              # 코멘트
```

```bash
# 읽기 전용 확인
sudo grep -rIl "bluelocale-foothold" /root/.ssh /home/*/.ssh 2>/dev/null
sudo grep -rIl "AAAAINiNfAw552VRo" /root/.ssh /home/*/.ssh 2>/dev/null
```

코멘트는 바꿀 수 있으므로 위 키 본문 검색과 함께 **모든 키·cron·SSH 로그인 이력**을 확인해야 합니다.

## 5. 영향 범위와 수정 버전

**영향 패키지** (버전 19.0 / 19.1.0 / 19.1.1 / 19.2.0)

- `react-server-dom-webpack`
- `react-server-dom-parcel`
- `react-server-dom-turbopack`

**수정 버전**: `19.0.1` · `19.1.2` · `19.2.1`

**영향 프레임워크**: Next.js(App Router 사용), React Router(unstable RSC API), Waku, `@parcel/rsc`, `@vitejs/plugin-rsc`, rwsdk. React 팀은 “Server Function을 정의하지 않았더라도 RSC를 지원하는 앱이면 취약”이라고 명시했습니다. 서버를 쓰지 않는 클라이언트 전용 앱은 해당 없음.

**Next.js 브랜치별 수정 버전**

| 브랜치 | 수정 버전 |
| --- | --- |
| 13.3.x ~ 14.x | 14.2.35 |
| 15.0.x | 15.0.8 |
| 15.1.x | 15.1.12 |
| 15.2.x | 15.2.9 |
| 15.3.x | 15.3.9 |
| 15.4.x | 15.4.11 (원문 목록에는 15.4.10 표기 — 설치 명령 기준) |
| 15.5.x | 15.5.10 |
| 16.0.x | 16.0.11 |
| 16.1.x | 16.1.5 |
| canary | 15.6.0-canary.60, 16.1.0-canary.19 |

14.3.0-canary.77 이후 canary를 쓰는 앱은 14.x 안정판(14.2.35)으로 내리거나 14.3.0-canary.76으로 되돌린 뒤, 위 수정 버전으로 올립니다.

> 2025-12-03 공지의 1차 패치본(15.0.5 · 15.1.9 · 15.2.6 · 15.3.6 · 15.4.8 · 15.5.7 · 16.0.7)은 후속 취약점 때문에 부족합니다. **2026-01-26 갱신본 기준 버전**을 쓰세요.

## 6. 대응 절차

### ① 패치
`react-server-dom-*`를 19.0.1 / 19.1.2 / 19.2.1 이상으로, Next.js는 위 표의 브랜치별 수정본으로 올립니다. **앱 이미지·lockfile·배포 태그까지** 같은 버전인지 확인해야 합니다.

### ② 전수 키 로테이션
취약한 버전이 **한 번이라도 인터넷에 노출된 호스트**라면 그 호스트에서 읽힐 수 있었던 모든 것을 교체합니다.

- 클라우드: AWS(정적 키 + STS 세션), Azure(관리 ID·서비스 주체), GCP(서비스 계정 키)
- AI: Anthropic·OpenAI·Google Gemini·OpenRouter·Azure AI Foundry·OpenCode Zen, **Claude Code OAuth 토큰**
- 개발/협업: GitHub PAT·App 토큰, Slack, Telegram 봇, SMTP
- 데이터: PostgreSQL·Redis·MongoDB 접속 정보, 시크릿 매니저(Infisical 등) 게이트웨이 자격증명
- 결제·도메인 등록기관 계정

교체는 **폐기 → 새 값 배포** 순서로 하고, 배포 후 이전 키 사용 흔적을 로그에서 확인합니다.

### ③ 흔적 제거·감사
- `authorized_keys`의 `bluelocale-foothold` 키 제거, cron·SSH 로그인 이력 확인
- CloudTrail·클라우드 감사 로그: 새 IAM 사용자/역할, Bedrock 모델 액세스 변경, 예상치 못한 인스턴스·Lambda 생성
- Kubernetes 서비스 계정·EKS Pod Identity·IRSA·Azure 관리 ID 토큰 **사용 이력**(정적 키가 없어도 샜습니다)
- AI 제공자 사용량·과금 급증(피해자 계정으로 추론이 돌아갑니다)

### ④ 블라스트 반경 축소
앱을 non-root로 실행하고, 앱별로 시크릿을 분리하며, 여러 애플리케이션이 한 호스트를 공유하지 않게 합니다. IAM 역할은 최소 권한으로 좁힙니다.

## 7. 점검 스크립트

`check_react2keys.sh` — **읽기 전용**. 파일을 수정하지 않습니다.

```bash
# 저장소 디렉터리에서
bash check_react2keys.sh --path /srv/app1 --path /srv/app2

# 여러 호스트에서 모아 CSV로
bash check_react2keys.sh --path /srv --csv > react2keys_report.csv

# SSH 키 위치를 직접 지정(컨테이너·점프호스트)
sudo bash check_react2keys.sh --ssh-dir /root/.ssh
```

점검 항목

1. `package.json`·lockfile의 `react-server-dom-*` / `next` 버전 인벤토리(취약·수정·확인 필요 구분)
2. `authorized_keys`의 `bluelocale-foothold` 키 본문·코멘트 검색
3. `.env*` 파일 개수(값은 출력하지 않음)
4. Kubernetes 서비스 계정 토큰·AWS 컨테이너 자격증명 사용 여부

검증: 2026-12-01에 취약/수정 `package.json`, `.env` 파일, `bluelocale-foothold` 키가 든 테스트 `authorized_keys`로 `--path`·`--ssh-dir`·`--csv` 경로를 실행해 판정을 확인했습니다. 실제 운영 호스트·클라우드 계정에서는 실행하지 않았습니다.

## 8. 자주 묻는 질문

**Q. 2025년 12월에 패치했습니다. 안전한가요?**
노출 시간이 몇 시간 수준이었다면 위험은 낮지만 0은 아닙니다. React2Shell은 공개 직후부터 실제 악용됐습니다. 늦게 패치했다면 그 호스트의 자격증명을 교체하고 `authorized_keys`·클라우드 로그를 확인하세요.

**Q. Server Function을 안 쓰는데요?**
RSC를 지원하는 앱이면 취약합니다. 서버가 없는 순수 클라이언트 앱만 해당 없음입니다.

**Q. 왜 패치만으로 부족한가요?**
패치는 문을 닫을 뿐, 이미 복사된 키를 무효화하지 않습니다. 클라우드·AI·DB 키는 폐기 전까지 유효하고, 심어둔 SSH 키는 패치된 서버에서도 동작합니다.

**Q. CloudSEK 노출 모니터는 써도 되나요?**
도메인·회사 이메일을 넣어 노출 여부를 확인하는 제3자 서비스입니다. 조직 정보를 넘기게 되므로 사내 정책을 먼저 확인하세요. 모니터는 시크릿 값을 보여주지 않고 노출 메타데이터만 보여준다고 밝히고 있습니다.

## 9. 확인·미확인 사항

- CloudSEK 본문은 피해 호스트를 **19,000+**, 노출 모니터 페이지는 **20,000+**로 표기합니다. 이 문서는 보고서 수치(19,000+)를 씁니다.
- 캠페인 기간 11-09~19는 BleepingComputer 보도 기준이며, CloudSEK 본문에는 명시적 기간 문장이 없습니다(원문 타임라인 그림의 첫 큐·마지막 기록 시각은 확인됨).
- 보고서에 실린 상위 피해 조직 명단은 **이 문서에 옮기지 않았습니다.** 당사자 통지 여부를 확인할 수 없기 때문입니다.
- 횡이동 후보 74개 목록은 “작성됨”까지 확인됐고 실제 사용 단계는 `[미확인]`입니다(원문도 미확인으로 표기).
- Odoo(CVE-2026-25137), WordPress(CVE-2026-63030·60137) 연계 모듈의 CVE 번호는 원문에만 있고 독립 확인하지 못해 `[미확인]`으로 둡니다.
- `15.4` 계열 수정 버전은 react.dev 설치 명령(15.4.11)과 목록(15.4.10)이 갈립니다. 설치 명령 기준으로 적었습니다.

## 10. 출처

- CloudSEK TRIAD, *React2Keys: AI-Powered React2Shell Campaign Steals 50,000+ … from 19K+ Victims* (2026-11-30) — https://www.cloudsek.com/blog/react2keys-react2shell-ai-powered-credential-theft
- CloudSEK React2Keys 노출 모니터 — https://exposure.cloudsek.com/react2keys
- React 팀, *Critical Security Vulnerability in React Server Components* (2025-12-03, 2026-01-26 갱신) — https://react.dev/blog/2025/12/03/critical-security-vulnerability-in-react-server-components
- GitHub Advisory GHSA-fv66-9v8q-g76r — https://github.com/advisories/GHSA-fv66-9v8q-g76r
- Next.js Advisory GHSA-9qr9-h5gf-34mp — https://github.com/vercel/next.js/security/advisories/GHSA-9qr9-h5gf-34mp
- CISA KEV 카탈로그(CVE-2025-55182) — https://www.cisa.gov/known-exploited-vulnerabilities-catalog
- BleepingComputer, *AI-powered React2Keys campaign steals secrets from 400 organizations* (2026-11-30) — https://www.bleepingcomputer.com/news/security/ai-powered-react2keys-campaign-steals-secrets-from-400-organizations/
