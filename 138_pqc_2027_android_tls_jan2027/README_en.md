# Post 138 · PQC27 — P-256/Ed25519 cutoff moved 8 years earlier & Android 12+ post-quantum TLS (January 2027)

[한국어](README.md) | [English](README_en.md)

> **Published in the 10:00 KST slot on 2027-01-01** (Instagram shared 10:50 · Threads 3 posts 10:58–11:04) — Instagram: <https://www.instagram.com/p/DhoqdCtoxnZ/> (8-slide carousel, clips on 1/3/5) · Threads: [1/3](https://www.threads.com/@devsecops.kr/post/Dhorepvk2jh) → [2/3](https://www.threads.com/@devsecops.kr/post/DhorrRcnzMy) → [3/3](https://www.threads.com/@devsecops.kr/post/Dhorz1OH-lF) (`Cybersecurity` topic on all three) · GitHub commit `6aa8a62` → live-URL follow-up commit

> NIST CSRC 2026-12-30 · CISA/USG joint statement 2026-12-30 · Android Developers' Blog 2026-12-29 · The Hacker News 2026-12-31
> Compiled by @devsecops.kr · Post 138 · Primary sources checked 2027-01-01 KST
> The card news (Terminal Diff · code focus) is 8 slides in `slides/` (1080×1350) plus three 5-second silent clips (1, 3, 5). Quoted passages below are taken verbatim from browser-printed PDFs of the official pages.

## At a glance

- **NIST moved the schedule up by 8 years.** Elliptic curves under 384 bits (**including P-256 and Ed25519**) are **deprecated now**, **disallowed after 2027-12-31** for new signatures and new key establishment; after 2028-12-31 RSA and P-384 and larger are deprecated; after 2032-12-31 quantum-vulnerable public-key algorithms are planned to be generally disallowed.
- **It is guidance, not a blanket law.** Real obligations depend on laws, contracts and compliance frameworks. Verifying existing signatures and recomputing keys for already-protected information stays permitted (legacy use).
- **From January 2027, Google flips the default TLS 1.3 key-exchange order on Android 12+ to prefer `X25519MLKEM768`**, delivered through Google Play system updates (no OS upgrade).
- **Shortly after Chrome's 2027-03-15 transition**, Android plans to distrust public CA **ECDSA P-256 root and intermediate** certificates. **Leaf certificates remain accepted** (P-384 recommended).
- Check today: ① does the server negotiate `X25519MLKEM768` (`openssl s_client`) ② are ECDSA P-256 root/intermediate chains or hardcoded pins still in use ③ do legacy LBs, firewalls and bot/DoS appliances handle multi-packet ClientHello and larger QUIC Initial packets.
- Read-only script: [`check_pqc_readiness.sh`](check_pqc_readiness.sh) (built-in `--self-test`).

## 1. NIST revised schedule (NIST CSRC, 2026-12-30)

| When | Status (source wording) |
| --- | --- |
| **Now** | **Elliptic-curve cryptography on curves smaller than 384 bits, including P-256 and Ed25519, is deprecated** — migrate off now. Finite-field Diffie-Hellman and MQV with FIPS 186-type parameters are **disallowed** |
| **After 2027-12-31** | Those curves are **disallowed**, except for **verifying signatures and recomputing keys** for information that is already protected |
| **After 2028-12-31** | Other quantum-vulnerable public-key algorithms, such as **RSA** and elliptic curves **P-384 and larger**, are **deprecated** |
| **After 2032-12-31** | Quantum-vulnerable public-key algorithms are planned to be **generally disallowed** |

- Migration targets: **ML-KEM (FIPS 203)**, **ML-DSA (FIPS 204)**, **SLH-DSA (FIPS 205)**.
- NIST cites continued progress toward a cryptanalytically relevant quantum computer plus cryptanalytic advances recently disclosed by U.S. frontier SI labs; it remains confident in its PQC standards.
- These statuses and dates **supersede** the transition guidelines in SP 800-131A and NIST IR 8547.
- **8 years earlier**: the October 2026 transition report planned deprecation after 2030 and disallowance after 2035 (The Hacker News 2026-12-31).
- Per THN, P-384, P-521, Ed448 and RSA ≥ 2048 stay acceptable through 2028, are deprecated in 2029 and disallowed from 2033 for new signatures/key establishment. DSA signing is already disallowed.
- "The dates set what the agency approves under its guidelines, not a blanket legal deadline." (THN)

### Why now: five-agency follow-up statement (CISA, 2026-12-30)

ODNI, ONCD, NSA, CISA and NIST followed up their 2026-12-02 statement: mathematical discoveries by U.S. frontier SI labs revealed novel findings that pose a risk to some traditional public-key cryptography; the assessment has not changed, and accelerated PQC migration should be treated with more urgency and priority. (Cites Executive Order 14412, signed June 2026.)

**Mitigate immediately**
- DSA (Digital Signature Algorithm)
- Deprecated Diffie-Hellman groups (e.g. IKE groups 22, 23, 24)
- Elliptic Curve Pairing-based cryptography

**Accelerated transition**
- Prime-field elliptic curves other than P-384 or P-521 — e.g. EC DH P-256, ECDSA P-256, Ed25519

National security systems: CNSA 2.0 (CNSA 1.0 until feasible). Prioritise high-value assets, long-lived confidential data, trust-anchoring keys, internet-facing systems and slow-to-change deployments.

## 2. Android 12+ — what changes in January 2027 (Android Developers' Blog, 2026-12-29)

1. Roll out hybrid PQC key exchange **X25519MLKEM768** as the preferred TLS 1.3 key exchange on supported Android 12+ devices through January 2027; classical fallback order prefers P-384 ahead of X25519 and P-256.
2. Phase out trust in public CA **root and intermediate** certificates using ECDSA P-256 (leaf certificates remain accepted) shortly after Chrome's transition.
3. Add **private ML-DSA trust anchors** in early 2027 and a post-quantum trust store based on **Merkle Tree Certificates (MTCs)** later in the year.

### Conscrypt default key-exchange order
```
- X25519, P-256, P-384
+ X25519MLKEM768, P-384, X25519, P-256   (January 2027)
```
- Delivered through **Google Play system updates**.
- Surfaces: **Conscrypt-based** layers such as `HttpsURLConnection` or `OkHttp` in its default TLS configuration. `Chrome`, `WebView`, `Cronet` and `HttpEngine` already rolled out ML-KEM in 2024–2025.

### What to verify on servers and network gear
- Servers, CDNs, load balancers and TLS-terminating endpoints are **RFC 9846 (TLS 1.3)** compliant and correctly handle **multi-packet TLS ClientHello** messages (split across multiple TCP segments, and larger QUIC Initial packets).
- Firewalls (especially **bot protection and DoS protection**) correctly support the changing key-exchange groups and signature algorithms.
- Breakage: handshakes hang or fail where multi-packet ClientHello is not reassembled; changed TLS fingerprints can trip bot-protection rules.

### March 2027: distrusting public P-256 roots/intermediates
- Chrome's transition is **2027-03-15** (THN); Android plans to distrust public P-256 root and intermediate certificates shortly after.
- Certificate chains must not rely on **ECDSA P-256 public CA certificates (root or intermediate)** → move to **P-384 ECDSA or RSA chains**.
- If you choose P-384 and need older-device compatibility (e.g. Android 7.0), **also serve an RSA chain**.
- Avoid static certificate/root pinning that blocks CA rotation or future MTCs. **ECDSA P-256 leaf certificates remain accepted**, but migrate them to P-384 as well.

### Five recommended developer steps
1. Enroll a test device in the Google system services public beta and test TLS changes in January.
2. Work with backend/CDN owners to deploy **X25519MLKEM768** (both server and client support are needed).
3. Prefer **HttpEngine** or Android's default TLS configuration (e.g. OkHttp); avoid custom `SSLSocketFactory` / `X509TrustManager` overrides or other algorithm customisations.
4. Remove transitive **`OkHttp < 3.12`** (TLS 1.2 only) and other TLS 1.2-limited dependencies; keep embedded OkHttp/Cronet/Conscrypt updated or move to platform-managed alternatives; call Google Play services **`ProviderInstaller`** on Android 7–11 where applicable.
5. Audit certificate pinning and non-HTTP TLS: remove/update hardcoded pins (`<pin-set>`, OkHttp `CertificatePinner`, Cronet/HttpEngine public key pins), especially those using **P-256** in the chain, **before March 2027**. Apps bundling **BoringSSL/OpenSSL** or using raw TLS sockets get no platform updates — update and test independently.

## 3. Automatic vs manual

| Surface | Automatic? | Notes |
| --- | --- | --- |
| `HttpsURLConnection`, default `OkHttp`, `HttpEngine` | Yes (Android 12+) | Conscrypt layer — January 2027 Google Play system update |
| `Chrome`, `WebView`, `Cronet` | Already rolled out | ML-KEM default in 2024–2025 |
| Custom `SSLSocketFactory` / `X509TrustManager` | No | Update and test yourself |
| Bundled `BoringSSL` / `OpenSSL`, raw TLS sockets | No | No platform updates |
| `OkHttp < 3.12` (TLS 1.2 only) | No | Remove transitive deps, update |
| Hardcoded P-256 pins | No | Remove/update before March 2027 |
| Android 7–11 | Conditional | `ProviderInstaller` where updates are missing |

- P-256 is widely used in web certificate chains (public CA root/intermediate/leaf), passkeys (WebAuthn) and banking app TLS.
- Ed25519 is widely used for OpenSSH default keys and code/release/package signing.

## 4. Do this now (3 steps)

### ① Check whether your server negotiates X25519MLKEM768 (OpenSSL 3.5+)
```bash
echo | openssl s_client -connect <domain>:443 -servername <domain> -brief
```
- Look for the line `Negotiated TLS1.3 group: X25519MLKEM768`.
- If the connection hangs or fails, add `-groups X25519` to the same command to compare (checks whether a middlebox cannot handle the multi-packet ClientHello).
- Example observed on 2027-01-01 KST in this environment: `www.cloudflare.com` and `www.google.com` both returned `TLSv1.3` and `Negotiated TLS1.3 group: X25519MLKEM768`. Results vary by server/network and are not a guarantee.

### ② Certificate chain and hardcoded pins
- If the chain relies on an ECDSA P-256 root/intermediate CA → move to **P-384 ECDSA or RSA chains**. Add an RSA chain for Android 7.0 compatibility if needed.
- Remove/refresh pins that include P-256 before March 2027 (`<pin-set>`, OkHttp `CertificatePinner`, Cronet/HttpEngine public key pins).
- ECDSA P-256 **leaf** certificates remain accepted; P-384 is recommended.

### ③ Test legacy firewalls, LBs and bot/DoS appliances
- Multi-packet ClientHello (multiple TCP segments) and larger QUIC Initial packets must not be dropped.
- Bot-protection and DoS rules must not block the new key-exchange groups or signature algorithms.
- Test the January change early on an Android 12+ device enrolled in the Google system services public beta.

## 5. Script — `check_pqc_readiness.sh`

Read-only: it opens TLS connections to the hosts you pass and reads the negotiated group/chain; `--path` only greps a local Android repository for pins, custom TLS and OkHttp versions. It never writes to files.

```bash
bash check_pqc_readiness.sh --self-test                      # 39 built-in cases, no network
bash check_pqc_readiness.sh example.com www.example.org
bash check_pqc_readiness.sh --hosts-file hosts.txt --json
bash check_pqc_readiness.sh --path ./android-app example.com
```

- Options: `--hosts-file FILE`, `--path DIR`, `--json`, `--timeout N` (default 8s), `--no-chain`, `--self-test`, `-h/--help`.
- Exit codes: `0` no warnings · `1` warnings/failures · `2` usage or tool error.
- Verdicts: connect failure or TLS < 1.3 → FAIL; no `X25519MLKEM768` or a P-256 intermediate in the presented chain → WARN; P-256 leaf and other notes → INFO.
- `--path` scan: `<pin-set` / `CertificatePinner` (hardcoded pin), `X509TrustManager` / `SSLSocketFactory` (custom TLS), `BoringSSL`/`OpenSSL` dependency, `OkHttp < 3.12`, `ProviderInstaller` / `minSdk` notes.
- Limits: the server does not send its root certificate, so only the presented chain (leaf/intermediate) is checked; `--path` is a string-pattern scan with possible false positives/negatives. Confirm production decisions with your own policy and live traffic tests.

## 6. Unverified / caveats

- The names of the "U.S. frontier SI labs" and the content of the mathematical findings were not disclosed in either December statement, and no attack on a deployed system was documented. The card news says only "U.S. frontier SI labs".
- NIST's per-algorithm status page (JSON/CSV) was not downloaded item by item for this post.
- The Chrome 2027-03-15 date is per The Hacker News.
- "8 years" compares NIST's October 2026 report (deprecate after 2030, disallow after 2035) with the new 2027-12-31 disallowance, as stated by THN.
- The January 2027 Android 12+ rollout is Google's targeted plan; per-device/carrier arrival varies.
- Slide 6's "where P-256/Ed25519 live" reflects common public-standard/default usage, not a survey of specific services.
- The UK NCSC keeps its own dates (priority work completion goal 2031-01-01) and says the U.S. update "does not change the calculus on PQC migration" (THN).

## 7. Sources

| # | Source | Title / date | URL |
| --- | --- | --- | --- |
| A | Android Developers' Blog | Securing Android's network connections for the quantum era — 2026-12-29 | https://developer.android.com/blog/posts/securing-androids-network-connections-for-the-quantum-era |
| B | NIST CSRC | Accelerating Cryptographic Algorithm Transition Timelines — 2026-12-30 | https://csrc.nist.gov/News/2026/accelerating-cryptographic-algorithm-transition |
| C | CISA (ODNI·ONCD·NSA·CISA·NIST) | USG Follow-Up Joint Statement on Post Quantum Cryptography — 2026-12-30 | https://www.cisa.gov/news-events/news/usg-follow-joint-statement-post-quantum-cryptography |
| D | The Hacker News | Google Rolls Out Post-Quantum TLS Protection for Supported Android 12 and Newer Devices — 2026-12-31 | https://thehackernews.com/2026/12/google-rolls-out-post-quantum-tls.html |
| E | The Hacker News | NSA, CISA Urge Immediate Action on 3 Cryptographic Systems After AI Discoveries — 2026-12-31 | https://thehackernews.com/2026/12/nsa-cisa-urge-immediate-action-on-3.html |

### Key quotes

- NIST CSRC: "Now: elliptic-curve cryptography on curves smaller than 384 bits, including P-256 and Ed25519, is deprecated. … After December 31, 2027: those elliptic curves are disallowed, except for verifying signatures and recomputing keys for information that is already protected. … After December 31, 2028: other quantum-vulnerable public-key algorithms, such as RSA and elliptic-curve cryptography on P-384 and larger curves, are deprecated. … After December 31, 2032: quantum-vulnerable public-key algorithms are planned to be generally disallowed."
- CISA: "Cryptography based on Prime Field Elliptic Curves other than P-384 or P-521 (such as EC DH P-256, EC DSA P-256, or Ed25519)"
- Android Developers' Blog: "The default key exchange mechanism order in Conscrypt is planned to change from X25519, P-256, P-384 to X25519MLKEM768, P-384, X25519, P-256 in January 2027."
- Android Developers' Blog: "correctly handle multi-packet TLS ClientHello messages (split across multiple TCP segments, as well as larger QUIC Initial packets)"
- The Hacker News: "The cutoff comes eight years earlier than the plan the agency set on October 27." · "The dates set what the agency approves under its guidelines, not a blanket legal deadline."

## 8. Folder contents

- `README.md` (KR) · `README_en.md` (EN)
- `slides/` — `slide_01.png`–`slide_08.png` (1080×1350) + `slide_01.mp4`, `slide_03.mp4`, `slide_05.mp4` (5.0s, 30fps, 150 frames, H.264 High, yuv420p, silent, faststart)
- `check_pqc_readiness.sh` — read-only check script (`--self-test` 39/39, exit codes 0/1/2)
- `sources.md` — slide-by-slide fact mapping, primary sources, unverified items
- `caption.txt` (497 chars, 5 hashtags) · `threads.txt` (3 posts, 299/298/395 chars) · `bgm.txt` (2 manual BGM picks)
- Self-QA 94/100 (`qa/qa.md`); contact sheet, phone sheet and MP4 frame sheet are kept in the local asset folder (`downloads/post_138_pqc27_android_tls_20270101/qa/`)
