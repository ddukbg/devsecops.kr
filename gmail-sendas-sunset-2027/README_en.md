# Gmail Third-Party "Send as" Sunset (January 2027) — Cloudflare Email Routing, AWS SES & DMARC Migration Guide

[한국어](README.md) | [English](README_en.md)

> Verified: 2026-11-30 | DM Keyword: `SENDAS`

## Summary

Starting **January 2027**, Google is fully removing three third-party email account integrations in consumer Gmail ([`answer/17101213`](https://support.google.com/mail/answer/17101213), [`answer/22370`](https://support.google.com/mail/answer/22370)):

1. **"Send as" for third-party accounts** on both Gmail web and Gmail mobile apps.
2. **POP mail fetching** ("Check mail from other accounts") on Gmail web.
3. **Gmailify** spam protection and inbox organization for linked external accounts.

### What Remains Unaffected
- **Google Workspace** domain aliases and Gmail-to-Gmail aliases.
- **Inbound forwarding** (e.g., Cloudflare Email Routing forwarding `ops@yourdomain.com` to `@gmail.com`).
- **External desktop/mobile clients** (Thunderbird, Apple Mail, Outlook) via IMAP/SMTP, Gmail API access, and adding standalone third-party IMAP accounts directly inside the Gmail mobile app.

### Security Warning
Google explicitly warns against third-party browser extensions or relay services promising to replicate "Send as", as they require email credentials or Gmail OAuth tokens and introduce severe account-takeover risk.

## Migration Options (Nov 2026 Pricing)

| Option | Cost | Client / Transport | Notes |
| --- | --- | --- | --- |
| **Cloudflare Email Routing + AWS SES** | `$0.10–$0.16 / 1,000 emails` | Thunderbird / Apple Mail + SES SMTP | Configure Easy DKIM (3 CNAMEs) + Custom MAIL FROM for full DMARC alignment |
| **Cloudflare Email Service** | Free (verified addresses) / Workers Paid (external) | `smtp.mx.cloudflare.net:465` (Implicit TLS), Workers, REST API | Port `465` SMTPS only; username `api_token`, password = Cloudflare API Token |
| **Purelymail** | `$10 / year` (Simple plan) | Webmail + IMAP/SMTP | Unlimited custom domains & users for low-volume personal/indie setups |
| **Google Workspace Starter** | `$7.00 / user / month` (annual) | Native Gmail UI & `Send as` | Zero workflow change for teams |

## Read-Only Domain Mail Audit Script

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/gmail-sendas-sunset-2027/check_domain_mail_readiness.sh
bash check_domain_mail_readiness.sh yourdomain.com
```
