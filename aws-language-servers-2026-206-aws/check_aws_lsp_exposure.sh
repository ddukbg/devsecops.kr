#!/usr/bin/env bash
# Read-only audit script for AWS Security Bulletin 2026-206-AWS
# Language Servers for AWS (CVE-2026-137931 .. CVE-2026-137935)
# Strictly read-only: makes no modifications and performs no network requests.

set -euo pipefail

WORKSPACE_DIR="."
CSV_MODE=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --dir)
      WORKSPACE_DIR="${2:-.}"
      shift 2
      ;;
    --csv)
      CSV_MODE=1
      shift
      ;;
    -h|--help)
      echo "Usage: $0 [--dir <workspace_path>] [--csv]"
      echo "Read-only check for Language Servers for AWS (<1.81.0), @aws/lsp-codewhisperer (<0.0.130),"
      echo "workspace MCP configs, and external/dangling symlinks."
      exit 0
      ;;
    *)
      echo "Unknown option: $1" >&2
      exit 2
      ;;
  esac
done

version_lt() {
  # Returns 0 if $1 < $2 (semver x.y.z)
  local a="$1" b="$2"
  [[ "$a" == "$b" ]] && return 1
  local first
  first="$(printf '%s\n%s\n' "$a" "$b" | sort -V | head -n1)"
  [[ "$first" == "$a" ]]
}

emit() {
  local category="$1" status="$2" target="$3" detail="$4"
  if [[ "$CSV_MODE" -eq 1 ]]; then
    printf '"%s","%s","%s","%s"\n' "$category" "$status" "${target//\"/\"\"}" "${detail//\"/\"\"}"
  else
    printf '[%-7s] %-16s | %s — %s\n' "$status" "$category" "$target" "$detail"
  fi
}

if [[ "$CSV_MODE" -eq 1 ]]; then
  echo 'category,status,target,detail'
else
  echo "=== AWS 2026-206-AWS Read-Only Exposure Audit ==="
  echo "Target baseline: language-servers >= 1.81.0 | @aws/lsp-codewhisperer >= 0.0.130"
  echo "Workspace: $(cd "$WORKSPACE_DIR" 2>/dev/null && pwd || echo "$WORKSPACE_DIR")"
  echo "--------------------------------------------------------------------------------"
fi

# 1. Check cached Language Servers for AWS runtime directories
CACHE_DIRS=(
  "$HOME/.aws/toolkits/language-servers"
  "$HOME/.aws/amazonq"
  "$HOME/.local/share/aws"
  "$HOME/Library/Application Support/Code/User/globalStorage/amazonwebservices.amazon-q-vscode"
  "$HOME/.config/Code/User/globalStorage/amazonwebservices.amazon-q-vscode"
  "$HOME/.vscode/extensions"
)

FOUND_CACHE=0
for base in "${CACHE_DIRS[@]}"; do
  [[ -d "$base" ]] || continue
  while IFS= read -r ver_dir; do
    ver="$(basename "$ver_dir" | sed -E 's/^v//')"
    if [[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      FOUND_CACHE=1
      if version_lt "$ver" "1.81.0"; then
        emit "LSP_CACHE" "WARN" "$ver_dir" "cached version $ver < 1.81.0 (verify active runtime & restart IDE)"
      else
        emit "LSP_CACHE" "OK" "$ver_dir" "cached version $ver >= 1.81.0"
      fi
    fi
  done < <(find "$base" -maxdepth 4 -type d \( -name "1.*" -o -name "v1.*" \) 2>/dev/null || true)
done

if [[ "$FOUND_CACHE" -eq 0 ]]; then
  emit "LSP_CACHE" "INFO" "default_paths" "no cached Language Servers v1.x folders found in standard macOS/Linux paths"
fi

# 2. Check @aws/lsp-codewhisperer npm packages in workspace (if present)
FOUND_NPM=0
if [[ -d "$WORKSPACE_DIR" ]]; then
  while IFS= read -r pkg_json; do
    FOUND_NPM=1
    ver="$(grep -m1 '"version"' "$pkg_json" | sed -E 's/.*"version"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/' || echo "unknown")"
    if [[ "$ver" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
      if version_lt "$ver" "0.0.130"; then
        emit "NPM_PKG" "FAIL" "$pkg_json" "@aws/lsp-codewhisperer $ver < 0.0.130 (vulnerable to 2026-206-AWS)"
      else
        emit "NPM_PKG" "OK" "$pkg_json" "@aws/lsp-codewhisperer $ver >= 0.0.130"
      fi
    else
      emit "NPM_PKG" "INFO" "$pkg_json" "detected package.json (version=$ver)"
    fi
  done < <(find "$WORKSPACE_DIR" -maxdepth 6 -path "*@aws/lsp-codewhisperer/package.json" 2>/dev/null || true)
fi

if [[ "$FOUND_NPM" -eq 0 ]]; then
  emit "NPM_PKG" "OK" "$WORKSPACE_DIR" "no local @aws/lsp-codewhisperer package.json detected"
fi

# 3. Check workspace MCP config files (CVE-2026-137931 / CVE-2026-137932)
FOUND_MCP=0
for cfg in "$WORKSPACE_DIR/.amazonq/mcp.json" "$WORKSPACE_DIR/.mcp.json" "$HOME/.aws/amazonq/mcp.json"; do
  [[ -f "$cfg" ]] || continue
  FOUND_MCP=1
  if grep -Eq 'npx|uvx|pip|npm|pypi|\./|\.\./' "$cfg" 2>/dev/null; then
    emit "MCP_CONFIG" "WARN" "$cfg" "contains npm/PyPI or relative command entries — review env vars & consent scope"
  else
    emit "MCP_CONFIG" "INFO" "$cfg" "MCP config present — verify trusted server definitions"
  fi
done
if [[ "$FOUND_MCP" -eq 0 ]]; then
  emit "MCP_CONFIG" "OK" "$WORKSPACE_DIR" "no workspace .amazonq/mcp.json or .mcp.json found"
fi

# 4. Check workspace symlinks pointing outside workspace or dangling (CVE-2026-137934 / CVE-2026-137935)
ABS_WS="$(cd "$WORKSPACE_DIR" 2>/dev/null && pwd -P || echo "$WORKSPACE_DIR")"
BAD_LINKS=0
if [[ -d "$WORKSPACE_DIR" ]]; then
  while IFS= read -r link; do
    raw_target="$(readlink "$link" 2>/dev/null || true)"
    if [[ ! -e "$link" ]]; then
      BAD_LINKS=$((BAD_LINKS + 1))
      emit "SYMLINK" "WARN" "$link" "dangling symlink -> $raw_target (check CVE-2026-137935 target parent)"
    else
      real_target="$(cd "$(dirname "$link")" && realpath "$link" 2>/dev/null || echo "$raw_target")"
      if [[ "$real_target" != "$ABS_WS"* ]]; then
        BAD_LINKS=$((BAD_LINKS + 1))
        emit "SYMLINK" "WARN" "$link" "points outside workspace -> $real_target (check CVE-2026-137934)"
      fi
    fi
  done < <(find "$WORKSPACE_DIR" -maxdepth 5 -type l 2>/dev/null || true)
fi

if [[ "$BAD_LINKS" -eq 0 ]]; then
  emit "SYMLINK" "OK" "$WORKSPACE_DIR" "no dangling or out-of-workspace symlinks detected (depth<=5)"
fi

# 5. Highlight high-value local credential stores in blast radius (existence only, never reads contents)
for cred in "$HOME/.aws/credentials" "$HOME/.aws/sso/cache" "$HOME/.kube/config"; do
  if [[ -e "$cred" ]]; then
    emit "BLAST_RADIUS" "INFO" "$cred" "present on workstation — protect by upgrading IDE runtime >= 1.81.0"
  fi
done
