# Runtime security, three items — Django4Shell · Istio 1.30.9 · Node.js Dec 9

[한국어](./README.md) | English

Three runtime items published on 2 December 2026. **Django4Shell (`CVE-2026-124827`)** lets a staff user write a file on the server through GeoDjango's `RasterField` form handling, with a path to remote code execution. **Istio 1.30.9** fixes seven CVEs, and **Node.js** has a security release scheduled for 9 December.

Checked on **2026-12-03 (KST)**. The CVSS figures for the Django release differ between Django's policy levels (high, moderate, low) and third-party scoring. Both are listed below, and the open questions are collected under `Unconfirmed and caveats`.

## At a glance

| Target | What happens | Conditions | What to do now |
| --- | --- | --- | --- |
| Django 6.1 / 6.0 / 5.2 | JSON assigned to `RasterField` reaches GDAL, which writes a file to an attacker-chosen name. On the next worker start, `sitecustomize.py` is imported and runs | staff account + PostGIS `RasterField` + exposed through Admin or `ModelForm` + `EHdr` driver + writable working directory | Upgrade to 6.1.4 / 6.0.11 / 5.2.20 and check where the field is exposed |
| Istio 1.30 to 1.32 | Kill `istiod` without credentials, or obtain another namespace's TLS key when an external signer is used | port 15010 reachable (first), `istio-csr`-style external signer (second) | Upgrade to 1.30.9 / 1.31.5 / 1.32.1 and review ambient policies |
| Node.js 22 / 24 / 26 | Security release announced for 9 December, highest severity HIGH | all three lines; EOL lines are affected whenever a release happens | Check versions now, apply patches after the 9th |

## 1. Django4Shell — `CVE-2026-124827`

- Published 2026-12-02 on the Django weblog (Jacob Walls). Fixed in **6.1.4, 6.0.11, 5.2.20**; affected branches are main, 6.1, 6.0 and 5.2.
- Name and score: reported by Mohammed (K.) Fathy of Robusta Technology Group, who named it `Django4Shell`. Django rates it **high**; third parties score it 9.0 (The Hacker News) and 8.8 (SecurityOnline). The split comes from only one published CVSS vector.
- Earlier fixes: `CVE-2026-15307` (August 2026, raster parsing in spatial lookups, server-side file write) and `CVE-2026-87890` (October 2026, SSRF in the same module) were both patched, but **the `RasterField` assignment path never ran the same check.**

### How it works

1. `RasterField` falls back to the plain `CharField` form field in `ModelForm` and the admin (`editable` defaulted to True).
2. During form validation the raw string is handed to `GDALRaster`. The lookup-path guard (`check_raster_lookup_value()` and friends) does not run on this path.
3. GDAL's stock `EHdr` driver writes a file under the user-supplied `name`. The worker's current working directory (the project root) is writable by the web user and usually sits on `sys.path`.
4. All of this happens **inside `form.is_valid()`**. Nothing is stored in the database and `model.save()` is never called.
5. On the next `runserver` reload, gunicorn worker fork, cron run or subprocess start, Python imports `sitecustomize.py` automatically and executes it as the web server's OS user. Dropping a `.pth` file into `site-packages` is the other route.

The attacker controls the target path, file content and filename, so application source can be overwritten, web shells can land in static directories, and configuration files can be corrupted.

### Conditions, and which ones are defaults

| Condition | Met by default? | Notes |
| --- | --- | --- |
| staff authentication | Required | The reporter calls it "the primary requirement". Staff is enough; superuser is not required |
| `django.contrib.gis` with a `RasterField` model | No | **`RasterField` exists only on PostGIS. `GeometryField` is not affected** |
| Exposed through Admin, `ModelForm` or writable serializers | Almost always | Registering the model in the admin generates the form |
| GDAL `EHdr` driver | Almost always | Ships in stock apt, yum, Homebrew and conda builds |
| Writable working directory | Almost always | The project root qualifies |

As of 2026-12-02 there is **no confirmed in-the-wild exploitation and no weaponised public PoC**. Django's advisory records no exploitation either.

### The fix, and what it does not cover

- `RasterField` now defaults `editable` to `False`, so it stays out of a `ModelForm` unless explicitly included.
- Assigning a `dict` or JSON string that names a non-default driver raises `GDALException`. Other drivers must be wrapped in `GDALRaster` to mark the value as trusted.
- That exception only stops server-side file writes. Django states plainly that **SSRF is still possible** when untrusted input is assigned to `RasterField`.
- After patching, check for custom code that exposes `RasterField` in editors or forms, and check whether the web user can write to the application directory. The second check is worth keeping regardless of this CVE.

### The other six CVEs in the same release

| CVE | Django level | Third-party score | What it is |
| --- | --- | --- | --- |
| `CVE-2026-132092` | high | 9.8 | SQL injection in `range` and `in` lookups. `__range` needed three or more right-hand values; `__in` needed a bilateral transform. `range` now accepts exactly two |
| `CVE-2026-115868` | moderate | 6.1 | XSS in `truncatechars_html` and `Truncator.chars(html=True)` |
| `CVE-2026-132809` | low | 5.3 | Heap buffer overflow in `OGRGeometry.wkb` for geometries over 4GB |
| `CVE-2026-125673` | low | 3.7 | Cache poisoning through dot-segment normalisation in `build_absolute_uri()`. Existing cache entries are not invalidated |
| `CVE-2026-119642` | low | 2.7 | Admin changelist information leak through the `pk` alias |
| `CVE-2026-127929` | low | 2.7 | Admin changelist information leak through reverse relations (regressed in 5.0.3) |

`CVE-2026-132092` scores higher than Django4Shell at third-party trackers. Upgrading closes both, so the decision is the same either way. For the cache poisoning issue, clear affected caches after upgrading.

## 2. Istio 1.30.9 — `ISTIO-SECURITY-2026-010`

- Published 2026-12-02. Affected: **1.30.0 to 1.30.8, 1.31.0 to 1.31.4, 1.32.0**. Fixed in **1.30.9, 1.31.5, 1.32.1**.

| GHSA | CVSS | What it does | Who is affected |
| --- | --- | --- | --- |
| `GHSA-r567-vfff-9c27` | 8.6 | An xDS NACK for a type the stream never subscribed to makes `istiod` dereference nil and exit. Repeating it keeps the control plane down, breaking config distribution, certificate issuance and the injection and validation webhooks mesh-wide | **Every installation is potentially affected**. No credentials needed on 15010 (15012 needs a workload identity) |
| `GHSA-jjv7-h974-mjch` | 8.2 | With an external signer that copies CSR SANs, a mis-encoded SAN adds a second identity. `istiod` authenticates the workload as that service account, which can disclose another namespace's TLS key over SDS and, in the documented `istio-csr` layout, the mesh CA signing key | External signer setups such as `istio-csr` with the cert-manager CA Issuer |
| `GHSA-vwc3-94w5-r373` | 7.7 | With Gateway API disabled (`PILOT_ENABLE_GATEWAY_API=false`), namespace-scoped permissions are enough to crash-loop `istiod` | That setting plus a namespace-scoped user |
| `GHSA-7vw6-2xxx-fch6` | 7.7 | A `RequestAuthentication` `jwksUri` or issuer pointed at a huge response OOM-kills `istiod` | Anyone able to create or update `RequestAuthentication` |
| `GHSA-g435-phf9-7g5m` | 7.7 | A `DNS` or `DNS_ROUND_ROBIN` `ServiceEntry` with no endpoints kills `istiod` in a waypoint-enrolled namespace | Waypoints plus `ServiceEntry` create rights |
| `GHSA-2crx-44xc-8wq7` | 6.8 | Ambient `ztunnel` ignored `trustDomains`, `notTrustDomains` and `source.trustDomain`, and did not expand trust-domain aliases in `principals`. DENY policies could fail to apply and ALLOW policies admitted identities they meant to exclude | Ambient mode with policies using those fields. Sidecars and waypoints were not affected |
| `GHSA-94hp-7c48-x2x3` | 6.4 | The reserved `internal.istio.io/gateway-semantics` and `internal.istio.io/service-account-name` annotations could alter validation behaviour or escalate privileges | Anyone able to create Istio resources |

The same release also fixed the Istio CA trusted-node path (`CA_TRUSTED_NODE_ACCOUNTS`) accepting impersonated identities in any SPIFFE trust domain instead of the mesh's configured one.

### Before you upgrade

1. In ambient mode, review `AuthorizationPolicy` resources that use `trustDomains` or `principals`. Matching changes in this release, and **DENY can now cover more traffic**. Check policy status after upgrading.
2. JWKS and OpenID discovery responses larger than 1MiB are now rejected. If yours are larger, adjust `PILOT_JWKS_RESOLVER_MAX_RESPONSE_BYTES`.
3. Resources carrying `internal.istio.io/gateway-semantics` or `internal.istio.io/service-account-name` **will fail validation on their next update**. Remove them first.

## 3. Node.js — security release on 9 December

- Source: the nodejs.org vulnerability notice. New versions of **26.x, 24.x and 22.x** arrive on or shortly after Wednesday, 9 December 2026.
- Every line's highest severity is HIGH. End-of-life lines are affected whenever a security release happens, as the notice states.
- Because this is an announcement, **the vulnerabilities and CVE identifiers are not public yet**. Read the release notes after the 9th.
- What you can do now: establish which of 22, 24 and 26 each workload runs, and find anything still on an EOL line (20 or earlier). Include Docker image tags, Lambda and Cloud Run runtimes, and CI runner images.

## The check script

`check_runtime_stack.sh` is read-only. It installs, modifies and deletes nothing; it only reports what it finds.

```bash
bash check_runtime_stack.sh                  # current directory
bash check_runtime_stack.sh --path /srv/app  # point at a Django project
bash check_runtime_stack.sh --csv            # summary lines only
```

It reports:

- **Django**: the installed version, whether it is below 6.1.4, 6.0.11 or 5.2.20, where `RasterField` appears, whether `admin.py` or `forms.py` expose it, and whether the app directory is writable
- **Istio**: `istioctl` or the cluster's `istiod` image tag, ambient `AuthorizationPolicy` resources using `trustDomains` or `principals`, and resources carrying `internal.istio.io/*` annotations
- **Node.js**: `node -v`, the release line, and whether that line is 22, 24, 26 or EOL

The Istio section needs read access to the cluster through `kubectl`. Without it those checks print `SKIP` and the rest continues.

## Unconfirmed and caveats

- Django4Shell is scored 8.8 in one place and 9.0 in another. Django's own advisory gives a policy level (high), not a number.
- No exploit code for `CVE-2026-124827` has been published. "Reproducible" is the reporter's and the press's assessment.
- The other bug fixes in Istio 1.30.9 (CNI chaining, multicluster and others) are not covered here. Read the release notes.
- The content of the 9 December Node.js release does not exist yet; this document needs updating after that date.
- Nothing here replaces an organisation's own patch decision. Check versions in the real environment.

## Sources

- Django: [Django security releases issued: 6.1.4, 6.0.11, and 5.2.20](https://www.djangoproject.com/weblog/2026/dec/02/security-releases/) (2026-12-02)
- Django4Shell analysis: [The Hacker News](https://thehackernews.com/2026/12/new-django4shell-vulnerability-enables.html) (2026-12-02), [SecurityOnline](https://securityonline.info/django4shell-cve-2026-124827-django-rce-explained/) (2026-12-02)
- Istio: [Announcing Istio 1.30.9](https://istio.io/latest/news/releases/1.30.x/announcing-1.30.9/), [ISTIO-SECURITY-2026-010](https://istio.io/latest/news/security/istio-security-2026-010/) (2026-12-02)
- Node.js: [Wednesday, December 9, 2026 Security Releases](https://nodejs.org/en/blog/vulnerability/december-2026-security-releases)
