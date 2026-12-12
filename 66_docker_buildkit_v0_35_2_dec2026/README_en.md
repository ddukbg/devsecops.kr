# Docker Engine 29.10.2 · BuildKit v0.35.2 — nine BuildKit CVEs, build cache poisoning and state-directory escape

Docker Engine **29.10.2** and BuildKit **v0.35.2** shipped on 2026-12-10. The engine's Security section bundles **nine BuildKit CVEs**, a Windows junction path escape (**CVE-2026-115540**) and **hybrid post-quantum TLS key exchange enabled by default in the Docker CLI**.

- Verified: **2026-12-13 06:05–06:30 KST** (moby release pages, GHSAs, CVE records and the CISA KEV catalogue consulted directly, cross-checked with secondary media)
- Written for the people who run **CI runners and shared build hosts** that build images with Docker.

## At a glance

| Item | Detail |
| --- | --- |
| Docker Engine | `docker-v29.10.2` · 2026-12-10 21:46 UTC · tag commit `d47b472` |
| BuildKit | `v0.35.2` · 2026-12-10 16:03 UTC · commit `44bd848` |
| Affected | **BuildKit v0.35.1 and earlier**, **Docker Engine 29.10.1 and earlier** (bundled BuildKit 0.35.1) |
| BuildKit CVEs | nine — two host-state writes, three cache-poisoning issues, four daemon crashes |
| Highest score | **CVE-2026-147368 8.5** (CVSS 4.0, CNA Docker Inc.) |
| Also fixed here | Windows junction `CVE-2026-115540`, `golang.org/x/net` `CVE-2026-97044`·`97047`, Go 1.27.5, gRPC 1.85.1, containerd 2.4.3, RootlessKit 3.4.0 |
| CLI default change | **hybrid post-quantum TLS key exchange on by default** (docker/cli#7581) |
| CISA KEV | not listed in the 2026-12-11 catalogue (1,826 entries); CISA ADP SSVC `Exploitation: none` |
| Public PoC / in-the-wild | none found in the sources read |

## Why the cache is the problem

BuildKit stores build results in its cache **keyed by commit hash**, and the next build on the same `buildkitd` reuses that cache. The key carries no repository identity.

1. **The commit a tag points to was taken from the server's word alone.** A malicious Git server could report a different commit than the tag resolves to; BuildKit checked out the tag's real contents but cached them **under the reported commit**. Later builds of that commit on the same instance, from any repository, reused the wrong contents. Signature verification also ran against the reported commit, so the verified commit and the checked-out commit could differ (`CVE-2026-147366`).
2. **A short ref could resolve to a stale ref from an earlier build**, because BuildKit shares a local Git repository across builds of the same remote (`CVE-2026-147365`).
3. **So the trust boundary is the daemon, not the repository.** When untrusted pull-request builds share a runner with trusted builds, the cache crosses between them. Provenance still records the expected commit while the output can be someone else's source.

The second problem is **escaping the state directory**: `buildkitd` is supposed to write only below `/var/lib/buildkit`, but a crafted local source transfer root entry could make it write outside, **with the daemon's privileges** (`CVE-2026-147368` 8.5, `CVE-2026-147367` 7.3).

## The nine — what breaks and how

All scores are **CVSS 4.0** with Docker Inc. as CNA. The GHSAs carry only High/Moderate/Low ratings; the numbers live in the CVE records.

| CVE | Score | Attacker position | What happens | Conditions / exceptions |
| --- | --- | --- | --- | --- |
| `CVE-2026-147368` | **8.5** | malicious client with BuildKit API access | invalid local source root entry writes outside the state directory with daemon privileges (CWE-59) | not reachable through regular clients such as `docker` or `buildctl`; rootless limits impact to files the daemon user can write |
| `CVE-2026-147367` | **7.3** | malicious client or crafted local build context | temporary file write lands outside the state directory | requires matching a **randomly generated temporary file name**, usually many attempts; client-side `--output` exports are unaffected |
| `CVE-2026-147366` | 6.7 | malicious Git server | tag metadata mismatch poisons the cache and misleads signature verification | needs a **prior** build from that server on the same instance |
| `CVE-2026-147365` | 5.6 | malicious repository (short ref) | ambiguous ref caches its contents under another repository's commit | needs an **earlier build** from that repository on the same instance |
| `CVE-2026-148832` | 1.8 | text appended to a signed tag | verification accepts unsigned text after the signature | checked-out source is unaffected; only **KeepGitDir builds that read the tag message with `git`** (release notes, labels) |
| `CVE-2026-147362` | 6.7 | external frontend | malformed source policy crashes `buildkitd` | **every build on that daemon** stops |
| `CVE-2026-147363` | 6.7 | external frontend | malformed protobuf map entries in an LLB definition or build result crash the daemon | same |
| `CVE-2026-147364` | 6.7 | **a build step** | malformed OpenTelemetry data through the tracing socket mounted in build containers crashes the daemon | same |
| `CVE-2026-147369` | 6.7 | external frontend | invalid LLB mount operation panics and terminates the daemon | same |

> The four crashes take down **every build running on that daemon**, not just the attacker's. On a shared runner that accepts untrusted pull requests, that is an availability problem. Note that 147364 is triggered by a **build step**, not by a frontend.

## Exceptions — who is not affected

- `CVE-2026-147368` needs **a malicious client that can reach the BuildKit API**. Regular `docker`/`buildctl` users cannot trigger it even when the local context contains untrusted files.
- `CVE-2026-147367` has nothing to do with **client-side directory exports** (`docker buildx build --output`).
- **Rootless** mode limits outside writes to files writable by the daemon user. That does not remove the risk, but it does not hand over the host root either.
- The crashes mostly need an **external (third-party) frontend**. Ordinary Dockerfile builds are not affected — but builds using `# syntax=` with a third-party frontend image are exposed to whatever that image does.

## What else came in the same release

| Item | Detail |
| --- | --- |
| Windows junction `CVE-2026-115540` | `moby/sys/symlink` **v0.3.1** fixes a Windows path escape in `FollowSymlinkInScope` when directory junctions are not resolved. `docker/cli#7599` in the same release also restores junction handling for build contexts |
| CLI PQC default | `docker/cli#7581` applies Go 1.26 compatibility defaults, so **X25519MLKEM768, SecP256r1MLKEM768 and SecP384r1MLKEM1024** hybrid groups are offered by default on CLI connections. No certificate change; negotiated only when the peer supports it |
| `golang.org/x/net` v0.64.0 | `CVE-2026-97044` (CPU exhaustion converting Unicode host names to ASCII) and `CVE-2026-97047` (CPU exhaustion on HTTP/2 trailers) |
| Others | Go **1.27.5**, `x/crypto` 0.60.0, gRPC **1.85.1** (resource leak rejecting RPCs through a server-side tap handler), containerd **2.4.3**, RootlessKit **3.4.0** |

## Three-minute check

```bash
docker version --format 'server={{.Server.Version}}'
docker buildx inspect --bootstrap | grep -i 'buildkit version'
buildkitd --version
ss -lntp | grep -E ':(1234|1235)\b'
```

- Below **29.10.2** or **v0.35.2** means you are in scope.
- 29.10.0 (11-16) shipped BuildKit 0.35.0 and 29.10.1 (11-24) shipped 0.35.1, so upgrading the engine upgrades the bundled BuildKit.
- A standalone `buildkitd` (for example a `buildx` remote driver) must be upgraded **separately** to v0.35.2.
- Distribution `docker.io` packages lag on backports — check the actual candidate with `apt policy docker.io docker-ce`.

## After upgrading

1. Move to **engine 29.10.2 / BuildKit v0.35.2**. Start with CI runners and shared build hosts.
2. **Shrink BuildKit API exposure.** If `buildkitd` listens on `tcp://0.0.0.0:1234`, put it behind TLS/mTLS and a private network. The GHSA workaround says the same thing: do not give untrusted clients access to the API.
3. **Clear the cache.** 147365 and 147366 can survive in cached results even after patching. On a runner you suspect, run `docker buildx prune -a` or `buildctl prune --all`, then rebuild trusted images.
4. **Pin external frontends.** Builds that use `# syntax=docker/dockerfile:1.x` should pin by **digest**, not tag.

## Check script

`check_docker_buildkit_2026_12.sh` is read-only.

```bash
bash check_docker_buildkit_2026_12.sh             # human-readable
bash check_docker_buildkit_2026_12.sh --json      # {"need_action":..,"unknown":..,"output":".."}
bash check_docker_buildkit_2026_12.sh --self-test # 10/10 version comparisons
```

It looks at the docker CLI and daemon version, the BuildKit version behind each buildx builder, standalone `buildkitd`/`buildctl`, whether tcp 1234/1235 is listening or `--addr tcp://` is in use, rootless mode, and the distribution package path. Exit codes: `0` not in scope, `1` action needed, `2` undetermined.

## What we could not confirm

- **Public PoC or exploit code**: none found; the advisories do not mention one.
- **In-the-wild exploitation**: absent from the 2026-12-11 KEV catalogue, and the secondary media read reported none. This is **"no reported exploitation found"**, not proof that none exists.
- **Distribution backport dates** for Debian, Ubuntu and RHEL `docker.io`/`docker-ce` were not checked.
- **How hard 147367's temporary file name is to guess**: the advisory says "usually many attempts" without a success rate.
- **The exact blast radius of 147368**: the advisory does not say whether every daemon-writable path is reachable.

## Sources

- Docker Engine 29.10.2: <https://github.com/moby/moby/releases/tag/docker-v29.10.2>
- Engine release notes (29.10.2 / 29.10.1): <https://docs.docker.com/engine/release-notes/29/>
- BuildKit v0.35.2: <https://github.com/moby/buildkit/releases/tag/v0.35.2>
- GHSAs: `GHSA-vwjg-v86h-w7hx` (147368) · `GHSA-43mw-2ggh-m759` (147367) · `GHSA-9524-c648-7r6j` (147366) · `GHSA-2mhm-hpgm-wp93` (147365) · `GHSA-q3w6-f9jc-6rqw` (148832) · `GHSA-5xgc-gv33-27m7` (147362) · `GHSA-jhrp-65gh-wmqg` (147363) · `GHSA-8xhm-pfx2-vgm2` (147364) · `GHSA-629v-58qm-3gw6` (147369) · `GHSA-336h-j2jj-g2qg` (115540)
- CVE records (CVSS 4.0): <https://www.cve.org/CVERecord?id=CVE-2026-147368> and the other eight
- CISA KEV catalogue 2026.12.11: <https://www.cisa.gov/known-exploited-vulnerabilities-catalog>
- CLI PQC: <https://github.com/docker/cli/pull/7581> · Windows junction: <https://github.com/moby/moby/pull/54427>
- Secondary: wakewill.blog (2026-12-12), s-edv.com (2026-12-12), newsinformatique.com (2026-12-11)
