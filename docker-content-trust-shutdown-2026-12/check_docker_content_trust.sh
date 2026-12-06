#!/usr/bin/env bash
# =============================================================================
# check_docker_content_trust.sh
# Read-only audit script for Docker Content Trust (DCT) / Notary v1 retirement
# (notary.docker.io permanent shutdown on 2026-12-08)
#
# Checks (100% READ-ONLY — modifies nothing):
#   1. Current shell environment & ~/.docker/trust local cache
#   2. Repository CI/CD, Dockerfile, Compose, K8s manifests for DCT references
#   3. Optional Kubernetes/EKS cluster check for legacy Notary v1 webhooks
#      and modern admission controllers (Kyverno / Ratify / Gatekeeper)
#   4. Local availability of modern signing CLIs (cosign, notation)
#
# Usage:
#   bash check_docker_content_trust.sh [--dir PATH] [--k8s-context CTX] [--csv]
# =============================================================================

set -uo pipefail

SCAN_DIR="."
K8S_CTX=""
CSV_MODE=0
FINDINGS=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir)
      SCAN_DIR="${2:-.}"
      shift 2
      ;;
    --k8s-context)
      K8S_CTX="${2:-}"
      shift 2
      ;;
    --csv)
      CSV_MODE=1
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--dir PATH] [--k8s-context CONTEXT] [--csv]"
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 1
      ;;
  esac
done

emit() {
  local severity="$1"
  local category="$2"
  local target="$3"
  local detail="$4"
  if [[ "$severity" == "WARN" || "$severity" == "HIGH" ]]; then
    FINDINGS=$((FINDINGS + 1))
  fi
  if [[ $CSV_MODE -eq 1 ]]; then
    printf '"%s","%s","%s","%s"\n' "$severity" "$category" "$target" "${detail//\"/\"\"}"
  else
    printf '[%-4s] %-16s | %-36s | %s\n' "$severity" "$category" "$target" "$detail"
  fi
}

if [[ $CSV_MODE -eq 1 ]]; then
  echo "severity,category,target,detail"
else
  echo "================================================================================"
  echo " @devsecops.kr — Docker Content Trust (DCT / Notary v1) Read-Only Audit"
  echo " Shutdown date: 2026-12-08 (notary.docker.io) | Scan dir: ${SCAN_DIR}"
  echo "================================================================================"
fi

# 1. Environment variables & local trust directory
dct_val="${DOCKER_CONTENT_TRUST:-}"
dct_srv="${DOCKER_CONTENT_TRUST_SERVER:-}"

if [[ "$dct_val" == "1" || "${dct_val,,}" == "true" ]]; then
  if [[ -n "$dct_srv" && "$dct_srv" != *"notary.docker.io"* ]]; then
    emit "WARN" "ENV" "DOCKER_CONTENT_TRUST=${dct_val}" "Custom Notary v1 server (${dct_srv}) configured; plan Cosign/Notation migration"
  else
    emit "HIGH" "ENV" "DOCKER_CONTENT_TRUST=${dct_val}" "Default notary.docker.io active — pulls/builds will FAIL on 2026-12-08"
  fi
else
  emit "OK" "ENV" "DOCKER_CONTENT_TRUST" "Not enabled in current shell (value='${dct_val:-unset}')"
fi

if [[ -d "${HOME}/.docker/trust" ]]; then
  trust_count=$(find "${HOME}/.docker/trust" -type f 2>/dev/null | wc -l | tr -d ' ')
  if [[ "${trust_count:-0}" -gt 0 ]]; then
    emit "WARN" "LOCAL_CACHE" "${HOME}/.docker/trust" "Found ${trust_count} cached Notary v1 trust file(s); review legacy scripts"
  else
    emit "OK" "LOCAL_CACHE" "${HOME}/.docker/trust" "Directory exists but empty"
  fi
else
  emit "OK" "LOCAL_CACHE" "${HOME}/.docker/trust" "No local Notary v1 trust cache found"
fi

# 2. Shell profiles check (read-only)
for profile in "${HOME}/.bashrc" "${HOME}/.bash_profile" "${HOME}/.zshrc" "${HOME}/.profile" "/etc/environment"; do
  if [[ -r "$profile" ]]; then
    if grep -qE "DOCKER_CONTENT_TRUST|docker[[:space:]]+trust" "$profile" 2>/dev/null; then
      emit "HIGH" "SHELL_PROFILE" "$profile" "Contains DOCKER_CONTENT_TRUST or 'docker trust' reference"
    fi
  fi
done

# 3. Repository / CI-CD / Dockerfile / Manifests scan
if [[ -d "$SCAN_DIR" ]]; then
  matches=$(grep -rnE \
    --exclude-dir=.git \
    --exclude-dir=node_modules \
    --exclude-dir=.venv \
    --exclude-dir=vendor \
    --exclude="check_docker_content_trust.sh" \
    "DOCKER_CONTENT_TRUST|docker[[:space:]]+trust|notary\.docker\.io" \
    "$SCAN_DIR" 2>/dev/null | head -n 100 || true)

  if [[ -n "$matches" ]]; then
    while IFS= read -r line; do
      file_loc=$(echo "$line" | cut -d: -f1-2)
      snippet=$(echo "$line" | cut -d: -f3- | sed 's/^[[:space:]]*//' | cut -c1-90)
      emit "HIGH" "REPO_SCAN" "$file_loc" "$snippet"
    done <<< "$matches"
  else
    emit "OK" "REPO_SCAN" "$SCAN_DIR" "No DOCKER_CONTENT_TRUST, 'docker trust', or notary.docker.io references found"
  fi

  # Check Dockerfiles for unpinned :latest tags (advisory)
  unpinned=$(grep -rnE \
    --exclude-dir=.git \
    --include="Dockerfile*" \
    "^FROM[[:space:]]+[^@[:space:]]+(:latest)?([[:space:]]|$)" \
    "$SCAN_DIR" 2>/dev/null | head -n 30 || true)
  if [[ -n "$unpinned" ]]; then
    unpinned_cnt=$(echo "$unpinned" | wc -l | tr -d ' ')
    emit "INFO" "DIGEST_PIN" "$SCAN_DIR" "${unpinned_cnt} Dockerfile FROM line(s) without @sha256 digest pinning"
  fi
else
  emit "WARN" "REPO_SCAN" "$SCAN_DIR" "Directory not found"
fi

# 4. Optional Kubernetes / EKS cluster check
if [[ -n "$K8S_CTX" ]]; then
  if command -v kubectl >/dev/null 2>&1; then
    webhooks=$(kubectl --context "$K8S_CTX" get validatingwebhookconfigurations,mutatingwebhookconfigurations -o name 2>/dev/null || true)
    if echo "$webhooks" | grep -qiE "portieris|connaisseur|notary"; then
      emit "HIGH" "K8S_WEBHOOK" "$K8S_CTX" "Legacy Notary/DCT webhook detected: $(echo "$webhooks" | grep -iE 'portieris|connaisseur|notary' | tr '\n' ' ')"
    else
      emit "OK" "K8S_WEBHOOK" "$K8S_CTX" "No legacy Portieris/Connaisseur/Notary webhook detected"
    fi

    if echo "$webhooks" | grep -qiE "kyverno|ratify|gatekeeper"; then
      emit "OK" "K8S_MODERN" "$K8S_CTX" "Modern policy/verification controller present (Kyverno/Ratify/Gatekeeper)"
    else
      emit "INFO" "K8S_MODERN" "$K8S_CTX" "No Kyverno/Ratify/Gatekeeper detected; consider deploying for Cosign/Notation enforcement"
    fi
  else
    emit "WARN" "K8S_CHECK" "$K8S_CTX" "kubectl not found in PATH"
  fi
fi

# 5. Modern signing CLI readiness
for tool in cosign notation; do
  if command -v "$tool" >/dev/null 2>&1; then
    ver=$("$tool" version 2>/dev/null | head -n 1 || echo "installed")
    emit "OK" "MODERN_CLI" "$tool" "Installed (${ver})"
  else
    emit "INFO" "MODERN_CLI" "$tool" "Not installed (recommended replacement for DCT)"
  fi
done

if [[ $CSV_MODE -eq 0 ]]; then
  echo "--------------------------------------------------------------------------------"
  if [[ $FINDINGS -gt 0 ]]; then
    echo "Summary: ${FINDINGS} action item(s) require attention before 2026-12-08."
  else
    echo "Summary: No active Docker Content Trust (DCT) dependency detected."
  fi
fi
