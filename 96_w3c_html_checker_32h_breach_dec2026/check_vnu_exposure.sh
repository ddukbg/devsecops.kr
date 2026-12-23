#!/usr/bin/env bash
# check_vnu_exposure.sh — W3C Nu HTML Checker (vnu) RCE · 32h breach exposure review (read-only)
#
# 96편 「W3C HTML 검사기 32시간 침해」 (W3C)
# - W3C 공식 사고 보고서 (2026-12-21): 12-19 Nu HTML Checker(vnu) 취약점으로 공개 HTML 검사
#   서버 명령 실행 → SSH 키·시스템 비밀번호로 32시간 내부 이동 → 12-20 16:40 UTC 차단.
#   W3C 계정 비밀번호 해시 디렉터리·내부 DB·메일함 등 유출로 간주, 전 계정 비밀번호 초기화.
# - GitHub Advisory GHSA-h42g-x9f9-rgvr (2026-12-22): CVSS 3.1 9.8 Critical, CVE 없음,
#   affected < 26.12.22, patched 26.12.22. 웹 서비스(nu.validator.servlet.Main, vnu.war,
#   Docker image, npm vnu-jar, vnu.jar)에 무인증 요청으로 명령 실행 + 로컬 파일 읽기.
#   schema·preset 파라미터가 임의 URL(data: 포함)을 받아 컴파일 → Schematron → Saxon 9.1
#   reflexive Java 확장 → java.lang.Runtime.exec(), unparsed-text().
#   Maven nu.validator:validator + 기본 Saxon-HE는 파일 읽기만 가능(Java 호출 거부).
#   CLI 단독은 영향 없음. 신뢰할 수 없는 URL을 CLI·SimpleDocumentValidator로 넘기는 래퍼는 영향.
# - 패치 26.12.22: 내장 프리셋만 허용, Schematron 제거, Saxon 제거. npm 12-22 09:44 UTC,
#   Maven 11:26 UTC, GitHub latest 12:53 UTC, ghcr.io latest 12:56 UTC 재빌드.
#   버전 태그 컨테이너(최신 24.10.17)는 전부 구버전 · Homebrew vnu는 12-22 19:10 UTC 기준 26.12.17.
# - 이 스크립트는 사건 재현이 아니라 내 저장소·매니페스트·로그에서 취약 버전과 이상 요청을
#   읽기 전용으로 검사한다. 아무것도 실행·전송·수정하지 않는다.
#
# 검사 항목:
#   (1) npm vnu-jar 버전 (package.json / lockfile) — 26.12.22 미만 경고
#   (2) Maven nu.validator:validator 버전 (pom.xml / build.gradle) — 26.12.22 미만 경고
#   (3) ghcr.io/validator/validator 컨테이너 태그 — 버전 태그(<26.12.22) 경고, latest는 확인 안내
#   (4) 웹 서비스 엔트리포인트(nu.validator.servlet.Main · vnu.war · vnu.jar) 노출 문자열
#   (5) 액세스 로그의 schema=/preset= 값: data: URL · s/c.validator.nu 밖 호스트 · 비표준 .sch
#   (6) 로그 본문의 Java 확장 흔적(unparsed-text( · java.lang.Runtime · java: namespace)
#   (7) --live: 실행 중 servlet.Main·validator/validator 컨테이너, latest 이미지 빌드 시각, 로컬 vnu --version
#
# 사용법:
#   bash check_vnu_exposure.sh --dir ./repo
#   bash check_vnu_exposure.sh --dir ./repo --log ./logs/access.log --json
#   bash check_vnu_exposure.sh --dir ./repo --live
#   bash check_vnu_exposure.sh --self-test
#
# 종료 코드: 0 = WARN/FAIL 없음(INFO만), 1 = WARN/FAIL 발견, 2 = 사용법/실행 오류

set -u
export LC_ALL="${LC_ALL:-C.utf8}"

JSON=0
SELF_TEST=0
QUIET=0
LIVE=0
DIRS=()
LOGS=()

usage() {
  sed -n '2,40p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --dir) DIRS+=("${2:-}"); [ -n "${2:-}" ] || { echo "--dir needs a path" >&2; exit 2; }; shift 2 ;;
    --log) LOGS+=("${2:-}"); [ -n "${2:-}" ] || { echo "--log needs a path" >&2; exit 2; }; shift 2 ;;
    --json) JSON=1; shift ;;
    --live) LIVE=1; shift ;;
    --self-test) SELF_TEST=1; shift ;;
    --quiet|-q) QUIET=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "unknown option: $1" >&2; usage >&2; exit 2 ;;
  esac
done

if [ "${#DIRS[@]}" -eq 0 ] && [ "${#LOGS[@]}" -eq 0 ]; then
  DIRS=(".")
fi

FINDINGS=0
INFOS=0
JSON_ITEMS=""
SCANNED=0
TEST_PASS=0
TEST_FAIL=0

json_escape() {
  printf '%s' "$1" | sed 's/\\/\\\\/g; s/"/\\"/g' | tr '\n' ' '
}

record() {
  local level="$1" check="$2" detail="$3"
  case "$level" in
    WARN|FAIL) FINDINGS=$((FINDINGS + 1)) ;;
    INFO) INFOS=$((INFOS + 1)) ;;
  esac
  if [ "$JSON" -eq 1 ]; then
    local comma=","
    [ -z "$JSON_ITEMS" ] && comma=""
    JSON_ITEMS="${JSON_ITEMS}${comma}{\"level\":\"${level}\",\"check\":\"${check}\",\"detail\":\"$(json_escape "$detail")\"}"
  else
    if [ "$QUIET" -eq 0 ] || [ "$level" != "INFO" ]; then
      printf '[%-4s] %-34s %s\n' "$level" "$check" "$detail"
    fi
  fi
}

emit_hits() {
  local text="$1" hit level rest check detail
  while IFS= read -r hit; do
    [ -n "$hit" ] || continue
    level="${hit%%|*}"
    rest="${hit#*|}"
    check="${rest%%|*}"
    detail="${rest#*|}"
    record "$level" "$check" "$detail"
  done <<< "$text"
}

# ------------------------------------------------------------------ version helpers
norm_ver() {
  local v="$1"
  v="${v#v}"; v="${v#V}"; v="${v%%-*}"
  printf '%s' "$v"
}

ver_lt() {
  [ "$1" != "$2" ] && [ "$(printf '%s\n%s\n' "$1" "$2" | sort -V | head -1)" = "$1" ]
}

FIXED="26.12.22"

# emit one line: WARN|vnu.*|detail  (or nothing) for a candidate version
vnu_ver_eval() {
  local v="$1" rel="$2" line="$3" kind="$4" check
  v="$(norm_ver "$v")"
  case "$kind" in
    npm) check="vnu.npm_vulnerable_version" ;;
    maven) check="vnu.maven_vulnerable_version" ;;
    container) check="vnu.container_vulnerable_tag" ;;
    local) check="vnu.local_vulnerable_version" ;;
    *) check="vnu.vulnerable_version" ;;
  esac
  if ver_lt "$v" "$FIXED"; then
    printf 'WARN|%s|%s: vnu %s — 26.12.22 미만. GHSA-h42g-x9f9-rgvr (CVSS 9.8) 원격 명령 실행·파일 읽기 (%s)\n' "$check" "$rel" "$v" "$line"
  elif [ "$v" = "$FIXED" ]; then
    : # fixed
  fi
}

# ------------------------------------------------------------------ npm
npm_versions() {
  local f="$1"
  {
    grep -oE 'vnu-jar[@"]?[^0-9]{0,14}[vV]?[0-9]{2}\.[0-9]{1,2}\.[0-9]{1,2}' "$f" 2>/dev/null \
      | grep -oE '[0-9]{2}\.[0-9]{1,2}\.[0-9]{1,2}'
    awk '
      /vnu-jar/ { hit = 8 }
      hit > 0 && /"version"[[:space:]]*:/ {
        if (match($0, /"[0-9][0-9]\.[0-9][0-9]?\.[0-9][0-9]?"/)) {
          s = substr($0, RSTART + 1, RLENGTH - 2); print s
        }
        hit = 0; next
      }
      hit > 0 { hit-- }
    ' "$f" 2>/dev/null
  } | sort -u
}

# ------------------------------------------------------------------ maven
maven_versions() {
  local f="$1"
  {
    grep -oE 'nu\.validator:validator:[0-9][^"'"'"' ,]*' "$f" 2>/dev/null \
      | sed -E 's/^.*validator://'
    awk '
      /<groupId>[[:space:]]*nu\.validator[[:space:]]*<\/groupId>/ { grp = 6 }
      /<artifactId>[[:space:]]*validator[[:space:]]*<\/artifactId>/ { if (grp > 0) art = 8 }
      art > 0 && /<version>[[:space:]]*[^<]+<\/version>/ {
        if (match($0, /<version>[vV]?[0-9][0-9]\.[0-9][0-9]?\.[0-9][0-9]?/)) {
          s = substr($0, RSTART, RLENGTH)
          sub(/^<version>[vV]?/, "", s); print s
        }
        art = 0; grp = 0; next
      }
      { if (grp > 0) grp--; if (art > 0) art-- }
    ' "$f" 2>/dev/null
  } | sort -u
}

# ------------------------------------------------------------------ container images
container_tags() {
  local f="$1"
  grep -oE '(ghcr\.io/validator/validator|validator/validator)(:[A-Za-z0-9._-]+)?' "$f" 2>/dev/null \
    | sed -E 's#^.*/validator/validator##' | sort -u
}

# ------------------------------------------------------------------ file scanners
scan_version_file() {
  local f="$1" rel="$2" v tag
  while IFS= read -r v; do
    [ -n "$v" ] || continue
    local line
    line="$(grep -nE 'vnu-jar' "$f" 2>/dev/null | head -1 | head -c 180)"
    vnu_ver_eval "$v" "$rel" "$line" npm
  done < <(npm_versions "$f")

  while IFS= read -r v; do
    [ -n "$v" ] || continue
    local line
    line="$(grep -nE 'nu\.validator|validator' "$f" 2>/dev/null | head -1 | head -c 180)"
    vnu_ver_eval "$v" "$rel" "$line" maven
  done < <(maven_versions "$f")

  while IFS= read -r tag; do
    [ -n "$tag" ] || continue
    local t="${tag#:}"
    case "$t" in
      "")
        printf 'INFO|vnu.container_latest_check|%s: validator/validator 이미지(태그 없음) — 2026-12-22 12:56 UTC 이후 빌드인지 확인하고 digest로 고정하세요\n' "$rel" ;;
      latest)
        printf 'INFO|vnu.container_latest_check|%s: validator/validator:latest — 태그만으로는 판별 불가. 2026-12-22 12:56 UTC 이후 재빌드 이미지인지 확인 (--live로 빌드 시각 점검)\n' "$rel" ;;
      *)
        case "$t" in
          [0-9]*.[0-9]*)
            vnu_ver_eval "$t" "$rel" "image tag :$t" container ;;
          *)
            printf 'INFO|vnu.container_tag_info|%s: validator/validator:%s — 26.12.22 이상 자체 빌드/태그인지 확인하세요\n' "$rel" "$t" ;;
        esac ;;
    esac
  done < <(container_tags "$f")
}

scan_service_markers() {
  local f="$1" rel="$2"
  if grep -qE 'nu\.validator\.servlet\.Main' "$f" 2>/dev/null; then
    printf 'WARN|vnu.servlet_main_reference|%s: nu.validator.servlet.Main — 웹 서비스로 실행되는 vnu. 26.12.22 이상인지 확인하고 공개 노출을 막으세요\n' "$rel"
  fi
  if grep -qE 'vnu\.war' "$f" 2>/dev/null; then
    printf 'WARN|vnu.war_reference|%s: vnu.war — 서블릿 컨테이너에 배포된 vnu. 26.12.22 이상인지 확인하세요\n' "$rel"
  fi
  if grep -qE 'vnu\.jar|vnu-jar|ghcr\.io/validator/validator' "$f" 2>/dev/null; then
    :
  fi
}

# ------------------------------------------------------------------ access-log scanner
scan_log_file() {
  local f="$1" rel="$2"
  awk -v REL="$rel" '
    BEGIN { IGNORECASE = 1 }
    function norm(s) {
      gsub(/%3[aA]/, ":", s)
      gsub(/%2[fF]/, "/", s)
      gsub(/%20/, " ", s)
      gsub(/\+/, " ", s)
      gsub(/%2[bB]/, " ", s)
      return s
    }
    {
      low = tolower($0)
      pos = 1
      while (match(substr(low, pos), /(schema|preset)=("[^"]*"|[^&"[:space:]<]+)/)) {
        st = pos + RSTART - 1
        seg = substr($0, st, RLENGTH)
        pos = st + RLENGTH
        val = seg
        sub(/^[^=]*=/, "", val)
        gsub(/"/, "", val)
        val = norm(val)
        n = split(val, toks, /[ ,]+/)
        for (i = 1; i <= n; i++) {
          u = toks[i]
          if (u == "") continue
          lu = tolower(u)
          if (lu ~ /^data:/) {
            dcnt++; if (dex == "") dex = substr(lu, 1, 90)
          } else if (lu ~ /^https?:\/\//) {
            if (lu !~ /^https?:\/\/(s|c)\.validator\.nu\//) {
              ecnt++; if (eex == "") eex = substr(lu, 1, 90)
            }
            if (lu ~ /\.sch(\?|$)/ && lu != "http://s.validator.nu/html5/assertions.sch" && lu != "https://s.validator.nu/html5/assertions.sch") {
              scnt++; if (sex == "") sex = substr(lu, 1, 90)
            }
          } else if (lu !~ /^-+$/ && lu != "none" && lu != "true" && lu != "false") {
            ecnt++; if (eex == "") eex = substr(lu, 1, 90)
          }
        }
      }
    }
    END {
      if (dcnt > 0) printf "WARN|vnu.log_data_url|%s: schema=/preset= 값에 data: URL %d건 (예: %s) — 정상 프리셋은 data:를 쓰지 않습니다\n", REL, dcnt, dex
      if (ecnt > 0) printf "WARN|vnu.log_external_schema|%s: s.validator.nu·c.validator.nu 밖의 schema/preset 값 %d건 (예: %s)\n", REL, ecnt, eex
      if (scnt > 0) printf "WARN|vnu.log_custom_schematron|%s: 비표준 .sch 스키마 요청 %d건 (예: %s) — Schematron이 코드 실행 경로\n", REL, scnt, sex
    }
  ' "$f" 2>/dev/null

  if grep -qiE 'unparsed-text\(|java\.lang\.runtime|java:[a-z]+\.' "$f" 2>/dev/null; then
    printf 'WARN|vnu.log_java_xpath|%s: 로그 본문에 unparsed-text()·java.lang.Runtime·java: 네임스페이스 흔적\n' "$rel"
  fi
}

scan_config_file() {
  local f="$1" rel="$2"
  scan_version_file "$f" "$rel"
  scan_service_markers "$f" "$rel"
}

scan_all() {
  local d f rel
  for d in "${DIRS[@]}"; do
    if [ -f "$d" ]; then
      case "$d" in
        *.log|*.log.*) scan_log_file "$d" "$d" ;;
        *) scan_config_file "$d" "$d" ;;
      esac
      continue
    fi
    while IFS= read -r -d '' f; do
      rel="${f#./}"
      case "/$rel/" in
        */.git/*|*/node_modules/*|*/vendor/*|*/.next/*|*/dist/*|*/build/*|*/.cache/*) continue ;;
      esac
      scan_config_file "$d/$rel" "$rel"
    done < <(cd "$d" && find . -type f -size -2M ! -path '*/.git/*' ! -path '*/node_modules/*' ! -path '*/vendor/*' ! -path '*/.next/*' ! -path '*/dist/*' -print0 2>/dev/null)

    while IFS= read -r -d '' f; do
      rel="${f#./}"
      case "/$rel/" in
        */.git/*|*/node_modules/*|*/vendor/*) continue ;;
      esac
      scan_log_file "$d/$rel" "$rel"
    done < <(cd "$d" && find . -type f \( -name '*.log' -o -name '*.log.*' -o -name '*access*log*' \) ! -path '*/.git/*' -print0 2>/dev/null)
  done

  for f in "${LOGS[@]}"; do
    [ -f "$f" ] && scan_log_file "$f" "$f"
  done
}

count_text_files() {
  local d c=0 f
  for d in "${DIRS[@]}"; do
    if [ -f "$d" ]; then c=$((c + 1)); continue; fi
    c=$((c + $(cd "$d" && find . -type f -size -2M ! -path '*/.git/*' ! -path '*/node_modules/*' ! -path '*/vendor/*' ! -path '*/.next/*' ! -path '*/dist/*' | wc -l)))
  done
  for f in "${LOGS[@]}"; do [ -f "$f" ] && c=$((c + 1)); done
  echo "$c"
}

# ------------------------------------------------------------------ live checks (optional)
live_checks() {
  if command -v ps >/dev/null 2>&1; then
    if ps -eo args 2>/dev/null | grep -q '[n]u.validator.servlet.Main'; then
      record WARN "vnu.live_servlet_running" "실행 중인 nu.validator.servlet.Main 프로세스 — 서비스로 노출된 vnu 26.12.22 확인"
    fi
  fi
  if command -v docker >/dev/null 2>&1; then
    local img
    while IFS= read -r img; do
      [ -n "$img" ] || continue
      record WARN "vnu.live_container" "실행 중 validator/validator 컨테이너: $img — 26.12.22 이상·latest 빌드 시각 확인"
    done < <(docker ps --format '{{.Image}}' 2>/dev/null | grep -i 'validator/validator' | sort -u)
    local created
    created="$(docker image inspect ghcr.io/validator/validator:latest --format '{{.Created}}' 2>/dev/null | head -1)"
    if [ -n "$created" ]; then
      case "$created" in
        2026-12-22T1[2-9]:*|2026-12-2[3-9]*|2027-*|2028-*|2029-*)
          record INFO "vnu.live_image_created" "ghcr.io/validator/validator:latest Created=$created (2026-12-22 12:56 UTC 이후)" ;;
        *)
          record WARN "vnu.live_image_before_fix" "ghcr.io/validator/validator:latest Created=$created — 2026-12-22 12:56 UTC 이전 빌드로 보임. docker pull 또는 재빌드" ;;
      esac
    fi
  fi
  if command -v vnu >/dev/null 2>&1; then
    local out v
    out="$(vnu --version 2>&1 | head -1)"
    v="$(printf '%s' "$out" | grep -oE '[0-9]{2}\.[0-9]{1,2}\.[0-9]{1,2}' | head -1)"
    if [ -n "$v" ]; then
      local hits
      hits="$(vnu_ver_eval "$v" "local vnu --version" "$out" local)"
      [ -n "$hits" ] && emit_hits "$hits"
    fi
  fi
}

# ------------------------------------------------------------------ self-test
assert_eq() { local name="$1" got="$2" want="$3"; if [ "$got" = "$want" ]; then TEST_PASS=$((TEST_PASS + 1)); else TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: got [$got] want [$want]"; fi; }
assert_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_PASS=$((TEST_PASS + 1)) ;; *) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: missing [$needle]" ;; esac; }
assert_not_contains() { local name="$1" hay="$2" needle="$3"; case "$hay" in *"$needle"*) TEST_FAIL=$((TEST_FAIL + 1)); echo "FAIL $name: unexpected [$needle]" ;; *) TEST_PASS=$((TEST_PASS + 1)) ;; esac; }

run_self_test() {
  local tmp out rc
  tmp="$(mktemp -d)"
  mkdir -p "$tmp/repo" "$tmp/clean"

  cat > "$tmp/repo/package.json" <<'JSON'
{
  "name": "html-lint-service",
  "devDependencies": {
    "vnu-jar": "^26.12.17"
  }
}
JSON

  cat > "$tmp/repo/package-lock.json" <<'JSON'
{
  "packages": {
    "node_modules/vnu-jar": {
      "version": "26.12.17",
      "resolved": "https://registry.npmjs.org/vnu-jar/-/vnu-jar-26.12.17.tgz"
    }
  }
}
JSON

  cat > "$tmp/repo/pom.xml" <<'XML'
<project>
  <dependencies>
    <dependency>
      <groupId>nu.validator</groupId>
      <artifactId>validator</artifactId>
      <version>26.12.17</version>
    </dependency>
  </dependencies>
</project>
XML

  cat > "$tmp/repo/docker-compose.yml" <<'YML'
services:
  checker:
    image: ghcr.io/validator/validator:24.10.17
    ports:
      - "8888:8888"
  checker-latest:
    image: ghcr.io/validator/validator:latest
YML

  cat > "$tmp/repo/app.env" <<'ENV'
VNU_ENTRYPOINT=nu.validator.servlet.Main
LEGACY_WAR=/opt/tomcat/webapps/vnu.war
ENV

  cat > "$tmp/repo/access.log" <<'LOG'
10.0.0.5 - - [19/Dec/2026:10:00:00 +0000] "GET /?doc=https%3A%2F%2Fexample.com%2F&preset=http%3A%2F%2Fs.validator.nu%2Fhtml5%2Fpresets.txt HTTP/1.1" 200 512
10.0.0.9 - - [19/Dec/2026:10:01:00 +0000] "POST /?schema=data%3Atext%2Fxml%3Csch%20xmlns%3D%22http%3A%2F%2Fschema%2F%22%3E HTTP/1.1" 200 290
10.0.0.9 - - [19/Dec/2026:10:02:00 +0000] "GET /?schema=https%3A%2F%2Fevil.example%2Fx.sch HTTP/1.1" 200 100
10.0.0.9 - - [19/Dec/2026:10:03:00 +0000] "GET /?preset=http%3A%2F%2Fs.validator.nu%2Fcustom.sch HTTP/1.1" 200 100
10.0.0.9 - - [19/Dec/2026:10:04:00 +0000] "POST / HTTP/1.1" 200 100 xpath=unparsed-text('file:///etc/passwd')
LOG

  cat > "$tmp/clean/package.json" <<'JSON'
{
  "name": "clean",
  "devDependencies": {
    "vnu-jar": "26.12.22"
  }
}
JSON

  cat > "$tmp/clean/pom.xml" <<'XML'
<project>
  <dependencies>
    <dependency>
      <groupId>nu.validator</groupId>
      <artifactId>validator</artifactId>
      <version>26.12.22</version>
    </dependency>
  </dependencies>
</project>
XML

  cat > "$tmp/clean/docker-compose.yml" <<'YML'
services:
  checker:
    image: ghcr.io/validator/validator:latest
YML

  cat > "$tmp/clean/access.log" <<'LOG'
10.0.0.5 - - [23/Dec/2026:10:00:00 +0000] "GET /?doc=https%3A%2F%2Fexample.com%2F&preset=http%3A%2F%2Fs.validator.nu%2Fhtml5%2Fpresets.txt HTTP/1.1" 200 512
10.0.0.5 - - [23/Dec/2026:10:01:00 +0000] "GET /?preset=http%3A%2F%2Fc.validator.nu%2Fhtml5%2Fpresets.txt HTTP/1.1" 200 512
LOG

  # --- version compare helpers
  assert_eq "verlt-1" "$(ver_lt 26.12.17 26.12.22 && echo yes || echo no)" "yes"
  assert_eq "verlt-2" "$(ver_lt 26.12.22 26.12.22 && echo yes || echo no)" "no"
  assert_eq "verlt-3" "$(ver_lt 24.10.17 26.12.22 && echo yes || echo no)" "yes"
  assert_eq "verlt-4" "$(ver_lt 26.12.23 26.12.22 && echo yes || echo no)" "no"

  # --- direct eval
  out="$(vnu_ver_eval 26.12.17 pkg/package.json "line" npm)"
  assert_contains "eval-npm-warn" "$out" "vnu.npm_vulnerable_version"
  out="$(vnu_ver_eval 26.12.22 pkg/package.json "line" npm)"
  assert_not_contains "eval-npm-fixed" "$out" "WARN"
  out="$(vnu_ver_eval 26.12.17 pom.xml "line" maven)"
  assert_contains "eval-maven-warn" "$out" "vnu.maven_vulnerable_version"
  out="$(vnu_ver_eval 24.10.17 docker-compose.yml "line" container)"
  assert_contains "eval-container-warn" "$out" "vnu.container_vulnerable_tag"

  # --- direct extractors
  out="$(npm_versions "$tmp/repo/package.json")"
  assert_contains "npm-extract-pkg" "$out" "26.12.17"
  out="$(npm_versions "$tmp/repo/package-lock.json")"
  assert_contains "npm-extract-lock" "$out" "26.12.17"
  out="$(maven_versions "$tmp/repo/pom.xml")"
  assert_contains "maven-extract" "$out" "26.12.17"
  out="$(container_tags "$tmp/repo/docker-compose.yml")"
  assert_contains "tag-version" "$out" ":24.10.17"
  assert_contains "tag-latest" "$out" ":latest"

  # --- log scanner direct
  out="$(scan_log_file "$tmp/repo/access.log" "access.log")"
  assert_contains "log-data-url" "$out" "vnu.log_data_url"
  assert_contains "log-external" "$out" "vnu.log_external_schema"
  assert_contains "log-custom-sch" "$out" "vnu.log_custom_schematron"
  assert_contains "log-java-xpath" "$out" "vnu.log_java_xpath"
  assert_not_contains "log-normal-preset-not-flagged" "$(scan_log_file "$tmp/clean/access.log" "access.log")" "WARN"

  # --- service markers
  out="$(scan_service_markers "$tmp/repo/app.env" "app.env")"
  assert_contains "svc-servlet" "$out" "vnu.servlet_main_reference"
  assert_contains "svc-war" "$out" "vnu.war_reference"

  # --- end-to-end dirty
  out="$(bash "$0" --dir "$tmp/repo" --json 2>/dev/null)"; rc=$?
  assert_eq "exit-1-dirty" "$rc" "1"
  assert_contains "json-ok-false" "$out" '"ok":false'
  assert_contains "e2e-npm" "$out" "vnu.npm_vulnerable_version"
  assert_contains "e2e-maven" "$out" "vnu.maven_vulnerable_version"
  assert_contains "e2e-container" "$out" "vnu.container_vulnerable_tag"
  assert_contains "e2e-latest-info" "$out" "vnu.container_latest_check"
  assert_contains "e2e-servlet" "$out" "vnu.servlet_main_reference"
  assert_contains "e2e-logdata" "$out" "vnu.log_data_url"
  assert_contains "e2e-logexternal" "$out" "vnu.log_external_schema"

  # --- end-to-end clean
  out="$(bash "$0" --dir "$tmp/clean" --json 2>/dev/null)"; rc=$?
  assert_eq "exit-0-clean" "$rc" "0"
  assert_contains "json-ok-true" "$out" '"ok":true'
  assert_not_contains "clean-no-warn" "$out" '"level":"WARN"'

  # --- explicit --log
  out="$(bash "$0" --log "$tmp/repo/access.log" --json 2>/dev/null)"; rc=$?
  assert_eq "exit-1-log-only" "$rc" "1"
  assert_contains "e2e-log-only-data" "$out" "vnu.log_data_url"

  # --- usage errors
  bash "$0" --dir "$tmp/does-not-exist" >/dev/null 2>&1; rc=$?
  assert_eq "exit-2-missing-dir" "$rc" "2"
  bash "$0" --nope >/dev/null 2>&1; rc=$?
  assert_eq "exit-2-bad-option" "$rc" "2"
  bash "$0" --help >/dev/null 2>&1; rc=$?
  assert_eq "exit-0-help" "$rc" "0"

  rm -rf "$tmp"
  printf 'self-test: %d/%d passed\n' "$TEST_PASS" "$((TEST_PASS + TEST_FAIL))"
  [ "$TEST_FAIL" -eq 0 ]
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

# ------------------------------------------------------------------ live checks
for p in "${DIRS[@]}" "${LOGS[@]}"; do
  if [ ! -d "$p" ] && [ ! -f "$p" ]; then
    echo "not a directory or file: $p" >&2
    exit 2
  fi
done
for f in "${LOGS[@]}"; do
  if [ ! -f "$f" ]; then echo "not a file: $f" >&2; exit 2; fi
done

HITS="$(scan_all)"
emit_hits "$HITS"
if [ "$LIVE" -eq 1 ]; then
  live_checks
fi
SCANNED="$(count_text_files)"
record INFO "scan.files" "$SCANNED file(s) scanned under: ${DIRS[*]:-} ${LOGS[*]:-}"

if [ "$JSON" -eq 1 ]; then
  if [ "$FINDINGS" -gt 0 ]; then OK=false; else OK=true; fi
  printf '{"ok":%s,"findings":%d,"infos":%d,"scanned":%d,"items":[%s]}\n' "$OK" "$FINDINGS" "$INFOS" "$SCANNED" "$JSON_ITEMS"
else
  printf 'summary: %d warning(s), %d info, %d file(s) scanned\n' "$FINDINGS" "$INFOS" "$SCANNED"
fi

[ "$FINDINGS" -gt 0 ] && exit 1
exit 0
