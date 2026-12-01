# Gemini 4 Carbon and the 3D Hadwiger Conjecture — from 14 to 8, and what the check covers

[한국어](README.md) | [English](README_en.md)

On 24 November 2026, Dror Aiger (Google), Goran Žužić (Google Research) and Sariel Har-Peled (University of Illinois) posted **"Hadwiger's Covering Conjecture in Three Dimensions"** (arXiv:2611.32334). It claims that every three-dimensional convex body can be covered by eight smaller copies of itself, a conjecture open since 1957. The previous best upper bound was 14.

The paper does not hide the AI. Its **AI Disclosure** says an experimental harness at Google on top of Gemini 4 Carbon "discovered the proof with minimal human steering" from Aiger and Žužić, and that an agentic harness on the same model produced the Lean 4 formal verification. The three authors verified the mathematics and prepared the presentation.

For security engineers the lasting part is not the theorem but the **verification boundary**. Passing a Lean kernel means "a proof of the stated theorem checks". Whether the statement is the intended problem, whether the build reproduces, and whether the work was refereed are separate questions. This document separates those four layers.

## At a glance

| Item | Detail |
| --- | --- |
| Event | Claimed resolution of the 3D Hadwiger covering conjecture: any convex body K ⊂ ℝ³ lies in λK + v₁ … λK + v₈ (λ ∈ (0,1)) |
| Authors | Dror Aiger (Google), Sariel Har-Peled (University of Illinois), Goran Žužić (Google Research) |
| Posted | arXiv:2611.32334 — v1 2026-11-24 10:20 UTC · v2 11-25 11:45 UTC · **v3 11-27 13:08 UTC (current, 20 pages)** |
| AI | Proof found by a Google experimental harness on Gemini 4 Carbon, "minimal human steering". Formalization by an agentic harness on the same model |
| Formal check | Lean 4 v4.33.1 + Mathlib v4.33.1. v3 bundle: **29 `.lean` files, 15,025 lines** (13,422 non-comment), zero `sorry`, no custom axioms |
| Upper bound | 34 (1988) → 20 (1998) → 16 (1999) → **14 (2023)** → **8 (this paper)** |
| Optimality | A cube needs 8 (a smaller homothet holds at most one of its 8 vertices), so 8 cannot be lowered |
| Scope | **Three dimensions only.** Four and up remain open |
| Status | **Unrefereed preprint.** No independent rebuild or independent verification found as of 2026-12-01 |
| Check | [audit_lean_artifact.sh](audit_lean_artifact.sh) — read-only audit of an AI-produced Lean artifact: version pins, `sorry`, custom axioms, `native_decide` |

## 1. What happened

- v1 appeared on 2026-11-24, v2 on 11-25, v3 on 11-27. v2 ran 21 pages; v3 is a 20-page rewrite. In v3 the theorem uses a single λ instead of one factor per copy, and the text no longer claims every supporting statement is proved from scratch.
- On 11-26 Žužić posted on X: "The 70-year-old 3D Hadwiger conjecture is solved! How many satellites do you need to see all of a convex 3D planet? Always at most 8!" (42K views, 846 likes, checked 2026-12-01). The "~6-page proof" in that post refers to the proof overview; the paper itself is 20 pages in v3.
- Hadwiger conjectured in 1957 that 2^d copies suffice in dimension d. In 3D the target is 8. Levi proved 4 suffices in the plane (1955), and Lassak proved 8 suffices for centrally symmetric bodies in 3D (1984). General, asymmetric bodies were what remained.

## 2. The problem in one sentence

> Can any convex body be covered completely by some number of smaller copies of itself?

- **Convex body**: a solid with no dents or holes. A ball, a cube, an egg.
- **Smaller copy (homothet)**: the body shrunk by one factor about a point, moved but not turned.
- **Why 8 is the floor**: one smaller copy of a cube can contain at most one of its 8 vertices (even with different factors per copy). Seven can never cover it, and eight copies at 2/3 do. **8 is both the upper and the lower bound.**
- For scale: the plane needs 4 (and only a parallelogram needs all 4), and smooth bodies in 3D need only 4 (d+1). The hard cases are bodies with edges and vertices.

## 3. How the proof goes: 2 + 6 = 8

The paper switches to Boltyanski's (1960) **illumination** form: the covering number equals the number of directions that light the boundary.

1. Light with one unit direction ξ. Every boundary point outside the **shadow boundary** (sh(K, ξ), a simple closed curve for almost every direction) is lit by **+ξ or −ξ**. That holds at flat faces and sharp vertices too.
2. Six directions remain for the shadow boundary. Split it into **six arcs**. An arc whose length in the norm of Δ = ½(K − K) is **less than 2** fits inside one smaller copy, so one direction covers it.
3. What is left to prove: **a direction whose shadow boundary is shorter than 12**.
4. The proof puts Δ in John's position, where the mean width is below 3 (equality only for a cube). A polytope's average shadow boundary length is 4 × mean width, so the average is below 12. Outer polyhedral approximations, Cauchy's perimeter formula and lower semicontinuity of curve variation turn that average into one direction on K itself. v3 replaces the final Helly step with longest chords and a compactness argument.

Cubes and parallelepipeds are handled directly by eight translates of (2/3)K. The proof does not compute λ in general. It only shows one exists.

## 4. The formal verification

The arXiv ancillary files ship the whole Lean 4 project (`hadwiger_3d_lean.tar.gz`).

| Item | Value |
| --- | --- |
| Toolchain | `leanprover/lean4:v4.33.1`, Mathlib v4.33.1 pinned (`lean-toolchain`, `lake-manifest.json`) |
| Size | v3: 29 `.lean` files, 15,025 lines (13,422 non-comment) / v2: 34 files, 13,725 lines |
| Gaps | No `sorry` in proof files. The one in `Challenge.lean` (18-line statement) is the spec placeholder |
| Axioms | Only Lean's standard three: `propext`, `Classical.choice`, `Quot.sound`. No custom axioms, no `native_decide` |
| Statement | `Challenge.lean`, 18 lines, restating Theorem 1.1 with only Mathlib's `IsCompact`, `Convex`, `interior` (no custom definitions) |
| Audit | `ChallengeAudit.lean` — equivalence to non-uniform ratios and notation variants, plus **the unit cube cannot be covered by 7** (`unitCube_not_covered_by_seven`) |
| Comparison | `leanprover/comparator` config (`config.json`) and static check `scripts/check_clean.py` |

On 2026-12-01 the author of this document ran [audit_lean_artifact.sh](audit_lean_artifact.sh) against the actual bundle (`hadwiger_3d_lean.tar.gz`) and confirmed these figures at text level: 30 `.lean` files (including the build file `lakefile.lean`), 15,046 lines, an 18-line `Challenge.lean`, zero `sorry` in proof files, zero `axiom` declarations, zero `native_decide`, and a comparator config. **The bundle was not built** (no Lean in this environment).

Reproduce, as the README states:

```bash
tar -xzf hadwiger_3d_lean.tar.gz && cd hadwiger_3d_lean
lake exe cache get && lake build Challenge ChallengeAudit Solution
python3 scripts/check_clean.py
lake env comparator config.json           # optional
printf 'import Solution\n#print axioms hadwiger_covering_3d\n' | lake env lean --stdin
```

## 5. What the check covers, and what it does not

**Covered**

- For the statement in `Challenge.lean`, a proof the kernel accepts exists.
- No `sorry`, no custom axioms, no `native_decide` in proof files (per the static check script).
- The cube's 7-copy lower bound is machine-checked in the same bundle.
- The build and re-check procedure is public, so anyone can rerun it.

**Not covered**

- **Whether the statement is the intended problem.** A human has to read the 18 lines and agree. The equivalence audit was produced by the same pipeline, so a reviewer still has to read it.
- **Build reproduction.** No public independent rebuild exists as of 2026-12-01. The author of this document did not build it either.
- **How much the model did.** The split between harness design, model, and human steering cannot be read off a proof checker. The authors' own line that they "verified the mathematics" is the human check on record.
- **Peer review.** v3 is a preprint. Kernel acceptance is not the mathematical community's acceptance.

## 6. Checklist for AI-produced artifacts (practical)

The same order applies to agent-written Lean, code, or policy.

1. **Fix the specification first, by a human.** If you accept the model's statement as given, verification only proves "not the wrong statement".
2. **Pin the model and toolchain into the artifact.** Keep `lean-toolchain`, `lake-manifest.json`, and the hash of the check script alongside the code.
3. **Keep forbidden patterns at zero in CI.** Block `sorry`, `axiom`, `native_decide`, `admit` with a static check and keep the pass in the build log.
4. **Read "passed" against the specification.** A human approves the merge or deploy, and the approval record names what was verified.

Read-only audit:

```bash
bash audit_lean_artifact.sh --path ./hadwiger_3d_lean            # summary
bash audit_lean_artifact.sh --path ./hadwiger_3d_lean --csv      # CSV
bash audit_lean_artifact.sh --tarball ./hadwiger_3d_lean.tar.gz  # archive
```

The script writes nothing, uses no network, and does not build. It counts version pins, files, lines and forbidden patterns, reports the spec file size, and prints the reproduction commands.

## 7. Sources

- arXiv:2611.32334 (v1 2026-11-24, v2 11-25, v3 11-27) — <https://arxiv.org/abs/2611.32334>
- HTML (v3) AI Disclosure and Theorem 1.1 — <https://arxiv.org/html/2611.32334v3>
- arXiv ancillary README (bundle layout, build steps) — <https://arxiv.org/src/2611.32334v3/anc/README.txt>
- Lean 4 bundle — <https://arxiv.org/src/2611.32334v3/anc/hadwiger_3d_lean.tar.gz>
- Google Research publication page — <https://research.google/pubs/hadwigers-covering-conjecture-in-three-dimensions/>
- Goran Žužić on X (2026-11-26) — <https://x.com/zuza777/status/2125948503922790814>
- Prior results cited: Levi 1955, Hadwiger 1957, Boltyanski 1960, Gohberg–Markus 1960, Lassak 1984/1988/1998, Papadoperakis 1999, Prymak 2023

## 8. Open items

- **Not peer reviewed.** Preprint as of 2026-12-01.
- **No independent rebuild or verification.** We could not find a public record of a third party building the Lean bundle.
- **The "~6-page" figure** comes from the author's X post; the paper is 20 pages in v3.
- **Four dimensions and up** are outside this paper.
- Figures here follow arXiv v3 (2026-11-27) and the ancillary README. Later versions may differ.
