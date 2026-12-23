# orjson 컴팩트 직렬화기 힙 버퍼 오버플로 — debug_assert!가 릴리즈 빌드에서 사라진다 (CVE-2026-120506 · 2026-12-23 기준)

[한국어](README.md) | [English](README_en.md)

파이썬 JSON 라이브러리 **orjson**(Rust로 작성된 고속 직렬화기)의 기본 컴팩트 직렬화기에서 **힙 버퍼 오버플로**가 확인됐습니다. `orjson.dumps()`가 중첩 배열을 닫을 때, 닫는 대괄호 `]`를 쓰기 전에 버퍼 용량을 확인하는 코드가 `debug_assert!(writer.remaining_mut() > 8)` 한 줄뿐이었고 이 검사는 **릴리즈 빌드에서 컴파일 아웃**됩니다. PyPI에 올라온 orjson 휠은 릴리즈 빌드라 검사가 없습니다. 2026-12-23 14:03 KST 기준 **업스트림 패치는 없고 PyPI 최신 버전은 여전히 3.13.0**입니다.

> 핵심 한 줄: **리허설(디버그 빌드)에선 버퍼가 남았는지 매번 확인하지만, 본 공연(릴리즈 빌드)에선 그 확인 줄이 통째로 빠집니다.** 중첩 배열이 버퍼를 먼저 채우면 닫는 `]`가 할당된 힙 버퍼 경계를 넘어 기록됩니다.

## 한눈에

| 항목 | 내용 |
| --- | --- |
| **취약점** | `CVE-2026-120506` / `GHSA-x24x-6cph-g679` — "orjson: compact serializer can write past the output buffer when closing nested arrays" · CVSS 3.1 **9.8 Critical** (`AV:N/AC:L/PR:N/UI:N/S:U/C:H/I:H/A:H`) · CWE-122 · CWE-787 |
| **대상** | `orjson` (pip) — `orjson.dumps()` 기본 컴팩트 포맷. 3.12.0·3.13.0은 `CompactFormatter::array_close`, 3.11.9 이하는 `Formatter::end_array` |
| **원인** | 닫는 `]` 앞 용량 검사가 `debug_assert!(writer.remaining_mut() > 8)` 한 줄. 릴리즈 빌드에서 컴파일 아웃 → 검사 없이 `writer.put_u8(b']')` 실행 → 경계 밖 기록 → 힙 버퍼 오버플로 |
| **영향 버전** | `3.10.6 ~ 3.13.0` 전 플랫폼 · 3.8.x 일부 PyPI 휠: 3.8.4~3.8.9 macOS·manylinux, 3.8.4~3.8.6 musllinux, 3.8.4·3.8.6 Windows (이 휠들은 용량 검사 자체가 없음) |
| **패치** | **없음** — 2026-12-23 14:03 KST PyPI 최신 `3.13.0`(2026-10-07 업로드), orjson 저장소 마지막 커밋 2026-10-07. 배포판 자체 패치: Mageia 10 `3.10.18-2.1.mga10`(MGASA-2026-0735, 12-16) · openSUSE Tumbleweed `3.13.0-2.1`(openSUSE-SU-2026:12908-1, 12-21) |
| **악용 상태** | CISA SSVC v2.0.3(2026-12-15): Exploitation **none** · Automatable yes · Technical Impact total · CISA KEV 미등재(2026-12-22 카탈로그 1,863건) · EPSS 2.0%(81.8 percentile) |
| **임시 완화** | 중첩 깊이 200 미만 제한 · 입력 검증 · 표준 `json` / `jiter` / `meteorjson`(Trail of Bits 임시 포크, 2027-05-31까지) 전환 · 최소 권한·샌드박스 · **다운그레이드 금지** |
| **점검 스크립트** | 읽기 전용 `check_orjson_exposure.sh` (`--self-test` **46/46**, `--json`, 종료 코드 0/1/2) |
| **원문** | GitHub Advisory `GHSA-x24x-6cph-g679` (12-08 게시, 12-22 Reviewed) · CVE-2026-120506 (CNA CERT/CC, 12-08) · Trail of Bits(12-10) · CERT/CC VU#691395 (12-08, 12-10 수정) |

## 1. 왜 생기나 (Root Cause)

3.13.0 커밋 `bd00937c5c46ab20eb5d7fe1cfc034b906c4578f`의 `src/serialize/writer/byteswriter.rs` L300–303입니다.

```rust
#[inline]
fn array_close(writer: &mut BytesWriter) {
    debug_assert!(writer.remaining_mut() > 8);
    writer.put_u8(b']');
}
```

| 단계 | 무슨 일이 일어나는가 |
| --- | --- |
| **① 중첩 배열이 예약 공간을 다 쓴다** | `reserve_array()`는 항목 수 × (항목 크기 + indent + 16) + 64바이트만 예약합니다. `[[[[…]]]]`처럼 깊게 중첩된 배열을 `orjson.dumps()` 기본 컴팩트 포맷으로 직렬화하면, 배열 내용이 닫는 괄호 몫으로 남겨 둔 버퍼 공간(`remaining_mut`)까지 소비합니다. |
| **② 검사가 `debug_assert!` 뿐이다** | `array_close()`가 닫는 `]`를 쓰기 전에 하는 검사는 `debug_assert!(writer.remaining_mut() > 8)` 한 줄입니다. Rust의 `debug_assert!`는 `debug_assertions`가 켜진 빌드에서만 평가되고, 릴리즈 빌드에서는 컴파일 단계에서 완전히 제거됩니다. |
| **③ 릴리즈 빌드엔 검사가 없다** | PyPI orjson 휠은 릴리즈 빌드입니다. 검사 없이 `writer.put_u8(b']')`가 실행되어 닫는 `]`가 할당된 힙 버퍼 경계를 넘어 기록됩니다(CWE-122 힙 버퍼 오버플로). `3.10.6~3.13.0` 모두 같은 구조이고, 영향받는 3.8.x 휠은 용량 검사 코드 자체가 없습니다. |

- 3.11.9 이하는 `Formatter::end_array`, 3.12.0·3.13.0은 `CompactFormatter::array_close`가 해당 코드입니다. 같은 `byteswriter.rs`의 `array_open`·`map_close` 등에도 같은 `debug_assert!` 패턴이 있습니다.
- Trail of Bits는 블로그에서 “직렬화 취약점으로 데모 앱에서 임의 코드 실행을 시연했다”고 밝혔습니다. 같은 글에는 **별개의 역직렬화 캐시 포이즈닝 취약점**(`orjson.loads`의 키 캐시 해시 충돌로 JWT `admin` 권한을 위조하는 예시)도 함께 공개했습니다. 이 문서는 `orjson.dumps()` 컴팩트 직렬화기 OOB(CVE-2026-120506)에 집중합니다.

## 2. 영향 범위와 발동 조건

| 버전 | 위치 | 비고 |
| --- | --- | --- |
| `3.10.6 ~ 3.11.9` | `Formatter::end_array` | 전 플랫폼 |
| `3.12.0 ~ 3.13.0` | `CompactFormatter::array_close` | 전 플랫폼 · 최신 3.13.0 포함 |
| `3.8.4 ~ 3.8.9` macOS·manylinux | 용량 검사 없음 | 3.8.x PyPI 휠 일부 |
| `3.8.4 ~ 3.8.6` musllinux | 용량 검사 없음 | 3.8.x PyPI 휠 일부 |
| `3.8.4`, `3.8.6` Windows | 용량 검사 없음 | 3.8.x PyPI 휠 일부 |

- **발동 조건**: `orjson.dumps()`로 직렬화되는 값 안에 공격자가 중첩 깊이를 조절할 수 있는 배열이 들어가야 합니다. 사용자가 보낸 JSON을 그대로 다시 직렬화해 저장·응답·로깅하는 API, 웹훅 릴레이, 이벤트 파이프라인, 캐시 직렬화가 대표적인 노출 지점입니다.
- **기본 컴팩트 포맷이 대상**: 옵션을 주지 않은 `orjson.dumps(obj)`가 `CompactFormatter`를 씁니다.
- **NumPy float64 경로**: CERT/CC VU#691395는 `NumpyF64Array::write`의 과소 예약(요소당 8바이트만 예약하지만 JSON 표기는 최대 24바이트)으로 `OPT_SERIALIZE_NUMPY`에서도 같은 종류의 OOB가 난다고 적었습니다. 이 경로 역시 12-23 기준 업스트림 패치가 없습니다.
- **다운그레이드 금지**: Trail of Bits는 “영향 버전에는 최신 3.13.0, 3.12.x·3.11.x 전체, 최소 3.10.6(2024년 7월)과 그 이전 버전도 영향 가능하므로 다운그레이드를 우회책으로 쓰지 말라”고 적었습니다.

## 3. 타임라인 (Trail of Bits 공개 + 2026-12-23 재확인)

| 날짜 (2026) | 사건 |
| --- | --- |
| 07-25 | Trail of Bits, orjson 컴팩트 직렬화기에서 취약점 발견 |
| 08-06 | 유지보수자에게 첫 제보 이메일 |
| 08-14 | orjson **3.12.0** 공개 — 코드 리팩터만, 미수정 |
| 08-19 | OpenAI도 독립 발견. Rust Foundation·Python Software Foundation 보안 담당에 조율 요청 |
| 08-26 | 유지보수자 1회 답장 — 취약점 확인·위협 모델 공유 없음 |
| 09-08 | Seth Larson, 11-17 데드라인 통보 |
| 10-07 | orjson **3.13.0** 공개 — 미수정 |
| 10-15 | OpenAI CNA가 CVE-2026-111182·111186·111189 부여 |
| 10-26 | CERT.org 공개 절차 시작 |
| 11-02 | CERT/CC가 CVE-2026-120505·CVE-2026-120506 발급. 유지보수자에게 연락 불가 |
| 11-17 | 데드라인 만료(103일) |
| 11-23 | OpenAI·Trail of Bits 협업 시작 |
| 12-08 | CVE-2026-120506 레코드(17:17 UTC) · CERT/CC VU#691395 · GHSA-x24x-6cph-g679(18:33 UTC) 공개 |
| 12-10 | Trail of Bits 공개 분석. 12-11 권고 정정(pydantic_core → jiter) |
| 12-16 | Mageia 10 `MGASA-2026-0735` python-orjson `3.10.18-2.1.mga10` |
| 12-21 | openSUSE Tumbleweed `openSUSE-SU-2026:12908-1` python-orjson `3.13.0-2.1` |
| 12-22 | GitHub Advisory Reviewed(00:23 UTC) |
| 12-23 | **PyPI 최신 3.13.0(10-07 업로드) · 업스트림 패치 없음** |

## 4. 확인된 것과 확인되지 않은 것

### 확인됨 (2026-12-23 14:02~14:06 KST 직접 열람)

- GitHub Advisory `GHSA-x24x-6cph-g679` — 2026-12-08 18:33 UTC 게시, 2026-12-22 00:23 UTC GitHub Reviewed. CVSS 3.1 **9.8 Critical**, `>= 3.10.6, <= 3.13.0`, **Patched: None**. CWE-122. EPSS 0.02008(81.8 percentile). Credits `gvangool`, `aveechry`, `Ninja3047`.
- CVE-2026-120506(CNA CERT/CC) — 2026-12-08 17:17 UTC 게시, 12-15 갱신. `debug_assert!`가 릴리즈 빌드에서 컴파일 아웃된다는 설명과 3.8.x 휠 범위 포함. CWE-122·CWE-787. Credit: Alexis Challande(Trail of Bits)와 OpenAI 연구진.
- NVD — 2026-12-08 18:18 UTC 게시(상태 Awaiting Analysis), 2차 CVSS 9.8. CISA Coordinator SSVC v2.0.3(12-15 22:20 UTC): exploitation `none`, automatable `yes`, technicalImpact `total`.
- CISA KEV 카탈로그 2026.12.22(1,863건)에 orjson·CVE-2026-120506 없음.
- Trail of Bits `Unpatched critical vulnerabilities in orjson`(2026-12-10) — 직접 의존 약 3,000개·간접 약 17,000개 패키지, 하루 약 800만 다운로드. 타임라인·권고(표준 `json`/`jiter` 전환, `meteorjson` 임시 포크 2027-05-31까지, 다운그레이드 금지).
- CERT/CC VU#691395 — 2026-12-08 발행, 2026-12-10 수정(v2). 벤더 상태 `Unknown`, 임시 완화(입력 검증, 중첩 깊이 200 미만, NumPy 배열 검증, 대체 라이브러리, 최소 권한·샌드박스), `meteorjson` 언급.
- orjson 소스 — 커밋 `bd00937c5c46ab20eb5d7fe1cfc034b906c4578f`(3.13.0) `src/serialize/writer/byteswriter.rs` L300–303에서 `debug_assert!(writer.remaining_mut() > 8)` 확인.
- PyPI 공식 JSON API(브라우저 `pypi.org`는 Client Challenge로 막혀 JSON API 사용) — 2026-12-23 14:03 KST 기준 최신 `3.13.0`(2026-10-07 14:07:54 UTC 업로드), 3.13.1·3.14 없음.
- GitHub `ijl/orjson` Releases — 최신은 `3.13.0`(2026-10-07 14:08 UTC), 마지막 커밋·푸시 2026-10-07.
- 배포판 백포트 — Mageia `MGASA-2026-0735`(12-16, `python-orjson 3.10.18-2.1.mga10`), openSUSE `openSUSE-SU-2026:12908-1`(12-21, `python-orjson 3.13.0-2.1`). OSV의 Debian 13·Ubuntu 26.10 기록에는 수정 버전 없음.

### 미확인 · 주의

- **야생 악용 정황 없음**(SSVC exploitation `none`, CISA KEV 미등재, 2026-12-23 기준). 공개된 무기화 익스플로잇 코드는 확인하지 않았습니다. Trail of Bits 블로그 본문에는 데모 앱 악용 영상이 포함돼 있습니다.
- **업스트림 패치 일정 없음** — 유지보수자는 여러 연락에도 응답하지 않았고, 12-23 기준 새 커밋·릴리스가 없습니다. 제공자 입장·패치 계획은 공개되지 않았습니다.
- **CVE 번호 매핑 불일치** — CERT/CC VU#691395 본문은 compact serializer 이슈를 `CVE-2026-120505`, NumPy float64 이슈를 `CVE-2026-120506`으로 적었습니다. 그러나 CVE 레코드(2026-12-08)와 GHSA-x24x-6cph-g679는 `CVE-2026-120506`을 compact serializer로 적고 있고, `CVE-2026-120505` 레코드는 CVE 데이터베이스에 존재하지 않습니다(CVE_RECORD_DNE, 12-23 확인). GitHub advisory-database PR #12661 설명에는 “CVE-2026-120505가 CVE-2026-120506으로 합쳐졌다”는 언급이 있습니다. 이 문서는 **CVE 레코드·GHSA 기준으로 CVE-2026-120506 = compact serializer**를 씁니다.
- 일부 2차 블로그·요약에서 120505와 120506의 설명이 서로 뒤바뀌어 있으니, 인용할 때는 CVE 레코드·GHSA 원문을 기준으로 삼으세요.

## 5. 실무 3분 점검

**① 설치된 orjson 버전 확인**

```bash
python3 -c "import orjson; print(orjson.__version__)"
python3 -m pip show orjson | head -3
# 3.10.6 ~ 3.13.0 (또는 3.8.4~3.8.9 일부 휠)이면 영향권

# .venv 등 가상환경 안의 설치 버전
find . -type d -name 'orjson-*.dist-info' | head
```

**② `orjson.dumps()` 호출 지점 — 사용자 입력이 닿는지**

```bash
grep -rn "orjson\.dumps(" --include="*.py" .
grep -rn "from orjson import" --include="*.py" .
grep -rn "OPT_SERIALIZE_NUMPY" --include="*.py" .
```

**③ 의존성 핀과 전이 의존성(Transitive) 확인**

```bash
grep -rn "orjson" pyproject.toml requirements*.txt uv.lock poetry.lock 2>/dev/null

# uv
uv tree --frozen --invert --package orjson
# pip (가상환경 안)
python3 -m pip show orjson | grep "Required-by: "
```

**④ 지금 할 조치**

- **중첩 깊이 제한**: `orjson.dumps()`로 넘기기 전에 입력 배열·객체의 중첩 깊이를 200 미만으로 제한하고(CERT/CC), 스키마로 입력을 검증합니다. 깊이 제한은 `json`·`jiter`·`meteorjson`으로 옮긴 뒤에도 함께 두는 것이 안전합니다.
- **대체 라이브러리**: 성능·API 요구가 맞으면 표준 `json` 또는 `jiter`로 전환하고, 바로 옮기기 어려우면 Trail of Bits의 임시 포크 **`meteorjson`**(orjson 3.13과 같은 API, PyPI `meteorjson`, 2027-05-31까지 유지보수 예정)을 씁니다. ToB는 전이 의존성이 `orjson`을 계속 요구할 때 uv의 `[tool.uv] exclude-dependencies = ["orjson"]` 설정과 `meteorjson[orjson]` 호환 shim을 안내합니다.
- **NumPy**: `OPT_SERIALIZE_NUMPY`를 쓴다면 배열 크기·값을 검증합니다.
- **최소 권한·샌드박스**: orjson을 실행하는 프로세스의 권한을 줄이고 격리합니다.
- **다운그레이드 금지**: 3.12.x·3.11.x 전체와 3.10.6 이상이 영향, 3.8.x 일부 휠도 영향입니다. 3.10.6 미만 버전도 “영향 가능”으로 Trail of Bits가 적었습니다.
- **배포판 패키지를 쓴다면**: Mageia 10(`3.10.18-2.1.mga10`)·openSUSE Tumbleweed(`3.13.0-2.1`)는 자체 백포트가 나왔습니다. Debian 13·Ubuntu 26.10은 12-23 기준 OSV 기록에 수정 버전이 없습니다. distro 패키지라도 업스트림 3.13.0보다 낮은 백포트 버전 표기에 속지 말고 패치 포함 여부를 배포판 공지로 확인하세요.
- **패치가 나오면**: orjson 저장소(https://github.com/ijl/orjson)의 릴리스를 계속 확인합니다. 12-23 기준 새 릴리스는 없습니다.

## 6. 읽기 전용 점검 스크립트

`check_orjson_exposure.sh` — 저장소·가상환경·매니페스트에서 orjson 버전 핀과 `orjson.dumps()` 호출 지점을 **읽기 전용**으로 검사합니다(아무것도 실행·전송·수정하지 않음).

```bash
curl -sSLO https://raw.githubusercontent.com/ddukbg/devsecops.kr/main/97_orjson_debug_assert_cve_2026_120506/check_orjson_exposure.sh
bash check_orjson_exposure.sh --self-test                        # 46/46
bash check_orjson_exposure.sh --dir ./repo                       # 저장소·매니페스트·*.py 스캔
bash check_orjson_exposure.sh --dir ./repo --json
```

- 검사 항목: `pyproject.toml`·`requirements*.txt`·`constraints*.txt`·`setup.cfg` 핀(`==`·범위·와일드카드) · `uv.lock`·`poetry.lock`·`Pipfile.lock` 버전 · `orjson-*.dist-info`·`orjson/__init__.py` 설치 버전 · 현재 python3 환경(`importlib.metadata`) · `orjson.dumps(`·`from orjson import dumps` 호출 파일 · `OPT_SERIALIZE_NUMPY`.
- 판정: `3.10.6 ~ 3.13.0` WARN · `3.8.4 ~ 3.8.9` WARN(일부 휠) · 그 밖은 INFO(3.13.0 초과는 영향 목록 밖, 3.10.6 미만은 다운그레이드 금지 안내).
- 종료 코드: `0` WARN 없음 / `1` WARN·FAIL 발견 / `2` 사용법·경로 오류. `--json`은 `{"ok":…,"findings":…,"infos":…,"scanned":…,"items":[…]}`. `--quiet`는 INFO를 숨깁니다.

## 7. 출처

- GitHub Advisory, **GHSA-x24x-6cph-g679 — orjson: compact serializer can write past the output buffer when closing nested arrays** (2026-12-08 게시, 2026-12-22 Reviewed) — https://github.com/advisories/GHSA-x24x-6cph-g679
- CVE Project, **CVE-2026-120506 — Out-of-bounds write vulnerability in orjson's compact serializer** (CNA CERT/CC, 2026-12-08) — https://www.cve.org/CVERecord?id=CVE-2026-120506
- NVD, **CVE-2026-120506** — https://nvd.nist.gov/vuln/detail/CVE-2026-120506
- OSV, **CVE-2026-120506 / PYSEC-2026-4406** — https://osv.dev/vulnerability/CVE-2026-120506
- Trail of Bits, **Unpatched critical vulnerabilities in orjson** (2026-12-10) — https://blog.trailofbits.com/2026/12/10/unpatched-critical-vulnerabilities-in-orjson
- CERT/CC, **Vulnerability Note VU#691395 — Heap-based buffer overflow in orjson can lead to out-of-bounds write** (2026-12-08, 2026-12-10 수정) — https://kb.cert.org/vuls/id/691395
- orjson 소스 — `src/serialize/writer/byteswriter.rs` L300–303 @ `bd00937c5c46ab20eb5d7fe1cfc034b906c4578f` — https://github.com/ijl/orjson/blob/bd00937c5c46ab20eb5d7fe1cfc034b906c4578f/src/serialize/writer/byteswriter.rs#L300-L303
- PyPI JSON API — https://pypi.org/pypi/orjson/json (2026-12-23 14:03 KST 조회)
- GitHub Releases — https://github.com/ijl/orjson/releases
- Mageia, **MGASA-2026-0735 — Updated python-orjson package fixes security vulnerabilities** (2026-12-16) — https://advisories.mageia.org/MGASA-2026-0735.html
- openSUSE, **openSUSE-SU-2026:12908-1 — python313-orjson-3.13.0-2.1 on GA media** (2026-12-21) — https://osv.dev/vulnerability/openSUSE-SU-2026:12908-1
- Trail of Bits, **meteorjson** — https://github.com/trailofbits/meteorjson · https://pypi.org/project/meteorjson
