# NGINX HTTP/2 flow-control overflow `CVE-2026-123007` — and an exploit that re-plans while it runs (2026-12-16)

[한국어](README.md) | [English](README_en.md)

This note covers `CVE-2026-123007`, a heap buffer overflow in NGINX's `ngx_http_v2_module` caused by an HTTP/2 flow-control window that can exceed its allowed limit, together with the **dynamic weird machine programming** experiment OpenAI published on 2026-12-15. In OpenAI's test, a conventional exploit stalled on every run against a busy server, while an agentic exploit with `GPT-6 Cyber` in the loop reached code execution every time.

Companion write-up for card news No. 75 on Instagram. Comment `NGINXAI` and this document plus the check script are sent by DM.

## At a glance

| Item | Detail |
| --- | --- |
| Vulnerability | `CVE-2026-123007` — HTTP/2 flow-control window overflow leading to a heap buffer overflow (CWE-191, CWE-787). Worker segfault; RCE with worker privileges where ASLR is disabled or bypassed |
| Scores | CVSS v3.1 **8.1** (`AV:N/AC:H/PR:N/UI:N/S:U/C:H/I:H/A:H`), F5 CVSS v4.0 **9.2 Critical** |
| Affected (Open Source) | **1.9.5 – 1.30.6**, **1.31.0 – 1.31.8** |
| Affected (NGINX Plus and others) | Plus `37.1.0-37.2.0.1`, `37.0.0-37.0.7.1`, `R34-R36` · Instance Manager `2.19.0-2.24.1` · F5 WAF for NGINX `5.9.0-5.16.1` · Gateway Fabric `2.0.0-2.8.1` · Ingress Controller `2026-lts-r1~r10`, `5.0.0-5.7.1` |
| First fix | `1.31.9` / `1.30.7` (2026-11-18) |
| Target now | **`1.31.11` / `1.30.9`** (2026-12-09) — also fixes six further CVEs published that day |
| AI experiment | An exploit looped with GPT-6 Cyber reached RCE on **every run**, without being told the OS in advance |
| In the wild | **Not confirmed** — F5 on 2026-12-02: reports acknowledged, no technical evidence or telemetry. Not in CISA KEV |

## Why the score was AC:H

`CVE-2026-123007` is reachable remotely without authentication, but success depended on runtime state.

1. **Build and copy routine** — Rapid7's PoC relies on the x86-64 glibc EVEX/YMM `memcpy` implementation selected at runtime (`avx512f`, `avx512vl`). Other builds or copy routines can fault immediately.
2. **Heap layout follows traffic** — on a real server other clients keep allocating and freeing objects, so an exploit that works in a lab may fail against the same code on a busy host.
3. **A static script stops when its premise fails** — OpenAI's follow-up exploit used the live memory reader from the bug to locate its own objects, but on encountering an unexpected byte it decided continuing would crash the worker and stopped.

## What OpenAI changed

| | Static exploit | GPT-6 Cyber loop |
| --- | --- | --- |
| Authoring | finished before shipping | finished while running |
| Target knowledge | prior reverse engineering, assumptions | bytes from the live reader, checked against NGINX source |
| Unexpected state | stop | pick another object and continue |
| Result (loaded test server) | stopped on every run | **code execution on every run** |

- The model decides what to inspect, how to interpret the result, and what to do next while the exploit runs; it is given the NGINX source to connect the disclosed bytes to objects and code.
- Public reporting assumed AVX-512 support. OpenAI's tests showed information disclosure and RCE both with and without AVX-512, determined at runtime.
- These results are from **OpenAI's own controlled environment** (Rocky Linux under load). Third-party reproduction and real-world exploitation are separate questions.

## The backport trap — `nginx -v` is not enough

Debian, Ubuntu and RHEL backport fixes without bumping the upstream version. The banner can still read `1.18.0`, `1.22.1`, `1.24.0` or `1.26.3` while the package is patched.

| Distribution | Command | Package fixed for `CVE-2026-123007` |
| --- | --- | --- |
| Ubuntu 26.10 | `dpkg -l nginx` | `1.30.4-7ubuntu1.2` |
| Ubuntu 26.04 LTS | `dpkg -l nginx` | `1.28.3-2ubuntu1.13` |
| Ubuntu 24.04 LTS | `dpkg -l nginx` | `1.24.0-2ubuntu7.20` |
| Ubuntu 22.04 LTS | `dpkg -l nginx` | `1.18.0-6ubuntu14.23` |
| Ubuntu 20.04 / 18.04 / 16.04 | `dpkg -l nginx` | Ubuntu Pro ESM (`1.18.0-0ubuntu1.7+esm5` etc.) |
| Debian 13 trixie | `dpkg -l nginx` | `1.26.3-3+deb13u12` (security) |
| Debian 12 bookworm | `dpkg -l nginx` | `1.22.1-9+deb12u12` (security) |
| RHEL 10 | `rpm -q nginx` | `2:1.26.3-16.el10_3.3` (`RHSA-2026:100744`) |
| RHEL 8·9 | `rpm -q nginx` | per module stream in `RHSB-2026-019` |

> **Note**: the distribution versions above are fixed for `CVE-2026-123007`. The six CVEs published on 2026-12-09 (`CVE-2026-137663`, `141128`, `141132`, `141133`, `141135`, `141138`) are fixed in `1.31.11` / `1.30.9`; check each distribution's advisory for whether those were backported too.

## What to do now (read-only, three minutes)

```bash
# 1) the installed package, not the banner
dpkg -l nginx | grep ^ii
rpm -q nginx

# 2) is HTTP/2 enabled
nginx -T | grep -n "http2"

# 3) move to the target version and restart workers
#    1.31.11 (mainline) / 1.30.9 (stable)
sudo systemctl reload nginx
```

`check_nginx_http2_backport.sh` automates that judgement and is **read-only** — it installs and changes nothing.

```bash
bash check_nginx_http2_backport.sh              # check this host
bash check_nginx_http2_backport.sh --self-test  # exercise the decision logic
```

## Interim mitigation and its limits

- `http2 off;` (NGINX 1.25+) or removing the `http2` parameter from `listen`, then reload → HTTP/1.1 fallback. Blocks `CVE-2026-123007` and `CVE-2026-123633`.
- **Not covered**: the six CVEs from 2026-12-09 and other module bugs, plus performance and feature impact for clients that require HTTP/2.

## Practical constraints on real-world exploitation

- **About 128GB of traffic** — Rapid7 reports roughly 119GiB of plaintext (52GiB + 104GiB of `WINDOW_UPDATE` plus about 15GiB of request headers); with TLS and network overhead the wire traffic is about 128GB.
- **Bandwidth and time** — two minutes on 10Gbps, seventeen minutes on 1Gbps, and below roughly 300Mbps the transfer exceeds NGINX's default one-hour connection lifetime.
- **Proxies** — if a CDN or proxy terminates and re-encodes HTTP/2, the attacker-controlled frames are not reproduced.
- **Privilege scope** — execution is with the `nginx` **worker** privileges; master/root escalation has not been established.
- **Confirmed vs not** — confirmed: OpenAI's every-run result in its controlled environment, Rapid7's PoC against 1.31.8 (about 2.5 minutes), F5's statement that in-the-wild reports exist but are unsubstantiated. Not confirmed: independent third-party reproduction, real samples in the wild, CISA KEV listing.

## Related coverage

- E-Daily, "A hidden nginx web-server hole missed for 11 years, found by a Korean AI" (2026-11-19) — https://im.newspic.kr/vc3ARKj
  - [Notice] Newspic Partners affiliate link; clicking may earn a commission.

## Links

- OpenAI, "Dynamic Weird Machine Programming" (Dave Aitel, 2026-12-15) — https://openai.com/index/dynamic-weird-machine-programming/
- nginx.org security advisories — https://nginx.org/en/security_advisories.html
- F5 `K000163926` (2026-11-18, updated 12-02) — https://my.f5.com/manage/s/article/K000163926
- CVE record — https://www.cve.org/CVERecord?id=CVE-2026-123007
- Rapid7 analysis and PoC (Stephen Fewer, 2026-11-18, updated 12-13) — https://www.rapid7.com/blog/post/ve-cve-2026-123007-critical-nginx-http-2-integer-underflow-leads-to-rce-fixed/
- Ubuntu security tracker — https://ubuntu.com/security/CVE-2026-123007
- Debian security tracker — https://security-tracker.debian.org/tracker/CVE-2026-123007
- Red Hat `RHSB-2026-019` — https://access.redhat.com/security/vulnerabilities/RHSB-2026-019
- Red Hat `RHSA-2026:100744` — https://access.redhat.com/errata/RHSA-2026:100744

## Confirmed and unconfirmed

- Confirmed (checked directly on 2026-12-16 06:00 KST): version ranges in the nginx.org advisory; CVSS 3.1 8.1 / 4.0 9.2 and CWE-191·787 in the CVE record; the product and version tables plus the 12-02 statement in F5's advisory; Rapid7's traffic, bandwidth and AVX-512 conditions; the body and both figures of OpenAI's post; fixed packages from Ubuntu, Debian and Red Hat.
- Unconfirmed: independent reproduction of OpenAI's result, real-world exploitation, CISA KEV listing, and HTTP/2 exposure inside Korean telcos and clouds.
- Note: the CVE record credits Ikotas Labs for the finding "using GPT-6 Astra", while OpenAI's post says the vulnerability was discovered with Codex. The model used for the exploit-automation experiment is `GPT-6 Cyber`.
