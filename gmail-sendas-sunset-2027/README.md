# Gmail 외부 도메인 `Send as` 2027년 1월 완전 종료 — Cloudflare Email Routing · AWS SES · DMARC 실무 전환 가이드

[한국어](README.md) | [English](README_en.md)

> 확인 기준일: 2026-11-30 | DM 키워드: `SENDAS`

우체국 무료 사서함(**Cloudflare Email Routing**)으로 회사·개인 도메인 편지를 집 우편함(**Gmail**)으로 받아보는 기능은 그대로 유지되지만, **2027년 1월**부터는 집에서 편지를 쓸 때 **“회사 도장(`Send as`)”을 찍어 발송**하거나 외부 우편함을 대신 끌어오는(**웹 POP · Gmailify**) 기능이 완전히 종료됩니다.

실무에서 `ops@`, `admin@`, `security@`, `aws-root@` 같은 커스텀 도메인 주소를 개인 `@gmail.com`에 묶어 쓰던 DevOps 엔지니어·인디 개발자·초기 스타트업이라면 12월 안에 발신 아키텍처와 SPF·DKIM·DMARC 정렬을 점검해야 합니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 공식 공지 | Google Gmail Help [`answer/17101213`](https://support.google.com/mail/answer/17101213) · [`answer/22370`](https://support.google.com/mail/answer/22370) · [`answer/16604719`](https://support.google.com/mail/answer/16604719) |
| 종료 시점 | **2027년 1월 완전 제거** (2026 Q3~Q4 전환기 동안 신규 설정 제한 및 제품 내 안내 표시) |
| 종료 기능 3종 | ① 외부(비-Google) 계정 **`Send as`** (Gmail 웹 + 모바일 앱) ② Gmail 웹 **`POP` 메일 가져오기** ③ **`Gmailify`** |
| 예외 (유지됨) | • **Google Workspace** 도메인·별칭 `Send as` 및 `@gmail.com ↔ @gmail.com` 별칭<br/>• Cloudflare Email Routing 등 **수신 전용 자동 전달(Forwarding)**<br/>• Thunderbird · Apple Mail · Outlook 등 외부 IMAP/SMTP 클라이언트 및 Gmail API<br/>• Gmail 모바일 앱(Android/iOS)에 외부 계정을 **별도 IMAP/SMTP 계정으로 직접 추가**해 쓰는 기능 |
| 보안 주의 | Google 공식 권고: `Send as` 복구를 내세운 **비공식 브라우저 확장·서드파티 중계 앱**은 OAuth 토큰·비밀번호 탈취 위험이 있으므로 연동 금지 |
| 점검 스크립트 | [check_domain_mail_readiness.sh](check_domain_mail_readiness.sh) — MX · SPF · DKIM · DMARC · AWS SES / Cloudflare SMTPS TLS 읽기 전용 진단 |

## 1. 실무 발동 조건과 예외 환경

| 구분 | 영향 있음 (12월 내 전환 필수) | 예외 환경 (영향 없음) |
| --- | --- | --- |
| **개인 Gmail + 무료 포워딩** | Cloudflare Email Routing · ImprovMX 등으로 수신하고 Gmail `Send mail as` (`smtp.gmail.com` 앱 비밀번호 또는 외부 SMTP)로 회신하는 구성 | 수신 전용(알림·인보이스·인증 코드만 받고 커스텀 도메인으로 답장하지 않는 주소) |
| **외부 호스팅 웹 POP** | Gmail 웹 `설정 > 계정 및 가져오기 > 다른 계정의 메일 확인(POP3)`으로 외부 메일을 당겨오는 계정 | 이미 가져온 과거 메일은 Gmail에 그대로 보존됨 (신규 동기화만 중단) |
| **AWS SES / CI/CD 파이프라인** | AWS SES SMTP 자격증명을 Gmail `Send as`에 연결해 운영자가 직접 답장하던 워크플로 | 백엔드 앱·EKS 파드·GitHub Actions가 AWS SES API/SMTP로 직접 발송하는 알림 파이프라인 |
| **Google Workspace** | 해당 없음 | 유료 Workspace 도메인·그룹·별칭 `Send as`는 완전 유지 |

## 2. 실무 대안 4종 비교 (2026년 11월 기준)

| 대안 아키텍처 | 비용 (2026 기준) | 사용 클라이언트 | SPF · DKIM · DMARC 정렬 | 추천 대상 |
| --- | --- | --- | --- | --- |
| **Cloudflare Routing + AWS SES** | `$0.10 ~ $0.16 / 1,000통` (À la carte / Essentials) | Thunderbird · Apple Mail (IMAP/SMTP) | Easy DKIM CNAME 3개 + Custom MAIL FROM 설정 시 완전 정렬 | AWS 운영팀 · 인프라 자동화 겸용 |
| **Cloudflare Email Service** | 무료(사전 인증 수신처 한정) / 외부 발송은 Workers Paid | SMTPS (`smtp.mx.cloudflare.net:465`, Implicit TLS) · Workers · REST API | Cloudflare DNS 자동 구성 (`cf-bounce`, SPF, DKIM) | Cloudflare 올인원 · 앱/알림 발송 |
| **Purelymail (저비용 전용 메일박스)** | `$10 / 년` (Simple 플랜, 도메인·계정 무제한) | 자체 웹메일 또는 IMAP/SMTP 앱 | 표준 SPF·DKIM·DMARC 기본 지원 | 인디 개발자 · 사이드 프로젝트 다수 운영 |
| **Google Workspace Starter** | `$7.00 / 유저·월` (연간 약정, 월간 `$8.40`) | 기존 Gmail 웹·모바일 UI 및 네이티브 `Send as` 유지 | Google 관리 콘솔 DKIM 키 발급으로 완전 정렬 | 스타트업 · 기업 팀 (학습 비용 제로) |

> **Cloudflare Email Service 주의점**: 네이티브 SMTP 엔드포인트(`smtp.mx.cloudflare.net`)는 **포트 `465` (Implicit TLS / SMTPS)**만 지원하며 포트 `587`(STARTTLS)이나 `25`는 허용하지 않습니다. 사용자명은 리터럴 문자열 `api_token`, 비밀번호는 `Email Sending: Edit` 권한이 부여된 Cloudflare API Token입니다.

## 3. AWS SES + Cloudflare DMARC 정렬 체크리스트

기존에 `smtp.gmail.com` + 앱 비밀번호로 우회 발송하던 구성은 Google 키(`d=gmail.com`)로 서명되어 엄격한 DMARC(`p=quarantine` / `p=reject`)에서 실패하기 쉬웠습니다. 전환 시 아래 4가지를 함께 맞추세요.

1. **AWS SES Domain Identity & Easy DKIM**: SES에서 도메인을 검증하고 발급된 **DKIM CNAME 3개**를 Cloudflare DNS(프록시 끔, DNS only)에 등록합니다.
2. **Custom MAIL FROM 도메인**: 기본 `amazonses.com` 대신 `mail.yourdomain.com` 같은 하위 도메인을 Custom MAIL FROM으로 지정하고 해당 MX·SPF 레코드를 추가해야 **SPF 정렬(Alignment)**이 통과합니다.
3. **통합 SPF 레코드 (`TXT @`)**:
   ```text
   v=spf1 include:_spf.mx.cloudflare.net include:amazonses.com ~all
   ```
4. **DMARC 레코드 (`TXT _dmarc`)**:
   ```text
   v=DMARC1; p=quarantine; rua=mailto:dmarc@yourdomain.com;
   ```
   (1~2주간 `rua` 리포트로 정상 정렬을 확인한 뒤 `p=reject`로 승격 권장)

## 4. 바로 쓰는 읽기 전용 도메인 메일 점검 스크립트

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/gmail-sendas-sunset-2027/check_domain_mail_readiness.sh
bash check_domain_mail_readiness.sh yourdomain.com
```

### 수동 원라이너 점검

```bash
# 1) MX · SPF · DMARC DNS 레코드 확인
dig +short MX yourdomain.com
dig +short TXT yourdomain.com | grep -i "v=spf1"
dig +short TXT _dmarc.yourdomain.com

# 2) AWS SES(서울 리전, 587 STARTTLS) 및 Cloudflare Email Service(465 SMTPS) TLS 연결 확인
openssl s_client -starttls smtp -brief -connect email-smtp.ap-northeast-2.amazonaws.com:587 </dev/null
openssl s_client -brief -connect smtp.mx.cloudflare.net:465 </dev/null
```

## 참고 출처
- Google Gmail Help — [Learn about changes to third-party email account support in Gmail](https://support.google.com/mail/answer/17101213)
- Google Gmail Help — [Send emails from a different address or alias](https://support.google.com/mail/answer/22370)
- Google Gmail Help — [Learn about upcoming changes to Gmailify & POP in Gmail](https://support.google.com/mail/answer/16604719)
- Cloudflare Docs — [Email Routing & Email Service](https://developers.cloudflare.com/email-routing/)
- AWS Documentation — [Amazon SES Pricing & Easy DKIM / Custom MAIL FROM](https://aws.amazon.com/ses/pricing/)
