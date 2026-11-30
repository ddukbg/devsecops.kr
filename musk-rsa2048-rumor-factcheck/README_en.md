# RSA-2048 "cracked" rumor — fact check on Musk's seven words

[한국어](README.md) | [English](README_en.md)

On 29 November 2026, Elon Musk replied on X with seven words: `I've heard this from a few people`. The post he replied to claimed that a frontier AI lab had cracked RSA-2048. That single sentence set the security community alight for three days. This page separates **what is confirmed from what is not**, and leaves only the work that actually matters. Last checked 2026-12-01 (KST).

## Bottom line

| Question | Answer |
| --- | --- |
| Is there evidence RSA-2048 was broken? | **No.** No lab name, no paper, no factored primes have been published. |
| What is the public record? | **RSA-896 (270 digits).** On 2026-09-19, Anthropic's Stephen Weis factored it with Claude, which ported CADO-NFS to GPUs. The run took 10.07 days and about 30 GPU-years. |
| Does that mean RSA-2048 is next? | The author himself states the work **"does not impact the security of deployed RSA-2048 keys"**, and did not materially improve GNFS. |
| What number matters in practice? | **RSA-1024.** The same note says RSA-1024 keys "are vulnerable to many actors with data center-level fleets of GPUs". |
| What to do today | An **inventory**, not panic: ① SSH keys to Ed25519 ② find 1024-bit RSA certificates ③ map systems against NIST's 2030/2035 timeline. |

## Timeline (UTC)

| Time | Event | Nature |
| --- | --- | --- |
| 11-26 | AI engineer Franz Bruckhoff (`@franzbruckhoff`) posts that "there are rumors that one of the frontier labs cracked 2048-bit RSA", with 10 preparation steps (replace RSA SSH keys with Ed25519, prefer TLS 1.3 with ECDSA certificates, …) | Rumor starts |
| 11-28 | Same account posts again after a call: "There are still rumors…" | Re-ignited |
| 11-29 17:40 | **Musk replies: "I've heard this from a few people."** No lab, no evidence, no distinction between a theoretical result and a practical attack | Amplified |
| 11-30 | Germany's BSI tells Reuters its cryptography experts "are reviewing the matter intensively" and it will not assess further until that review completes. Bitkom's security head Felix Kuhlenkamp: a breakthrough could be demonstrated by solving a public RSA challenge, and no such proof has appeared, so "there is therefore no cause for panic" | First government reaction |

Around the same time, a panel title in the MIT CSAIL / ZKProof invitation-only Lattice Frontier workshop (11/16–17) changed from `Understanding the Anthropic results` to `Discussion` for the 11-17 12:00–12:30 slot (commit `fc671dd`, 11-29 15:33 UTC). That one line was later cited as proof of a cover-up, but **the edit came roughly four hours before the viral thread**, and no reason was published. Anthropic announced nothing. The 21-member Cryptography Incident Review Group (CIRG) is not an Anthropic group, and Anthropic engineer Weis said his link to it "should not be taken as any sort of announcement".

## The actual record — RSA-896

Values from Weis's research note (`saweis.net/posts/rsa-896`):

| Item | Value |
| --- | --- |
| Target | RSA-896 (270 digits), from the RSA Factoring Challenge |
| Published | 2026-09-19 |
| Fleet | up to **2,048 GPUs** (up to 256 preemptible nodes of 8×H100, on idle capacity) |
| Wall clock | **10.07 days** (870,124 s) |
| Compute | about **30 GPU-years** (177,929 GPU-hours) |
| Method | Claude ported CADO-NFS (GNFS) to GPUs and orchestrated the job |
| Author's assessment | Did not meaningfully improve GNFS runtime. **No impact on deployed RSA-2048 keys.** But **RSA-1024 keys are vulnerable to many actors with data-center GPU fleets.** |

RSA-2048 is a 617-digit number. GNFS cost grows steeply with digit count, so factoring 896 bits is not a trailer for 2048. The opposite direction matters: 1024-bit RSA (309 digits) has moved from "nation-state resources" into reach of "anyone who can rent a GPU fleet".

## What is affected, and what is not

| Target | Relation to RSA-2048 factoring | Why |
| --- | --- | --- |
| AES-256, SHA-256 | None | Symmetric cipher and hash — key length and collision problems, not factoring |
| Bitcoin signatures (ECDSA/Schnorr) | None | Elliptic-curve discrete log; different mathematics |
| TLS 1.3 sessions | Mostly none | Session keys are fresh per connection (forward secrecy); a stolen certificate key does not open past traffic |
| SSH | Depends on key type | RSA host/user keys are affected; Ed25519 is not |
| Code signing, software updates | Affected | RSA signature forgery possible; install-time verification (pinned hashes, second signature check) remains |
| Stored email, captured traffic | Affected | Old records wrapped with RSA session keys can be opened later (harvest now, decrypt later) |

## Three checks for today

1. **SSH keys** — find RSA keys and move to `ssh-ed25519` (item 1 on Bruckhoff's list).
   ```bash
   ssh-keygen -l -f ~/.ssh/id_rsa.pub        # if this works, you have an RSA key
   ssh-keygen -t ed25519 -C "me@host"
   ```
2. **Certificate key size** — look for 1024-bit RSA; that is the size to replace now.
   ```bash
   openssl s_client -connect HOST:443 -servername HOST </dev/null \
     | openssl x509 -noout -text | grep 'Public-Key'
   ```
3. **How long you will still use it** — NIST IR 8547 (final, 2026-10) deprecates RSA/ECDSA/EdDSA **after 2030** and disallows them **after 2035**; federal high-value systems must move key establishment by 2030 and signatures by 2031. Map internal systems onto that schedule.

### Audit script

Read-only. It creates, moves and deletes nothing.

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/musk-rsa2048-rumor-factcheck/check_rsa_inventory.sh
bash check_rsa_inventory.sh                    # SSH keys + local certificates
bash check_rsa_inventory.sh --hosts hosts.txt  # also remote TLS endpoints
bash check_rsa_inventory.sh --csv              # CSV output
```

`hosts.txt` takes one `example.com:443` per line. The script marks RSA of 1024 bits or less as `HIGH` and 2048 bits or less as `CHECK`. System CA bundles are skipped by default (`--all-certs` includes them); `--path DIR` adds search paths.

## Confirmed vs unknown

- **Confirmed**: Musk's reply text and timestamp (11-29 17:40 UTC), Bruckhoff's posts (11-26, 11-28), Weis's RSA-896 result and his own caveats, the MIT workshop commit history, the BSI and Bitkom statements, the NIST IR 8547 schedule.
- **Unknown**: where the rumor began, whom Musk heard it from, why the panel title changed, and the underlying claim that any specific lab broke RSA-2048.
- No AI lab, government agency or independent researcher has published a factored RSA-2048 key.

## Sources

- X: `@franzbruckhoff` (2026-11-26, 11-28), `@elonmusk` reply (2026-11-29 17:40 UTC)
- Stephen A. Weis, "RSA-896" — https://saweis.net/posts/rsa-896
- Reuters / CNA, "German cybersecurity agency examines claim RSA-2048 encryption was cracked" (2026-11-30)
- MIT CSAIL · ZKProof Lattice Frontier workshop site repository `zkpstandard/latticefrontier`, commit `fc671dd` (2026-11-29 15:33 UTC)
- NIST IR 8547, "Transition to Post-Quantum Cryptography Standards" (2026-10)
- Secondary coverage: India Today (11-30), NDTV Profit (11-30), IBTimes UK (11-30), hacked.com (11-29, updated 11-30)

> This is a summary of public sources. Patching, key rotation and operational decisions belong to your organization's security policy.
