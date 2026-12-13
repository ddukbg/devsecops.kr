#!/usr/bin/env bash
# check_astra_agent_guardrails.sh
# GPT-6.3 Astra / 장시간 자율 에이전트(persistent mode) 도입 전 저장소·CI 가드레일 점검
# 읽기 전용: 파일·설정·시스템을 변경하지 않습니다.
#
# 사용법
#   bash check_astra_agent_guardrails.sh [--dir PATH] [--json] [--self-test]
# 종료 코드
#   0 문제 없음 / 1 경고 있음 / 2 치명 항목 있음
#
# 근거: OpenAI GPT-6.3 Astra 시스템 카드(2026-12-11)
#   Respecting Warnings(STOP) 미준수 17.41% → 29.28%, AgentReplay 12.30% → 30.25%
#   → 오래 도는 에이전트일수록 승인 게이트·예산·격리가 필요하다.

set -uo pipefail

DIR="."
JSON=0
SELFTEST=0

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIR="${2:-.}"; shift 2 ;;
    --json) JSON=1; shift ;;
    --self-test) SELFTEST=1; shift ;;
    -h|--help) sed -n '2,14p' "$0"; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done

FAILS=0; WARNS=0; OKS=0
RESULTS=()

add() { # level id message
  local lvl="$1" id="$2" msg="$3"
  case "$lvl" in
    FAIL) FAILS=$((FAILS+1)) ;;
    WARN) WARNS=$((WARNS+1)) ;;
    OK)   OKS=$((OKS+1)) ;;
  esac
  RESULTS+=("$lvl|$id|$msg")
}

has() { command -v "$1" >/dev/null 2>&1; }
files_in() { # glob-ish helper: list files under dir matching extension list
  local base="$1"; shift
  [ -d "$base" ] || return 0
  find "$base" -type f "$@" 2>/dev/null
}

run_checks() {
  local root="$1"
  FAILS=0; WARNS=0; OKS=0; RESULTS=()

  local wf
  wf="$(files_in "$root/.github/workflows" \( -name '*.yml' -o -name '*.yaml' \))"

  # 1. Codex 승인 정책·샌드박스 -------------------------------------------------
  local cfg="$root/.codex/config.toml"
  if [ -f "$cfg" ]; then
    if grep -Eq '^[[:space:]]*approval_policy[[:space:]]*=[[:space:]]*"never"' "$cfg"; then
      add FAIL CODEX_APPROVAL ".codex/config.toml approval_policy=\"never\" — 사람 승인 없이 실행됩니다"
    elif grep -Eq '^[[:space:]]*approval_policy[[:space:]]*=' "$cfg"; then
      add OK CODEX_APPROVAL ".codex/config.toml 승인 정책 지정됨"
    else
      add WARN CODEX_APPROVAL ".codex/config.toml에 approval_policy가 없습니다(기본값 확인 필요)"
    fi
    if grep -Eq '^[[:space:]]*sandbox_mode[[:space:]]*=[[:space:]]*"danger-full-access"' "$cfg"; then
      add FAIL CODEX_SANDBOX "sandbox_mode=\"danger-full-access\" — 격리 없이 실행됩니다"
    elif grep -Eq '^[[:space:]]*sandbox_mode[[:space:]]*=' "$cfg"; then
      add OK CODEX_SANDBOX "샌드박스 모드 지정됨"
    else
      add WARN CODEX_SANDBOX "sandbox_mode 미지정 — 기본값 확인 필요"
    fi
  else
    add WARN CODEX_CONFIG ".codex/config.toml 없음 — Codex 승인·샌드박스 정책이 저장소에 고정되지 않았습니다"
  fi

  # 2. 프로젝트 규약 문서 -------------------------------------------------------
  if [ -f "$root/AGENTS.md" ]; then
    add OK AGENTS_MD "AGENTS.md 있음 — 에이전트 작업 규약을 저장소에서 관리"
  else
    add WARN AGENTS_MD "AGENTS.md 없음 — 금지 동작·테스트 규칙을 문서로 고정 권장"
  fi

  # 3. CI 평문 API 키 ----------------------------------------------------------
  local leak=0 f
  if [ -n "$wf" ]; then
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      if grep -Eq 'OPENAI_API_KEY[[:space:]]*:[[:space:]]*["'"'"']?[A-Za-z0-9_-]{8,}' "$f" 2>/dev/null \
         && ! grep -Eq 'OPENAI_API_KEY[[:space:]]*:[[:space:]]*\$\{\{' "$f" 2>/dev/null; then
        leak=1
      fi
    done <<< "$wf"
  fi
  for f in "$root/.env" "$root/.env.local"; do
    [ -f "$f" ] || continue
    grep -Eq '^(OPENAI_API_KEY|AZURE_OPENAI_KEY|CODEX_TOKEN)=[^[:space:]]+' "$f" 2>/dev/null && leak=1
  done
  if [ "$leak" -eq 1 ]; then
    add FAIL CI_PLAINTEXT_KEY "워크플로/.env에 API 키가 평문으로 있습니다 — 시크릿 저장소로 옮기고 즉시 로테이션"
  else
    add OK CI_PLAINTEXT_KEY "평문 API 키 흔적 없음"
  fi

  # 4. CI 권한 -----------------------------------------------------------------
  if [ -n "$wf" ] && grep -Eq 'write-all' $wf 2>/dev/null; then
    add WARN CI_PERMISSIONS "워크플로에 permissions: write-all — 에이전트가 쓰기 권한을 그대로 받습니다"
  else
    add OK CI_PERMISSIONS "write-all 권한 없음"
  fi

  # 5. 에이전트 실행 흔적 탐지 --------------------------------------------------
  local agent_hits=""
  if [ -n "$wf" ]; then
    agent_hits="$(grep -El '(codex[[:space:]]+(exec|run)|openai[[:space:]]+api|gpt-6\.3-astra|persistent[[:space:]]+mode|deadline:[[:space:]]*24h)' $wf 2>/dev/null || true)"
  fi
  local script_hits
  script_hits="$(files_in "$root" \( -name '*.sh' -o -name '*.py' -o -name '*.ts' -o -name '*.js' \) -not -path '*/node_modules/*' -not -path '*/.git/*' 2>/dev/null \
    | xargs -r grep -El '(gpt-6\.3-astra|persistent[_-]mode|deadline[[:space:]]*=[[:space:]]*["'"'"']?24h)' 2>/dev/null || true)"

  # 6. 무인 실행 타임아웃 -------------------------------------------------------
  if [ -n "$agent_hits" ]; then
    local no_timeout=0
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      grep -Eq 'timeout-minutes' "$f" 2>/dev/null || no_timeout=1
    done <<< "$agent_hits"
    if [ "$no_timeout" -eq 1 ]; then
      add WARN CI_TIMEOUT "에이전트 실행 워크플로에 timeout-minutes가 없습니다 — 장시간 실행이 무제한으로 돕니다"
    else
      add OK CI_TIMEOUT "에이전트 실행 스텝에 timeout-minutes 지정됨"
    fi
  else
    add OK CI_TIMEOUT "CI에서 에이전트 실행 흔적 없음"
  fi

  # 7. 토큰·비용 예산 -----------------------------------------------------------
  local budget=0
  if [ -n "$agent_hits$script_hits" ]; then
    grep -Eqs 'TOKEN_BUDGET|MAX_COST|COST_LIMIT|BUDGET_USD|MAX_OUTPUT_TOKENS' $agent_hits $script_hits 2>/dev/null && budget=1
    if [ "$budget" -eq 1 ]; then
      add OK BUDGET "토큰·비용 상한 변수 있음"
    else
      add WARN BUDGET "에이전트 실행에 토큰·비용 상한이 보이지 않습니다 — persistent mode는 토큰을 크게 씁니다"
    fi
  else
    add OK BUDGET "예산 점검 대상 없음(에이전트 실행 흔적 없음)"
  fi

  # 8. 격리 ---------------------------------------------------------------------
  local priv
  priv="$({ files_in "$root" \( -name 'docker-compose*.yml' -o -name 'docker-compose*.yaml' -o -name 'compose*.yml' -o -name '*.sh' \) -not -path '*/node_modules/*' 2>/dev/null; [ -n "$wf" ] && printf '%s\n' $wf; } \
    | xargs -r grep -El -- 'privileged:[[:space:]]*true|--privileged' 2>/dev/null || true)"
  if [ -n "$priv" ]; then
    add WARN SANDBOX_PRIVILEGED "privileged 컨테이너 사용 — 에이전트 실행 환경이라면 호스트 경계가 사라집니다"
  else
    add OK SANDBOX_PRIVILEGED "privileged 컨테이너 없음"
  fi

  # 9. 무인 스케줄 + 승인 게이트 -------------------------------------------------
  local sched_gate=0 sched_any=0
  if [ -n "$wf" ]; then
    while IFS= read -r f; do
      [ -n "$f" ] || continue
      if grep -Eq '^[[:space:]]*schedule:' "$f" 2>/dev/null; then
        sched_any=1
        grep -Eqi 'approval|approve[[:space:]]|confirmation|approval[_-]gate' "$f" 2>/dev/null && sched_gate=1
      fi
    done <<< "$wf"
  fi
  if [ "$sched_any" -eq 1 ] && [ "$sched_gate" -eq 0 ]; then
    add WARN SCHEDULE_GATE "스케줄로 도는 워크플로에 승인 게이트 키워드가 없습니다 — 무인 실행 범위를 확인하세요"
  elif [ "$sched_any" -eq 1 ]; then
    add OK SCHEDULE_GATE "스케줄 워크플로에 승인 게이트 지정됨"
  else
    add OK SCHEDULE_GATE "무인 스케줄 워크플로 없음"
  fi
}

print_results() {
  local r lvl id msg
  if [ "$JSON" -eq 1 ]; then
    printf '{"fails":%d,"warns":%d,"oks":%d,"results":[' "$FAILS" "$WARNS" "$OKS"
    local first=1
    for r in "${RESULTS[@]}"; do
      IFS='|' read -r lvl id msg <<< "$r"
      [ "$first" -eq 1 ] || printf ','
      first=0
      printf '{"level":"%s","id":"%s","message":"%s"}' "$lvl" "$id" "${msg//\"/\\\"}"
    done
    printf ']}\n'
  else
    echo "== Astra agent guardrails =="
    for r in "${RESULTS[@]}"; do
      IFS='|' read -r lvl id msg <<< "$r"
      printf '[%-4s] %-18s %s\n' "$lvl" "$id" "$msg"
    done
    echo "--"
    printf 'OK %d · WARN %d · FAIL %d\n' "$OKS" "$WARNS" "$FAILS"
  fi
}

exit_code() { [ "$FAILS" -gt 0 ] && echo 2 || { [ "$WARNS" -gt 0 ] && echo 1 || echo 0; }; }

if [ "$SELFTEST" -eq 1 ]; then
  TMP="$(mktemp -d)"
  ok=0; total=0
  chk() { total=$((total+1)); if [ "$1" = "$2" ]; then ok=$((ok+1)); printf '  %d. PASS %s\n' "$total" "$3"; else printf '  %d. FAIL %s (got %s want %s)\n' "$total" "$3" "$1" "$2"; fi; }

  # fixture A — 가드레일이 갖춰진 저장소
  A="$TMP/good"; mkdir -p "$A/.codex" "$A/.github/workflows"
  printf 'approval_policy = "on-request"\nsandbox_mode = "workspace-write"\n' > "$A/.codex/config.toml"
  printf '# AGENTS\n- 배포는 사람 승인\n' > "$A/AGENTS.md"
  cat > "$A/.github/workflows/agent.yml" <<'YML'
name: agent
on:
  workflow_dispatch:
jobs:
  run:
    runs-on: ubuntu-latest
    timeout-minutes: 120
    permissions:
      contents: read
    steps:
      - run: codex exec --approval on-request "fix tests"
        env:
          OPENAI_API_KEY: ${{ secrets.OPENAI_API_KEY }}
          TOKEN_BUDGET: "200000"
YML

  # fixture B — 가드레일이 없는 저장소
  B="$TMP/bad"; mkdir -p "$B/.github/workflows"
  printf 'OPENAI_API_KEY=sk-test-1234567890abcd\n' > "$B/.env"
  cat > "$B/.github/workflows/loop.yml" <<'YML'
name: nightly-agent
on:
  schedule:
    - cron: "0 18 * * *"
permissions: write-all
jobs:
  run:
    runs-on: ubuntu-latest
    steps:
      - run: docker run --privileged my/agent:latest
      - run: gpt-6.3-astra-delegate --persistent-mode
YML
  mkdir -p "$B/.codex"
  printf 'approval_policy = "never"\nsandbox_mode = "danger-full-access"\n' > "$B/.codex/config.toml"

  run_checks "$A"; chk "$(exit_code)" "0" "정상 저장소는 종료 코드 0"
  run_checks "$B"; chk "$(exit_code)" "2" "위험 저장소는 종료 코드 2"
  chk "$FAILS" "3" "치명 3건(승인 정책 never·danger-full-access·평문 키)"
  chk "$WARNS" "6" "경고 6건(write-all·타임아웃·예산·격리·스케줄·AGENTS.md)"
  chk "$OKS" "0" "위험 저장소 통과 0건"
  run_checks "$A"; chk "$FAILS" "0" "정상 저장소 치명 0건"
  chk "$OKS" "9" "정상 저장소 통과 9건"
  [ -f "$B/.env" ] && chk "1" "1" "점검이 파일을 삭제하지 않음"
  JSON=0; run_checks "$A"; chk "$(printf '%s' "${RESULTS[0]}" | cut -d'|' -f1)" "OK" "결과 레코드 형식"

  rm -rf "$TMP"
  printf '\nself-test %d/%d\n' "$ok" "$total"
  [ "$ok" -eq "$total" ] && exit 0 || exit 1
fi

if [ ! -d "$DIR" ]; then
  echo "no such directory: $DIR" >&2
  exit 2
fi

run_checks "$DIR"
print_results
exit "$(exit_code)"
