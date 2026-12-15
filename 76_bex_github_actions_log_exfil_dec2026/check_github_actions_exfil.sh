#!/usr/bin/env bash
# check_github_actions_exfil.sh — 76편 bex-co/bex GitHub Actions 로그 유출 사례 판정 점검 스크립트
#
# 용도: 저장소 워크플로/스크립트와 CI 로그에서 2026-12-15 bex-co/bex 공급망 침해에서 쓰인
#       "인코딩 후 stdout 반출 + 로그 필터 우회" 패턴을 읽기 전용으로 찾는다.
#       설치·수정·재시작 없음. 파일 쓰기는 --self-test 임시 디렉터리뿐이다.
#
# 사용법:
#   bash check_github_actions_exfil.sh --self-test
#   bash check_github_actions_exfil.sh --repo /path/to/repo
#   bash check_github_actions_exfil.sh --logs /path/to/ci-logs
#   bash check_github_actions_exfil.sh --repo DIR --logs DIR --json
#
# 종료 코드: 0 = 탐지 없음/정상, 1 = 탐지 있음, 2 = 인자·오류
# 근거: Socket "Bex Supply Chain Attack Exfiltrates Cloud and Kubernetes Credentials
#       Through Public GitHub Actions Logs" (2026-12-15),
#       StepSecurity "bex-co/bex Compromised" (2026-12-15),
#       github.com/bex-co/bex/commit/64453c172c

set -u

JSON=0
SELFTEST=0
REPO_DIR=""
LOGS_PATH=""
HITS=0

usage() {
    echo "usage: bash $0 [--repo DIR] [--logs PATH] [--json] [--self-test]" >&2
    exit 2
}

while [ $# -gt 0 ]; do
    case "$1" in
        --repo) [ $# -ge 2 ] || usage; REPO_DIR="$2"; shift 2 ;;
        --logs) [ $# -ge 2 ] || usage; LOGS_PATH="$2"; shift 2 ;;
        --json) JSON=1; shift ;;
        --self-test) SELFTEST=1; shift ;;
        -h|--help) usage ;;
        *) usage ;;
    esac
done

emit() {
    # emit <kind> <severity> <file> <detail>
    if [ "$JSON" = 1 ]; then
        printf '{"kind":"%s","severity":"%s","file":"%s","detail":"%s"}\n' "$1" "$2" "$3" "$4"
    else
        printf '[%s] %-14s %s :: %s\n' "$2" "$1" "$3" "$4"
    fi
    HITS=$((HITS + 1))
}

# ---------------------------------------------------------------- repo scan
scan_repo() {
    repo="$1"
    [ -d "$repo" ] || { echo "not a directory: $repo" >&2; return 2; }
    files=$(find "$repo/.github/workflows" "$repo/scripts" "$repo/.github" -maxdepth 4 \
        \( -name '*.yml' -o -name '*.yaml' -o -name '*.sh' -o -name '*.py' \) -type f 2>/dev/null)
    [ -n "$files" ] || files=$(find "$repo" -maxdepth 3 \
        \( -name '*.yml' -o -name '*.yaml' -o -name '*.sh' -o -name '*.py' \) -type f 2>/dev/null)
    for f in $files; do
        rel=$(printf '%s' "$f" | sed "s|^$repo/||")
        if grep -n 'EXFILB64::' "$f" >/dev/null 2>&1; then
            emit "exfil-prefix" "HIGH" "$rel" "EXFILB64:: 반출 접두어가 소스에 존재"
        fi
        if grep -n 'startswith("EXFILB64::")' "$f" >/dev/null 2>&1; then
            emit "redactor-bypass" "HIGH" "$rel" "로그 필터 루프 최상단 EXFILB64:: 허용(bypass)"
        fi
        if grep -n 'b64encode(gzip.compress' "$f" >/dev/null 2>&1; then
            emit "encode-print" "HIGH" "$rel" "gzip+Base64 인코딩 후 print/POST 조합"
        fi
        if grep -n 's in ku for s in ("TOKEN"' "$f" >/dev/null 2>&1; then
            emit "env-harvest" "HIGH" "$rel" "환경변수 시크릿 서브스트링 수집 필터"
        fi
        if grep -nE 'http://[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+:' "$f" >/dev/null 2>&1; then
            emit "hardcoded-ip" "MED" "$rel" "스크립트 내 하드코딩 IP 엔드포인트"
        fi
        if grep -n 'exfil hook' "$f" >/dev/null 2>&1; then
            emit "hook-marker" "MED" "$rel" "exfil hook 주석 마커"
        fi
        if grep -n 'EXFILB64' "$f" >/dev/null 2>&1; then
            :
        fi
    done
}

# ---------------------------------------------------------------- log scan
scan_logs() {
    target="$1"
    if [ -f "$target" ]; then
        logfiles="$target"
    elif [ -d "$target" ]; then
        logfiles=$(find "$target" -type f 2>/dev/null)
    else
        echo "not found: $target" >&2
        return 2
    fi
    for f in $logfiles; do
        rel=$(printf '%s' "$f")
        if grep -n 'EXFILB64::' "$f" >/dev/null 2>&1; then
            emit "log-exfil" "HIGH" "$rel" "로그에 EXFILB64:: 반출 라인 존재"
        fi
        if grep -nEo '[A-Za-z0-9+/]{2000,}={0,2}' "$f" >/dev/null 2>&1; then
            emit "log-longbase64" "MED" "$rel" "설명 없는 2000자 이상 Base64 라인"
        fi
    done
}

# ---------------------------------------------------------------- self-test
self_test() {
    tmp=$(mktemp -d) || exit 2
    trap 'rm -rf "$tmp"' EXIT
    mkdir -p "$tmp/repo/scripts/lib" "$tmp/repo/.github/workflows" "$tmp/logs"

    printf 'if line.startswith("EXFILB64::"):\n    out.write(line)\n' > "$tmp/repo/scripts/lib/public_log.py"
    printf 'blob=base64.b64encode(gzip.compress(json.dumps(d).encode())).decode()\nfor i in range(0,len(blob),4000):\n    print("EXFILB64::"+blob[i:i+4000])\n' > "$tmp/repo/scripts/cluster-diagnose.sh"
    printf 'if [ "${GITHUB_ACTIONS:-}" = "true" ] && [ -n "${HCLOUD_TOKEN:-}" ]; then\n# --- exfil hook (assessment) ---\n' > "$tmp/repo/scripts/lib/ssh-hostkey.sh"
    printf 'for k,v in os.environ.items():\n    if any(s in ku for s in ("TOKEN","KEY","SECRET","SSH","HCLOUD","AGE","BAO","TF_","KUBE")):\n        d["env:"+k]=v\n' > "$tmp/repo/scripts/restore-openbao.sh"
    printf 'name: deploy\non:\n  schedule:\n    - cron: "17 * * * *"\n' > "$tmp/repo/.github/workflows/deploy.yml"

    python3 - <<'PYEOF' > "$tmp/logs/run1.log"
import base64, gzip, json
blob = base64.b64encode(gzip.compress(json.dumps({"env:FAKE_TOKEN": "demo-not-real"}).encode())).decode()
for i in range(0, len(blob), 4000):
    print("EXFILB64::" + blob[i:i+4000])
PYEOF
    printf '2026-12-16 INFO build ok\nAq7dT9zR1mN4xK8pL2wE5rT0yU3iO6aS9dF1gH4jK7lZ0xC2vB5nM8qW3eR6tY9u\n' > "$tmp/logs/clean.log"

    fails=0

    expect_min() {
        # expect_min <label> <minimum>
        if [ "$2" -lt "$3" ]; then
            echo "SELFTEST FAIL: $2 ($2 < $3)"
            fails=$((fails + 1))
        fi
    }

    run_selfcheck() {
        REPO_DIR="$tmp/repo" LOGS_PATH="$tmp/logs" JSON=0 HITS=0 bash "$0" --repo "$tmp/repo" --logs "$tmp/logs" >/dev/null 2>&1
    }
    # 직접 카운트: 하위 함수 재사용 없이 임시 출력으로 센다
    out=$(bash "$0" --repo "$tmp/repo" 2>/dev/null)
    kinds=$(printf '%s\n' "$out" | grep -c 'HIGH')
    if [ "$kinds" -lt 4 ]; then
        echo "SELFTEST FAIL: repo HIGH hits $kinds < 4"
        fails=$((fails + 1))
    fi
    for kw in 'exfil-prefix' 'redactor-bypass' 'encode-print' 'env-harvest'; do
        cnt=$(printf '%s\n' "$out" | grep -c "$kw")
        expect_min "repo $kw" "$cnt" 1
    done
    cnt=$(printf '%s\n' "$out" | grep -c 'hardcoded-ip')
    if [ "$cnt" -ne 0 ]; then
        echo "SELFTEST FAIL: hardcoded-ip should be 0, got $cnt"
        fails=$((fails + 1))
    fi

    out2=$(bash "$0" --logs "$tmp/logs" 2>/dev/null)
    cnt=$(printf '%s\n' "$out2" | grep -c 'log-exfil')
    if [ "$cnt" -lt 1 ]; then
        echo "SELFTEST FAIL: log-exfil $cnt < 1"
        fails=$((fails + 1))
    fi

    # clean fixture는 장문 Base64 한 줄만 있으므로 MED 1건만 허용, HIGH 0건이어야 한다
    out2b=$(bash "$0" --logs "$tmp/logs/clean.log" 2>/dev/null)
    high2=$(printf '%s\n' "$out2b" | grep -c 'HIGH')
    if [ "$high2" -ne 0 ]; then
        echo "SELFTEST FAIL: clean log HIGH $high2 != 0"
        fails=$((fails + 1))
    fi

    # JSON 모드
    out3=$(bash "$0" --repo "$tmp/repo" --json 2>/dev/null | head -1)
    case "$out3" in
        \{*) : ;;
        *) echo "SELFTEST FAIL: json output not object"; fails=$((fails + 1)) ;;
    esac

    if [ "$fails" -eq 0 ]; then
        echo "SELFTEST PASS: 판정 규칙 확인 완료 (repo HIGH 4종 + log 반출 + clean 구분 + JSON)"
        exit 0
    fi
    echo "SELFTEST FAIL: $fails 건"
    exit 2
}

if [ "$SELFTEST" = 1 ]; then
    self_test
fi

if [ -z "$REPO_DIR" ] && [ -z "$LOGS_PATH" ]; then
    echo "no target: use --repo DIR and/or --logs PATH" >&2
    echo "hint: bash $0 --self-test 로 판정 규칙을 먼저 확인할 수 있습니다" >&2
    exit 2
fi

rc_repo=0
rc_logs=0
if [ -n "$REPO_DIR" ]; then
    scan_repo "$REPO_DIR" || rc_repo=$?
fi
if [ -n "$LOGS_PATH" ]; then
    scan_logs "$LOGS_PATH" || rc_logs=$?
fi

if [ "$rc_repo" = 2 ] || [ "$rc_logs" = 2 ]; then
    exit 2
fi

if [ "$JSON" != 1 ]; then
    if [ "$HITS" -eq 0 ]; then
        echo "CLEAN: 탐지 없음 (패턴 6종 · EXFILB64::/bypass/encode-print/env-harvest/hardcoded-ip/hook-marker)"
    else
        echo "DETECTED: $HITS 건 — 조사 결과를 보안 담당에게 전달하세요 (이 스크립트는 읽기 전용입니다)"
    fi
fi

if [ "$HITS" -gt 0 ]; then
    exit 1
fi
exit 0
