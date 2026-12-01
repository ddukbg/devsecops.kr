# Gemini 4 Carbon이 푼 3D 하트비거 덮개 추측 — 14에서 8로, 그리고 검증 범위

[한국어](README.md) | [English](README_en.md)

2026년 11월 24일, 구글의 드로르 아이거(Dror Aiger), 고란 주지치(Goran Žužić), 일리노이대의 사리엘 하르-펠레드(Sariel Har-Peled)가 arXiv에 **「Hadwiger's Covering Conjecture in Three Dimensions」**(arXiv:2611.32334)를 올렸습니다. 3차원 볼록체는 자기보다 작은 사본 8개로 항상 덮을 수 있다는, 1957년부터 열려 있던 추측입니다. 기존 상한은 14였습니다.

논문은 AI 사용을 숨기지 않습니다. **AI Disclosure** 항목에 "구글의 실험 하네스가 Gemini 4 Carbon 위에서 최소한의 사람 개입으로 증명을 찾았고, 에이전트 하네스가 Lean 4 형식 검증을 작성했다"고 적었습니다. 세 저자는 수학 검증과 논문 서술을 맡았습니다.

보안 실무자에게 이 사건이 남기는 것은 정리 자체보다 **검증 경계**입니다. Lean 커널을 통과했다는 말은 "명세에 적힌 그 명제의 증명이 통과했다"는 뜻이고, 명세가 의도한 문제인지, 빌드가 재현되는지, 동료심사를 통과했는지는 별개입니다. 이 문서는 그 네 층을 나눠 정리했습니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| 사건 | 3차원 하트비거 덮개 추측 해결 주장. 임의의 볼록체 K ⊂ ℝ³ 는 λK + v₁ … λK + v₈ 로 덮인다 (λ ∈ (0,1)) |
| 저자 | Dror Aiger(Google), Sariel Har-Peled(University of Illinois), Goran Žužić(Google Research) |
| 공개 | arXiv:2611.32334 — v1 2026-11-24 10:20 UTC · v2 11-25 11:45 UTC · **v3 11-27 13:08 UTC(현재, 20쪽)** |
| AI | 증명 발견: Google 실험 하네스 on Gemini 4 Carbon, "minimal human steering". 형식화: 같은 모델의 에이전트 하네스 |
| 형식 검증 | Lean 4 v4.33.1 + Mathlib v4.33.1. v3 번들 **29개 .lean · 15,025줄**(주석 제외 13,422줄), sorry 0, 사용자 공리 0 |
| 상한 변화 | 34(1988) → 20(1998) → 16(1999) → **14(2023)** → **8(이번)** |
| 최적성 | 정육면체는 8개가 필요(작은 사본 하나가 꼭짓점 8개 중 최대 1개만 포함) → 8이 최소 |
| 범위 | **3차원 한정.** 4차원 이상은 여전히 미해결 |
| 상태 | **동료심사 전 프리프린트.** 독립 재빌드·독립 검증 기록은 2026-12-01 기준 확인되지 않음 |
| 점검 | [audit_lean_artifact.sh](audit_lean_artifact.sh) — AI가 만든 Lean 산출물의 버전 핀·sorry·사용자 공리·native_decide를 읽기 전용으로 확인 |

## 1. 무슨 일이 있었나

- v1은 2026-11-24, v2는 11-25, v3는 11-27에 올라왔습니다. v2는 21쪽이었고 v3는 20쪽으로 다시 쓴 판본입니다. v3에서 정리는 사본마다 다른 비율을 허용하는 형태에서 **하나의 λ**를 쓰는 형태로 정리됐고, 본문에서 "모든 보조정리를 처음부터 증명한다"는 문장은 빠졌습니다.
- 저자 중 주지치는 11-26 X에 "The 70-year-old 3D Hadwiger conjecture is solved! How many satellites do you need to see all of a convex 3D planet? Always at most 8!"이라고 올렸습니다(조회 4.2만, 좋아요 846, 2026-12-01 확인). 여기서 나온 "약 6쪽 증명"은 **증명 개요를 가리키는 표현**이고, 논문 자체는 v3 20쪽입니다.
- 1957년 하트비거의 추측은 d차원에서 2^d개면 충분하다는 것입니다. 3차원에서 목표는 8입니다. 1955년 레비가 평면(2차원)에서 4개로 충분함을, 1984년 라삭이 중심 대칭 3차원 볼록체에서 8개로 충분함을 보였습니다. 대칭이 없는 일반 볼록체가 남아 있었습니다.

## 2. 문제를 한 문장으로

> 어떤 볼록체든, 자기보다 작은 복사본 몇 개로 완전히 덮을 수 있을까?

- **볼록체**: 안이 꺼지지 않은 입체 도형. 공, 정육면체, 계란 모양이 모두 해당합니다.
- **작은 사본(호모텟)**: 도형을 한 점에서 같은 비율로 줄인 것. 돌리지 않고 옮기기만 합니다.
- **왜 8이 한계인가**: 작은 사본 하나는 정육면체의 꼭짓점 8개 중 최대 하나만 담을 수 있습니다(사본마다 비율이 달라도 같음). 그래서 7개로는 절대 덮이지 않고, 2/3로 줄인 사본 8개를 꼭짓점마다 놓으면 실제로 덮입니다. **8은 상한이자 하한**입니다.
- 참고: 평면에서는 4개(평행사변형만 4개 필요), 매끈한 곡면은 4개(d+1)면 충분합니다. 어려운 경우는 **모서리와 꼭짓점이 있는 도형**입니다.

## 3. 증명 구조: 2 + 6 = 8

논문은 볼티안스키(1960)의 **조명 형태**로 문제를 바꿉니다. 덮개 개수는 경계를 밝히는 광선 방향의 수와 같습니다.

1. 한 단위 방향 ξ로 비추면, 경계 중 **그림자 경계**(sh(K, ξ), 선분과 평행하지 않은 거의 모든 방향에서 단순 폐곡선)를 뺀 나머지는 **+ξ와 −ξ 두 방향**으로 전부 밝습니다. 평평한 면이나 뾰족한 꼭짓점에서도 성립합니다.
2. 남은 6개 방향으로 그림자 경계를 **여섯 조각**으로 나눕니다. Δ = ½(K − K)의 노름으로 잰 길이가 **2보다 짧은 호**는 작은 사본 하나에 들어가므로, 조각 하나를 방향 하나가 맡습니다.
3. 그래서 필요한 것은 하나입니다. **그림자 경계 전체 길이가 12보다 짧은 방향**이 존재하는가.
4. 증명: Δ를 존 위치에 놓으면 평균 폭이 3 미만(등호는 정육면체뿐)이고, 다면체의 그림자 경계 평균 길이가 4 × 평균 폭이므로 평균이 12 미만입니다. 바깥 다면체 근사와 코시 둘레 공식, 곡선 변동량의 하반연속성으로 그 방향을 실제 K에서 얻습니다. v3는 이 마지막 단계를 헬리 정리 대신 가장 긴 현과 컴팩트성 논법으로 처리합니다.

정육면체·평행육면체는 2/3 크기 사본 8개로 직접 덮여 예외 처리됩니다. 증명은 축소 비율 λ의 값을 일반적으로 계산하지 않습니다. 존재만 보입니다.

## 4. 형식 검증

arXiv 첨부 파일에 Lean 4 프로젝트가 통째로 들어 있습니다(`hadwiger_3d_lean.tar.gz`).

| 항목 | 값 |
| --- | --- |
| 툴체인 | `leanprover/lean4:v4.33.1`, Mathlib v4.33.1 고정(`lean-toolchain`, `lake-manifest.json`) |
| 규모 | v3: 29개 `.lean` · 15,025줄(주석 제외 13,422줄) / v2: 34개 · 13,725줄 |
| 미완성 표시 | 증명 파일에 `sorry` 없음. `Challenge.lean`(18줄 명세)의 `sorry`는 명세 자리표시용 |
| 공리 | Lean 표준 3개만: `propext`, `Classical.choice`, `Quot.sound`. 사용자 공리·`native_decide` 없음 |
| 명세 | `Challenge.lean` 18줄이 Theorem 1.1을 그대로 옮김(사용자 정의 없음, Mathlib의 `IsCompact`·`Convex`·`interior`만 사용) |
| 감사 | `ChallengeAudit.lean` — 비균일 비율·표기 변형과의 동등성, 그리고 **단위 정육면체가 7개로는 덮이지 않음**(`unitCube_not_covered_by_seven`) |
| 비교 | `leanprover/comparator` 설정(`config.json`), 정적 검사 `scripts/check_clean.py` |

2026-12-01 이 문서 작성자는 실제 번들(`hadwiger_3d_lean.tar.gz`)에 [audit_lean_artifact.sh](audit_lean_artifact.sh)를 돌려 위 수치를 텍스트 수준에서 확인했습니다. 결과는 `.lean` 30개(빌드 파일 `lakefile.lean` 포함) · 15,046줄 · `Challenge.lean` 18줄 · 증명 파일 `sorry` 0 · `axiom` 선언 0 · `native_decide` 0 · comparator 설정 있음입니다. **빌드는 하지 않았습니다**(이 환경에 Lean이 없습니다).

재현 절차(README에 적힌 그대로):

```bash
tar -xzf hadwiger_3d_lean.tar.gz && cd hadwiger_3d_lean
lake exe cache get && lake build Challenge ChallengeAudit Solution
python3 scripts/check_clean.py
lake env comparator config.json           # 선택
printf 'import Solution\n#print axioms hadwiger_covering_3d\n' | lake env lean --stdin
```

## 5. 검증이 보장하는 것과 보장하지 않는 것

**보장하는 것**

- 명세(`Challenge.lean`)에 적힌 명제에 대해, 커널이 받아들이는 증명이 존재합니다.
- 증명 파일에 `sorry`·사용자 공리·`native_decide`가 없습니다(정적 검사 스크립트 기준).
- 정육면체의 7개 불가 하한도 같은 번들에서 기계 검증됩니다.
- 빌드·재검증 절차가 공개되어 있어 누구나 다시 돌릴 수 있습니다.

**보장하지 않는 것**

- **명세가 의도한 문제인지.** 18줄 명세를 사람이 읽고 동의해야 합니다. 동등성 감사 파일도 같은 파이프라인이 만들었으므로, 검토자가 그 감사를 읽어야 합니다.
- **빌드 재현.** 2026-12-01 기준 공개된 독립 재빌드 기록은 없습니다. 이 문서 작성자도 빌드하지 않았습니다.
- **모델의 기여도.** 하네스 설계와 사람 개입의 비중은 증명 검사기로 알 수 없습니다. 세 저자가 "수학을 검증했다"고 적은 것이 사람 쪽 확인의 전부입니다.
- **동료심사.** v3는 프리프린트입니다. 기계 검증 통과는 수학계의 수용과 다릅니다.

## 6. AI 산출물 검증 체크리스트 (실무)

에이전트가 만든 Lean·코드·정책에 같은 순서를 씁니다.

1. **명세를 사람이 먼저 고정한다.** 모델이 쓴 명제·요구사항을 그대로 받으면, 검증은 "틀린 명제가 아님"만 증명합니다.
2. **모델과 툴체인 버전을 산출물에 묶는다.** `lean-toolchain`, `lake-manifest.json`, 검사 스크립트 해시까지 같이 보관합니다.
3. **금지 패턴을 CI에서 0으로 유지한다.** `sorry`·`axiom`·`native_decide`·`admit`을 정적 검사로 막고, 통과 기록을 빌드 로그로 남깁니다.
4. **"통과"를 명세 기준으로 읽는다.** 머지·배포 승인은 사람이 하고, 승인 근거에 "무엇에 대해 통과했는지"를 적습니다.

읽기 전용 점검:

```bash
bash audit_lean_artifact.sh --path ./hadwiger_3d_lean            # 요약
bash audit_lean_artifact.sh --path ./hadwiger_3d_lean --csv      # CSV
bash audit_lean_artifact.sh --tarball ./hadwiger_3d_lean.tar.gz  # 압축 파일
```

이 스크립트는 파일을 쓰지 않고, 네트워크를 쓰지 않고, 빌드도 하지 않습니다. 버전 핀·파일 수·줄 수·금지 패턴·명세 파일 크기를 세고, 다음에 실행할 재현 명령을 출력합니다.

## 7. 출처

- arXiv:2611.32334 (v1 2026-11-24, v2 11-25, v3 11-27) — <https://arxiv.org/abs/2611.32334>
- HTML 판본(v3) AI Disclosure·Theorem 1.1 — <https://arxiv.org/html/2611.32334v3>
- arXiv 첨부 README(번들 구성·빌드 절차) — <https://arxiv.org/src/2611.32334v3/anc/README.txt>
- Lean 4 번들 — <https://arxiv.org/src/2611.32334v3/anc/hadwiger_3d_lean.tar.gz>
- Google Research 게시 페이지 — <https://research.google/pubs/hadwigers-covering-conjecture-in-three-dimensions/>
- Goran Žužić X 게시물(2026-11-26) — <https://x.com/zuza777/status/2125948503922790814>
- 논문이 인용한 선행 결과: Levi 1955, Hadwiger 1957, Boltyanski 1960, Gohberg–Markus 1960, Lassak 1984/1988/1998, Papadoperakis 1999, Prymak 2023

## 8. 미확인·한계

- **동료심사 없음.** 2026-12-01 기준 프리프린트입니다.
- **독립 재빌드·독립 검증 없음.** 제3자가 Lean 번들을 빌드했다는 공개 기록을 찾지 못했습니다.
- **"약 6쪽"** 은 저자 X 게시물의 표현이고, 논문은 v3 20쪽입니다.
- **4차원 이상**은 이 논문의 범위가 아닙니다.
- 이 문서의 수치는 arXiv v3(2026-11-27)와 첨부 README를 기준으로 했습니다. 이후 판본에서 달라질 수 있습니다.
