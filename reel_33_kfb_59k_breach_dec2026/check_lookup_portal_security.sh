#!/usr/bin/env bash
# check_lookup_portal_security.sh — 읽기 전용 조회·업무지원 포털 보안 설정 점검
#
# 배경: 2026-12-24 은행연합회 대출모집인 조회 시스템 외부 침해 보도
#   은행연합회는 12월 21일 외부에서 비정상적인 방법으로 대출모집인 조회 시스템에 접근해
#   대출모집인 약 5만 9천 명의 개인정보(성명·주민등록번호·휴대전화번호·등록번호·금융회사
#   소속·계약정보·주소, 일부 등록심사 증빙서류 기재사항)가 유출됐다고 12월 24일 공지했다.
#   공지 기준 대응은 공격 IP 차단·모니터링 강화·취약점 점검이다.
#   조회·검색·업무지원용 경로가 인증 없이 열려 있지 않은지, 호출량 제한이 걸려 있는지,
#   주민등록번호 같은 PII가 로그·응답 설정에 그대로 남지 않는지 정적으로 확인하는 보조 도구다.
#
# 이 스크립트는 아무것도 바꾸지 않습니다. 지정한 경로의 텍스트 파일만 읽고,
#   로그·내보내기·설정 파일의 주민등록번호 패턴, 요청 본문·헤더 로깅, 인증·호출량 제한 없는
#   조회(lookup/loan/consultant/search/member) 경로, 마스킹 끔 설정, CORS 전체 허용, DEBUG 켬을 찾습니다.
#   사용법:
#     ./check_lookup_portal_security.sh                 # 현재 디렉터리 스캔
#     ./check_lookup_portal_security.sh /srv/app /etc/nginx
#     ./check_lookup_portal_security.sh --json
#     ./check_lookup_portal_security.sh --self-test     # 탐지 규칙 자체 점검 (21/21)
#
# 종료 코드: 0 발견 없음 / 1 위험·경고 발견 / 2 읽지 못한 파일 있음 / 3 사용법 오류

set -u

usage() { sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'; }

PYBIN="python3"
if ! command -v "$PYBIN" >/dev/null 2>&1; then
  echo "python3가 필요합니다." >&2
  exit 2
fi

for a in "$@"; do
  case "$a" in
    -h|--help) usage; exit 0 ;;
    --self-test|--json|--quiet|--) ;;
    -*) echo "알 수 없는 옵션: $a" >&2; usage; exit 3 ;;
  esac
done

"$PYBIN" - "$@" <<'PY'
import os, re, sys, json, tempfile, shutil

RRN_RE = re.compile(r"(?<!\d)\d{6}\s?[-\u2010-\u2015]\s?\d{7}(?!\d)")
RRN_LABEL_RE = re.compile(r"(?:주민(?:등록)?번호|resident[_ ]?(?:registration[_ ]?)?(?:number|no|num)|rrn)\s*[:=]\s*\d{6}")
REQUEST_LOG_KW = ("$request_body", "$http_authorization", "$arg_", "$cookie_", "$http_cookie",
                  "$args", "$request_headers", "%{request_body}")
LOOKUP_PATH = re.compile(
    r"(?i)(^/|\b)(lookup|look-up|loan|loans|consultant|consultants|search|query|member|members)"
    r"(\b|/|$|\?|-|_)"
)
DEBUG_RE = re.compile(
    r"(?i)(^\s*DEBUG\s*[:=]\s*(true|1)\s*$|\bDEBUG\s*=\s*True\b|^\s*NODE_ENV\s*=\s*development\s*$)"
)
MASK_OFF_RE = re.compile(
    r"(?i)(mask(?:ing)?[._-]?(?:enabled|on)\s*[:=]\s*(false|off|0)\b|"
    r"pii[._-]?mask\w*\s*[:=]\s*(false|off|0)\b|"
    r"rrn[._-]?mask\w*\s*[:=]\s*(false|off|0)\b|"
    r"MASK_PII\s*[:=]\s*(false|off|0)\b)"
)
CORS_ANY_RE = re.compile(
    r"(?i)(access-control-allow-origin\s*[:=]\s*\*|add_header\s+Access-Control-Allow-Origin\s+\*|allowed-origins\s*[:=]\s*\*)"
)
LIMIT_KW = ("limit_req", "limit_conn", "ratelimit", "rate_limit", "rate-limit", "throttl")

TEXT_EXT = {".txt", ".log", ".out", ".jsonl", ".json", ".csv", ".tsv", ".sql", ".dump",
            ".yml", ".yaml", ".ini", ".conf", ".cfg", ".env", ".properties", ".toml",
            ".xml", ".md", ".py", ".js", ".ts", ".java", ".kt", ".php", ".rb", ".go",
            ".cs", ".sh", ".tf", ".template", ".htm", ".html"}
CODE_EXT = {".py", ".js", ".ts", ".java", ".kt", ".php", ".rb", ".go", ".cs", ".sh"}
CONF_EXT = {".conf", ".cfg", ".ini", ".env", ".properties", ".yaml", ".yml", ".json",
            ".toml", ".xml", ".tf", ".template"}
SKIP_DIRS = {".git", "node_modules", ".venv", "venv", "__pycache__", ".cache", "dist", "build"}
MAX_BYTES = 2_000_000


def read_text(path):
    with open(path, "rb") as fh:
        data = fh.read(MAX_BYTES)
    return data.decode("utf-8", errors="replace")


def classify(path):
    base = os.path.basename(path).lower()
    ext = os.path.splitext(base)[1].lower()
    pathlow = path.replace("\\", "/").lower()
    code = ext in CODE_EXT
    is_log = (not code) and (
        ext in (".log", ".out", ".jsonl")
        or "log" in base or "/log/" in pathlow or "/logs/" in pathlow
    )
    is_export = ext in (".csv", ".tsv", ".sql", ".dump") or any(
        w in base for w in ("export", "backup", "dump"))
    is_conf = (ext in CONF_EXT) or base in ("nginx.conf", ".env") or (
        "nginx" in base and ext in (".conf", ".template"))
    return ext, is_log, is_export, is_conf


def nginx_locations(text):
    out = []
    for m in re.finditer(r"(?im)^\s*location\s+([^\s{]+)\s*\{", text):
        path = m.group(1).strip("\"'")
        i = m.end() - 1
        depth = 0
        for j in range(i, len(text)):
            ch = text[j]
            if ch == "{":
                depth += 1
            elif ch == "}":
                depth -= 1
                if depth == 0:
                    out.append((m.start(), path, text[i + 1:j]))
                    break
    return out


def apache_locations(text):
    out = []
    for m in re.finditer(r"(?is)<Location\s+\"?([^\">]+)\"?\s*>(.*?)</Location>", text):
        out.append((m.start(), m.group(1), m.group(2)))
    return out


def block_protected(block):
    low = block.lower()
    if re.search(r"auth_basic\s+off", low):
        return False
    if re.search(r"auth_basic\s+[\"']", low):
        return True
    if re.search(r"auth_request\s+\S", low):
        return True
    if re.search(r"\brequire\s+\S", low) or re.search(r"\bauthtype\s+\S", low):
        return True
    if re.search(r"\ballow\s+\S", low) and re.search(r"\bdeny\s+\S", low):
        return True
    if re.search(r"\breturn\s+(403|404|444)\b", low):
        return True
    if re.search(r"^\s*internal\s*;", low, re.M):
        return True
    return False


def block_limited(block):
    low = block.lower()
    return any(k in low for k in LIMIT_KW)


def scan_file(path):
    findings = []
    base = os.path.basename(path)
    ext, is_log, is_export, is_conf = classify(path)
    try:
        text = read_text(path)
    except Exception:
        raise
    lines = text.splitlines()

    for i, ln in enumerate(lines, 1):
        low = ln.lower()
        if is_log or is_export:
            if RRN_RE.search(ln) or RRN_LABEL_RE.search(ln):
                findings.append(("위험", "RRN-IN-LOG", i, ln.strip()[:140]))
        if is_conf:
            for kw in REQUEST_LOG_KW:
                if kw in low:
                    findings.append(("위험", "REQUEST-LOG-PII", i, ln.strip()[:140]))
                    break
            if DEBUG_RE.search(ln):
                findings.append(("경고", "DEBUG-ON", i, ln.strip()[:140]))
            if MASK_OFF_RE.search(ln):
                findings.append(("경고", "MASKING-OFF", i, ln.strip()[:140]))
            if CORS_ANY_RE.search(ln):
                findings.append(("경고", "CORS-ANY", i, ln.strip()[:140]))

    if is_conf and ("nginx" in base or ext in (".conf", ".template") or "<Location" in text):
        for (pos, lpath, block) in nginx_locations(text):
            if LOOKUP_PATH.search(lpath):
                lno = text[:pos].count("\n") + 1
                if not block_protected(block):
                    findings.append(("위험", "LOOKUP-PATH-PUBLIC", lno,
                                     f"location {lpath} — 인증·IP 통제 없음"))
                if not block_limited(block):
                    findings.append(("경고", "LOOKUP-NO-RATELIMIT", lno,
                                     f"location {lpath} — limit_req/limit_conn 없음"))
        for (pos, lpath, block) in apache_locations(text):
            if LOOKUP_PATH.search(lpath):
                lno = text[:pos].count("\n") + 1
                if not block_protected(block):
                    findings.append(("위험", "LOOKUP-PATH-PUBLIC", lno,
                                     f"<Location {lpath}> — 인증·IP 통제 없음"))
                if not block_limited(block):
                    findings.append(("경고", "LOOKUP-NO-RATELIMIT", lno,
                                     f"<Location {lpath}> — 호출량 제한 없음"))

    seen, out = set(), []
    for f in findings:
        k = (f[1], f[2])
        if k in seen:
            continue
        seen.add(k)
        out.append(f)
    return out


def iter_files(paths):
    for p in paths:
        if os.path.isfile(p):
            yield p
        elif os.path.isdir(p):
            for root, dirs, files in os.walk(p):
                dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
                for f in files:
                    fp = os.path.join(root, f)
                    ext = os.path.splitext(f)[1].lower()
                    if ext in TEXT_EXT or f in (".env", "Dockerfile") or "nginx" in f.lower() \
                            or "log" in f.lower():
                        yield fp


def self_test():
    tmp = tempfile.mkdtemp(prefix="lookup_portal_selftest_")
    eq = "="
    rrn = "900101" + "-" + "1234567"
    rrn2 = "850505" + " " + "2345678"
    cases = {
        "bad_lookup.log": (
            "2026-12-21 03:12:45 INFO lookup member " + rrn + "\n", "RRN-IN-LOG"),
        "bad_lookup2.log": (
            "2026-12-21 03:13:01 INFO 주민등록번호" + eq + "800202-3456789\n", "RRN-IN-LOG"),
        "bad_export.csv": (
            "name,rrn\nkim," + rrn + "\n", "RRN-IN-LOG"),
        "good_masked.log": (
            "2026-12-21 03:12:45 INFO lookup member 900101-1******\n", None),
        "good_readme.md": (
            "예시 문서: 주민등록번호" + eq + "900101-1234567 (설명용)\n", None),
        "bad_nginx_lookup.conf": (
            "server {\n  location /lookup {\n    proxy_pass http://127.0.0.1:8080;\n  }\n}\n",
            "LOOKUP-PATH-PUBLIC"),
        "bad_nginx_api.conf": (
            "server {\n  location /api/loan/consultant {\n    proxy_pass http://127.0.0.1:8080;\n  }\n}\n",
            "LOOKUP-PATH-PUBLIC"),
        "bad_nginx_nolimit.conf": (
            "server {\n  location /lookup {\n    auth_basic \"restricted\";\n"
            "    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", "LOOKUP-NO-RATELIMIT"),
        "bad_apache_lookup.conf": (
            "<Location \"/loan/search\">\n  ProxyPass http://127.0.0.1:8080\n</Location>\n",
            "LOOKUP-PATH-PUBLIC"),
        "bad_log_format.conf": (
            "http {\n  log_format main '$remote_addr \"$request\" $request_body';\n"
            "  access_log /var/log/nginx/access.log main;\n}\n", "REQUEST-LOG-PII"),
        "bad_log_args.conf": (
            "http {\n  log_format main '$remote_addr $args';\n}\n", "REQUEST-LOG-PII"),
        "bad_mask_off.yml": ("pii:\n  masking.enabled" + eq + "false\n", "MASKING-OFF"),
        "bad_mask_env.env": ("MASK_PII" + eq + "off\n", "MASKING-OFF"),
        "bad_cors.conf": (
            "server {\n  add_header Access-Control-Allow-Origin *;\n}\n", "CORS-ANY"),
        "bad_debug.env": ("DEBUG" + eq + "true\n", "DEBUG-ON"),
        "bad_node.env": ("NODE_ENV" + eq + "development\n", "DEBUG-ON"),
        "good_nginx_lookup.conf": (
            "limit_req_zone $binary_remote_addr zone=lookup:10m rate=5r/m;\n"
            "server {\n  location /lookup {\n    auth_basic \"restricted\";\n"
            "    limit_req zone=lookup burst=10 nodelay;\n"
            "    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_nginx_internal.conf": (
            "server {\n  location /api/lookup {\n    internal;\n"
            "    limit_conn lookup 5;\n    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_nginx_ip.conf": (
            "server {\n  location /loan {\n    allow 10.0.0.0/8;\n    deny all;\n"
            "    limit_req zone=lookup burst=5 nodelay;\n"
            "    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_app.log": ("2026-12-21 INFO lookup count" + eq + "12 rrn_hash=9f86d081\n", None),
    }
    ok = total = 0
    for name, (content, expect_rule) in cases.items():
        with open(os.path.join(tmp, name), "w", encoding="utf-8") as fh:
            fh.write(content)
        got = [f[1] for f in scan_file(os.path.join(tmp, name))]
        total += 1
        good = (len(got) == 0) if expect_rule is None else (expect_rule in got)
        if good:
            ok += 1
        else:
            print(f"  FAIL {name}: expected {expect_rule}, got {got}")
    all_files = list(iter_files([tmp]))
    found = {}
    for fp in all_files:
        for f in scan_file(fp):
            found.setdefault(os.path.basename(fp), []).append(f[1])
    total += 1
    if len(all_files) == len(cases) and "bad_lookup.log" in found and "good_readme.md" not in found:
        ok += 1
    else:
        print("  FAIL integrated scan", len(all_files), found)
    shutil.rmtree(tmp, ignore_errors=True)
    print(f"self-test: {ok}/{total} 통과")
    return 0 if ok == total else 1


if "--self-test" in sys.argv:
    sys.exit(self_test())

as_json = "--json" in sys.argv
quiet = "--quiet" in sys.argv
args = [a for a in sys.argv[1:] if not a.startswith("-")]
if not args:
    args = ["."]
files = list(iter_files(args))
risks, warns, errors = [], [], []
for fp in files:
    try:
        for (sev, rule, lno, ex) in scan_file(fp):
            item = (sev, rule, fp, lno, ex)
            (risks if sev == "위험" else warns).append(item)
    except Exception as e:  # noqa
        errors.append((fp, str(e)))

if as_json:
    print(json.dumps({
        "targets": args, "scanned_files": len(files),
        "risks": [{"rule": r[1], "file": r[2], "line": r[3], "excerpt": r[4]} for r in risks],
        "warnings": [{"rule": r[1], "file": r[2], "line": r[3], "excerpt": r[4]} for r in warns],
        "errors": [{"file": e[0], "error": e[1]} for e in errors],
    }, ensure_ascii=False, indent=2))
else:
    if not quiet:
        print("── 조회·업무지원 포털 보안 설정 점검 ──────────────────────")
        print(f"대상: {' '.join(args)}  ·  스캔 파일 {len(files)}개")
        print()
        for tag, arr in (("위험", risks), ("경고", warns)):
            for (sev, rule, fp, lno, ex) in arr:
                print(f"[{tag}] {rule:<20} {fp}:{lno}")
                print(f"        {ex}")
        for fp, err in errors:
            print(f"[오류] {fp}: {err}")
        print()
    print(f"요약: 위험 {len(risks)} · 경고 {len(warns)} · 읽기 오류 {len(errors)}")
    if risks or warns:
        print("조치: 조회 경로에 인증·IP 허용목록·호출량 제한을 걸고, 로그·응답에서 주민등록번호를")
        print("      마스킹·토큰화하세요. 이상 IP 차단 뒤에는 세션·API 키·권한을 전수 점검하세요.")
sys.exit(1 if (risks or warns) else (2 if errors else 0))
PY
