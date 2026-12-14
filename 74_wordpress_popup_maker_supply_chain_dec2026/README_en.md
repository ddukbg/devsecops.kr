# Popup Maker WordPress plugin — poisoned admin-notice feed supply-chain attack (2026-12-13~14)

[한국어](README.md) | [English](README_en.md)

The **official admin-notice feed** that the WordPress plugin **Popup Maker** fetches was compromised, so a logged-in administrator opening any `wp-admin` page executed attacker JavaScript. Wordfence published a PSA on 2026-12-13; BleepingComputer reported it on 12-14. At the time of writing (08:00 KST, 2026-12-15) the fixed version is **1.25.0**.

Detailed companion to episode 74 of the `@devsecops.kr` card news. Comment `POPUP` on the post to receive this document and the check script by DM.

## At a glance

| Item | Detail |
| --- | --- |
| What was compromised | Not the plugin code: the **vendor-run notice feed** (`pum_plugin_notices`) and the admin screen that renders its response verbatim |
| How it executes | The inline `<script>` in global notice `491648` survived Popup Maker's `wp_kses()` allowlist and loaded `wpopupmakerr[.]com/c-assets/loader.js` |
| Who is exposed | Sites on **Popup Maker Core 1.17.1 – 1.24.0** where a user with `manage_options` opens a `wp-admin` page |
| What it installs | A fake plugin, **`WP Uploads Manager`** (`wp-content/plugins/wp-uploads-manager`, `xjox-*.php`): hidden administrators, a passwordless login URL, file management and PHP execution |
| Scale | **600,000+** active installs (WordPress.org). BleepingComputer estimates roughly half are below 1.25, or **about 300,000 exposed sites** — an exposure estimate, not an infection count |
| Fixed in | Core **1.25.0** — the remote community-notice request is removed |

## Timeline

| Time (UTC) | Event |
| --- | --- |
| 2026-12-13 23:02 | First reported malicious plugin upload (on the client site Blue Fox Marketing investigated) |
| 2026-12-14 03:58 | At Wordfence's last check the **official feed still served notice 491648** |
| 2026-12-13 | Wordfence publishes the PSA and notifies the WordPress.org Plugins Team and the vendor |
| 2026-12-14 | BleepingComputer coverage. Wordfence says the **start of the feed compromise is not yet known** |

## Why opening the dashboard is enough

1. **Notices come from a remote feed.** The admin screen renders an external response, not text the site wrote. On affected 1.20.5 and 1.21.5 sites the installed Core files matched WordPress.org checksums, so the delivery came through the feed.
2. **The filter let the script through.** Popup Maker passes notice content through `wp_kses()`, but its custom allowlist permits `<script>` elements, so the inline script in notice `491648` survived.
3. **The notice was marked global.** It rendered anywhere in `wp-admin`, and a `manage_options` session opening such a page executed it — no click, no install consent.

## Attack chain

1. **Poisoned global notice** — notice `491648` in the response from the genuine feed (`wppopupmaker.com`)
2. **Loader fetch** — `wpopupmakerr[.]com/c-assets/loader.js` (the genuine domain with one `p` dropped and an `r` added)
3. **Fake plugin install** — the loader obtains WordPress's plugin-upload token, downloads an attacker-selected ZIP, uploads or replaces the plugin and tries to activate it. Blue Fox Marketing saw six authenticated upload requests **3–8 seconds** after an administrator opened a page
4. **Account and backdoor** — the plugin's status endpoint returns credentials and a **passwordless login URL**, which go back to the attacker; when a working file-manager endpoint and token are supplied, the loader writes a PHP probe under `wp-content/uploads`

Success depended on the session holding **plugin-management capabilities** and on the site's **update configuration** (PSA). The same version can therefore fail at the install step, but the malicious notice being cached still means the feed reached that site, and the loader can accept a different package.

## Affected versions

| Version | Status |
| --- | --- |
| Core **1.17.1 – 1.24.0** | **Exposed** to this remote-notice delivery path |
| Core **1.17.0** | Retrieves the feed, but its different filtering strips this campaign's script. Still obsolete and still trusting the remote path — update |
| Core **1.25.0** | **Not affected** by this path; the remote community-notice request was removed |
| **Pro 1.2.2** | The supplied package contained no notice-feed code and no reviewed campaign indicators. It can run alongside affected Core 1.23/1.24 but **does not mitigate** the issue — check the Core version separately |

WordPress.org statistics (read 2026-12-15): 1.25 is **53.3%**; the rest sit below it (1.21 7.8%, 1.20 10.1%, 1.18 6.3%, other 22.5%). That is the basis for BleepingComputer's "roughly half below 1.25".

## Indicators of compromise

| Type | Value |
| --- | --- |
| Malicious host and paths | `wpopupmakerr[.]com/c-assets/loader.js`, `wpopupmakerr[.]com/07ca0686dde1/wp-cron-health.php` |
| Notice and script markers | `491648`, `FZ_N10`, `pum-cache-repair-js` |
| Cached notice | transient `pum_plugin_notices` (`_transient_pum_plugin_notices`) containing those markers or `wpopupmakerr[.]com` — **the key name alone is not an indicator** |
| Fake plugin path | `wp-content/plugins/wp-uploads-manager`, `xjox-*.php` |
| Persistence | cron `xjox_hb`, options matching `xjox_[0-9a-f]{6}_cfg` |
| Probe files | `wp-content/uploads/fz[0-9a-z]{6}.php` |
| Loader SHA-256 | `b587b7d74b3d09e07f50fa413abdd6d16a73b3724bfac60cebc3cb80bc8f5589` |
| Failed-login IPs (incident specific) | `161.97.157.182`, `120.24.47.192` |

Two cautions. The **loader accepts attacker-selected packages**, so missing `wp-uploads-manager` artifacts do not prove a site is clean. And **a cached notice is not execution**: finding `491648` in the transient shows the feed reached the site, not that the script ran or that the install succeeded.

## What to do now

### 1. Update to 1.25.0 without opening the dashboard

```bash
wp --skip-plugins --skip-themes plugin update popup-maker --version=1.25.0
```

A hosting control panel's file manager or plugin updater does the same job. WordPress.org lists **WordPress 6.7 / PHP 7.4** as minimum requirements; if the site cannot meet them, deactivate Popup Maker **outside** `wp-admin`.

### 2. Remove the cached notice

```bash
wp --skip-plugins --skip-themes transient delete pum_plugin_notices
```

With a persistent object cache the transient may not live in `wp_options` — flush that cache too.

### 3. Check administrators and plugins from outside

```bash
wp --skip-plugins --skip-themes user list --role=administrator
wp --skip-plugins --skip-themes plugin list
```

The reported backdoor hides **both** accounts and plugins. If the lists look off, read the database directly or bring in a responder.

### 4. If you find persistence

- Remove malicious accounts, plugins and probe files
- **Rotate WordPress and hosting credentials** and regenerate the authentication keys and salts in `wp-config.php`
- **Revoke all active sessions**
- Preserve evidence before deleting: web server logs, the relevant `wp_options` rows, file hashes

Updating closes the delivery path only. **Accounts and files already planted survive the update.**

## Automated check (read-only)

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/74_wordpress_popup_maker_supply_chain_dec2026/check_popup_maker_wp.sh
bash check_popup_maker_wp.sh --self-test        # 23 rule assertions
bash check_popup_maker_wp.sh --path /var/www/html
bash check_popup_maker_wp.sh --path /var/www/html --json
```

| Area | What it reads |
| --- | --- |
| Version | `Version` in the `popup-maker.php` header — 1.17.1–1.24.0 is HIGH, 1.17.0 is MED, 1.25.0+ is INFO |
| File artefacts | `wp-content/plugins/wp-uploads-manager`, `xjox-*.php`, `fz` + 6 characters + `.php` under `wp-content/uploads` |
| Database artefacts | With wp-cli: administrator list, cron `xjox_hb`, options `xjox_*_cfg`, and campaign markers inside the `pum_plugin_notices` transient |

Every wp-cli call carries **`--skip-plugins --skip-themes`** so the check cannot load the plugin and trigger the very feed request it is looking for. It writes nothing, changes nothing and does not quarantine, delete or update anything.

Exit codes: `0` (no HIGH), `1` (HIGH found), `2` (usage or environment error). `--self-test` only creates files under `mktemp -d`.

## Manual checks

- **Popup Maker Core** version in the plugin screen (Core, not Pro)
- Whether **`wp-uploads-manager`** exists under the plugins directory
- **`fz` + 6 alphanumerics + `.php`** under `wp-content/uploads`
- `wp_options`: options starting with `xjox_`, and `xjox_hb` inside the `cron` value
- Recent **administrator creation and plugin uploads**, plus web server logs showing `POST /wp-admin/update.php`-style requests right after admin page views
- Sites running Wordfence: a full scan with the **High Sensitivity** type

## Confirmed / unconfirmed

- **Confirmed**: the affected version range, the malicious domain, notice ID and IoCs, the execution condition (`manage_options` + rendered `wp-admin` page), what the fake plugin does, the first observed upload (12-13 23:02 UTC), the feed still serving at 12-14 03:58 UTC, and the removal of the request in 1.25.0
- **Unconfirmed**: when the feed compromise started, how many sites were actually infected, who is behind it, whether it is the same actor as the December ExtendThemes/Kubio incident (Wordfence says it has no attribution evidence), and the full list of attacker-selected packages

## References

- Wordfence PSA — <https://www.wordfence.com/blog/2026/12/popup-maker-supply-chain-compromise/> (2026-12-13)
- BleepingComputer — <https://www.bleepingcomputer.com/news/security/hackers-poison-popup-maker-plugin-feed-to-backdoor-wordpress-websites/> (2026-12-14)
- WordPress.org plugin statistics — <https://wordpress.org/plugins/popup-maker/advanced/> (read 2026-12-15)
- Card-news copy — [`caption.txt`](caption.txt); slides — [`slides/`](slides/)
