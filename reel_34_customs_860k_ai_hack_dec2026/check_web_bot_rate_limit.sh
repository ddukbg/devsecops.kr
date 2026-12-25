#!/usr/bin/env bash
# check_web_bot_rate_limit.sh — 읽기 전용 공공 웹(세관신고·민원 접수) 봇·호출량·PII 설정 점검
#
# 배경: 2026-12-25 관세청 보도자료 — 여행자 휴대품 세관신고 웹에서 인공지능(AI)을 활용한
#   해킹으로 판단되는 비정상적 접근을 12월 22일 확인해 즉시 긴급 차단했고, 약 86만 명의
#   정보(성명·생년월일·여권번호 앞 3자리·일부 세관신고 내역·동반 가족 수·승무원 여부)가
#   노출된 것으로 추정된다고 밝혔다.
#   공개 신고·조회 경로에 호출량 제한과 봇 차단이 걸려 있는지, 요청 본문·여권번호·주민등록번호가
#   로그·응답 설정에 그대로 남지 않는지 정적으로 확인하는 보조 도구다.
#
# 이 스크립트는 아무것도 바꾸지 않습니다. 지정한 경로의 텍스트 파일만 읽고,
#   로그·내보내기 파일의 주민등록번호·여권번호 패턴, 요청 본문·헤더 로깅, 호출량 제한·봇 차단이
#   없는 신고·통관(declare/customs/traveler/passenger/baggage/clearance) 경로, 마스킹 끔 설정,
#   CORS 전체 허용, DEBUG 켬을 찾습니다.
#   사용법:
#     ./check_web_bot_rate_limit.sh                 # 현재 디렉터리 스캔
#     ./check_web_bot_rate_limit.sh /srv/app /etc/nginx
#     ./check_web_bot_rate_limit.sh --json
#     ./check_web_bot_rate_limit.sh --self-test     # 탐지 규칙 자체 점검 (27/27)
#
# 종료 코드: 0 발견 없음 / 1 위험·경고 발견 / 2 읽지 못한 파일 있음 / 3 사용법 오류

set -u

usage() { sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'; }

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
RRN_LABEL_RE = re.compile(
    r"(?:주민(?:등록)?번호|resident[_ ]?(?:registration[_ ]?)?(?:number|no|num)|rrn)\s*[:=]\s*\d{6}")
PASSPORT_RE = re.compile(r"(?<![A-Za-z0-9])[A-Z]\s?\d{8}(?![A-Za-z0-9])")
PASSPORT_LABEL_RE = re.compile(
    r"(?:여권\s?번호|passport[_ ]?(?:number|no|num))\s*[:=]\s*[A-Z]?\d{3,}")
REQUEST_LOG_KW = ("$request_body", "$http_authorization", "$arg_", "$cookie_", "$http_cookie",
                  "$args", "$request_headers", "%{request_body}")
DECLARE_PATH = re.compile(
    r"(?i)(^/|\b)(declare|declaration|declareWeb|traveler|traveller|passenger|baggage|"
    r"customs|clearance|dutyfree|duty-free)(\b|/|$|\?|-|_|\.)")
DEBUG_RE = re.compile(
    r"(?i)(^\s*DEBUG\s*[:=]\s*(true|1)\s*$|\bDEBUG\s*=\s*True\b|^\s*NODE_ENV\s*=\s*development\s*$)")
MASK_OFF_RE = re.compile(
    r"(?i)(mask(?:ing)?[._-]?(?:enabled|on)\s*[:=]\s*(false|off|0)\b|"
    r"pii[._-]?mask\w*\s*[:=]\s*(false|off|0)\b|"
    r"(?:passport|pass_no|rrn)[._-]?mask\w*\s*[:=]\s*(false|off|0)\b|"
    r"MASK_PII\s*[:=]\s*(false|off|0)\b)")
CORS_ANY_RE = re.compile(
    r"(?i)(access-control-allow-origin\s*[:=]\s*\*|add_header\s+Access-Control-Allow-Origin\s+\*|allowed-origins\s*[:=]\s*\*)")
LIMIT_KW = ("limit_req", "limit_conn", "ratelimit", "rate_limit", "rate-limit", "throttl")
BOT_KW = ("bot", "captcha", "challenge", "turnstile", "hcaptcha", "recaptcha", "waf",
          "modsecurity", "mod_security", "awswaf", "cloudflare", "user_agent", "user-agent")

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


def block_bot_ruled(block):
    low = block.lower()
    return any(k in low for k in BOT_KW)


def scan_file(path):
    findings = []
    base = os.path.basename(path)
    ext, is_log, is_export, is_conf = classify(path)
    text = read_text(path)
    lines = text.splitlines()

    for i, ln in enumerate(lines, 1):
        low = ln.lower()
        if is_log or is_export:
            if RRN_RE.search(ln) or RRN_LABEL_RE.search(ln):
                findings.append(("위험", "RRN-IN-LOG", i, ln.strip()[:140]))
            if PASSPORT_RE.search(ln) or PASSPORT_LABEL_RE.search(ln):
                findings.append(("위험", "PASSPORT-IN-LOG", i, ln.strip()[:140]))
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
            if DECLARE_PATH.search(lpath) and not block_protected(block):
                lno = text[:pos].count("\n") + 1
                if not block_limited(block):
                    findings.append(("경고", "DECLARE-NO-RATELIMIT", lno,
                                     f"location {lpath} — limit_req/limit_conn 없음"))
                if not block_bot_ruled(block):
                    findings.append(("경고", "DECLARE-NO-BOTRULE", lno,
                                     f"location {lpath} — 봇 차단(captcha/WAF/user_agent) 없음"))
        for (pos, lpath, block) in apache_locations(text):
            if DECLARE_PATH.search(lpath) and not block_protected(block):
                lno = text[:pos].count("\n") + 1
                if not block_limited(block):
                    findings.append(("경고", "DECLARE-NO-RATELIMIT", lno,
                                     f"<Location {lpath}> — 호출량 제한 없음"))
                if not block_bot_ruled(block):
                    findings.append(("경고", "DECLARE-NO-BOTRULE", lno,
                                     f"<Location {lpath}> — 봇 차단 없음"))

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
    tmp = tempfile.mkdtemp(prefix="web_bot_rate_limit_selftest_")
    eq = "="
    rrn = "900101" + "-" + "1234567"
    ppt = "M" + "12345678"
    cases = {
        "bad_access.log": (
            "2026-12-22 03:12:45 INFO declare traveler " + rrn + "\n", "RRN-IN-LOG"),
        "bad_access2.log": (
            "2026-12-22 03:13:01 INFO 여권번호" + eq + ppt + " name=kim\n", "PASSPORT-IN-LOG"),
        "bad_export.csv": (
            "name,passport\nkim," + ppt + "\n", "PASSPORT-IN-LOG"),
        "bad_export_rrn.csv": (
            "name,rrn\nkim," + rrn + "\n", "RRN-IN-LOG"),
        "good_masked.log": (
            "2026-12-22 03:12:45 INFO declare traveler 900101-1****** passport M12******\n", None),
        "good_readme.md": (
            "예시 문서: 여권번호" + eq + "M12345678 (설명용)\n", None),
        "bad_nginx_declare.conf": (
            "server {\n  location /declare {\n    proxy_pass http://127.0.0.1:8080;\n  }\n}\n",
            "DECLARE-NO-RATELIMIT"),
        "bad_nginx_traveler.conf": (
            "server {\n  location /api/traveler/declaration {\n    proxy_pass http://127.0.0.1:8080;\n  }\n}\n",
            "DECLARE-NO-BOTRULE"),
        "bad_nginx_declare_botonly.conf": (
            "server {\n  location /customs/baggage {\n    limit_req zone=z burst=5;\n"
            "    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", "DECLARE-NO-BOTRULE"),
        "bad_nginx_declare_limitonly.conf": (
            "server {\n  location /passenger/declare {\n    bot_protection on;\n"
            "    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", "DECLARE-NO-RATELIMIT"),
        "bad_apache_declare.conf": (
            "<Location \"/traveler/declare\">\n  ProxyPass http://127.0.0.1:8080\n</Location>\n",
            "DECLARE-NO-RATELIMIT"),
        "bad_apache_baggage.conf": (
            "<Location \"/baggage\">\n  ProxyPass http://127.0.0.1:8080\n</Location>\n",
            "DECLARE-NO-BOTRULE"),
        "bad_log_format.conf": (
            "http {\n  log_format main '$remote_addr \"$request\" $request_body';\n"
            "  access_log /var/log/nginx/access.log main;\n}\n", "REQUEST-LOG-PII"),
        "bad_log_args.conf": (
            "http {\n  log_format main '$remote_addr $args';\n}\n", "REQUEST-LOG-PII"),
        "bad_mask_off.yml": ("pii:\n  masking.enabled" + eq + "false\n", "MASKING-OFF"),
        "bad_mask_env.env": ("MASK_PII" + eq + "off\n", "MASKING-OFF"),
        "bad_passport_mask.yml": ("passport_mask" + eq + "false\n", "MASKING-OFF"),
        "bad_cors.conf": (
            "server {\n  add_header Access-Control-Allow-Origin *;\n}\n", "CORS-ANY"),
        "bad_debug.env": ("DEBUG" + eq + "true\n", "DEBUG-ON"),
        "bad_node.env": ("NODE_ENV" + eq + "development\n", "DEBUG-ON"),
        "good_nginx_declare.conf": (
            "limit_req_zone $binary_remote_addr zone=declare:10m rate=10r/m;\n"
            "server {\n  location /declare {\n    limit_req zone=declare burst=20 nodelay;\n"
            "    modsecurity on;\n    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_nginx_waf.conf": (
            "server {\n  location /traveler/declaration {\n    limit_conn declare 10;\n"
            "    set $waf \"captcha\";\n    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_nginx_internal.conf": (
            "server {\n  location /api/clearance {\n    internal;\n"
            "    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_nginx_other.conf": (
            "server {\n  location /healthz {\n    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_nginx_ip.conf": (
            "server {\n  location /customs {\n    allow 10.0.0.0/8;\n    deny all;\n"
            "    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_app.log": ("2026-12-22 INFO declare count" + eq + "12 passport_hash=9f86d081\n", None),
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
    if len(all_files) == len(cases) and "bad_access.log" in found and "good_readme.md" not in found:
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
        print("── 공공 웹(세관신고) 봇·호출량·PII 설정 점검 ──────────────")
        print(f"대상: {' '.join(args)}  ·  스캔 파일 {len(files)}개")
        print()
        for tag, arr in (("위험", risks), ("경고", warns)):
            for (sev, rule, fp, lno, ex) in arr:
                print(f"[{tag}] {rule:<24} {fp}:{lno}")
                print(f"        {ex}")
        for fp, err in errors:
            print(f"[오류] {fp}: {err}")
        print()
    print(f"요약: 위험 {len(risks)} · 경고 {len(warns)} · 읽기 오류 {len(errors)}")
    if risks or warns:
        print("조치: 공개 신고·조회 경로에 호출량 제한·봇 차단·이상 행동 탐지를 걸고, 로그·응답에서")
        print("      여권번호·주민등록번호를 마스킹·토큰화하세요. 차단 뒤 세션·권한·로그를 전수 점검하세요.")
sys.exit(1 if (risks or warns) else (2 if errors else 0))
PY
