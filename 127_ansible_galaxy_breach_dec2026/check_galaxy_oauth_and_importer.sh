#!/usr/bin/env bash
# check_galaxy_oauth_and_importer.sh — read-only local check for Ansible Galaxy importer exposure (v1.0.0)
# Part of ddukbg/devsecops.kr · 127_ansible_galaxy_breach_dec2026 (Post 127, 2026-12-30)
#
# What it does — READ ONLY, no network, no admin, changes nothing:
#   1. Finds galaxy-importer config files and reads run_ansible_doc:
#        run_ansible_doc = False -> [ ok ]
#        missing / True / other  -> [WARN] importer may still run ansible-doc on uploads
#      default paths: /etc/galaxy-importer/galaxy-importer.cfg, ./galaxy-importer.cfg
#      override:      GALAXY_IMPORTER_CFG=/path/one:/path/two
#   2. Scans *.yaml / *.yml under --search DIR (default: .) for run_ansible_doc settings
#      (e.g. openshift/clowder/clowd-app.yaml in galaxy_ng)
#   3. Lists installed Ansible collections that record a Galaxy download_url
#      (~/.ansible/collections, /usr/share/ansible/collections, or $ANSIBLE_COLLECTION_DIRS)
#   4. Searches --logs DIR (optional, also $GALAXY_LOG_DIRS) for breach indicators:
#        pwnfrag.py · pwnfrag-db9-done · exfilpoc · exfilprobe
#   5. Reports token environment variable NAMES only (never their values)
#   6. Prints the manual steps that cannot be checked locally
#
# Exit codes: 0 = checked, nothing flagged
#             1 = flagged (run_ansible_doc not disabled, or indicator found)
#             2 = nothing to check (no config / collections / logs) or usage error
#
# Usage:
#   bash check_galaxy_oauth_and_importer.sh
#   bash check_galaxy_oauth_and_importer.sh --search . --logs /var/log/galaxy
#   bash check_galaxy_oauth_and_importer.sh --quiet
#   bash check_galaxy_oauth_and_importer.sh --self-test
#
# Note: a local script cannot see your GitHub Authorized OAuth Apps list or the contents
# of Galaxy's servers. Revoking the "Ansible Galaxy" GitHub OAuth app and rotating Galaxy
# API tokens must be done by hand (URLs printed at the end).
set -u

VERSION="1.0.0"
SEARCH_DIR="."
LOGS_DIR=""
QUIET=0
SELF_TEST=0

for a in "$@"; do
  case "$a" in
    --self-test) SELF_TEST=1 ;;
    --quiet|-q) QUIET=1 ;;
    --search) NEXT_IS_SEARCH=1 ;;
    --logs) NEXT_IS_LOGS=1 ;;
    --version) echo "check_galaxy_oauth_and_importer.sh $VERSION"; exit 0 ;;
    -h|--help) sed -n '2,33p' "$0"; exit 0 ;;
    -*) echo "unknown option: $a (try --help)" >&2; exit 2 ;;
    *)
      if [ "${NEXT_IS_SEARCH:-0}" = "1" ]; then SEARCH_DIR="$a"; NEXT_IS_SEARCH=0
      elif [ "${NEXT_IS_LOGS:-0}" = "1" ]; then LOGS_DIR="$a"; NEXT_IS_LOGS=0
      else echo "unexpected argument: $a (try --help)" >&2; exit 2; fi
      ;;
  esac
done

say() { [ "$QUIET" -eq 1 ] || printf '%s\n' "$*"; }

lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }

# --- value normalisation: false / 0 / no / off -> disabled -------------------
is_disabled_value() {
  v="$(printf '%s' "$1" | tr -d '[:space:]"'"'" | tr '[:upper:]' '[:lower:]')"
  case "$v" in
    false|0|no|off) return 0 ;;
    *) return 1 ;;
  esac
}

# --- read run_ansible_doc from one config/yaml file --------------------------
# prints: "false" | "true" | "unset"    (last non-comment assignment wins)
read_run_ansible_doc() {
  f="$1"
  [ -f "$f" ] || { printf 'unset'; return; }
  val="$(grep -E '^[[:space:]]*run_ansible_doc[[:space:]]*[:=]' "$f" 2>/dev/null | tail -n 1 | sed -E 's/.*run_ansible_doc[[:space:]]*[:=][[:space:]]*//' | tr -d '"'"'"'[:space:]')"
  if [ -z "$val" ]; then
    printf 'unset'
  else
    if is_disabled_value "$val"; then printf 'false'; else printf 'true'; fi
  fi
}

FOUND=0
SCANNED_CFG=0
SCANNED_YAML=0
SCANNED_COLL=0
GALAXY_COLL=0
SCANNED_LOGS=0
LOG_HITS=0
TOKEN_ENV_SET=0

list_importer_cfgs() {
  if [ -n "${GALAXY_IMPORTER_CFG:-}" ]; then
    printf '%s\n' "$GALAXY_IMPORTER_CFG" | tr ':' '\n'
  else
    printf '%s\n' "/etc/galaxy-importer/galaxy-importer.cfg"
    printf '%s\n' "./galaxy-importer.cfg"
  fi
}

list_collection_dirs() {
  if [ -n "${ANSIBLE_COLLECTION_DIRS:-}" ]; then
    printf '%s\n' "$ANSIBLE_COLLECTION_DIRS" | tr ':' '\n'
  else
    printf '%s\n' "$HOME/.ansible/collections"
    printf '%s\n' "/usr/share/ansible/collections"
  fi
}

scan_importer_cfg() {
  f="$1"
  [ -f "$f" ] || return 0
  SCANNED_CFG=$((SCANNED_CFG + 1))
  v="$(read_run_ansible_doc "$f")"
  if [ "$v" = "false" ]; then
    say "  [ ok ] $f : run_ansible_doc = false"
  elif [ "$v" = "true" ]; then
    FOUND=1
    say "  [WARN] $f : run_ansible_doc is enabled -> importer still runs ansible-doc on uploads"
  else
    FOUND=1
    say "  [WARN] $f : run_ansible_doc is not set -> importer may run ansible-doc on uploads"
  fi
}

scan_yaml_dir() {
  d="$1"
  [ -d "$d" ] || return 0
  # files that contain a run_ansible_doc assignment (yaml 'key: value' or env 'key = value')
  files="$(grep -r -l -E '^[[:space:]]*run_ansible_doc[[:space:]]*[:=]' --include='*.yaml' --include='*.yml' "$d" 2>/dev/null | head -n 50)"
  [ -n "$files" ] || return 0
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    SCANNED_YAML=$((SCANNED_YAML + 1))
    v="$(read_run_ansible_doc "$f")"
    if [ "$v" = "false" ]; then
      say "  [ ok ] $f : run_ansible_doc = false"
    else
      FOUND=1
      say "  [WARN] $f : run_ansible_doc is enabled"
    fi
  done <<EOF_YAML
$files
EOF_YAML
}

scan_collections() {
  dirs="$(list_collection_dirs)"
  printf '%s\n' "$dirs" | while IFS= read -r d; do :; done
  while IFS= read -r d; do
    [ -n "$d" ] || continue
    [ -d "$d" ] || continue
    SCANNED_COLL=$((SCANNED_COLL + 1))
    files="$(find "$d" -type f -path '*/.info/GALAXY.yml' 2>/dev/null | head -n 500)"
    [ -n "$files" ] || continue
    while IFS= read -r g; do
      [ -n "$g" ] || continue
      url="$(grep -E '^[[:space:]]*download_url:' "$g" 2>/dev/null | head -n 1 | sed -E 's/^[[:space:]]*download_url:[[:space:]]*//' | tr -d '"'"'"'[:space:]')"
      case "$url" in
        *galaxy.ansible.com*) GALAXY_COLL=$((GALAXY_COLL + 1))
          ver="$(grep -E '^[[:space:]]*version:' "$g" 2>/dev/null | head -n 1 | sed -E 's/^[[:space:]]*version:[[:space:]]*//' | tr -d '"'"'"'[:space:]')"
          say "  [info] Galaxy download: $(printf '%s' "$g" | sed "s#${d}/##")  version=${ver:-?}"
          ;;
      esac
    done <<EOF_GALAXY
$files
EOF_GALAXY
  done <<EOF_DIRS
$dirs
EOF_DIRS
}

scan_logs() {
  d="$1"
  [ -n "$d" ] || return 0
  if [ ! -d "$d" ] && [ ! -f "$d" ]; then
    say "  [ -- ] logs path not found: $d"
    return 0
  fi
  SCANNED_LOGS=$((SCANNED_LOGS + 1))
  hits="$(grep -r -l -E 'pwnfrag\.py|pwnfrag-db9-done|exfilpoc|exfilprobe' "$d" 2>/dev/null | head -n 20)"
  if [ -n "$hits" ]; then
    LOG_HITS=1
    FOUND=1
    say "  [FOUND] breach indicator (pwnfrag.py / pwnfrag-db9-done / exfilpoc / exfilprobe) in:"
    printf '%s\n' "$hits" | sed 's/^/           /'
  else
    say "  [ ok ] no breach indicator under $d"
  fi
}

scan_token_env() {
  for v in ANSIBLE_GALAXY_TOKEN GALAXY_API_TOKEN ANSIBLE_GALAXY_SERVER_TOKEN; do
    eval "val=\${$v:-}"
    if [ -n "$val" ]; then
      TOKEN_ENV_SET=$((TOKEN_ENV_SET + 1))
      say "  [info] $v is set in this shell (value hidden) — rotate it if it predates 2026-12-30"
    fi
  done
}

run_check() {
  FOUND=0; SCANNED_CFG=0; SCANNED_YAML=0; SCANNED_COLL=0; GALAXY_COLL=0
  SCANNED_LOGS=0; LOG_HITS=0; TOKEN_ENV_SET=0
  say "Ansible Galaxy importer / OAuth exposure check (read-only) · $VERSION"
  say "OS: $(uname -s 2>/dev/null || echo unknown)"

  say "== 1) galaxy-importer config (run_ansible_doc)"
  cfgs="$(list_importer_cfgs)"
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    scan_importer_cfg "$f"
  done <<EOF_CFG
$cfgs
EOF_CFG
  if [ "$SCANNED_CFG" -eq 0 ]; then
    say "  [ -- ] no galaxy-importer config found (fine if you do not self-host galaxy_ng / Automation Hub)"
    say "         custom path? GALAXY_IMPORTER_CFG=/path/to/galaxy-importer.cfg"
  fi

  say "== 2) deployment yaml under --search ($SEARCH_DIR)"
  scan_yaml_dir "$SEARCH_DIR"
  if [ "$SCANNED_YAML" -eq 0 ]; then
    say "  [ -- ] no run_ansible_doc setting in *.yaml under $SEARCH_DIR"
  fi

  say "== 3) installed Ansible collections from Galaxy"
  scan_collections
  if [ "$SCANNED_COLL" -eq 0 ]; then
    say "  [ -- ] no Ansible collection dirs found"
  elif [ "$GALAXY_COLL" -gt 0 ]; then
    say "  [info] $GALAXY_COLL collection(s) record a galaxy.ansible.com download_url -> compare them with a trusted copy (git tag / GitHub release) if downloaded 2026-12-07..26"
  else
    say "  [ ok ] no Galaxy download_url in installed collections"
  fi

  say "== 4) import-log indicators"
  if [ -n "$LOGS_DIR" ]; then
    scan_logs "$LOGS_DIR"
  elif [ -n "${GALAXY_LOG_DIRS:-}" ]; then
    while IFS= read -r d; do [ -n "$d" ] && scan_logs "$d"; done <<EOF_LD
$(printf '%s\n' "$GALAXY_LOG_DIRS" | tr ':' '\n')
EOF_LD
  else
    say "  [ -- ] skipped (pass --logs DIR to search import logs for pwnfrag.py / pwnfrag-db9-done / exfilpoc / exfilprobe)"
  fi

  say "== 5) token environment variables (names only)"
  scan_token_env
  [ "$TOKEN_ENV_SET" -eq 0 ] && say "  [ ok ] no Galaxy token env var set in this shell"

  say "----------------------------------------------------------------"
  say "scanned: importer_cfg=$SCANNED_CFG  yaml=$SCANNED_YAML  collection_dirs=$SCANNED_COLL  galaxy_collections=$GALAXY_COLL  logs=$SCANNED_LOGS"

  say "Manual steps this script cannot check:"
  say "  · Revoke the \"Ansible Galaxy\" GitHub OAuth app: GitHub > Settings > Applications > Authorized OAuth Apps"
  say "  · Rotate any Galaxy API token used for publishing"
  say "  · Self-hosted galaxy_ng / Private Automation Hub: set run_ansible_doc = False in the importer config"
  say "    (StepSecurity: /etc/galaxy-importer/galaxy-importer.cfg) until Red Hat ships a fix"
  say "  · Review imports since 2026-12-07 for collections with doc fragments or filter plugins;"
  say "    rotate the credentials your import workers hold"
  say "  · Do not copy error output (stderr) into a public log; run upload workers without production credentials"
  say "  · Keep CI caches / mirror caches; when Galaxy returns, do not re-download until Red Hat lists affected versions"

  if [ "$FOUND" -eq 1 ]; then
    say "RESULT: action needed (see [WARN]/[FOUND] above)."
    return 1
  fi
  if [ "$SCANNED_CFG" -eq 0 ] && [ "$SCANNED_YAML" -eq 0 ] && [ "$SCANNED_COLL" -eq 0 ] && [ "$SCANNED_LOGS" -eq 0 ]; then
    say "RESULT: nothing to check on this machine (no importer config, yaml, collection dir or log path)."
    return 2
  fi
  say "RESULT: nothing flagged by the local checks. Still do the manual steps above."
  return 0
}

# ============================================================================
# SELF-TEST — synthetic fixtures only, inside a temp directory
# ============================================================================
if [ "$SELF_TEST" -eq 1 ]; then
  PASS=0; FAIL=0
  TMP="$(mktemp -d "${TMPDIR:-/tmp}/galaxy-check-selftest.XXXXXX")" || { echo "mktemp failed" >&2; exit 2; }
  SELF="$0"
  check() { # name expected actual
    if [ "$2" = "$3" ]; then PASS=$((PASS + 1)); printf 'PASS  %s\n' "$1";
    else FAIL=$((FAIL + 1)); printf 'FAIL  %s (expected %s, got %s)\n' "$1" "$2" "$3"; fi
  }

  # 1) clean self-hosted config: run_ansible_doc = false -> exit 0
  mkdir -p "$TMP/clean/coll"
  printf '[galaxy-importer]\nrun_ansible_doc = False\n' > "$TMP/clean/galaxy-importer.cfg"
  out="$(GALAXY_IMPORTER_CFG="$TMP/clean/galaxy-importer.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/clean/coll" bash "$SELF" --search "$TMP/clean" 2>&1)"; rc=$?
  check "clean config exit 0" 0 "$rc"
  case "$out" in *"run_ansible_doc = false"*) r=y ;; *) r=n ;; esac
  check "clean config reports ok" y "$r"

  # 2) config without run_ansible_doc -> exit 1 + WARN
  mkdir -p "$TMP/unset/coll"
  printf '[galaxy-importer]\nansible_doc_dir = /tmp\n' > "$TMP/unset/galaxy-importer.cfg"
  out="$(GALAXY_IMPORTER_CFG="$TMP/unset/galaxy-importer.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/unset/coll" bash "$SELF" --search "$TMP/unset" 2>&1)"; rc=$?
  check "missing setting exit 1" 1 "$rc"
  case "$out" in *"[WARN]"*"not set"*) r=y ;; *) r=n ;; esac
  check "missing setting warns" y "$r"

  # 3) run_ansible_doc = True -> exit 1
  mkdir -p "$TMP/true/coll"
  printf 'run_ansible_doc = True\n' > "$TMP/true/galaxy-importer.cfg"
  GALAXY_IMPORTER_CFG="$TMP/true/galaxy-importer.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/true/coll" bash "$SELF" --quiet --search "$TMP/true" >/dev/null 2>&1; rc=$?
  check "enabled setting exit 1" 1 "$rc"

  # 4) no-space lowercase false -> ok (exit 0)
  mkdir -p "$TMP/nospace/coll"
  printf 'run_ansible_doc=false\n' > "$TMP/nospace/galaxy-importer.cfg"
  GALAXY_IMPORTER_CFG="$TMP/nospace/galaxy-importer.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/nospace/coll" bash "$SELF" --quiet --search "$TMP/nospace" >/dev/null 2>&1; rc=$?
  check "run_ansible_doc=false exit 0" 0 "$rc"

  # 5) commented-out false with real True -> still WARN (comment ignored)
  mkdir -p "$TMP/comment/coll"
  printf '# run_ansible_doc = False\nrun_ansible_doc = True\n' > "$TMP/comment/galaxy-importer.cfg"
  out="$(GALAXY_IMPORTER_CFG="$TMP/comment/galaxy-importer.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/comment/coll" bash "$SELF" --search "$TMP/comment" 2>&1)"; rc=$?
  check "comment ignored, True still flagged" 1 "$rc"

  # 6) deployment yaml with run_ansible_doc = False -> ok
  mkdir -p "$TMP/yamlok/coll" "$TMP/yamlok/deploy"
  printf 'objects:\n  env:\n    run_ansible_doc = False\n' > "$TMP/yamlok/deploy/clowd-app.yaml"
  out="$(GALAXY_IMPORTER_CFG="$TMP/none.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/yamlok/coll" bash "$SELF" --search "$TMP/yamlok/deploy" 2>&1)"; rc=$?
  check "yaml run_ansible_doc False exit 0" 0 "$rc"
  case "$out" in *"clowd-app.yaml : run_ansible_doc = false"*) r=y ;; *) r=n ;; esac
  check "yaml false reported" y "$r"

  # 7) deployment yaml with run_ansible_doc: true -> exit 1
  mkdir -p "$TMP/yamlbad/coll" "$TMP/yamlbad/deploy"
  printf 'run_ansible_doc: true\n' > "$TMP/yamlbad/deploy/deploy.yml"
  GALAXY_IMPORTER_CFG="$TMP/none.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/yamlbad/coll" bash "$SELF" --quiet --search "$TMP/yamlbad/deploy" >/dev/null 2>&1; rc=$?
  check "yaml true exit 1" 1 "$rc"

  # 8) collection with Galaxy download_url is listed (informational, exit 0)
  mkdir -p "$TMP/coll1/home/.ansible/collections/ansible_collections/acme/demo/1.0.0/meta"
  mkdir -p "$TMP/coll1/home/.ansible/collections/ansible_collections/acme/demo/1.0.0/.info"
  printf 'download_url: https://galaxy.ansible.com/api/v3/plugin/ansible/content/published/collections/artifacts/acme-demo-1.0.0.tar.gz\nversion: 1.0.0\n' > "$TMP/coll1/home/.ansible/collections/ansible_collections/acme/demo/1.0.0/.info/GALAXY.yml"
  out="$(GALAXY_IMPORTER_CFG="$TMP/none.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/coll1/home/.ansible/collections" bash "$SELF" --search "$TMP/coll1" 2>&1)"; rc=$?
  check "collection listing exit 0" 0 "$rc"
  case "$out" in *"Galaxy download:"*"version=1.0.0"*) r=y ;; *) r=n ;; esac
  check "collection listed with version" y "$r"

  # 9) log indicator pwnfrag.py -> exit 1 + FOUND
  mkdir -p "$TMP/logs1/coll" "$TMP/logs1/logs"
  printf 'import log: doc fragment pwnfrag.py ran\n' > "$TMP/logs1/logs/import.log"
  out="$(GALAXY_IMPORTER_CFG="$TMP/none.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/logs1/coll" bash "$SELF" --search "$TMP/logs1" --logs "$TMP/logs1/logs" 2>&1)"; rc=$?
  check "pwnfrag.py indicator exit 1" 1 "$rc"
  case "$out" in *"[FOUND]"*"pwnfrag"*) r=y ;; *) r=n ;; esac
  check "indicator reported" y "$r"

  # 10) log indicator pwnfrag-db9-done -> exit 1
  mkdir -p "$TMP/logs2/coll" "$TMP/logs2/logs"
  printf 'error: pwnfrag-db9-done\n' > "$TMP/logs2/logs/x.txt"
  GALAXY_IMPORTER_CFG="$TMP/none.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/logs2/coll" bash "$SELF" --quiet --search "$TMP/logs2" --logs "$TMP/logs2/logs" >/dev/null 2>&1; rc=$?
  check "pwnfrag-db9-done exit 1" 1 "$rc"

  # 11) log indicator exfilpoc / exfilprobe -> exit 1
  mkdir -p "$TMP/logs3/coll" "$TMP/logs3/logs"
  printf 'uploaded exfilprobe4 1.0.1\n' > "$TMP/logs3/logs/y.txt"
  out="$(GALAXY_IMPORTER_CFG="$TMP/none.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/logs3/coll" bash "$SELF" --search "$TMP/logs3" --logs "$TMP/logs3/logs" 2>&1)"; rc=$?
  check "exfilprobe indicator exit 1" 1 "$rc"

  # 12) clean log -> no FOUND, exit 0
  mkdir -p "$TMP/logs4/coll" "$TMP/logs4/logs"
  printf 'import completed\n' > "$TMP/logs4/logs/z.txt"
  out="$(GALAXY_IMPORTER_CFG="$TMP/none.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/logs4/coll" bash "$SELF" --search "$TMP/logs4" --logs "$TMP/logs4/logs" 2>&1)"; rc=$?
  check "clean log exit 0" 0 "$rc"
  case "$out" in *"[FOUND]"*) r=y ;; *) r=n ;; esac
  check "clean log has no FOUND" n "$r"

  # 13) token env name shown, value never printed
  mkdir -p "$TMP/env/coll"
  out="$(GALAXY_IMPORTER_CFG="$TMP/none.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/env/coll" ANSIBLE_GALAXY_TOKEN="SECRETVALUE12345" bash "$SELF" --search "$TMP/env" 2>&1)"
  case "$out" in *"ANSIBLE_GALAXY_TOKEN is set"*) r=y ;; *) r=n ;; esac
  check "token env name reported" y "$r"
  case "$out" in *"SECRETVALUE12345"*) r=leak ;; *) r=safe ;; esac
  check "token env value not printed" safe "$r"

  # 14) nothing to check -> exit 2
  GALAXY_IMPORTER_CFG="$TMP/none.cfg" ANSIBLE_COLLECTION_DIRS="$TMP/emptycoll" bash "$SELF" --quiet --search "$TMP/emptydir" >/dev/null 2>&1; rc=$?
  check "nothing to check exit 2" 2 "$rc"

  # 15) --version works
  out="$(bash "$SELF" --version 2>&1)"
  case "$out" in *"$VERSION"*) r=y ;; *) r=n ;; esac
  check "--version prints version" y "$r"

  # 16) --help works
  out="$(bash "$SELF" --help 2>&1)"
  case "$out" in *"read-only"*) r=y ;; *) r=n ;; esac
  check "--help prints usage" y "$r"

  rm -rf "$TMP"
  echo "----------------------------------------------------------------"
  echo "self-test: $PASS passed, $FAIL failed"
  [ "$FAIL" -eq 0 ] && exit 0 || exit 1
fi

run_check
exit $?
