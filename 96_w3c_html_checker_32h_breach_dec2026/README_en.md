# W3C breached for 32 hours through its public Nu HTML Checker (vnu) RCE · all account passwords reset (2026-12-19~22)

[한국어](README.md) | [English](README_en.md)

**W3C**, the web standards organization, was breached through a vulnerability in its public HTML validator's engine, the **Nu HTML Checker (vnu)**. On 19 December 2026 an unauthenticated request ran commands on the validator servers. Over the next **32 hours** the attacker moved through internal systems with SSH keys and system passwords found along the way, reaching many servers, the configuration management system, backups and source code repositories. W3C detected the intrusion on 20 December from an alert about an **access token it had not created** and cut off access at 16:40 UTC that day. The directory of hashed account passwords, internal databases and staff/board mailboxes are treated as exposed, and **every W3C account password was reset**.

> In one line: a free document-checking window left open on the roadside, not the front gate. The checker accepted a rule file (`schema`) from the request and compiled it — and the rule file hid a command that the checker ran on the server as itself.

## At a glance

| Item | Detail |
| --- | --- |
| **Incident** | W3C internal breach — intrusion 2026-12-19, detected and cut off 2026-12-20 (no activity after 16:40 UTC), **32 hours** inside |
| **Vulnerability** | `GHSA-h42g-x9f9-rgvr` — "Remote code execution in the checker service through request-supplied schemas" · CVSS 3.1 **9.8 Critical** (`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`) · **no CVE** · CWE-73/94 |
| **Product** | Nu HTML Checker (`vnu`, `validator/validator`) running as a web service (`nu.validator.servlet.Main`, `vnu.war`, Docker image, npm `vnu-jar`, `vnu.jar`) |
| **Root cause** | `schema`/`preset` request parameters accepted arbitrary schema URLs (including `data:`) and compiled them → Schematron → XSLT → bundled **Saxon 9.1** reflexive Java extensions → `java.lang.Runtime.exec()` · `unparsed-text()` |
| **Exposure by deployment** | jar/war/npm/Docker → **command execution + file read** · Maven `nu.validator:validator` + Saxon-HE → **file read only** · standalone CLI → **not affected** (wrappers passing untrusted URLs are affected) |
| **Fix** | **26.12.22** — only preloaded built-in schemas, Schematron support removed, Saxon unbundled · npm 12-22 09:44 UTC / Maven 11:26 UTC / GitHub latest 12:53 UTC / `ghcr.io` latest 12:56 UTC |
| **Treated as exposed** | W3C account password hashes · internal databases (member/participant records) · staff and board mailboxes · internal documents and support tickets · source, configuration and inter-server credentials |
| **Unchanged / unknown** | W3C specifications and published documents unchanged · no mail sent from W3C systems · no evidence of misuse so far · number of affected accounts/records and attacker identity undisclosed |
| **Scanner** | read-only `check_vnu_exposure.sh` (`--self-test` **37/37**, `--json`, `--live`, exit codes 0/1/2) |
| **Primary sources** | W3C incident report (2026-12-21) · GitHub Advisory `GHSA-h42g-x9f9-rgvr` (2026-12-22) · Corgea analysis (2026-12-22) · The Hacker News (2026-12-22) · HOL (2026-12-22) |

## 1. Timeline (UTC)

| Time | Event |
| --- | --- |
| 2026-12-17 01:49 | `vnu-jar` **26.12.17** published — last vulnerable npm release |
| 2026-12-19 | Attacker runs commands on the servers behind `validator.w3.org/nu` through the flaw; moves internally with SSH keys and system passwords (including credentials used by configuration and backup systems) |
| 12-19 ~ 12-20 | **32 hours**: read access to many servers, configuration management and source code repositories. Copied hashed account-password directory, internal databases (member/participant), staff and board mailboxes, internal documents/tickets, source/config and inter-server credentials. Searched stolen mail for payment, banking and cryptocurrency terms → suspected financial motive |
| 2026-12-20 | Alert about an **access token W3C had not created** led to discovery. Affected services shut down, keys/tokens revoked, attacker addresses blocked. **No attacker activity since 16:40 UTC** |
| 2026-12-20 13:15 | Three fix commits authored (`cf8fa88594`, `d604c23c94`, `f180e4c48f`) |
| 2026-12-21 | W3C publishes incident report, resets all account passwords, suspends HTML validator plus CSS, i18n, Feed, RDF and Link validators |
| 2026-12-22 09:44 | `vnu-jar` **26.12.22** on npm (GitHub Actions trusted publishing) |
| 2026-12-22 10:54 | `GHSA-h42g-x9f9-rgvr` published (CVSS 9.8, no CVE) |
| 2026-12-22 11:26 | `nu.validator:validator` 26.12.22 on Maven Central |
| 2026-12-22 12:53~12:56 | GitHub `latest` release and `ghcr.io/validator/validator:latest` image rebuilt |
| 2026-12-22 19:10 | Homebrew `vnu` formula still 26.12.17 |

## 2. Root cause

| Step | What happens |
| --- | --- |
| **1. Request picks the schema** | `VerifierServletTransaction.setup()` copies the `preset` parameter — or `schema` if `preset` is empty — straight into `schemaUrls`. Nothing compares it with the presets loaded at startup. The checker's form sends both as `multipart/form-data`, so values arrive in query strings or POST bodies. |
| **2. Anything not preloaded is fetched and compiled** | Each URL goes through `resolveSchema()`. If it is not one of the preloaded schemas, `entityResolver.resolveEntity(null, url)` fetches it and `AutoSchemaReader` compiles it. `http:`/`https:` and **`data:` URLs** are accepted, so the attacker did not need to host anything. A Schematron document goes to jing's Schematron support and is compiled to an XSLT stylesheet. |
| **3. XPath calls Java** | The bundled **Saxon 9.1** has reflexive Java extension functions enabled, so XPath expressions can bind a namespace to a Java class and call static methods — including `java.lang.Runtime.exec()`, running commands as the checker user. `unparsed-text()` reads local files because Saxon resolves it without the checker's URI resolver. |

- `Saxon-HE` (the Maven `nu.validator:validator` POM default) refuses the Java calls but still allows `unparsed-text()` file reads. `Saxon-PE`/`Saxon-EE` allow both.
- The command-line checker (`vnu`, `java -jar vnu.jar`) takes `--schema` from the operator and is not affected by itself. A service that hands untrusted schema URLs to the CLI or to `SimpleDocumentValidator` is affected the same way.

## 3. Exposure by deployment (before 26.12.22)

| How vnu runs | Exposure | Action |
| --- | --- | --- |
| Web service — `nu.validator.servlet.Main` · `vnu.war` · npm `vnu-jar` · Docker image (`ghcr.io/validator/validator`) · `vnu.jar` | **Command execution + file read** — anyone who can send a request, no auth, as the checker user | Upgrade to 26.12.22+ and investigate past exposure |
| Maven `nu.validator:validator` with its declared `Saxon-HE` | **File read only** — `unparsed-text()` reads files the service account can read | Upgrade and determine which files the service account could read |
| Standalone CLI — `vnu` · `java -jar vnu.jar` | **Not affected by itself** — `--schema` comes from the operator | Check for wrappers passing untrusted schema URLs to the CLI or `SimpleDocumentValidator` |
| Maven service with `Saxon-PE`/`Saxon-EE` on the classpath | **Command execution also possible** | Same as Maven row plus classpath check |

- **All versioned container tags are old** (newest `24.10.17`). Even `latest` must be an image rebuilt after **2026-12-22 12:56 UTC**; pin by digest.
- Homebrew `vnu` was still 26.12.17 at 19:10 UTC on 12-22. Use the GitHub release or npm package.
- Fixed `latest` image label: `org.opencontainers.image.revision=f695b15e900fe523120c068d5d1a1ad039d156a1`.

## 4. What W3C says happened

### Treated as exposed

- **W3C account passwords in hashed form** — credential directory copied; hashes can be attacked offline → **all account passwords reset**
- **Internal databases** — member and participant records
- **Staff and board mailboxes** — a number copied or read; attacker searched for payment, banking and cryptocurrency terms
- **Internal documents and support tickets** — including some Member-only and Board documents
- **Source code, configuration and inter-server credentials**

### Unchanged / unknown

- W3C specifications and published documents **unchanged** (verified)
- **No evidence** the attacker sent email from W3C systems
- **No evidence so far** the information has been misused
- Exact number of accounts/mailboxes/records and attacker identity **not disclosed** — fuller report promised
- W3C advises resetting passwords, confirming bank-detail or urgent-payment requests by voice, and watching for phishing that quotes real W3C conversations

### Four follow-ups W3C announced

1. Isolate internet-facing content-processing services from internal infrastructure
2. Harden backup and configuration management systems
3. Move secrets into a dedicated secrets manager and strengthen administrator access
4. Add alerting so unusual activity is caught within minutes, not hours

## 5. Patch 26.12.22 and workarounds

### Patch (three commits)

- `cf8fa88594` — `resolveSchema()` returns only preloaded schemas; any other URL gets "Only built-in schemas are supported."
- `d604c23c94` — **Schematron support removed** from the bundled jing (CLI `--schema` no longer accepts Schematron)
- `f180e4c48f` — **Saxon no longer bundled or declared** as a dependency

### Interim workarounds

- Keep untrusted clients away from the service, or put a reverse proxy in front that rejects any request whose `schema`/`preset` value is non-empty and not **exactly one of the values in the presets file**. The filter must cover **POST bodies (`multipart/form-data`)**, not only query strings.
- Do not expose the checker service to the internet while unpatched.

### If you ran a public instance (GHSA guidance)

- **Treat a server reachable this way as possibly compromised.**
- Look in access logs for `schema`/`preset` values not from the presets file (`data:` URLs, hosts other than `s.validator.nu`/`c.validator.nu`, non-standard `.sch`). **POST bodies rarely appear in access logs, so a clean search does not rule out an attack.** If a proxy/WAF logs bodies, run the same checks on the multipart fields.
- **Rotate every credential the checker account could read** — SSH keys, cloud credentials, tokens in env vars and config files.
- The checker fetches arbitrary URLs by design: give it **no route to internal services, metadata endpoints or credential stores**, and run it as an unprivileged user.
- On the host, look for child processes of the checker's Java process (shells, curl, wget) and new SSH keys or files owned by the service account.

## 6. Verified vs unknown

### Verified

- W3C incident report (2026-12-21, Vivien Lacourba, Director of Systems)
- GitHub Advisory `GHSA-h42g-x9f9-rgvr` (2026-12-22) — CVSS 3.1 9.8 Critical, no CVE, affected `< 26.12.22`, patched `26.12.22`, impact/patch/workaround/public-instance guidance
- Corgea technical analysis (2026-12-22) — `setup()`/`resolveSchema()` code path, `data:` URLs, Schematron → Saxon 9.1 → `Runtime.exec()`, the three fix commits, package publication times, IOCs
- The Hacker News (2026-12-22) and HOL (2026-12-22) cross-check of the deployment-exposure table and incident summary

### Unknown

- **No public proof of concept** as of 2026-12-22. W3C's report only confirms the attacker ran commands on the validator servers.
- Number of affected accounts/mailboxes/records, attacker identity, and whether the stolen data was actually misused — investigation ongoing
- Attacker infrastructure (IPs, hashes, tool names) — not published by W3C

## 7. Three-minute check

**1. Find vnu and its version**

```bash
# vnu running as a web service
ps -eo pid,user,args | grep '[n]u.validator.servlet.Main'
docker ps --format '{{.Image}}' | grep validator/validator

# local jar / npm / Maven versions (must be >= 26.12.22)
java -jar vnu.jar --version
npm ls vnu-jar 2>/dev/null
mvn -q dependency:tree -Dincludes=nu.validator:validator

# container image build time (must be after 2026-12-22T12:56Z)
docker image inspect ghcr.io/validator/validator:latest \
  --format '{{.Created}} {{index .Config.Labels "org.opencontainers.image.revision"}}'
```

**2. Search access logs for anomalous `schema`/`preset`**

```bash
# data: URLs in either parameter
grep -iE '[?&](schema|preset)=[^&" ]*data(%3A|:)' access.log

# values are space-separated URL lists — any host outside s/c.validator.nu
grep -iE '[?&](schema|preset)=' access.log | grep -ivE 'https?%3A%2F%2F[s|c]\.validator\.nu|https?://[s|c]\.validator\.nu'

# non-standard .sch schema requests
grep -iE '[?&](schema|preset)=[^&" ]*\.sch' access.log | grep -iv 's.validator.nu.*assertions\.sch'

# Java extension traces in log bodies
grep -iE 'unparsed-text\(|java\.lang\.Runtime|java:[a-z]+\.' access.log
```

- POST bodies usually do not appear in access logs; check multipart fields too if a proxy/WAF records them.
- If you put an allowlist proxy in front, accept only values exactly matching the presets file.

**3. Do now**

- Upgrade to **26.12.22** — npm `vnu-jar@26.12.22`, Maven `nu.validator:validator:26.12.22`, GitHub `latest` release, `docker pull ghcr.io/validator/validator:latest` (check build time). Do not use Homebrew vnu yet (still 26.12.17).
- Treat a previously reachable server as compromised → check logs, rotate every credential the checker account could read, rebuild if anything looks off.
- Isolate the checker from internal networks and cloud metadata; run as an unprivileged user.
- If you have a W3C account, set a new password via the W3C account recovery page and change it wherever reused.

## 8. Read-only scanner

`check_vnu_exposure.sh` inspects repositories, manifests and access logs for vulnerable versions and anomalous requests without executing, sending or modifying anything.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/96_w3c_html_checker_32h_breach_dec2026/check_vnu_exposure.sh
bash check_vnu_exposure.sh --self-test                 # 37/37
bash check_vnu_exposure.sh --dir ./repo
bash check_vnu_exposure.sh --dir ./repo --log ./access.log --json
bash check_vnu_exposure.sh --dir ./repo --live          # running processes/containers, latest image, local vnu
```

- Checks: npm `vnu-jar`, Maven `nu.validator:validator`, `validator/validator` container tags (< 26.12.22 warns), `nu.validator.servlet.Main`/`vnu.war` markers, access-log `schema=`/`preset=` `data:` URLs / external hosts / custom `.sch` / Java XPath traces, and `--live` checks for a running servlet.Main, containers, `latest` image build time and local `vnu --version`.
- Exit codes: `0` no WARN / `1` findings / `2` usage or path error. `--json` returns `{"ok":…,"findings":…,"infos":…,"scanned":…,"items":[…]}`

## 9. Sources

- W3C, **Security incident of 19–20 December 2026** (2026-12-21) — https://www.w3.org/blog/2026/security-incident-of-19-20-december-2026/
- GitHub Advisory, **GHSA-h42g-x9f9-rgvr** (2026-12-22) — https://github.com/validator/validator/security/advisories/GHSA-h42g-x9f9-rgvr
- Corgea, **Nu HTML Checker RCE was used to breach W3C** (2026-12-22) — https://corgea.com/research/nu-html-checker-vnu-schematron-rce-w3c-breach-december-2026
- The Hacker News (2026-12-22) — https://thehackernews.com/2026/12/hacker-breaches-w3c-via-critical-html.html
- HOL (2026-12-22) — https://hol.org/blog/w3c-nu-html-checker-breach
- Fix commits: https://github.com/validator/validator/commit/cf8fa88594121556003c3cd852aab6e014b925c1 · https://github.com/validator/validator/commit/d604c23c94a5430b094d41c2497657cb58ce3671 · https://github.com/validator/validator/commit/f180e4c48fecf49e4d19f5d87a5f93d16fc4abba
- W3C status page: https://status.w3.org/incidents/rldclvrkyfxb
