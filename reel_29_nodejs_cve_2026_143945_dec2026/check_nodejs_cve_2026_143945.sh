#!/usr/bin/env bash
# check_nodejs_cve_2026_143945.sh — 읽기 전용 점검 스크립트
#
# 대상: CVE-2026-143945 (Node.js 26.x, V8 14.6 JSON.parse() Use-After-Free, CVSS 9.8)
#   영향   Node.js 26.0.0 ~ 26.15.0, Node.js 27.0.0-alpha.0.3.0 이하
#   패치   26.15.1 이상, 27.0.0-alpha.0.4.0 이상
#   비영향 24.x, 22.x (구버전 V8, 이 코드 없음)
# 공식: https://nodejs.org/en/blog/vulnerability/december-2026-json-parse-vulnerability
#       https://www.cve.org/CVERecord?id=CVE-2026-143945
#
# 이 스크립트는 아무것도 바꾸지 않습니다. 파일을 읽고 버전만 판정합니다.
#   사용법:
#     ./check_nodejs_cve_2026_143945.sh              # 현재 디렉터리에서 node --version + 이미지 태그 스캔
#     ./check_nodejs_cve_2026_143945.sh /srv /opt/app  # 지정 경로 스캔
#     ./check_nodejs_cve_2026_143945.sh --self-test  # 판정 로직 자체 점검
#
# 종료 코드: 0 문제 없음 / 1 취약 버전 발견 / 2 판정 불가 항목 있음 / 3 사용법 오류

set -u

PATCHED_26="26.15.1"
PATCHED_27="27.0.0-alpha.0.4.0"

if [ -t 1 ] && [ "${NO_COLOR:-}" = "" ]; then
  R=$'\033[31m'; G=$'\033[32m'; Y=$'\033[33m'; C=$'\033[36m'; B=$'\033[1m'; N=$'\033[0m'
else
  R=""; G=""; Y=""; C=""; B=""; N=""
fi

usage() { sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; }

# ── 버전 비교 ─────────────────────────────────────────────────────────────
# ver_lt A B : A < B 이면 0
# 26.15.0 / 27.0.0-alpha.0.3.0 / v26.15.1 같은 형태를 다룬다.
ver_lt() {
  python3 - "$1" "$2" <<'PY'
import re, sys

def key(v):
    v = v.strip().lstrip('vV')
    core, _, pre = v.partition('-')
    nums = []
    for p in core.split('.'):
        m = re.match(r'^(\d+)$', p)
        nums.append(int(m.group(1)) if m else 0)
    while len(nums) < 3:
        nums.append(0)
    prekey = ()
    if pre:
        prekey = []
        for p in re.split(r'[.\-]', pre):
            m = re.match(r'^(\d+)$', p)
            prekey.append((0, int(m.group(1)), '') if m else (1, 0, p.lower()))
        prekey = tuple(prekey)
    return (tuple(nums), bool(pre), prekey)

a, b = key(sys.argv[1]), key(sys.argv[2])
# 정식 릴리스가 같은 코어의 프리릴리스보다 크다
if a[0] != b[0]:
    sys.exit(0 if a[0] < b[0] else 1)
if a[1] != b[1]:
    sys.exit(0 if a[1] else 1)
sys.exit(0 if a[2] < b[2] else 1)
PY
}

# ── 판정 ─────────────────────────────────────────────────────────────────
# verdict <version> → VULNERABLE | FIXED | NOT_AFFECTED | UNKNOWN
verdict() {
  local v="$1"
  case "$v" in
    ""|*UNKNOWN*) echo "UNKNOWN"; return ;;
  esac
  local clean="${v#v}"
  local major="${clean%%.*}"
  case "$major" in
    ''|*[!0-9]*) echo "UNKNOWN"; return ;;
  esac
  if [ "$major" -le 24 ]; then
    echo "NOT_AFFECTED"
  elif [ "$major" -eq 26 ]; then
    if ver_lt "$clean" "$PATCHED_26"; then echo "VULNERABLE"; else echo "FIXED"; fi
  elif [ "$major" -eq 27 ]; then
    if ver_lt "$clean" "$PATCHED_27"; then echo "VULNERABLE"; else echo "FIXED"; fi
  elif [ "$major" -eq 25 ]; then
    echo "UNKNOWN"
  else
    echo "UNKNOWN"
  fi
}

# ── 버전 문자열 추출 ─────────────────────────────────────────────────────
# docker 태그(node:26, node:26-slim, node:26.15.0-alpine, node:latest) → 버전 또는 UNKNOWN
tag_to_version() {
  local tag="${1#node:}"
  case "$tag" in
    *digest*|latest|lts|current|iron|jod|*[!0-9a-zA-Z.\-]*) echo "UNKNOWN"; return ;;
  esac
  local base="${tag%%-*}"
  case "$base" in
    ''|*[!0-9.]*) echo "UNKNOWN"; return ;;
  esac
  # 26 → 26  (마이너를 모르면 최신 26.x 로 볼 수 없으므로 범위로 처리)
  echo "$base"
}

main() {
  local paths=()
  while [ $# -gt 0 ]; do
    case "$1" in
      --self-test) self_test; exit $? ;;
      -h|--help) usage; exit 0 ;;
      --) shift; paths+=("$@"); break ;;
      -*) echo "알 수 없는 옵션: $1" >&2; usage; exit 3 ;;
      *) paths+=("$1") ;;
    esac
    shift
  done
  [ ${#paths[@]} -eq 0 ] && paths=(".")

  local vuln=0 unknown=0 checked=0

  echo "${B}Node.js CVE-2026-143945 점검${N}  (영향: 26.0.0~26.15.0 / 패치: 26.15.1+)"
  echo

  # 1) 현재 PATH의 node
  if command -v node >/dev/null 2>&1; then
    local nv
    nv="$(node --version 2>/dev/null)"
    local vd
    vd="$(verdict "$nv")"
    checked=$((checked+1))
    case "$vd" in
      VULNERABLE) vuln=$((vuln+1)); echo "  ${R}취약${N}     node --version → ${B}${nv}${N} (현재 PATH)";;
      FIXED)      echo "  ${G}패치됨${N}   node --version → ${nv} (현재 PATH)";;
      NOT_AFFECTED) echo "  ${G}비영향${N}  node --version → ${nv} (24.x·22.x 계열)";;
      *)          unknown=$((unknown+1)); echo "  ${Y}판정불가${N} node --version → ${nv}";;
    esac
  else
    echo "  ${Y}안내${N}   PATH에 node가 없습니다. 이미지 태그와 package.json만 확인합니다."
  fi

  # 2) Dockerfile / compose / CI 의 node 이미지 태그
  local files
  files="$(grep -rIlE '(FROM[[:space:]]+[^[:space:]]*node:|image:[[:space:]]*[^[:space:]]*node:|node-version:|node-image:)' \
           --include='Dockerfile*' --include='*.dockerfile' --include='docker-compose*.yml' \
           --include='docker-compose*.yaml' --include='compose*.yml' --include='compose*.yaml' \
           --include='*.yaml' --include='*.yml' "${paths[@]}" 2>/dev/null | sort -u | head -200)"

  if [ -n "$files" ]; then
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      local lineno=0
      while IFS= read -r line; do
        lineno=$((lineno+1))
        case "$line" in
          *node:*|*node-version:*|*node-image:*) ;;
          *) continue ;;
        esac
        local tok tag
        case "$line" in
          *node-version:*|*node-image:*)
            tag="$(printf '%s' "$line" | sed 's/^[^:]*:[[:space:]]*//' | tr -d '\"'\'' ' | tr -d ',' )"
            ;;
          *)
            tok="$(printf '%s' "$line" | grep -oE 'node[^[:space:];"]*' | head -1)"
            [ -z "$tok" ] && continue
            tag="${tok#node}"
            tag="${tag#:}"
            ;;
        esac
        [ -z "$tag" ] && continue
        local ver
        ver="$(tag_to_version "node:$tag")"
        local vd state
        if [ "$ver" = "UNKNOWN" ]; then
          vd="UNKNOWN"
        else
          # 마이너가 없는 태그(26, 26-slim)는 "26 최신"이므로 범위 판정
          case "$ver" in
            *.*) vd="$(verdict "$ver")" ;;
            *)
              if [ "$ver" -eq 26 ]; then vd="RANGE26"
              elif [ "$ver" -eq 27 ]; then vd="RANGE27"
              elif [ "$ver" -le 24 ]; then vd="NOT_AFFECTED"
              else vd="UNKNOWN"; fi ;;
          esac
        fi
        checked=$((checked+1))
        case "$vd" in
          VULNERABLE) vuln=$((vuln+1)); echo "  ${R}취약${N}     $f:$lineno  node:$tag";;
          RANGE26)    vuln=$((vuln+1)); echo "  ${R}취약 가능${N} $f:$lineno  node:$tag  ${Y}(26 메이저 태그는 26.15.1 이상인지 태그로 확인)${N}";;
          RANGE27)    unknown=$((unknown+1)); echo "  ${Y}판정불가${N} $f:$lineno  node:$tag";;
          FIXED)      echo "  ${G}패치됨${N}   $f:$lineno  node:$tag";;
          NOT_AFFECTED) echo "  ${G}비영향${N}  $f:$lineno  node:$tag";;
          *)          unknown=$((unknown+1)); echo "  ${Y}판정불가${N} $f:$lineno  node:$tag (태그에 버전이 없음)";;
        esac
      done < "$f"
    done <<< "$files"
  fi

  # 3) package.json engines
  local pjs
  pjs="$(grep -rIl '"node"[[:space:]]*:' --include='package.json' "${paths[@]}" 2>/dev/null | grep -v node_modules | sort -u | head -200)"
  if [ -n "$pjs" ]; then
    while IFS= read -r f; do
      [ -z "$f" ] && continue
      local eng
      eng="$(python3 - "$f" <<'PY'
import json, sys
try:
    d = json.load(open(sys.argv[1], encoding='utf-8'))
except Exception:
    sys.exit(0)
e = (d.get('engines') or {}).get('node')
print(e if isinstance(e, str) else '')
PY
)"
      [ -z "$eng" ] && continue
      # 최소 버전만 본다: >=26 / ^26.15.0 / 26.x 같은 표기에서 앞 숫자
      local minv
      minv="$(printf '%s' "$eng" | grep -oE '[0-9]+(\.[0-9]+)*' | head -1)"
      checked=$((checked+1))
      if [ -z "$minv" ]; then
        unknown=$((unknown+1)); echo "  ${Y}판정불가${N} $f  engines.node=\"$eng\""
        continue
      fi
      local major="${minv%%.*}"
      if [ "$major" -eq 26 ]; then
        if printf '%s' "$eng" | grep -qE '(>=|\^|~)[[:space:]]*26\.(1[5-9]|[2-9][0-9])'; then
          echo "  ${G}패치 범위${N} $f  engines.node=\"$eng\""
        else
          vuln=$((vuln+1)); echo "  ${R}취약${N}     $f  engines.node=\"$eng\"  ${Y}(26.15.1 미만 허용)${N}"
        fi
      elif [ "$major" -le 24 ]; then
        echo "  ${G}비영향${N}  $f  engines.node=\"$eng\""
      else
        unknown=$((unknown+1)); echo "  ${Y}판정불가${N} $f  engines.node=\"$eng\""
      fi
    done <<< "$pjs"
  fi

  echo
  echo "확인한 항목 ${checked}개 · 취약 ${vuln} · 판정불가 ${unknown}"
  if [ "$vuln" -gt 0 ]; then
    echo "${R}${B}→ 26.15.1 이상으로 올리고 모든 프로세스를 재시작하세요.${N}"
    return 1
  elif [ "$unknown" -gt 0 ]; then
    echo "${Y}→ 판정불가 항목은 이미지 태그를 26.15.1 같은 고정 버전으로 바꿔 확인하세요.${N}"
    return 2
  fi
  echo "${G}→ 이 환경에서 CVE-2026-143945 해당 항목이 발견되지 않았습니다.${N}"
  return 0
}

# ── 자체 점검 ─────────────────────────────────────────────────────────────
self_test() {
  local pass=0 fail=0 total=0

  expect() { # expect <기대값> <버전>
    local want="$1" v="$2" got
    got="$(verdict "$v")"
    total=$((total+1))
    if [ "$got" = "$want" ]; then pass=$((pass+1));
    else fail=$((fail+1)); printf '  FAIL verdict(%s) = %s (기대 %s)\n' "$v" "$got" "$want"; fi
  }
  expect_tag() { # expect_tag <기대값> <태그>
    local want="$1" tag="$2" got
    got="$(tag_to_version "node:$tag")"
    total=$((total+1))
    if [ "$got" = "$want" ]; then pass=$((pass+1));
    else fail=$((fail+1)); printf '  FAIL tag_to_version(%s) = %s (기대 %s)\n' "$tag" "$got" "$want"; fi
  }
  expect_lt() { # expect_lt <a> <b> <0|1>
    local a="$1" b="$2" want="$3" got=1
    if ver_lt "$a" "$b"; then got=0; fi
    total=$((total+1))
    if [ "$got" = "$want" ]; then pass=$((pass+1));
    else fail=$((fail+1)); printf '  FAIL ver_lt(%s,%s) = %s (기대 %s)\n' "$a" "$b" "$got" "$want"; fi
  }

  echo "== 판정 =="
  expect VULNERABLE   "v26.0.0"
  expect VULNERABLE   "v26.15.0"
  expect VULNERABLE   "26.14.9"
  expect FIXED        "v26.15.1"
  expect FIXED        "v26.16.0"
  expect FIXED        "v26.15.2"
  expect VULNERABLE   "v27.0.0-alpha.0.3.0"
  expect VULNERABLE   "v27.0.0-alpha.0.1.0"
  expect FIXED        "v27.0.0-alpha.0.4.0"
  expect FIXED        "v27.0.0"
  expect FIXED        "v27.1.0"
  expect NOT_AFFECTED "v24.11.0"
  expect NOT_AFFECTED "v24.0.0"
  expect NOT_AFFECTED "v22.20.0"
  expect NOT_AFFECTED "v20.19.0"
  expect UNKNOWN      "v25.1.0"
  expect UNKNOWN      "v28.0.0"
  expect UNKNOWN      "latest"

  echo "== 버전 비교 =="
  expect_lt "26.15.0" "26.15.1" 0
  expect_lt "26.15.1" "26.15.0" 1
  expect_lt "26.9.0"  "26.15.0" 0
  expect_lt "26.15.0" "26.15.0" 1
  expect_lt "27.0.0-alpha.0.3.0" "27.0.0-alpha.0.4.0" 0
  expect_lt "27.0.0-alpha.0.4.0" "27.0.0-alpha.0.3.0" 1
  expect_lt "27.0.0-alpha.0.4.0" "27.0.0" 0
  expect_lt "v26.15.0" "v26.15.1" 0

  echo "== 이미지 태그 =="
  expect_tag "26"        "26"
  expect_tag "26"        "26-slim"
  expect_tag "26.15.0"   "26.15.0"
  expect_tag "26.15.0"   "26.15.0-alpine"
  expect_tag "26.15.1"   "26.15.1-bookworm-slim"
  expect_tag "24.11.0"   "24.11.0"
  expect_tag "UNKNOWN"   "latest"
  expect_tag "UNKNOWN"   "lts"
  expect_tag "UNKNOWN"   "current-alpine"

  echo
  echo "self-test ${pass}/${total}"
  if [ "$fail" -ne 0 ]; then
    echo "${R}실패 ${fail}건${N}"
    return 1
  fi
  echo "${G}모두 통과${N}"
  return 0
}

main "$@"
