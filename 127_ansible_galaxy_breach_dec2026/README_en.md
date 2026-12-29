# Ansible Galaxy zero-day breach — nobody installed anything, yet AWS keys and GitHub tokens leaked through an error log (2026-12-30)

[한국어](README.md) | [English](README_en.md)

> Published 2026-12-30 06:34 KST · Instagram [@devsecops.kr](https://www.instagram.com/p/DhjDZUPo-WV/) · Threads [1/3](https://www.threads.com/@devsecops.kr/post/DhjD0xwE2ln) → [2/3](https://www.threads.com/@devsecops.kr/post/DhjD8rYkw9S) → [3/3](https://www.threads.com/@devsecops.kr/post/DhjEFDNk5Fn) · DM keyword `GALAXY`

A zero-day in **Ansible Galaxy** (galaxy.ansible.com), Ansible's official collection registry, was exploited in the wild. On **7 December 2026, 09:02–09:18 UTC (about 16 minutes)** an attacker uploaded **six collections in 14 versions**. Nobody installed any of them and nobody ran a playbook, yet attacker code executed on Galaxy's production servers. The public **import log** exposed Galaxy's AWS access key pair, production database password, **31 Galaxy API tokens**, **62 GitHub user tokens**, password hashes for four administrators, the GitHub OAuth client secret, the Django secret key and the Redis password.

> In one line: **reading a documentation fragment ran the Python code inside it through `ansible-doc`; the import worker ran that code with production credentials and no isolation; and the failed error output was copied into a public import log. There was no external C2 server.**

## At a glance

| Item | Detail |
| --- | --- |
| Target | Ansible Galaxy (galaxy.ansible.com) — Ansible's official collection registry |
| Attack time | **2026-12-07 09:02–09:18 UTC** (Galaxy's own import records, Lava Security) — public mirror records give **09:11–09:22 UTC** (StepSecurity). Sources differ by about 2–4 minutes |
| Scale | **6 collections, 14 versions**: `exfilpoc` (8 versions), `exfilprobe`, `exfilprobe2` (2), `exfilprobe3`, `exfilprobe4`, `exfilprobe5` |
| Trigger | **Any Galaxy account that can upload a collection** (publisher). No install or playbook run required |
| Exposed (public import log) | **31** Galaxy API tokens · **62** GitHub user tokens · production DB password · AWS access key pair · GitHub OAuth app client secret · Django secret key · Redis password · password hashes for **4** administrators |
| DB totals the attacker code counted | **38,215** user accounts · **6,686** API tokens · **20,432** linked GitHub accounts (Galaxy asks GitHub for email address and org membership read access) |
| Failed attempts | Creating a new AWS key and assuming other roles were **denied** (Lava) |
| Exfiltration channel | **No external C2 server, no malicious domain.** The channel was Galaxy's own web UI (the import log) |
| Discovery / disclosure | 12/26 Lava flags the first collection → reports to Red Hat → Galaxy offline about **16:25 UTC** the same day → **12/27 19:24 UTC** Red Hat commit `8dc9a6b` (`run_ansible_doc = False`) → **12/28 14:20 UTC** Ansible community confirms the incident, rotates credentials and invalidates all Galaxy sessions |
| Do now | Revoke the "Ansible Galaxy" GitHub OAuth app · rotate Galaxy API tokens · set `run_ansible_doc = False` on self-hosted `galaxy_ng`/Automation Hub · compare hashes of collections downloaded since 12/7 |
| DM keyword | `GALAXY` |

## What happened

### 1) 16 minutes on 7 December — 14 versions uploaded

- Between **09:02 and 09:18 UTC** (Lava, citing Galaxy's own import records) the attacker uploaded six collections in 14 versions. StepSecurity, using a public mirror, recorded the same 14 uploads at **09:11–09:22 UTC** (about 11 minutes).

| Collection | Versions | Time (UTC) | What it did |
| --- | ---: | --- | --- |
| `exfilpoc` | 8 | 09:02–09:18 | Read worker env vars, `~/.aws`, Kubernetes tokens; logged in to Galaxy's DB and selected users' GitHub OAuth tokens and the admin hash |
| `exfilprobe` | 1 | 09:09 | Looked for cloud and Kubernetes credentials |
| `exfilprobe2` | 2 | 09:11–09:12 | Tested what the worker's credentials could reach (the first version failed) |
| `exfilprobe3` | 1 | 09:13 | Tried to reach further into Galaxy's infrastructure |
| `exfilprobe4` | 1 | 09:14 | Searched Galaxy's configuration and secret files |
| `exfilprobe5` | 1 | 09:15 | Read development configuration files on the worker |

- Each upload was a near-empty collection: one documentation-only module pointing at one doc fragment that carried the payload. Search indicators: `pwnfrag.py`, module `pwn`, import-log string `pwnfrag-db9-done`.
- The uploads came from a single Galaxy namespace that had existed since June with an ordinary collection, so **whether the owner did this or the account was taken over is unconfirmed** (StepSecurity did not name the namespace).

### 2) Why it worked — three things went wrong at once

1. **`ansible-doc` executed Python code from the uploaded collection.** To build documentation pages Galaxy runs `ansible-doc`, which imports the collection's Python files (doc fragments, filter/test plugins). Code at the top level runs right inside the import worker.
2. **The import worker ran that code with production credentials and no isolation** — Galaxy's own PostgreSQL password, storage access and Kubernetes service-account token.
3. **Galaxy copied the failed error output (stderr) into the public import log.** The payload printed results to stderr and failed on purpose; the uploader read the results from the public import-log page.

→ So there is **no external C2 server and no network indicator to block.** StepSecurity: "There is no network indicator to block." Firewalls and network detection that only watch outbound traffic will not see it.

### 3) What leaked

- **In the public import log**: 31 Galaxy API tokens, 62 GitHub user tokens, the production DB password, an AWS access key pair, Galaxy's GitHub OAuth app client secret, its Django secret key, its Redis password, and password hashes for four administrators (Lava).
  - Lava's "Supply Chain Impact" section also writes "The logs exposed API tokens for 12 Galaxy administrators". Read alongside the totals (31 API tokens, hashes for four admins), this appears to describe admin-linked API tokens; both statements are recorded in `sources.md`.
- **DB totals the attacker code counted**: 38,215 user accounts, 6,686 API tokens, 20,432 linked GitHub accounts. Because Galaxy's configuration asked GitHub to read users' email addresses and organization membership, the GitHub tokens may give access to both (Lava).
- Attempts to create a new AWS key or assume other roles were **denied**.
- StepSecurity checked **1,026 collection versions across 318 collections** published between 7 and 26 December against maintainer sources, two independent mirrors and Harden-Runner, and **found no malicious change to any collection a user would install** — but it is "not an all-clear".
- The `ansible` package on PyPI was not affected (last releases 15.1.0 and 14.7.0 on 1 December); `ansible-core` is not built from Galaxy.
- Ansible 15.2.0 and community.general 14.2.0 releases are on hold until Galaxy returns.

## Who should check

- **Anything that downloaded collections or roles from `galaxy.ansible.com` between 7 and 26 December**, directly or through a mirror, cache or internal proxy. Copies installed before 7 December and not downloaded again since are lower risk.
- **Anyone who logged in to Galaxy with GitHub.** Galaxy stored the GitHub OAuth token and the attacker selected those tokens. `galaxy_ng` public code does not request extra GitHub permissions, so tokens are probably limited to reading the public profile, but Red Hat's production settings are not public — **revoke the grant regardless**.
- **Anyone who published collections with a Galaxy API token.**
- **Teams running self-hosted `galaxy_ng` or Red Hat Private Automation Hub** that allow collection uploads.

## Do now

1. **Revoke the GitHub OAuth app** — GitHub → Settings → Applications → Authorized OAuth Apps → delete **"Ansible Galaxy"**. Rotate any Galaxy API token used for publishing.
2. **Self-hosted importer setting** — set **`run_ansible_doc = False`** in the importer configuration (StepSecurity: `/etc/galaxy-importer/galaxy-importer.cfg`) until Red Hat ships a fix. Review imports since 7 December for collections with doc fragments or filter plugins, and rotate the credentials import workers hold.
3. **Isolate the upload worker** — run uploaded code without production credentials, and stop copying error output (stderr) into a public log.
4. **Check downloads since 7 December** — compare an original `.tar.gz` SHA-256 against the recorded checksum, or compare installed files with a trusted copy outside Galaxy (maintainer git tag or GitHub release). If anything does not match, treat every host that automation touched as in scope and rotate the credentials it held (cloud, SSH, vault, network devices).
5. **Preserve evidence** — keep CI caches, Artifactory/Nexus remotes and Private Automation Hub caches; do not purge or re-sync yet.
6. **When Galaxy comes back** — do not re-download until Red Hat publishes which versions, if any, were affected; keep using copies you already have. Community content is unsigned (`signatures: []`), so signatures do not help.

## Read-only check script

`check_galaxy_oauth_and_importer.sh` — **read-only, no network, changes nothing.**

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/127_ansible_galaxy_breach_dec2026/check_galaxy_oauth_and_importer.sh
bash check_galaxy_oauth_and_importer.sh --self-test   # built-in tests
bash check_galaxy_oauth_and_importer.sh               # check this machine
```

What it checks:

- Reads **`run_ansible_doc`** from `/etc/galaxy-importer/galaxy-importer.cfg`, `./galaxy-importer.cfg` or `$GALAXY_IMPORTER_CFG` — warns if missing or `true`, passes on `false`
- Scans deployment configs (`clowd-app.yaml` and similar) under `--search DIR` (default: current directory) for `run_ansible_doc`
- Lists collections installed from Galaxy via `GALAXY.yml` under `~/.ansible/collections` and `/usr/share/ansible/collections` (or `$ANSIBLE_COLLECTION_DIRS`) — version and `download_url`
- Searches `--logs DIR` (optional) for breach indicators: `pwnfrag.py`, `pwnfrag-db9-done`, `exfilpoc`, `exfilprobe`
- Reports the **names only** of token environment variables (`ANSIBLE_GALAXY_TOKEN`, `GALAXY_API_TOKEN`, …) — never their values
- Exit codes: `0` nothing flagged / `1` action needed (weak config or indicators found) / `2` nothing to check or usage error

## Unconfirmed / caveats

- **Red Hat has not published a root-cause report.** The analysis above is Lava's and StepSecurity's reconstruction from public evidence (published collections, import logs, `galaxy_ng` source, commit `8dc9a6b`).
- **Whether Red Hat's hosted Automation Hub (console.redhat.com) was actually exploited is unconfirmed.** It uses the same importer, and the file Red Hat changed is its deployment configuration.
- **Whether the uploading namespace was the attacker or a compromised account is unconfirmed.**
- **Lava's suggestion that AI tools may have been used is speculation** (based on the speed of corrected uploads), not an established fact.
- What the attacker did with the credentials can only be answered by Red Hat's investigation.
- Lava's times (09:02–09:18 UTC) and StepSecurity's times (09:11–09:22 UTC) come from different records: Galaxy's own import records vs a public mirror.

## What the DM sends (`GALAXY`)

- Plain-language summary (this document) + read-only check script `check_galaxy_oauth_and_importer.sh` + technical notes
- GitHub folder: `127_ansible_galaxy_breach_dec2026`

## Sources

- Lava Security — [Ansible Registry Breach: Full Technical Details](https://lava.security/blog/ansible-galaxy-zero-day-breach) (Shaul Rachmani, Michael Katchinskiy, 2026-12-29)
- StepSecurity — [Ansible Galaxy Compromise: What We Verified Across 1,026 Collection Versions, and How to Check Your Exposure](https://www.stepsecurity.io/blog/ansible-galaxy-compromise-what-we-verified-how-to-check-exposure) (Venkata Gopi Yamparala, 2026-12-28)
- GitHub — [ansible/galaxy_ng commit 8dc9a6b](https://github.com/ansible/galaxy_ng/commit/8dc9a6bbf5febf8fc697b0b33d579ae2dc91f655) "update importer cfg (#1080)", 2026-12-27 19:24:31 UTC — adds `run_ansible_doc = False` to `openshift/clowder/clowd-app.yaml`
- Detailed comparison and discrepancies: [sources.md](sources.md)
