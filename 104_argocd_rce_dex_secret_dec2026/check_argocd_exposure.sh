#!/usr/bin/env bash
# check_argocd_exposure.sh — Argo CD Dec-2026 advisory trio (CVE-2026-159562 / 159564 / 159575) exposure check
#
# Read-only. Reads local manifest / Helm / Kustomize / repo files and a local dex config file only.
# Makes NO network calls, changes NO files, does not talk to Kubernetes or restart anything.
#
# Checks
#   1. Argo CD image/tag version in manifests, Helm values, compose files (quay.io/argoproj/argocd, argoproj/argocd)
#      vs the fixed releases:
#        CVE-2026-159562 (symlinks into .git RCE)  and  CVE-2026-159564 (Kustomize helmCharts releaseName RCE)
#          3.4.19 / 3.5.13 / 3.6.7   (v1 1.8.0+, v2 <= 2.14.21: no patch)
#        CVE-2026-159575 (world-readable /tmp/dex.yaml, SSO secrets)
#          3.4.15 / 3.5.9 / 3.6.3        (0.3.3+ through v2: no patch)
#   2. argocd-cm kustomize.buildOptions containing --enable-helm (condition for CVE-2026-159564)
#   3. Kustomization / Application helmCharts releaseName that starts with '-' (argument injection shape)
#   4. Symbolic links inside git repositories that point into the repository's .git directory
#   5. Dex enabled (argocd-cm dex.config / url) and argocd-dex-server pod with extra containers sharing /tmp
#   6. dex.yaml file permissions (default /tmp/dex.yaml when present, or --dex-file PATH): world-readable = 0644 issue
#   7. Optional --gitconfig PATH: system gitconfig safe.bareRepository = explicit workaround for CVE-2026-159562
#
# Exit codes: 0 = no action found, 1 = action needed (HIGH/WARN finding), 2 = cannot determine (no Argo CD artifacts)
#
# Usage:
#   bash check_argocd_exposure.sh --dir .
#   bash check_argocd_exposure.sh --dir ./manifests --dex-file /tmp/dex.yaml --json
#   bash check_argocd_exposure.sh --self-test
#
# References (verified 2026-12-25 KST)
#   GHSA-32j2-vqvw-hj3m / CVE-2026-159562  https://github.com/argoproj/argo-cd/security/advisories/GHSA-32j2-vqvw-hj3m
#   GHSA-43vj-mr2c-f2gw / CVE-2026-159564  https://github.com/argoproj/argo-cd/security/advisories/GHSA-43vj-mr2c-f2gw
#   GHSA-8cfq-7w4v-ggm3 / CVE-2026-159575  https://github.com/argoproj/argo-cd/security/advisories/GHSA-8cfq-7w4v-ggm3

set -u

SCRIPT_VERSION="1.0.0"
MODE_JSON=0
MODE_QUIET=0
MODE_SELFTEST=0
SCAN_DIRS=()
DEX_FILE=""
GITCONFIG=""

FINDINGS=()
PACKAGES=()
VERSIONS=()
EXIT_CODE=0
SCANNED_FILES=0
ARGO_SEEN=0

# ---------------------------------------------------------------- helpers
json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\t/\\t/g' | tr -d '\r' | tr '\n' ' '
}

add_finding() { # id severity title detail
  local f="$1|$2|$3|$4"
  local e
  for e in "${FINDINGS[@]:-}"; do [ "$e" = "$f" ] && return 0; done
  FINDINGS+=("$f")
  case "$2" in
    HIGH|WARN) if [ "$EXIT_CODE" -lt 1 ]; then EXIT_CODE=1; fi ;;
    INFO) : ;;
  esac
}

has_finding() { # id
  local f
  for f in "${FINDINGS[@]:-}"; do
    case "$f" in "$1|"*) return 0 ;; esac
  done
  return 1
}

die_usage() {
  echo "usage: $0 [--dir DIR]... [--dex-file PATH] [--gitconfig PATH] [--json] [--quiet] [--self-test] [--help]" >&2
  exit 2
}

# ---------------------------------------------------------------- version logic
classify_rce() { # version -> vuln | fixed | not-affected | unknown
  local v="$1" ma mi pa
  ma="$(printf '%s' "$v" | awk -F. '{print $1}')"
  mi="$(printf '%s' "$v" | awk -F. '{print $2}')"
  pa="$(printf '%s' "$v" | awk -F. '{print $3}' | sed 's/[^0-9].*$//')"
  case "${ma}${mi}${pa}" in *[!0-9]*|"") echo "unknown"; return ;; esac
  [ -z "$mi" ] && mi=0; [ -z "$pa" ] && pa=0
  if [ "$ma" -eq 0 ]; then echo "not-affected"; return; fi
  if [ "$ma" -eq 1 ]; then
    if [ "$mi" -gt 8 ] || { [ "$mi" -eq 8 ] && [ "$pa" -ge 0 ]; }; then echo "vuln"; else echo "not-affected"; fi
    return
  fi
  if [ "$ma" -eq 2 ]; then echo "vuln"; return; fi   # v2 line has no patch (<= 2.14.21)
  if [ "$ma" -gt 3 ]; then echo "fixed"; return; fi
  case "$mi" in
    0|1|2|3) echo "vuln" ;;
    4) if [ "$pa" -ge 19 ]; then echo "fixed"; else echo "vuln"; fi ;;
    5) if [ "$pa" -ge 13 ]; then echo "fixed"; else echo "vuln"; fi ;;
    6) if [ "$pa" -ge 7 ]; then echo "fixed"; else echo "vuln"; fi ;;
    *) echo "fixed" ;;
  esac
}

classify_dex() { # version -> vuln | fixed | not-affected | unknown
  local v="$1" ma mi pa
  ma="$(printf '%s' "$v" | awk -F. '{print $1}')"
  mi="$(printf '%s' "$v" | awk -F. '{print $2}')"
  pa="$(printf '%s' "$v" | awk -F. '{print $3}' | sed 's/[^0-9].*$//')"
  case "${ma}${mi}${pa}" in *[!0-9]*|"") echo "unknown"; return ;; esac
  [ -z "$mi" ] && mi=0; [ -z "$pa" ] && pa=0
  if [ "$ma" -eq 0 ]; then
    if [ "$mi" -gt 3 ] || { [ "$mi" -eq 3 ] && [ "$pa" -ge 3 ]; }; then echo "vuln"; else echo "not-affected"; fi
    return
  fi
  if [ "$ma" -eq 1 ] || [ "$ma" -eq 2 ]; then echo "vuln"; return; fi
  if [ "$ma" -gt 3 ]; then echo "fixed"; return; fi
  case "$mi" in
    0|1|2|3) echo "vuln" ;;
    4) if [ "$pa" -ge 15 ]; then echo "fixed"; else echo "vuln"; fi ;;
    5) if [ "$pa" -ge 9 ]; then echo "fixed"; else echo "vuln"; fi ;;
    6) if [ "$pa" -ge 3 ]; then echo "fixed"; else echo "vuln"; fi ;;
    *) echo "fixed" ;;
  esac
}

record_version() { # version source
  local v="$1" src="$2" e
  for e in "${VERSIONS[@]:-}"; do
    case "$e" in "$v|"*) return 0 ;; esac
  done
  VERSIONS+=("$v|$src")
}

# ---------------------------------------------------------------- scanning
scan_file() { # path
  local f="$1" base low
  [ -f "$f" ] || return 0
  base="$(basename "$f")"
  low="$(printf '%s' "$f" | tr 'A-Z' 'a-z')"
  SCANNED_FILES=$((SCANNED_FILES + 1))

  # 1. Argo CD image tags
  local line v
  while IFS= read -r line; do
    v="$(printf '%s' "$line" | sed -nE 's/.*argoproj\/argocd[:@](v?[0-9]+\.[0-9]+\.[0-9]+[0-9A-Za-z.+-]*).*/\1/p' | head -1)"
    if [ -n "$v" ]; then
      v="${v#v}"; v="$(printf '%s' "$v" | sed 's/[-+].*$//')"
      ARGO_SEEN=1
      record_version "$v" "$f"
    fi
  done < <(grep -nE 'argoproj/argocd[:@]v?[0-9]+\.[0-9]+\.[0-9]+' "$f" 2>/dev/null | head -20)

  # Helm values style tag (only when the file looks like Argo CD Helm values)
  if printf '%s' "$low" | grep -qE 'values.*\.ya?ml$|argocd.*\.ya?ml$'; then
    while IFS= read -r line; do
      if printf '%s' "$line" | grep -qiE 'argocd'; then
        v="$(printf '%s' "$line" | sed -nE 's/.*[Tt]ag:[[:space:]]*"?v?([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' | head -1)"
        if [ -n "$v" ]; then ARGO_SEEN=1; record_version "$v" "$f"; fi
      fi
    done < <(grep -nE '^[[:space:]]*(tag|registry|repository):' "$f" 2>/dev/null | head -40)
    # argo-cd helm chart default: global.image.tag with no "argocd" on the same line
    if grep -qE 'repoServer:|dex:|controller:' "$f" 2>/dev/null; then
      v="$(sed -nE 's/^[[:space:]]*tag:[[:space:]]*"?v?([0-9]+\.[0-9]+\.[0-9]+).*/\1/p' "$f" 2>/dev/null | head -1)"
      if [ -n "$v" ]; then ARGO_SEEN=1; record_version "$v" "$f"; fi
    fi
  fi

  # 2. argocd-cm kustomize.buildOptions --enable-helm
  if grep -qE 'kustomize\.buildOptions' "$f" 2>/dev/null; then
    ARGO_SEEN=1
    if grep -E 'kustomize\.buildOptions' "$f" 2>/dev/null | grep -qE 'enable-helm'; then
      add_finding "ARGO-KUSTOMIZE-HELM" "WARN" "kustomize.buildOptions에 --enable-helm 이 켜져 있음" \
        "$base: CVE-2026-159564(Kustomize helmCharts releaseName 인자 주입)의 발동 조건입니다. Kustomize Helm 통합이 필요 없다면 --enable-helm 을 제거하고, 필요하면 3.4.19/3.5.13/3.6.7 이상으로 업그레이드하세요."
    fi
  fi

  # 3. helmCharts releaseName that starts with '-'
  if grep -qE 'helmCharts' "$f" 2>/dev/null || grep -qE 'releaseName' "$f" 2>/dev/null; then
    if grep -nE 'releaseName:[[:space:]]*["'"'"']?-[-A-Za-z]' "$f" 2>/dev/null | grep -qE 'releaseName:[[:space:]]*["'"'"']?--'; then
      add_finding "ARGO-HELM-RELEASENAME" "HIGH" "helmCharts releaseName 이 '--' 로 시작함 (인자 주입 형태)" \
        "$base: releaseName 이 helm template 플래그로 해석될 수 있는 값입니다. 정상 릴리스 이름(소문자·숫자·-·. , 53자 이하)으로 바꾸고 Kustomize 5.8.2 이상 또는 Argo CD 3.4.19/3.5.13/3.6.7 이상을 쓰세요."
    fi
  fi

  # 4. Dex enabled / sidecar
  if grep -qE '^[[:space:]]*dex\.config:|dex\.config:[[:space:]]*\|' "$f" 2>/dev/null || grep -qE 'url:[[:space:]]*https?://.*dex' "$f" 2>/dev/null; then
    ARGO_SEEN=1
    add_finding "ARGO-DEX-ENABLED" "INFO" "Dex 활성 설정이 있음" \
      "$base: CVE-2026-159575(/tmp/dex.yaml 0644) 대상입니다. 3.4.15/3.5.9/3.6.3 이상으로 올리거나, Dex를 쓰지 않으면 기존 OIDC 공급자를 직접 쓰세요."
  fi
  if grep -qE 'name:[[:space:]]*argocd-dex-server' "$f" 2>/dev/null; then
    ARGO_SEEN=1
    local ccount
    ccount="$(awk '
      function indent(s){ match(s, /^[ ]*/); return RLENGTH }
      /containers:[[:space:]]*$/ && !inb { inb=1; base=indent($0); next }
      inb {
        if ($0 ~ /^[[:space:]]*$/) next
        if (indent($0) <= base && $0 !~ /^[[:space:]]*-/) { inb=0; next }
        if ($0 ~ /^[[:space:]]*-[[:space:]]+(name|image):/) c++
      }
      END { print c+0 }
    ' "$f" 2>/dev/null)"
    if [ "${ccount:-0}" -ge 2 ]; then
      add_finding "ARGO-DEX-SIDECAR" "WARN" "argocd-dex-server 매니페스트에 컨테이너가 2개 이상" \
        "$base: 같은 pod의 다른 컨테이너가 /tmp 볼륨을 공유하면 다른 UID로 /tmp/dex.yaml(0644)을 읽을 수 있습니다(CVE-2026-159575). 사이드카·공유 볼륨을 제거하거나 3.4.15/3.5.9/3.6.3 이상으로 업그레이드하세요."
    fi
  fi
}

scan_symlinks() { # dir
  local d="$1" repo link target abs
  while IFS= read -r link; do
    target="$(readlink "$link" 2>/dev/null || true)"
    [ -n "$target" ] || continue
    case "$target" in
      *.git|*.git/*|*/.git/*|*/.git)
        add_finding "ARGO-SYMLINK-GIT" "HIGH" "저장소 안 심볼릭 링크가 .git 을 가리킴" \
          "$link -> $target : CVE-2026-159562 형태입니다. 링크를 제거하고 repo-server 클론을 지운 뒤 3.4.19/3.5.13/3.6.7 이상으로 업그레이드하세요." ;;
    esac
  done < <(find "$d" -type l -not -path '*/.git/*' 2>/dev/null | head -200)
}

check_dex_file() { # path
  local p="$1" mode
  [ -n "$p" ] && [ -e "$p" ] || return 0
  mode="$(stat -c '%a' "$p" 2>/dev/null || stat -f '%Lp' "$p" 2>/dev/null || true)"
  [ -n "$mode" ] || return 0
  local other="${mode: -1}"
  case "$other" in
    0|1)
      add_finding "ARGO-DEX-FILE-OK" "INFO" "dex.yaml 이 소유자 전용 권한 (${mode})" "$p 권한 ${mode}" ;;
    *)
      add_finding "ARGO-DEX-WORLD-READABLE" "HIGH" "dex.yaml 이 다른 사용자에게 읽힘 (${mode})" \
        "$p 권한 ${mode}: CVE-2026-159575. 평문 \$secret 이 든 Dex 설정입니다. 3.4.15/3.5.9/3.6.3 이상은 0600으로 기록합니다. 지금은 chmod 600 후 파일을 지우고, gendexcfg -o 는 umask 077 로 쓰세요." ;;
  esac
}

check_gitconfig() { # path
  local p="$1"
  [ -n "$p" ] && [ -f "$p" ] || return 0
  if grep -qiE '^[[:space:]]*bareRepository[[:space:]]*=[[:space:]]*explicit' "$p" 2>/dev/null; then
    add_finding "ARGO-GITCONFIG-SAFE" "INFO" "gitconfig 에 safe.bareRepository = explicit 적용됨" "$p"
  else
    add_finding "ARGO-GITCONFIG-MISSING" "WARN" "gitconfig 에 safe.bareRepository = explicit 없음" \
      "$p: CVE-2026-159562 임시 완화가 적용되지 않았습니다. [safe] bareRepository = explicit 를 /etc/gitconfig 에 넣어 repo-server·commit-server에 마운트하세요(Git LFS 설정 유지)."
  fi
}

run_checks() {
  local d f
  for d in "${SCAN_DIRS[@]}"; do
    [ -d "$d" ] || continue
    while IFS= read -r f; do
      scan_file "$f"
    done < <(find "$d" -type f \( -name '*.yaml' -o -name '*.yml' -o -name '*.json' -o -name '*.env' -o -name '*.tpl' -o -name 'kustomization' -o -name 'Kustomization' \) -not -path '*/.git/*' -not -path '*/node_modules/*' 2>/dev/null | head -400)
    scan_symlinks "$d"
  done

  if [ -n "$DEX_FILE" ]; then
    check_dex_file "$DEX_FILE"
  elif [ -e /tmp/dex.yaml ]; then
    check_dex_file /tmp/dex.yaml
  fi
  if [ -n "$GITCONFIG" ]; then check_gitconfig "$GITCONFIG"; fi

  # version verdicts
  local e v src rr dr
  for e in "${VERSIONS[@]:-}"; do
    [ -n "$e" ] || continue
    v="${e%%|*}"; src="${e#*|}"
    rr="$(classify_rce "$v")"; dr="$(classify_dex "$v")"
    if [ "$rr" = "vuln" ]; then
      add_finding "ARGO-VULN-159562" "HIGH" "Argo CD ${v} — CVE-2026-159562(심볼릭 링크 .git 덮어쓰기 RCE) 영향" \
        "$src: 고정 3.4.19 / 3.5.13 / 3.6.7. v1 1.8.0+, v2(2.14.21 이하)는 패치가 없습니다. 임시 완화는 repo-server·commit-server의 /etc/gitconfig [safe] bareRepository = explicit."
      add_finding "ARGO-VULN-159564" "HIGH" "Argo CD ${v} — CVE-2026-159564(Kustomize helmCharts releaseName 인자 주입 RCE) 영향" \
        "$src: applications,get 하나로 GetManifestsWithFiles 를 통해 발동합니다(--enable-helm 켜진 Kustomize Application, Helm 3). 고정 3.4.19 / 3.5.13 / 3.6.7, 임시 완화는 --enable-helm 제거 또는 Kustomize 5.8.2+."
    fi
    if [ "$dr" = "vuln" ]; then
      add_finding "ARGO-VULN-159575" "HIGH" "Argo CD ${v} — CVE-2026-159575(/tmp/dex.yaml 평문 SSO 비밀 0644) 영향" \
        "$src: 고정 3.4.15 / 3.5.9 / 3.6.3(0600 기록). 0.3.3 이상 v2 이하는 패치가 없습니다. Dex를 쓰지 않으면 argocd-dex-server 를 띄우지 말고 기존 OIDC를 직접 쓰세요."
    fi
  done

  if [ -n "${VERSIONS[*]:-}" ] && [ "${#VERSIONS[@]}" -gt 0 ]; then
    local fixed_all=1
    for e in "${VERSIONS[@]}"; do
      v="${e%%|*}"
      [ "$(classify_rce "$v")" = "vuln" ] && fixed_all=0
      [ "$(classify_dex "$v")" = "vuln" ] && fixed_all=0
    done
    if [ "$fixed_all" -eq 1 ]; then
      add_finding "ARGO-VERSION-OK" "INFO" "탐지된 Argo CD 버전이 모두 고정 버전 이상" "$(printf '%s ' "${VERSIONS[@]}")"
    fi
  fi
  if [ "$ARGO_SEEN" -eq 0 ] && [ "${#VERSIONS[@]}" -eq 0 ]; then
    add_finding "ARGO-NO-ARTIFACTS" "WARN" "Argo CD 매니페스트·버전 문자열을 찾지 못함" \
      "스캔 대상에서 Argo CD 이미지(argoproj/argocd:vX.Y.Z)·argocd-cm·dex 설정을 찾지 못했습니다. --dir 로 매니페스트·Helm values 디렉터리를 지정하거나 클러스터에서 kubectl -n argocd get deploy -o yaml 을 저장해 점검하세요."
    EXIT_CODE=2
  fi
}

# ---------------------------------------------------------------- output
print_text() {
  local label e id sev title detail
  echo "check_argocd_exposure.sh v${SCRIPT_VERSION}"
  echo "scanned: ${SCAN_DIRS[*]:-} (${SCANNED_FILES} files)"
  if [ "${#VERSIONS[@]}" -gt 0 ]; then
    echo "versions:"
    for e in "${VERSIONS[@]}"; do echo "  - ${e%%|*}  <- ${e#*|}  [159562/159564: $(classify_rce "${e%%|*}") · 159575: $(classify_dex "${e%%|*}")]"; done
  fi
  echo "findings:"
  if [ "${#FINDINGS[@]}" -eq 0 ]; then echo "  (none)"; fi
  for e in "${FINDINGS[@]:-}"; do
    [ -n "$e" ] || continue
    id="${e%%|*}"; e="${e#*|}"; sev="${e%%|*}"; e="${e#*|}"; title="${e%%|*}"; detail="${e#*|}"
    echo "  [${sev}] ${id}  ${title}"
    echo "        ${detail}"
  done
  case "$EXIT_CODE" in
    0) echo "RESULT: OK (exit 0)" ;;
    1) echo "RESULT: ACTION NEEDED (exit 1)" ;;
    2) echo "RESULT: CANNOT DETERMINE (exit 2)" ;;
  esac
}

print_json() {
  local e id sev title detail first=1
  printf '{"script":"check_argocd_exposure","version":"%s","scanned_files":%s,"exit_code":%s,"versions":[' "$SCRIPT_VERSION" "$SCANNED_FILES" "$EXIT_CODE"
  for e in "${VERSIONS[@]:-}"; do
    [ -n "$e" ] || continue
    [ "$first" -eq 0 ] && printf ','; first=0
    printf '{"version":"%s","source":"%s","cve_2026_159562":"%s","cve_2026_159564":"%s","cve_2026_159575":"%s"}' \
      "$(json_escape "${e%%|*}")" "$(json_escape "${e#*|}")" "$(classify_rce "${e%%|*}")" "$(classify_rce "${e%%|*}")" "$(classify_dex "${e%%|*}")"
  done
  printf '],"findings":['
  first=1
  for e in "${FINDINGS[@]:-}"; do
    [ -n "$e" ] || continue
    id="${e%%|*}"; e="${e#*|}"; sev="${e%%|*}"; e="${e#*|}"; title="${e%%|*}"; detail="${e#*|}"
    [ "$first" -eq 0 ] && printf ','; first=0
    printf '{"id":"%s","severity":"%s","title":"%s","detail":"%s"}' "$(json_escape "$id")" "$(json_escape "$sev")" "$(json_escape "$title")" "$(json_escape "$detail")"
  done
  printf ']}\n'
}

# ---------------------------------------------------------------- self test
selftest() {
  local pass=0 fail=0 tmp
  tmp="$(mktemp -d 2>/dev/null || mktemp -d -t argocd104)"
  _t() { # name expected actual
    if [ "$2" = "$3" ]; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "  FAIL: $1 (expected [$2] got [$3])"; fi
  }
  _has() { if has_finding "$1"; then echo 1; else echo 0; fi; }
  _run() { # dir [extra args...]
    local dir="$1"; shift
    FINDINGS=(); VERSIONS=(); EXIT_CODE=0; SCANNED_FILES=0; ARGO_SEEN=0; SCAN_DIRS=("$dir"); DEX_FILE=""; GITCONFIG=""
    while [ $# -gt 0 ]; do
      case "$1" in --dex-file) DEX_FILE="$2"; shift 2 ;; --gitconfig) GITCONFIG="$2"; shift 2 ;; *) shift ;; esac
    done
    run_checks
  }

  # version logic (16)
  _t "rce 3.6.6 vuln" vuln "$(classify_rce 3.6.6)"
  _t "rce 3.6.7 fixed" fixed "$(classify_rce 3.6.7)"
  _t "rce 3.5.12 vuln" vuln "$(classify_rce 3.5.12)"
  _t "rce 3.5.13 fixed" fixed "$(classify_rce 3.5.13)"
  _t "rce 3.4.18 vuln" vuln "$(classify_rce 3.4.18)"
  _t "rce 3.4.19 fixed" fixed "$(classify_rce 3.4.19)"
  _t "rce 3.3.9 vuln" vuln "$(classify_rce 3.3.9)"
  _t "rce 2.14.21 vuln" vuln "$(classify_rce 2.14.21)"
  _t "rce 1.8.0 vuln" vuln "$(classify_rce 1.8.0)"
  _t "rce 1.7.14 not affected" not-affected "$(classify_rce 1.7.14)"
  _t "rce 3.7.0 fixed" fixed "$(classify_rce 3.7.0)"
  _t "dex 3.6.2 vuln" vuln "$(classify_dex 3.6.2)"
  _t "dex 3.6.3 fixed" fixed "$(classify_dex 3.6.3)"
  _t "dex 3.5.8 vuln" vuln "$(classify_dex 3.5.8)"
  _t "dex 3.5.9 fixed" fixed "$(classify_dex 3.5.9)"
  _t "dex 3.4.14 vuln" vuln "$(classify_dex 3.4.14)"
  _t "dex 3.4.15 fixed" fixed "$(classify_dex 3.4.15)"
  _t "dex 0.3.2 not affected" not-affected "$(classify_dex 0.3.2)"
  _t "dex 2.14.21 vuln" vuln "$(classify_dex 2.14.21)"

  # fixture 1: vulnerable manifest + --enable-helm + dex
  mkdir -p "$tmp/f1"
  cat > "$tmp/f1/install.yaml" <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: argocd-repo-server
spec:
  template:
    spec:
      containers:
        - name: argocd-repo-server
          image: quay.io/argoproj/argocd:v3.6.2
---
apiVersion: v1
kind: ConfigMap
metadata:
  name: argocd-cm
data:
  kustomize.buildOptions: --enable-helm
  dex.config: |
    connectors:
      - type: github
        config:
          clientSecret: $dex.github.clientSecret
YAML
  _run "$tmp/f1"
  _t "f1 exit 1" 1 "$EXIT_CODE"
  _t "f1 rce vuln finding" 1 "$(_has ARGO-VULN-159562)"
  _t "f1 helm vuln finding" 1 "$(_has ARGO-VULN-159564)"
  _t "f1 dex vuln finding" 1 "$(_has ARGO-VULN-159575)"
  _t "f1 enable-helm finding" 1 "$(_has ARGO-KUSTOMIZE-HELM)"
  _t "f1 dex enabled finding" 1 "$(_has ARGO-DEX-ENABLED)"

  # fixture 2: fixed manifest, no --enable-helm
  mkdir -p "$tmp/f2"
  cat > "$tmp/f2/install.yaml" <<'YAML'
spec:
  containers:
    - name: argocd-repo-server
      image: quay.io/argoproj/argocd:v3.6.7
YAML
  _run "$tmp/f2"
  _t "f2 exit 0" 0 "$EXIT_CODE"
  _t "f2 version ok" 1 "$(_has ARGO-VERSION-OK)"
  _t "f2 no vuln" 0 "$(_has ARGO-VULN-159562)"

  # fixture 3: dex fixed line (3.6.3) but rce still vuln (3.4.14? no: use 3.4.18 -> dex fixed, rce vuln)
  mkdir -p "$tmp/f3"
  printf 'image: quay.io/argoproj/argocd:v3.4.14\n' > "$tmp/f3/a.yaml"
  _run "$tmp/f3"
  _t "f3 dex vuln" 1 "$(_has ARGO-VULN-159575)"
  printf 'image: quay.io/argoproj/argocd:v3.4.15\n' > "$tmp/f3/a.yaml"
  _run "$tmp/f3"
  _t "f3 3.4.15 dex fixed" 0 "$(_has ARGO-VULN-159575)"
  _t "f3 3.4.15 rce vuln" 1 "$(_has ARGO-VULN-159562)"

  # fixture 4: helmCharts releaseName flag
  mkdir -p "$tmp/f4"
  cat > "$tmp/f4/kustomization.yaml" <<'YAML'
apiVersion: kustomize.config.k8s.io/v1beta1
kind: Kustomization
helmCharts:
  - name: test
    releaseName: "--post-renderer=/bin/sh"
    nameTemplate: test
YAML
  _run "$tmp/f4"
  _t "f4 releaseName finding" 1 "$(_has ARGO-HELM-RELEASENAME)"

  # fixture 5: symlink into .git
  mkdir -p "$tmp/f5/repo/.git"
  ln -s ../.git/HEAD "$tmp/f5/repo/kustomization.yaml"
  _run "$tmp/f5"
  _t "f5 symlink finding" 1 "$(_has ARGO-SYMLINK-GIT)"

  # fixture 6: dex file permissions
  mkdir -p "$tmp/f6"
  printf 'connectors: []\n' > "$tmp/f6/dex.yaml"
  chmod 644 "$tmp/f6/dex.yaml"
  _run "$tmp/f6" --dex-file "$tmp/f6/dex.yaml"
  _t "f6 0644 finding" 1 "$(_has ARGO-DEX-WORLD-READABLE)"
  chmod 600 "$tmp/f6/dex.yaml"
  _run "$tmp/f6" --dex-file "$tmp/f6/dex.yaml"
  _t "f6 0600 ok finding" 1 "$(_has ARGO-DEX-FILE-OK)"
  _t "f6 0600 no world finding" 0 "$(_has ARGO-DEX-WORLD-READABLE)"

  # fixture 7: dex sidecar
  mkdir -p "$tmp/f7"
  cat > "$tmp/f7/dex.yaml" <<'YAML'
kind: Deployment
metadata:
  name: argocd-dex-server
spec:
  template:
    spec:
      containers:
        - name: argocd-dex-server
          image: quay.io/argoproj/argocd:v3.6.3
        - name: audit-sidecar
          image: busybox:1.36
YAML
  _run "$tmp/f7"
  _t "f7 sidecar finding" 1 "$(_has ARGO-DEX-SIDECAR)"

  # fixture 8: empty dir -> exit 2
  mkdir -p "$tmp/f8"
  _run "$tmp/f8"
  _t "f8 exit 2" 2 "$EXIT_CODE"
  _t "f8 no artifacts finding" 1 "$(_has ARGO-NO-ARTIFACTS)"

  # fixture 9: gitconfig workaround
  mkdir -p "$tmp/f9"
  printf '[safe]\n\tbareRepository = explicit\n' > "$tmp/f9/gitconfig"
  _run "$tmp/f9" --gitconfig "$tmp/f9/gitconfig"
  _t "f9 gitconfig safe" 1 "$(_has ARGO-GITCONFIG-SAFE)"
  printf '[user]\n\tname = x\n' > "$tmp/f9/gitconfig"
  _run "$tmp/f9" --gitconfig "$tmp/f9/gitconfig"
  _t "f9 gitconfig missing" 1 "$(_has ARGO-GITCONFIG-MISSING)"

  # fixture 10: helm values tag
  mkdir -p "$tmp/f10"
  cat > "$tmp/f10/values.yaml" <<'YAML'
global:
  image:
    tag: v3.5.12
repoServer:
  replicas: 1
dex:
  enabled: true
YAML
  _run "$tmp/f10"
  _t "f10 helm values tag detected" 1 "$(_has ARGO-VULN-159562)"

  # json output parses
  _run "$tmp/f1"
  local js
  js="$(print_json)"
  if printf '%s' "$js" | grep -q '"findings"'; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "  FAIL: json has findings key"; fi
  if ! command -v python3 >/dev/null 2>&1 || printf '%s' "$js" | python3 -c 'import json,sys; json.load(sys.stdin)' >/dev/null 2>&1; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "  FAIL: json parses"; fi
  if ! grep -qE '(^|[^a-z])(curl|wget|nc|ssh)[[:space:]]' "$0" 2>/dev/null; then pass=$((pass + 1)); else fail=$((fail + 1)); echo "  FAIL: script mentions network tool"; fi

  rm -rf "$tmp" 2>/dev/null
  echo "SELFTEST: $pass passed, $fail failed ($((pass + fail)) checks)"
  [ "$fail" -eq 0 ]
}

# ---------------------------------------------------------------- main
main() {
  while [ $# -gt 0 ]; do
    case "$1" in
      --dir) [ $# -ge 2 ] || die_usage; SCAN_DIRS+=("$2"); shift 2 ;;
      --dir=*) SCAN_DIRS+=("${1#--dir=}"); shift ;;
      --dex-file) [ $# -ge 2 ] || die_usage; DEX_FILE="$2"; shift 2 ;;
      --dex-file=*) DEX_FILE="${1#--dex-file=}"; shift ;;
      --gitconfig) [ $# -ge 2 ] || die_usage; GITCONFIG="$2"; shift 2 ;;
      --json) MODE_JSON=1; shift ;;
      --quiet) MODE_QUIET=1; shift ;;
      --self-test) MODE_SELFTEST=1; shift ;;
      --help|-h) sed -n '1,34p' "$0"; exit 0 ;;
      *) die_usage ;;
    esac
  done

  if [ "$MODE_SELFTEST" -eq 1 ]; then selftest; exit $?; fi
  [ "${#SCAN_DIRS[@]}" -eq 0 ] && SCAN_DIRS=(".")

  run_checks
  if [ "$MODE_JSON" -eq 1 ]; then print_json
  elif [ "$MODE_QUIET" -eq 0 ]; then print_text; fi
  exit "$EXIT_CODE"
}

main "$@"
