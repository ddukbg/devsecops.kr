# orjson compact serializer heap buffer overflow — a `debug_assert!` that disappears in release builds (CVE-2026-120506 · as of 2026-12-23)

[한국어](README.md) | [English](README_en.md)

The default compact serializer of **orjson**, the fast Rust-backed JSON library for Python, has a **heap buffer overflow**. When `orjson.dumps()` closes nested arrays, the only capacity check before writing the closing `]` is a single `debug_assert!(writer.remaining_mut() > 8)` line — and **`debug_assert!` is compiled out in release builds**. The orjson wheels on PyPI are release builds, so the check is not there. As of 2026-12-23 14:03 KST there is **no upstream patch and PyPI's latest version is still 3.13.0**.

> In one line: **at rehearsal (debug build) the buffer is checked every time, but at the real show (release build) that line is gone.** Once nested arrays use up the reserved buffer, the closing `]` is written past the allocated heap buffer.

## At a glance

| Item | Detail |
| --- | --- |
| **Vulnerability** | `CVE-2026-120506` / `GHSA-x24x-6cph-g679` — "orjson: compact serializer can write past the output buffer when closing nested arrays" · CVSS 3.1 **9.8 Critical** (`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`) · CWE-122 · CWE-787 |
| **Target** | `orjson` (pip) — the default compact output of `orjson.dumps()`. `CompactFormatter::array_close` in 3.12.0 and 3.13.0; `Formatter::end_array` up to 3.11.9 |
| **Root cause** | The capacity check before the closing `]` is only `debug_assert!(writer.remaining_mut() > 8)`. Compiled out in release builds → `writer.put_u8(b']')` runs unchecked → write past the boundary → heap buffer overflow |
| **Affected versions** | `3.10.6 ~ 3.13.0` on all platforms · certain 3.8.x PyPI wheels: 3.8.4–3.8.9 macOS·manylinux, 3.8.4–3.8.6 musllinux, 3.8.4 and 3.8.6 Windows (those wheels have no capacity check at all) |
| **Patch** | **None** — PyPI latest `3.13.0` (uploaded 2026-10-07) as of 2026-12-23 14:03 KST; the orjson repository's last commit was 2026-10-07. Distro backports: Mageia 10 `3.10.18-2.1.mga10` (MGASA-2026-0735, 12-16) · openSUSE Tumbleweed `3.13.0-2.1` (openSUSE-SU-2026:12908-1, 12-21) |
| **Exploitation** | CISA SSVC v2.0.3 (2026-12-15): Exploitation **none** · Automatable yes · Technical Impact total · not in CISA KEV (2026-12-22 catalog, 1,863 entries) · EPSS 2.0% (81.8 percentile) |
| **Interim mitigations** | Limit nesting depth below 200 · input validation · migrate to stdlib `json` / `jiter` / `meteorjson` (Trail of Bits temporary fork, maintained through 2027-05-31) · least privilege and sandbox · **do not downgrade** |
| **Check script** | Read-only `check_orjson_exposure.sh` (`--self-test` **46/46**, `--json`, exit codes 0/1/2) |
| **Primary sources** | GitHub Advisory `GHSA-x24x-6cph-g679` (published 12-08, reviewed 12-22) · CVE-2026-120506 (CNA CERT/CC, 12-08) · Trail of Bits (12-10) · CERT/CC VU#691395 (12-08, revised 12-10) |

## 1. Why it happens (Root Cause)

From `src/serialize/writer/byteswriter.rs` L300–303 at commit `bd00937c5c46ab20eb5d7fe1cfc034b906c4578f` (3.13.0).

```rust
#[inline]
fn array_close(writer: &mut BytesWriter) {
    debug_assert!(writer.remaining_mut() > 8);
    writer.put_u8(b']');
}
```

| Step | What happens |
| --- | --- |
| **① Nested arrays consume the reserved space** | `reserve_array()` reserves only items × (item size + indent + 16) + 64 bytes. Serializing deeply nested arrays such as `[[[[…]]]]` in the default compact format lets the array contents consume the space left for closing brackets (`remaining_mut`). |
| **② The only check is `debug_assert!`** | Before writing the closing `]`, `array_close()` only runs `debug_assert!(writer.remaining_mut() > 8)`. Rust evaluates `debug_assert!` only in builds with `debug_assertions` enabled, and removes it entirely in release builds. |
| **③ Release builds have no check** | The PyPI orjson wheels are release builds. `writer.put_u8(b']')` runs unchecked and the closing `]` is written past the heap buffer boundary (CWE-122 heap-based buffer overflow). All of `3.10.6~3.13.0` share this; the affected 3.8.x wheels have no capacity check at all. |

- Up to 3.11.9 the code is `Formatter::end_array`; in 3.12.0 and 3.13.0 it is `CompactFormatter::array_close`. The same `debug_assert!` pattern appears in `array_open`, `map_close` and others in the same file.
- Trail of Bits says in its blog that it demonstrated arbitrary code execution in a demo app through the serialization issue. The same post also discloses a **separate deserialization cache-poisoning vulnerability** (forging an admin JWT through an `orjson.loads` key-cache hash collision). This document focuses on the `orjson.dumps()` compact-serializer out-of-bounds write (CVE-2026-120506).

## 2. Exposure and trigger conditions

| Version | Location | Note |
| --- | --- | --- |
| `3.10.6 ~ 3.11.9` | `Formatter::end_array` | all platforms |
| `3.12.0 ~ 3.13.0` | `CompactFormatter::array_close` | all platforms · includes latest 3.13.0 |
| `3.8.4 ~ 3.8.9` macOS·manylinux | no capacity check | certain 3.8.x PyPI wheels |
| `3.8.4 ~ 3.8.6` musllinux | no capacity check | certain 3.8.x PyPI wheels |
| `3.8.4`, `3.8.6` Windows | no capacity check | certain 3.8.x PyPI wheels |

- **Trigger**: a value serialized with `orjson.dumps()` must contain an array whose nesting depth an attacker can control. Typical exposure points are APIs that re-serialize user-supplied JSON for storage, responses or logging, webhook relays, event pipelines and cache serialization.
- **The default compact format is the target**: `orjson.dumps(obj)` with no options uses `CompactFormatter`.
- **NumPy float64 path**: CERT/CC VU#691395 also says `NumpyF64Array::write` under-reserves (it reserves only 8 bytes per element while the JSON text can need up to 24), so `OPT_SERIALIZE_NUMPY` can also cause an out-of-bounds write. That path also has no upstream patch as of 12-23.
- **Do not downgrade**: Trail of Bits lists the latest 3.13.0, the whole 3.12.x and 3.11.x series, and releases back at least to 3.10.6 (July 2024), and says older versions may also be affected — so downgrading is not a workaround.

## 3. Timeline (Trail of Bits disclosure + 2026-12-23 recheck)

| Date (2026) | Event |
| --- | --- |
| 07-25 | Trail of Bits discovers the issue in orjson's compact serializer |
| 08-06 | First disclosure email to the maintainer |
| 08-14 | orjson **3.12.0** released — code refactor only, no fix |
| 08-19 | OpenAI independently discovers it; contacts Rust Foundation and Python Software Foundation security staff for coordination |
| 08-26 | Maintainer replies once — does not confirm the issue or share a threat model |
| 09-08 | Seth Larson sets a November 17 deadline |
| 10-07 | orjson **3.13.0** released — still unfixed |
| 10-15 | OpenAI CNA assigns CVE-2026-111182, CVE-2026-111186, CVE-2026-111189 |
| 10-26 | CERT.org disclosure process begins |
| 11-02 | CERT/CC assigns CVE-2026-120505 and CVE-2026-120506; unable to reach the maintainer |
| 11-17 | Deadline expires (103 days) |
| 11-23 | OpenAI and Trail of Bits connect and begin collaborating |
| 12-08 | CVE-2026-120506 record (17:17 UTC) · CERT/CC VU#691395 · GHSA-x24x-6cph-g679 (18:33 UTC) published |
| 12-10 | Trail of Bits public analysis; 12-11 recommendation corrected (pydantic_core → jiter) |
| 12-16 | Mageia 10 `MGASA-2026-0735` python-orjson `3.10.18-2.1.mga10` |
| 12-21 | openSUSE Tumbleweed `openSUSE-SU-2026:12908-1` python-orjson `3.13.0-2.1` |
| 12-22 | GitHub Advisory Reviewed (00:23 UTC) |
| 12-23 | **PyPI latest 3.13.0 (uploaded 10-07) · no upstream patch** |

## 4. What is confirmed and what is not

### Confirmed (viewed directly on 2026-12-23 14:02–14:06 KST)

- GitHub Advisory `GHSA-x24x-6cph-g679` — published 2026-12-08 18:33 UTC, GitHub Reviewed 2026-12-22 00:23 UTC. CVSS 3.1 **9.8 Critical**, `>= 3.10.6, <= 3.13.0`, **Patched: None**. CWE-122. EPSS 0.02008 (81.8 percentile). Credits `gvangool`, `aveechry`, `Ninja3047`.
- CVE-2026-120506 (CNA CERT/CC) — published 2026-12-08 17:17 UTC, updated 12-15. States that the `debug_assert!` checks are compiled out in release builds and lists the 3.8.x wheel ranges. CWE-122, CWE-787. Credit: Alexis Challande (Trail of Bits) and OpenAI researchers.
- NVD — published 2026-12-08 18:18 UTC (status Awaiting Analysis), secondary CVSS 9.8. CISA Coordinator SSVC v2.0.3 (12-15 22:20 UTC): exploitation `none`, automatable `yes`, technicalImpact `total`.
- CISA KEV catalog 2026.12.22 (1,863 entries) has no orjson / CVE-2026-120506 entry.
- Trail of Bits, `Unpatched critical vulnerabilities in orjson` (2026-12-10) — about 3,000 packages depend directly and 17,000 indirectly; about 8 million downloads per day. Timeline and recommendations (migrate to stdlib `json`/`jiter`, temporary `meteorjson` fork maintained through 2027-05-31, do not downgrade).
- CERT/CC VU#691395 — released 2026-12-08, revised 2026-12-10 (v2). Vendor status `Unknown`; interim mitigations (input validation, nesting depth below 200, NumPy array validation, alternative libraries, least privilege and sandbox) and a mention of `meteorjson`.
- orjson source — `debug_assert!(writer.remaining_mut() > 8)` at `src/serialize/writer/byteswriter.rs` L300–303, commit `bd00937c5c46ab20eb5d7fe1cfc034b906c4578f` (3.13.0).
- PyPI JSON API (the `pypi.org` page hit a Client Challenge in the browser, so the official JSON API was used) — as of 2026-12-23 14:03 KST the latest is `3.13.0` (uploaded 2026-10-07 14:07:54 UTC), no 3.13.1 or 3.14.
- GitHub `ijl/orjson` Releases — latest is `3.13.0` (2026-10-07 14:08 UTC); last commit/push 2026-10-07.
- Distro backports — Mageia `MGASA-2026-0735` (12-16, `python-orjson 3.10.18-2.1.mga10`), openSUSE `openSUSE-SU-2026:12908-1` (12-21, `python-orjson 3.13.0-2.1`). The OSV records for Debian 13 and Ubuntu 26.10 list no fixed version.

### Not confirmed / caveats

- **No evidence of in-the-wild exploitation** (SSVC exploitation `none`, not in CISA KEV, as of 2026-12-23). No public weaponized exploit code was checked. The Trail of Bits blog embeds a demo-app exploit video.
- **No upstream patch schedule** — the maintainer did not respond to repeated contact, and as of 12-23 there is no new commit or release. The maintainer's position and plans are not public.
- **CVE numbering inconsistency** — CERT/CC VU#691395's text labels the compact-serializer issue `CVE-2026-120505` and the NumPy float64 issue `CVE-2026-120506`. However the CVE record (2026-12-08) and GHSA-x24x-6cph-g679 assign `CVE-2026-120506` to the compact serializer, and no `CVE-2026-120505` record exists in the CVE database (CVE_RECORD_DNE, checked 12-23). A GitHub advisory-database PR #12661 comment says "CVE-2026-120505 was folded into CVE-2026-120506". This document follows the **CVE record and GHSA: CVE-2026-120506 = compact serializer**.
- Some secondary blogs and summaries swap the descriptions of 120505 and 120506; cite the CVE record and the GHSA.

## 5. 3-minute check for practitioners

**① Check the installed orjson version**

```bash
python3 -c "import orjson; print(orjson.__version__)"
python3 -m pip show orjson | head -3
# 3.10.6 ~ 3.13.0 (or certain 3.8.4~3.8.9 wheels) = affected

# version installed inside a virtualenv such as .venv
find . -type d -name 'orjson-*.dist-info' | head
```

**② Find `orjson.dumps()` call sites — does user input reach them?**

```bash
grep -rn "orjson\.dumps(" --include="*.py" .
grep -rn "from orjson import" --include="*.py" .
grep -rn "OPT_SERIALIZE_NUMPY" --include="*.py" .
```

**③ Check pins and transitive dependents**

```bash
grep -rn "orjson" pyproject.toml requirements*.txt uv.lock poetry.lock 2>/dev/null

# uv
uv tree --frozen --invert --package orjson
# pip (inside a virtualenv)
python3 -m pip show orjson | grep "Required-by: "
```

**④ What to do now**

- **Limit nesting depth**: before `orjson.dumps()`, cap the nesting depth of input arrays/objects below 200 (CERT/CC) and validate input with a schema. Keep the depth limit even after moving to `json` / `jiter` / `meteorjson`.
- **Alternative libraries**: migrate to the standard `json` module or `jiter` if they fit your performance and API needs; if you cannot switch right away, use Trail of Bits' temporary fork **`meteorjson`** (same API as orjson 3.13, PyPI `meteorjson`, maintained through 2027-05-31). ToB also documents `[tool.uv] exclude-dependencies = ["orjson"]` and a `meteorjson[orjson]` compatibility shim for transitive dependencies.
- **NumPy**: if you use `OPT_SERIALIZE_NUMPY`, validate the size and values of the arrays.
- **Least privilege and sandbox**: reduce the privileges of the process running orjson and isolate it.
- **Do not downgrade**: all of 3.12.x and 3.11.x plus 3.10.6 and later are affected; certain 3.8.x wheels too. Trail of Bits says older versions may also be affected.
- **If you use a distro package**: Mageia 10 (`3.10.18-2.1.mga10`) and openSUSE Tumbleweed (`3.13.0-2.1`) shipped their own backports. Debian 13 and Ubuntu 26.10 have no fixed version in OSV as of 12-23. A distro version number below upstream 3.13.0 does not tell you whether the fix is included — check the distribution advisory.
- **When a patch lands**: watch releases on the orjson repository (https://github.com/ijl/orjson). As of 12-23 there is no new release.

## 6. Read-only check script

`check_orjson_exposure.sh` — **read-only** scan of a repository, virtualenv and manifests for orjson version pins and `orjson.dumps()` call sites (it never executes, sends or modifies anything).

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/97_orjson_debug_assert_cve_2026_120506/check_orjson_exposure.sh
bash check_orjson_exposure.sh --self-test                        # 46/46
bash check_orjson_exposure.sh --dir ./repo                       # scan repo, manifests, *.py
bash check_orjson_exposure.sh --dir ./repo --json
```

- Checks: `pyproject.toml`, `requirements*.txt`, `constraints*.txt`, `setup.cfg` pins (`==`, range, wildcard) · `uv.lock`, `poetry.lock`, `Pipfile.lock` versions · installed version from `orjson-*.dist-info` and `orjson/__init__.py` · current python3 environment (`importlib.metadata`) · files calling `orjson.dumps(` or `from orjson import dumps` · `OPT_SERIALIZE_NUMPY`.
- Verdict: `3.10.6 ~ 3.13.0` WARN · `3.8.4 ~ 3.8.9` WARN (certain wheels) · anything else INFO (above 3.13.0 is outside the affected list; below 3.10.6 carries the "do not downgrade" note).
- Exit codes: `0` no WARN / `1` WARN or FAIL / `2` usage or path error. `--json` returns `{"ok":…,"findings":…,"infos":…,"scanned":…,"items":[…]}`; `--quiet` hides INFO.

## 7. Sources

- GitHub Advisory, **GHSA-x24x-6cph-g679 — orjson: compact serializer can write past the output buffer when closing nested arrays** (published 2026-12-08, reviewed 2026-12-22) — https://github.com/advisories/GHSA-x24x-6cph-g679
- CVE Project, **CVE-2026-120506 — Out-of-bounds write vulnerability in orjson's compact serializer** (CNA CERT/CC, 2026-12-08) — https://www.cve.org/CVERecord?id=CVE-2026-120506
- NVD, **CVE-2026-120506** — https://nvd.nist.gov/vuln/detail/CVE-2026-120506
- OSV, **CVE-2026-120506 / PYSEC-2026-4406** — https://osv.dev/vulnerability/CVE-2026-120506
- Trail of Bits, **Unpatched critical vulnerabilities in orjson** (2026-12-10) — https://blog.trailofbits.com/2026/12/10/unpatched-critical-vulnerabilities-in-orjson
- CERT/CC, **Vulnerability Note VU#691395 — Heap-based buffer overflow in orjson can lead to out-of-bounds write** (2026-12-08, revised 2026-12-10) — https://kb.cert.org/vuls/id/691395
- orjson source — `src/serialize/writer/byteswriter.rs` L300–303 @ `bd00937c5c46ab20eb5d7fe1cfc034b906c4578f` — https://github.com/ijl/orjson/blob/bd00937c5c46ab20eb5d7fe1cfc034b906c4578f/src/serialize/writer/byteswriter.rs#L300-L303
- PyPI JSON API — https://pypi.org/pypi/orjson/json (queried 2026-12-23 14:03 KST)
- GitHub Releases — https://github.com/ijl/orjson/releases
- Mageia, **MGASA-2026-0735 — Updated python-orjson package fixes security vulnerabilities** (2026-12-16) — https://advisories.mageia.org/MGASA-2026-0735.html
- openSUSE, **openSUSE-SU-2026:12908-1 — python313-orjson-3.13.0-2.1 on GA media** (2026-12-21) — https://osv.dev/vulnerability/openSUSE-SU-2026:12908-1
- Trail of Bits, **meteorjson** — https://github.com/trailofbits/meteorjson · https://pypi.org/project/meteorjson
