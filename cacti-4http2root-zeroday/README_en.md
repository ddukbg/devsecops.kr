# Cacti `4HTTP2ROOT` / `4HTTP2SHELL` — RCE from a guest account in four requests

[한국어](README.md)

- **Verified on**: 2026-11-30 KST
- **Affected**: Cacti Core **1.2.31 and earlier** (`<= 1.2.31`)
  - With a guest account enabled: **unauthenticated** remote command execution
  - With guest disabled: any account holding the default **Normal User** realms (View Graphs + Update Profile) can run the same SQL injection and become administrator (`GHSA-5x85-g4vc-gq53`)
- **Status**: **no CVE, not in CISA KEV, no 1.2.32 release**
  - 2026-11-28: fixes merged into the `1.2.31` maintenance branch (PR #9013, commit `8910e2a`), `1.2.x` (#9014, `49fd19b`) and `develop` (#9015, `e23470d`)
  - 2026-11-29: `GHSA-5x85-g4vc-gq53` published (CVSS v3.1 **8.8**, authenticated path)
- **Exploitation**: watchTowr captured active exploitation via Attacker Eye on 2026-11-27 and reports `Exploitation: In The Wild` in its 11-29 FAQ update. Previdian logged 22 time-based SQL injection probes from one IP against its Cacti honeypots on 11-27; no successful command execution has been confirmed publicly. No victim or actor has been named.
- **Check script**: [`check_cacti_4http2root.sh`](check_cacti_4http2root.sh) (read-only)

---

## 1. What four requests do

| Step | Request | What happens |
| --- | --- | --- |
| 1 | `GET /cacti/auth_profile.php?tab=general` | The visitor receives a guest session cookie and a CSRF token. No credentials are sent |
| 2 | `POST /cacti/auth_profile.php?tab=general&action=update_data` (`name=preview_graphs_per_page`, `value=1;UPDATE poller_item …`) | The profile AJAX path checks only that the setting name exists, never the value, so the SQL string lands in `settings_user` |
| 3 | `GET /cacti/graph_view.php?action=preview&clear=1` | The stored value becomes the **default** for the `graphs` request variable, skips `FILTER_VALIDATE_INT`, and is assembled into `LIMIT 0,1;UPDATE …`. PDO runs the stacked statement and `poller_item.arg1` becomes a shell command |
| 4 | `GET /cacti/graph_realtime.php?action=init` | The realtime poller passes that `arg1` through `exec_poll()` to `popen()` |

All four responses are 200 and the pages render normally. The only artifact is a PHP `non-numeric` warning.

## 2. Root cause, in four layers

1. **No value validation** — `api_auth_update_user_setting()` only checks that the setting name is known. The regular form path (`save_user_settings()`) resets non-numeric values and calls `is_view_allowed('graph_settings')`; the AJAX path does neither.
2. **Stored default bypasses request filtering** — `validate_store_request_vars()` fills missing variables with defaults, and defaults never pass through `FILTER_VALIDATE_INT`.
3. **LIMIT built as a string** — `graph_view.php` concatenates the limit and `get_allowed_graphs()` sends it through an unprepared query; `lib/database.php` sets neither `PDO::ATTR_EMULATE_PREPARES=false` nor `PDO::MYSQL_ATTR_MULTI_STATEMENTS=false`, so the second statement executes.
4. **The poller runs a database-stored command** — `poller_item.arg1` reaches `popen()` without an allowlist. Anything that can write that row gets a shell.

## 3. Conditions and exceptions

- **Required for the unauthenticated path**: guest account enabled. Cacti disables it by default since `0.8.7`, so only deployments that turned it on are exposed.
- **Authenticated path**: with guest off, any account with `View Graphs` (realm 7) and `Update Profile` (realm 20) — part of the default `Normal User` set — can run the same injection. No non-default configuration is needed.
- **Privilege**: the researcher's lab ran the web tier and poller as root, but a normal deployment runs as the web server or poller user (`www-data`, `apache`). Privilege of the shell depends on deployment; getting a shell does not.
- **Version scope**: the researcher and the Cacti advisory both state `<= 1.2.31`; detailed testing was on 1.2.31.
- **Why a Cacti host matters**: it stores SNMP community strings, device logins, poller SSH keys, `include/config.php` database credentials and mail relay accounts, and often sits with access to management networks. A shell there is a pivot, not just a web compromise.

## 4. What to do now

1. **Guest User → No User**: `Console > Configuration > Settings > Authentication`. If graph sharing is required, use a read-only account behind VPN/MFA, or static images / Grafana snapshots.
2. **Restrict the web UI** to the management network or VPN: remove `Require all granted` from `cacti.conf` and keep only `Require ip <CIDR>`.
3. **Apply the 1.2.31 maintenance patch** until 1.2.32 ships:
   ```bash
   curl -fsSLO https://github.com/Cacti/cacti/commit/8910e2aa42bf30d313bdce91c562cb377f3442eb.patch
   cd /path/to/cacti
   patch -p1 < 8910e2aa42bf30d313bdce91c562cb377f3442eb.patch
   ```
   The Cacti team recommends lab testing before production. The patch blocks guests from saving profile/graph settings and adds graph setting validation.
4. **Fix privileges and clean up**: move the poller off root to a dedicated `cacti` account. If artifacts are found, restore `poller_item`, isolate the host, and rotate **SNMP v2c/v3 strings, device SSH keys and the DB password in `include/config.php`**.

## 5. Three-minute triage (read-only)

```bash
# 1) non-numeric values stored in numeric preferences (check all six settings)
mysql cacti -e "SELECT user_id,name,value FROM settings_user
  WHERE name IN ('preview_graphs_per_page','treeview_graphs_per_page','realtime_interval',
                 'min_tree_width','max_tree_width','page_refresh')
    AND value NOT REGEXP '^[0-9]+$';"

# 2) tampered poller commands
mysql cacti -e "SELECT local_data_id,arg1 FROM poller_item
  WHERE arg1 REGEXP '[;&|\$]|/bin/|bash|curl|wget|nc ';"

# 3) the four-step chain
grep -E "auth_profile\.php.*update_data|graph_realtime\.php\?action=init" \
  /var/log/httpd/*access* /var/log/nginx/*access* 2>/dev/null | tail -50

# 4) PHP warnings
grep -i "non-numeric" /var/log/php* /var/log/httpd/*error* 2>/dev/null | tail -30
```

Or run the script:

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/cacti-4http2root-zeroday/check_cacti_4http2root.sh
bash check_cacti_4http2root.sh            # human-readable
bash check_cacti_4http2root.sh --csv      # CSV
bash check_cacti_4http2root.sh --strict   # exit 1 when artifacts are found
```

Everything is read-only. Use `--web`, `--db` and `--root` to point at a non-default install, database name or mounted image.

## 6. Timeline

| Date (UTC) | Event |
| --- | --- |
| 2026-11-19 | `@amdadulbari` privately reports the profile-setting SQL injection to Cacti (later GHSA-5x85-g4vc-gq53) |
| 2026-11-26 | `ek0ms savi0r` publishes `4HTTP2ROOT` with PoC, write-up and video (`Sad-Girls-0day-Club`) |
| 2026-11-27 | Repository renamed `4HTTP2SHELL`. Previdian honeypots log 22 probes. watchTowr Attacker Eye captures active exploitation |
| 2026-11-28 | Cacti merges fixes into 1.2.31, 1.2.x and develop; confirms to BleepingComputer and The Hacker News |
| 2026-11-29 | `GHSA-5x85-g4vc-gq53` published (CVSS 8.8, no known CVE); watchTowr FAQ updated to `Exploitation: In The Wild` |
| 2026-11-30 | 1.2.32 still unreleased (as of this document) |

## 7. Sources

- watchTowr — 4HTTP2ROOT Cacti Zero-Day FAQ (published 2026-11-26, updated 11-29): https://watchtowr.com/intelligence/4http2root-cacti-zero-day-faq/
- Cacti — `GHSA-5x85-g4vc-gq53` (2026-11-29): https://github.com/Cacti/cacti/security/advisories/GHSA-5x85-g4vc-gq53
- Public PoC: https://github.com/ekomsSavior/Sad-Girls-0day-Club/tree/main/4http2shell
- BleepingComputer (2026-11-27, updated 11-28): https://www.bleepingcomputer.com/news/security/unpatched-cacti-zero-day-with-public-poc-gives-remote-code-execution/
- The Hacker News (2026-11-27): https://thehackernews.com/2026/11/unpatched-cacti-zero-day-enables-rce-in.html
- 1.2.31 maintenance patch: https://github.com/Cacti/cacti/commit/8910e2aa42bf30d313bdce91c562cb377f3442eb.patch

Versions, scores and patch status can change after the verification date. Follow your organization's security policy for operational decisions.
