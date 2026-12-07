# GitHub Expiring User Tokens (2027-01-05) & Copilot S2S Auth GA

[한국어](README.md) | [English](README_en.md)

On December 3–4, 2026, GitHub announced two major authentication updates for apps and automated agents:

1. **Expiring User Tokens Required for New Apps (Effective January 5, 2027)**: Newly registered GitHub Apps and OAuth Apps on GitHub.com and GHE.com can no longer opt out of user token expiration. User access tokens expire after **8 hours**, requiring the refresh-token flow. Previously issued tokens and existing apps are unaffected.
2. **GitHub Copilot Server-to-Server (S2S) Authentication GA (December 3, 2026)**: Services and autonomous agents built with the Copilot SDK can authenticate using short-lived (1-hour) GitHub App installation tokens (`ghs_`) without relying on a signed-in user's credentials. Usage is billed and governed at the organization level and can be halted immediately by suspending or uninstalling the app.

- **Verified Date**: 2026-12-08
- **Official Changelogs**:
  - <https://github.blog/changelog/2026-12-04-require-expiring-user-tokens-for-new-github-apps-and-oauth-apps-ga-ga/>
  - <https://github.blog/changelog/2026-12-03-github-copilot-server-to-server-authentication-is-now-generally-available/>

## Key Operational Traps

- **Silent `401` after 8 hours** in internal bots or dashboards lacking refresh-token exchange logic.
- **Multi-pod refresh race conditions** in Kubernetes when multiple replicas attempt to rotate the same single-use refresh token concurrently (use a distributed lock).
- **Lingering personal PATs (`ghp_`)** in CI workflows instead of short-lived GitHub App installation tokens (`ghs_`).

## Read-Only Audit Script

```bash
chmod +x check_github_token_hygiene.sh
./check_github_token_hygiene.sh /path/to/repo my-github-org
```
