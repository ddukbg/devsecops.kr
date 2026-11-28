# Post-quantum key exchange in TLS — keep the certificate, switch `X25519MLKEM768`

[한국어](README.md) | [English](README_en.md)

"Quantum computers will break HTTPS" is only half true. **AES-256 is fine for now**; what breaks first is the **asymmetric key agreement (X25519, ECDH, RSA)** that establishes the session key at the start of a connection. That is why the first real step of PQC migration is not replacing certificates but **making the TLS 1.3 key exchange hybrid**. This document is the write-up of the reel "양자내성암호(PQC) 실무 가이드" (2026-11-29).

## At a glance

| Item | Detail |
| --- | --- |
| What changes | The TLS 1.3 **key exchange**, not how traffic is encrypted |
| Method | Classical `X25519` + post-quantum `ML-KEM-768`, i.e. `X25519MLKEM768` |
| Standards | **RFC 10024** (August 2026, Standards Track); ML-KEM is **NIST FIPS 203** |
| TLS codepoint | **4588 (`0x11EC`)**, `Recommended: Y` |
| Key share size | Client **1,216 B** (ML-KEM public key 1,184 + X25519 32) · Server **1,120 B** |
| Shared secret | 64 B (32 + 32) → HKDF → session keys |
| Certificate | **Unchanged** (RSA/ECDSA). Authentication stays classical |
| Symmetric cipher | Unchanged (AES-256, ChaCha20-Poly1305) |
| How to check | `openssl s_client … -brief` (OpenSSL **3.5+**) for `Negotiated TLS1.3 group: X25519MLKEM768` |

## 1. Why the key exchange comes first

- **Symmetric keys**: what actually encrypts traffic in TLS 1.3. Even against Grover's algorithm, AES-256 keeps roughly 128 bits of effective strength. Not the urgent item.
- **Asymmetric key agreement**: how TLS 1.3 agrees on the session key. ECDHE (X25519) and RSA fall to Shor's algorithm. This is the part that breaks first.
- **Harvest now, decrypt later**: an adversary records encrypted traffic today and decrypts it once a cryptographically relevant quantum computer exists. Recorded ciphertext cannot be recalled, so the work has to start now, not when the threat arrives.

Hybrid key exchange stays safe **as long as either component holds**: if ML-KEM is later broken X25519 still protects the session, and if X25519 falls to a quantum computer ML-KEM still does. That is why nearly every early deployment is hybrid.

## 2. What changes, what does not

```
ClientHello key_share
 ├─ ML-KEM-768 encapsulation key   1,184 B   (FIPS 203)
 └─ X25519 ephemeral share            32 B
        ↓ 32 B of shared secret each
 shared secret 64 B  →  HKDF  →  session keys (AES-256, …)
```

Unchanged:

- **Certificates and signatures**: the site still authenticates with RSA/ECDSA. Post-quantum certificates (ML-DSA) are experimental and not in browser default roots; Chrome is instead experimenting with Merkle Tree Certificates.
- **Symmetric crypto**: AES-256, ChaCha20-Poly1305 as before.
- **Protocol**: TLS 1.3 only. TLS 1.2 listeners are out of scope.

So this extends the confidentiality lifetime of the connection; it does not move authentication, stored data or credentials to PQC.

## 3. Checking your own domain

### 3-1. Terminal (OpenSSL 3.5+)

```bash
openssl version    # 3.5+ knows the X25519MLKEM768 group name

echo | openssl s_client -connect naver.com:443 -servername naver.com -brief
```

Actual output, 2026-11-29 (OpenSSL 3.5.7):

```
Connecting to 223.130.192.248
CONNECTION ESTABLISHED
Protocol version: TLSv1.3
Ciphersuite: TLS_AES_256_GCM_SHA384
Peer certificate: CN=www.naver.co.kr
Hash used: SHA256
Signature type: ecdsa_secp256r1_sha256
Verification: OK
Negotiated TLS1.3 group: X25519MLKEM768
DONE
```

How to read it:

| Output | Meaning |
| --- | --- |
| `Negotiated TLS1.3 group: X25519MLKEM768` | Hybrid negotiated — enabled |
| TLS 1.3 but no group line | TLS 1.3 with a **classical group (X25519)** — not enabled, not a vulnerability |
| `Protocol version: TLSv1.2` | Hybrid groups are TLS 1.3 only — not applicable |
| Handshake failure | Distinguish "unsupported" from "connection broken" (see pitfalls) |

**Note**: offering only the hybrid group (`-groups X25519MLKEM768`) makes a server that does not support it abort with `alert 40 (handshake_failure)`. That means "unknown group", and it looks identical to a middlebox dropping the oversized ClientHello. Judge by whether the **group line appears** on a default-group connection instead.

### 3-2. Browser

- **Chrome/Edge**: DevTools → `Security` (recent versions: `Privacy and security`) → the site origin → **Connection → Key exchange**. `X25519MLKEM768` means hybrid; `X25519` means classical. Chrome offers it by default since 131 (Nov 2024).
- **Firefox**: DevTools → Network → pick a request → Security tab → Key Exchange Group (`mlkem768x25519`).

The padlock and "TLS 1.3" tell you nothing about PQC. Only the **key exchange group name** does.

### 3-3. Measured on 2026-11-29 (same client, TLS termination point)

| Domain | Result |
| --- | --- |
| naver.com | `X25519MLKEM768` (hybrid) |
| kakao.com | `X25519MLKEM768` |
| google.com | `X25519MLKEM768` |
| cloudflare.com | `X25519MLKEM768` |
| github.com | Classical (`X25519`) |
| daum.net | Classical (`X25519`) |
| toss.im | TLS 1.2 (out of scope) |

Same client, same day, different answers. These are the results for the **TLS termination point**; CDN-to-origin hops, subdomains and API endpoints must be checked separately.

## 4. Turning it on

### NGINX (built against OpenSSL 3.5+)

```nginx
server {
    listen 443 ssl;
    http2 on;
    ssl_protocols TLSv1.2 TLSv1.3;
    # no ssl_ecdh_curve, or auto → OpenSSL 3.5's default group list,
    #   which puts X25519MLKEM768 in the first tuple
}
```

To state it explicitly, list the hybrid group **first** and keep classical groups:

```nginx
ssl_ecdh_curve X25519MLKEM768:X25519:prime256v1:secp384r1;
```

Verify:

```bash
nginx -V 2>&1 | grep -i openssl      # the library actually linked
openssl list -tls1_3 -tls-groups     # does it know the group name
nginx -t && systemctl reload nginx
```

On OpenSSL below 3.5 the unknown name makes OpenSSL reject the **whole list** and nginx refuses to start (`SSL_CTX_set1_curves_list(...) failed`). Always run `nginx -t` first.

### Cloud

| Service | Status |
| --- | --- |
| Cloudflare | `X25519MLKEM768` by default |
| CloudFront | Automatic for viewer connections, included in existing TLS policies since Sep 2025; origin side is separate |
| ALB / NLB | **Opt-in**: apply a PQ security policy to the listener (Nov 2025). Console-created HTTPS listeners and CLI/CloudFormation/CDK defaults differ, so check the actual policy |
| API Gateway | REST APIs with a PQ policy only; HTTP APIs are TLS 1.2 policies |

### Clients

Go 1.24+, OpenSSL 3.5+, Chrome/Edge 131+ and recent Firefox/Safari offer it by default. `curl` follows the OpenSSL it links against; `--curves X25519MLKEM768` forces the check.

## 5. Pitfalls

1. **An old pinned curve list**: `ssl_ecdh_curve X25519:prime256v1;` silently removes the hybrid group. No error, no log line. Check include files such as `/etc/letsencrypt/options-ssl-nginx.conf` too.
2. **The larger ClientHello**: the hybrid key share alone is 1,216 B, pushing the whole ClientHello to roughly 1.2–1.7 KB — beyond one TCP segment. Middleboxes, load balancers and TLS terminators that assume the ClientHello arrives in the first packet may drop or reset the connection. Intermittent failures have been reported with HAProxy in TCP mode routing on `req.ssl_sni` (about 10% for that reporter). Test with real clients before rollout and keep the failure rate in logs.
3. **TLS 1.2 listeners**: hybrid groups are TLS 1.3 only.
4. **"I enabled it, why does it not show?"**: behind a CDN the browser sees the edge, not the origin. Check redirects, subdomains and API hostnames separately.
5. **What the result covers**: PQ key exchange says nothing about certificates, signatures, stored data or credentials. "PQC enabled" here means **one hop: the key exchange**.

## 6. Check script

[`check_pqc_tls.sh`](check_pqc_tls.sh) — read-only. It takes a domain list, performs a TLS handshake with OpenSSL 3.5+ and reports the negotiated group. It never changes anything on the target.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/pqc-hybrid-tls-x25519mlkem768/check_pqc_tls.sh
bash check_pqc_tls.sh naver.com kakao.com github.com
bash check_pqc_tls.sh --file hosts.txt --csv > pqc_audit.csv
```

Sample output:

```
HOST                         TLS      GROUP              VERDICT
naver.com                    TLSv1.3  X25519MLKEM768     PQ
github.com                   TLSv1.3  -                  CLASSIC
toss.im                      TLSv1.2  -                  TLS12
nonexistent.invalid          -        -                  FAIL
```

`PQ` = hybrid negotiated, `CLASSIC` = TLS 1.3 with a classical group, `FAIL` = connection failed (distinct from "not enabled"). Below OpenSSL 3.5 the script stops with an explanation.

## 7. Sources

- [RFC 10024 — Post-Quantum Traditional (PQ/T) Hybrid Key Agreement Mechanisms for TLS 1.3](https://www.rfc-editor.org/rfc/rfc10024.html) (August 2026) — codepoint 4588, share sizes, shared secret layout
- [NIST FIPS 203 — ML-KEM](https://doi.org/10.6028/NIST.FIPS.203) (August 2024)
- RFC 9954 — Hybrid Key Exchange in TLS 1.3
- [Google Security Blog — A new path for Kyber on the web](https://security.googleblog.com/2024/09/a-new-path-for-kyber-on-web.html) (Chrome 131, `0x11EC`)
- NGINX `ssl_ecdh_curve` documentation, OpenSSL 3.5 release notes
- AWS: CloudFront PQC (2025-09-05), ELB PQ policies (2025-11-21), PQ readiness table
- Cloudflare PQC documentation, pq-check methodology (fragmented ClientHello and middleboxes)

Verified 2026-11-29. Measurements are for that client, that moment and that TLS termination point; server changes will change them.
