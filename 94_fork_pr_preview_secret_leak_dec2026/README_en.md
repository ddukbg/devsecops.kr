# Fork PR preview builds abused — secrets taken from 11 open source repositories (massimotest2028, 2026-12-18~19)

[한국어](README.md) | [English](README_en.md)

From **17:52 UTC on 18 December to 17:51 UTC on 19 December 2026 — about 23 hours** — one GitHub account, `massimotest2028`, opened **20 pull requests against 11 public repositories**. **Nothing was merged.** The moment each pull request opened, **seven Vercel/Netlify preview builds** and **two GitHub Actions `workflow_run` jobs** ran the fork's code automatically, and the attacker's script read the build environment, credential files and even **PID 1 memory**, encrypted what it found and sent it out through `ntfy.sh` or a public Actions artifact. GitHub had blocked `pull_request_target` by default in public repositories since 2 December — but the paths that default does not cover were wide open.

> One line: **You do not have to hand over the merge key — the guard (CI) opens the parcel (the PR) in the test room first.** One changed line in the parcel's manual (`package.json` build/test script, `vercel.json` buildCommand, `netlify.toml` command) is enough to run anything.

## At a glance

| Item | Detail |
| --- | --- |
| Window | **2026-12-18 17:52 ~ 12-19 17:51 UTC (~23h)** — 02:52 KST on 12-19 to 02:51 KST on 12-20 |
| Account | `massimotest2028` (user ID 337755175, created around 2026-10-04) · commit email `massimotest2028@proton.me` · all 20 PRs self-closed (most within a minute); GitHub removed the account and PRs (commits remain readable in each repository) |
| Paths | ① **Vercel/Netlify preview builds (7)** ② **GitHub Actions `workflow_run` (2)** — gemini-cli, genesis-world ③ `pull_request_target` (2) → **blocked** with `startup_failure` |
| Confirmed exposure | **gemini-cli**: `GEMINI_API_KEY` (length 39) encrypted with RSA-3072 and uploaded as public artifact `eval-logs-50371152609-1` (812 bytes, artifact 17259817580) · **genesis-world**: secret **names and lengths** (not values) and details of private repo `nyx-genesis-plugin` uploaded as artifact `nyx-plugin-test-results` (11.7 MB, artifact 17312125460) |
| Unconfirmed | The **plaintext** inside the encrypted uploads from the seven preview builds (only the attacker's RSA key can decrypt). **nodejs.org officially confirmed its preview environment holds no secrets** (12-20 00:47 UTC, issue #9414). Key abuse/rotation status, attacker identity and whether the 12-20 account is the same actor are unconfirmed |
| Follow-up | **12-20 12:20~15:11 UTC** a different account, `nespresso2020` (user 371397925), opened 14 PRs against 11 projects with the same playbook (`postinstall`/`prebuild` hooks → `webhook.site`). Code ran in several projects; **no secret leak is confirmed** (SafeDep, Corgea) |
| Check script | Read-only `check_fork_pr_preview_exposure.sh` (`--self-test` **29/29**, `--json`, exit codes 0/1/2) |
| Sources | OX Security 2026-12-19 · StepSecurity 2026-12-20 · SafeDep 2026-12-19 · Corgea 2026-12-19 · GitHub issues #30958, #9414 |

## 1. What happened

### Three waves (UTC)

| Time | Event |
| --- | --- |
| **12-18 17:52** | First PR #30933 on `google-gemini/gemini-cli`; reopened/closed over 90 minutes, adds `scripts/chain-audit-probe.cjs` |
| 12-18 19:25:11 | gemini-cli #30935 (commit `ec9b7de`) — `package.json` `test:always_passing_evals` → `node scripts/capture-secret.cjs` |
| 12-18 19:31:14~15 | `Testing: E2E (Chained)` (`workflow_run`) checks out the fork commit and runs it. Log `[capture-secret] present=true len=39`; public artifact `eval-logs-50371152609-1` (812 B) uploaded |
| 12-18 20:29 | gemini-cli #30938 — attempt to write the `main` branch Actions cache (`probe016-main-cache-proof-…`); success unconfirmed |
| 12-19 13:10~13:25 | `Genesis-Embodied-AI/genesis-world` #4152, #4153, #4156, #4157 — `pyproject.toml` build-backend → `_audit_backend`, run by `workflow_run` (Nyx Plugin) during `uv pip install`. Artifact `nyx-plugin-test-results` (11.7 MB) uploaded |
| 12-19 15:07~16:05 | `supabase/supabase` #55552, #55553, #55555, #55556, #55557 — five Vercel preview builds; payload refined over 58 minutes |
| 12-19 16:41~17:51 | `excalidraw/excalidraw` #13120 → `trpc/trpc` #8333 → `mui/material-ui` #50170 (Netlify) → `chakra-ui/chakra-ui` #11145 → `nodejs/nodejs.org` #9413 → `strapi/documentation` #3818. Most opened and closed within a minute |
| 12-19 (same day) | `njayp/ophis` #53, `imjasonh/gcp-metrics-action` #55 — `pull_request_target`, blocked as `startup_failure` (GitHub default block since 12-02) |
| 12-20 12:20~15:11 | Follow-up `nespresso2020`: 14 PRs, 11 projects — `_env_check.cjs` wired into `postinstall`/`prebuild`, posting to `webhook.site`. No secret leak confirmed |

### How it worked — one new file, one changed line

Every PR did two things: ① add a new script, ② point the **single line the project runs automatically on every PR** at that script. No merge was needed.

- `package.json` build script — Supabase, tRPC, Chakra UI, nodejs.org, Strapi
- `package.json` test script — Gemini CLI (`test:always_passing_evals`; `changed_prompt.js` forced to `true`)
- `vercel.json` buildCommand — Excalidraw (`node ./scripts/build_check.mjs`, `installCommand: "true"`)
- `netlify.toml` command — MUI (`node ./scripts/netlify_check.mjs`, `SKIP_DEPENDENCY_INSTALL = "true"`)
- `pyproject.toml` build-backend — Genesis (`_audit_backend.py`, runs on `uv pip install`)
- `CLAUDE.md` + `.claude/settings.json` — ophis (AI code-reviewer hooks; did not run)

The same diffs disabled dependency installation so the payload ran immediately, and every preview build failed **11–40 seconds** after the commit. In two repositories (Genesis, gcp-metrics-action) the stealer and the trigger line landed in **separate commits**, so the head commit shows only a one-line config change.

## 2. Why code ran without a merge (Root Cause)

| Trigger | How fork code runs | This campaign |
| --- | --- | --- |
| **Fork preview build** | Vercel and Netlify **build fork PRs by default**; the build command comes from the PR's `vercel.json`, `netlify.toml` or `package.json`. Without an approval gate it runs the moment the PR opens | Vercel ×6 · Netlify ×1 |
| **`workflow_run`** | Runs with the base repository's permissions and secrets. When the upstream workflow completes, it can check out the fork commit from an artifact and build/test it — the **pwn request** pattern | gemini-cli `Trigger E2E → Testing: E2E (Chained)` · genesis-world `Gate → Nyx Plugin` |
| **`pull_request_target`** | Can run fork code with base-repo privileges. GitHub blocks it **by default in public repositories since 2026-12-02** | ophis, gcp-metrics-action → `startup_failure` |

> Both successful paths sit outside GitHub's new default. Vercel's **Git Fork Protection** and Netlify's **untrusted deploys policy** (Require approval by default on public repos since 2026-11-16) depend on whether the project enabled them. Supabase's `authorize-vercel-deploys` workflow ran **after the build** and logged “Nothing to authorize” — an approval step later than the build cannot stop it.

## 3. Attack flow (concept)

1. **Fork PR** — add a script, change one auto-run command line. Most closed by the attacker within a minute.
2. **Automatic run** — within seconds of the PR opening, Vercel/Netlify or `workflow_run` runs the fork's code.
3. **Collection** — `process.env`, `/proc/<pid>/environ` (other processes), `.npmrc`, `.git-credentials`, `.env`, `.env.local`, `.env.production`, `.vercel/project.json`, `/vercel/.npmrc`, Vercel tokens (`VERCEL_OIDC_TOKEN`, `VERCEL_ARTIFACTS_TOKEN`), AWS IMDSv2 (`169.254.169.254`) and ECS credentials, GCP metadata for MUI. The final Vercel template reads **`/proc/1/maps` → `/proc/1/mem` in 4 MB chunks up to 160 MB** and extracts **`stsCredentials` and `buildOrder`** JSON objects (up to 8 KB / 90 KB), keeping up to four unique STS hits.
4. **Encryption** — gzip → **AES-256-GCM** (random 32-byte key, 12-byte IV); the AES key is wrapped with a **per-PR RSA-OAEP-SHA256 public key**. 15 payloads used **15 distinct RSA keys** and a separate `ntfy.sh` topic per target.
5. **Exfiltration and cover** — `PUT` to `ntfy.sh/<random topic>` (filename such as `nodejs.json`, 12-second timeout, 3 attempts 1.5 s apart) or through a **public artifact** the project's own workflow uploads. Then it prints `site check finished` and calls **`exit(1)`** so the build looks broken. Excalidraw's Vercel build was marked failed two seconds after the upload.

## 4. The 11 target repositories

| Repository | PRs | Execution path | What it went for | Status / evidence |
| --- | --- | --- | --- | --- |
| `google-gemini/gemini-cli` | #30933, #30935, #30938 | Actions `workflow_run` | `GEMINI_API_KEY`; probe for `GEMINI_CLI_ROBOT_GITHUB_PAT` and others; `main` cache write | **Confirmed** — encrypted key (length 39) in public artifact `eval-logs-50371152609-1` (812 B), downloadable until 12-25 |
| `Genesis-Embodied-AI/genesis-world` | #4152, #4153, #4156, #4157 | Actions `workflow_run` (`uv pip install`) | env var names, lengths; private `nyx-genesis-plugin` commits, file list, config | **Confirmed** — encrypted artifact `nyx-plugin-test-results` (11.7 MB) |
| `supabase/supabase` | #55552, #55553, #55555, #55556, #55557 | Vercel preview (`apps/design-system`) | env, credential files, AWS/ECS credentials, Vercel tokens, PID 1 memory | Build command ran, deployments failed, `ntfy.sh` uploads observed. **Content unconfirmed** |
| `excalidraw/excalidraw` | #13120 | Vercel preview | env, PID 1 memory (`stsCredentials`, `buildOrder`) | Same |
| `trpc/trpc` | #8333 | Vercel preview (`examples/next-prisma-starter`) | Same | Same |
| `chakra-ui/chakra-ui` | #11145 | Vercel preview (`chakra-v3-docs`) | Same | Same |
| `nodejs/nodejs.org` | #9413 | Vercel preview (`apps/site`) | Same | Same · **official: preview environment holds no secrets (zero exposure)** |
| `strapi/documentation` | #3818 | Vercel preview (`docusaurus`) | Same | Same · content unconfirmed |
| `mui/material-ui` | #50170 | **Netlify** deploy preview | env, `.npmrc`, `.git-credentials`, `~/.aws`, `~/.ssh/id_rsa`, IMDSv2, GCP metadata | Same |
| `njayp/ophis` | #53 | `pull_request_target` + AI reviewer | Anthropic and cloud API keys | Workflow did not start (`startup_failure`) — **blocked** |
| `imjasonh/gcp-metrics-action` | #55 | `pull_request_target` | GCP service account key and token | Did not start — **blocked** (repo archived the same day) |

Note: OX Security also found that between **11-30 and 12-01** a different now-removed account (`ernitrisnaningsih698-lab`) opened nine PRs (#3973–#3983) on `genesis-world` trying to plant a GPU crypto miner; with no check runs observed, **there is no evidence it executed**.

## 5. Confirmed vs unconfirmed

### Confirmed (public GitHub logs, artifacts, project statements)

- 20 PRs against 11 repos, **0 merged**, about **23 hours** (12-18 17:52 ~ 12-19 17:51 UTC).
- **gemini-cli**: `capture-secret.cjs` ran with `GEMINI_API_KEY` in scope (`present=true len=39`); a 384-byte RSA-3072 ciphertext was uploaded in a public 812 B artifact. #30933 probed six variables including `GEMINI_CLI_ROBOT_GITHUB_PAT` and triggered four chained runs (contents unconfirmed).
- **genesis-world**: `_audit_backend.py` ran, printed `GENESIS_AUDIT_ENCRYPTED_OK nyx_exists=True chunks=41`, raised on purpose to fire the `if: failure()` upload, and an 11.7 MB artifact was published. It collected env var **names and lengths (not values)** and details of the private `nyx-genesis-plugin` repository.
- **Seven preview builds**: the commits changed the build command and the deployments failed 11–40 s after the PR opened. SafeDep observed encrypted JSON uploaded to each `ntfy.sh` topic (Supabase ×5: 4.8–20.9 KB; Excalidraw 18.5 KB; tRPC 19.2 KB and 2.5 KB; MUI 9.4 KB; Chakra 19.4 KB; nodejs.org 19.3 KB; Strapi 10.9 KB).
- **nodejs.org**: “Our preview build environment is intentionally configured to run untrusted code from pull requests without manual approval. The environment contains only public-by-design values and build configuration. No secrets were exposed…” (issue #9414, 12-20 00:47 UTC).
- **Blocked**: two `pull_request_target` attempts failed to start under the default block.
- **12-20 follow-up**: `nespresso2020`, 14 PRs against 11 projects, `postinstall`/`prebuild` hooks → `webhook.site`. Code ran in several projects; no secret leak confirmed.

### Unconfirmed (kept separate from the facts above)

- The **plaintext content** of the seven preview uploads — encrypted to keys only the attacker holds; only each project can say what its build could reach (nodejs.org has stated “none”).
- Whether stolen keys have been **used** and whether they were **rotated** — no public statement from Google or Supabase was found, and `google-gemini/gemini-cli` issue #30958 is still **open, status/need-triage** at 19:38 KST on 12-21. Secondary reporting (wpnews) says Google disabled the exploited workflow and deleted the artifact on 12-20, and Supabase deleted the `authorize-vercel-deploys` workflow at 23:04 UTC on 12-19.
- **Attacker identity and motive**, and whether the two accounts are the same actor — SafeDep says it cannot confirm that `nespresso2020` is the same operator.
- Whether #30938's `main` cache write succeeded, and what #30933's four chained runs captured.
- Possibly more targets beyond the 11 visible repositories — StepSecurity notes some account activity may have disappeared when the account was deleted.

## 6. Responses and platform defaults

- **nodejs.org** — official confirmation at 00:47 UTC on 12-20 (no secrets), account blocked, every preview and system variable checked. It had already designed its preview build for untrusted code and kept nothing worth stealing.
- **Supabase** — the `authorize-vercel-deploys` workflow ran after the build (“No authorization-required statuses found. Nothing to authorize”); the workflow was later removed (#55566, 12-19 23:04 UTC, per secondary reporting). No public statement confirmed.
- **Google / gemini-cli** — no public statement or issue reply confirmed (issue #30958 open). Disabling the exploited workflow and deleting the artifact is secondary reporting.
- **Vercel** — Project Settings → **Security → Git Fork Protection**: fork PR deployments wait for a team member's approval.
- **Netlify** — **Project configuration → Developer settings → Continuous deployment → Untrusted deploys policy**: **Require approval** is the default for public repos since 2026-11-16 (projects that chose another option keep it).
- **GitHub Actions** — `pull_request_target` is blocked by default in public repos since 2026-12-02. That default does **not** cover `workflow_run` or fork preview builds.

## 7. Three-minute check

1. **Fork PR preview approval gate** — Vercel Git Fork Protection ON; Netlify Untrusted deploys policy `Require approval`. An approval workflow that runs **after** the build does nothing (Supabase case). Pin the build command in project settings and check whether a PR's `vercel.json`, `netlify.toml` or `package.json` can change it.
2. **`workflow_run` and `pull_request_target`** — check whether `workflow_run` checks out the fork commit (`workflow_run.head_sha`, `head_ref`, `github.event.pull_request.head.sha`) and then runs `npm`/`pip`/`make` in a job with secrets. Do not hand secrets to fork PR jobs; put secrets behind an **Environment approval**. Re-check any explicitly allowed `pull_request_target`.
3. **Preview secrets isolation and short-lived tokens** — no production secrets in Preview environments. Scope cloud roles trusting `VERCEL_OIDC_TOKEN` to **Production builds only**. `stsCredentials` in PID 1 memory belong to the **platform** and are not removed by rotating project secrets. **If a fork build ran on 12-18~19 (or 12-20)**, treat that build environment as exposed and rotate Preview variables, Vercel/Netlify tokens and OIDC-trusted roles. Alert on `ntfy.sh` and `webhook.site` egress from build hosts.

## 8. Read-only check script

`check_fork_pr_preview_exposure.sh` — reads repository, workflow and build-configuration files only; nothing is executed, changed or sent.

```bash
bash check_fork_pr_preview_exposure.sh --dir ./myrepo
bash check_fork_pr_preview_exposure.sh --dir ./repo1 --dir ./repo2 --json
bash check_fork_pr_preview_exposure.sh --self-test
```

Checks: `workflow_run` fork checkout and secret references, `pull_request_target`, `permissions: write-all` / `secrets: inherit`, `vercel.json` buildCommand/installCommand and local-script commands, `netlify.toml` command and `SKIP_DEPENDENCY_INSTALL`, `package.json` `prebuild`/`postinstall`/`preinstall`/`prepare` hooks, `.npmrc` `_authToken`, tracked `.env`/`.env.local`/`.env.production`, `.vercel/project.json`, `.git-credentials`, and campaign IOCs (`ntfy.sh`, `webhook.site`, `/proc/1/mem`, `stsCredentials`, `buildOrder`, known script filenames, attacker commit emails).

Exit codes: `0` = no WARN, `1` = WARN/FAIL found, `2` = usage/runtime error.

## 9. Sources

- OX Security (2026-12-19) — Fork Pull Requests Stole Build Secrets and AWS Credentials: https://www.ox.security/blog/fork-pull-requests-build-secrets-aws-credentials/
- StepSecurity (2026-12-20) — Twenty Pull Requests, Eleven Projects: https://www.stepsecurity.io/blog/massimotest2028-pull-request-ci-attack
- SafeDep (2026-12-19) — Fork Pull Requests Stole Gemini CLI's API Key…: https://safedep.io/blog/fork-pull-request-secret-theft-gemini-cli-supabase
- SafeDep (2026-12-20) — follow-up `nespresso2020`: https://safedep.io/blog/fork-pull-request-attack-returns-trpc-chakra-ui-genesis
- Corgea (2026-12-19, updated 12-20) — https://corgea.com/research/massimotest2028-fork-pull-request-ci-preview-secret-theft-december-2026
- GitHub issue `nodejs/nodejs.org#9414` (official confirmation, 2026-12-20 00:47 UTC) — https://github.com/nodejs/nodejs.org/issues/9414
- GitHub issue `google-gemini/gemini-cli#30958` (published 2026-12-19, open on 12-21) — https://github.com/google-gemini/gemini-cli/issues/30958
- GitHub Changelog (2026-12-02 `pull_request_target` default block) — https://github.blog/changelog/2026-11-02-pull_request_target-blocked-by-default-december-2
- Netlify Changelog (2026-11-16 untrusted deploys policy) — https://www.netlify.com/changelog/2026-11-16-untrusted-deploys-policy/
- Vercel Docs — Security settings (Git fork protection): https://vercel.com/docs/project-configuration/security-settings
- Secondary reporting: wpnews 2026-12-21 “Vercel and Netlify Preview Builds Ran Attacker Code Without a Merge” — https://wpnews.pro/news/vercel-and-netlify-preview-builds-ran-attacker-code-without-a-merge

Fact-check baseline: **2026-12-21 19:40 KST**. This write-up and script are based on public reporting; internal investigation results and rotation status follow each project's own statements. Published with card news #94 (`FORKPR`).
