#!/usr/bin/env bash
# check_log_pii_exposure.sh — 읽기 전용 로그·설정 PII / 사내 운영 경로 노출 점검
#
# 배경: 2026-12-21 업스테이지(Upstage) 고객 정보 유출 보도
#   해커가 12월 11일 사내 운영용 사이트를 통해 내부 시스템에 접근해, 콘솔 가입·결제
#   과정에서 생성된 회원정보와 결제 기록 일부가 저장돼 있던 내부 업무용 로그를 조회했다.
#   노출: 이메일 주소, 결제 내역, 카드번호 마지막 4자리, 카드 유효기간(일부 소속·회원 ID).
#   사내 운영·관리용 페이지가 외부에 열려 있지 않은지, 업무용 로그·설정에 고객 PII가
#   평문으로 남지 않는지 정적으로 확인하는 보조 도구다.
#
# 이 스크립트는 아무것도 바꾸지 않습니다. 지정한 경로의 텍스트 파일만 읽고,
#   로그·내보내기·설정 파일의 이메일, Luhn이 맞는 카드번호, 카드 끝 4자리·유효기간,
#   nginx/Apache 설정에서 접근 통제 없는 사내 운영 경로, 요청 본문·헤더 로깅, DEBUG 켬을 찾습니다.
#   사용법:
#     ./check_log_pii_exposure.sh                    # 현재 디렉터리 스캔
#     ./check_log_pii_exposure.sh /srv/app /var/log/myapp
#     ./check_log_pii_exposure.sh --json
#     ./check_log_pii_exposure.sh --self-test        # 탐지 규칙 자체 점검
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

EMAIL_RE = re.compile(r"[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}")
CARD_CAND = re.compile(r"(?<![0-9A-Za-z])(?:\d[ \-]?){13,19}(?![0-9A-Za-z])")
LAST4_RE = re.compile(
    r"(?i)(?:card[\s_\-]?(?:last[\s_\-]?4|last4|ending|tail)|last[\s_\-]?4|"
    r"끝\s?4\s?자리|마지막\s?4\s?자리)[^0-9\n]{0,16}(\d{4})(?!\d)"
)
EXP_RE = re.compile(
    r"(?i)(?:exp(?:iry|iration|_date|_at)?|valid[\s_\-]?(?:thru|until|to)|유효\s?기간)"
    r"[^0-9\n]{0,16}(0?[1-9]|1[0-2])\s*[/\-]\s*(\d{2}|\d{4})(?!\d)"
)
DEBUG_RE = re.compile(
    r"(?i)(^\s*DEBUG\s*[:=]\s*(true|1)\s*$|\bDEBUG\s*=\s*True\b|^\s*NODE_ENV\s*=\s*development\s*$)"
)
OPS_PATH = re.compile(
    r"(?i)(^/|\b)(admin|ops|internal|manage|backoffice|staff|console-ops|ops-admin|ops-proxy|admin-proxy)(\b|/|$|-)"
)
REQUEST_LOG_KW = ("$request_body", "$http_authorization", "$arg_", "$cookie_", "$http_cookie",
                  "$request_headers", "%{request_body}")

TEXT_EXT = {".txt", ".log", ".out", ".jsonl", ".json", ".csv", ".tsv", ".sql", ".dump",
            ".yml", ".yaml", ".ini", ".conf", ".cfg", ".env", ".properties", ".toml",
            ".xml", ".md", ".py", ".js", ".ts", ".java", ".kt", ".php", ".rb", ".go",
            ".cs", ".sh", ".tf", ".template", ".htm", ".html"}
CODE_EXT = {".py", ".js", ".ts", ".java", ".kt", ".php", ".rb", ".go", ".cs", ".sh"}
CONF_EXT = {".conf", ".cfg", ".ini", ".env", ".properties", ".yaml", ".yml", ".json",
            ".toml", ".xml", ".tf", ".template"}
SKIP_DIRS = {".git", "node_modules", ".venv", "venv", "__pycache__", ".cache", "dist", "build"}
MAX_BYTES = 2_000_000


def luhn(num):
    digits = [int(c) for c in num if c.isdigit()]
    if not (13 <= len(digits) <= 19):
        return False
    s = 0
    for i, d in enumerate(reversed(digits)):
        if i % 2 == 1:
            d *= 2
            if d > 9:
                d -= 9
        s += d
    return s % 10 == 0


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
    return False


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
            if EMAIL_RE.search(ln):
                findings.append(("위험", "LOG-EMAIL", i, ln.strip()[:140]))
        if is_log or is_export or is_conf:
            for cm in CARD_CAND.finditer(ln):
                if luhn(cm.group(0)):
                    findings.append(("위험", "LOG-CARD", i, ln.strip()[:140]))
                    break
            if LAST4_RE.search(ln):
                findings.append(("위험", "CARD-LAST4", i, ln.strip()[:140]))
            if EXP_RE.search(ln):
                findings.append(("경고", "CARD-EXPIRY", i, ln.strip()[:140]))
        if is_conf:
            for kw in REQUEST_LOG_KW:
                if kw in low:
                    findings.append(("위험", "REQUEST-BODY-LOG", i, ln.strip()[:140]))
                    break
            if DEBUG_RE.search(ln):
                findings.append(("경고", "DEBUG-ON", i, ln.strip()[:140]))
    if is_conf and ("nginx" in base or ext in (".conf", ".template") or "<Location" in text):
        for (pos, lpath, block) in nginx_locations(text):
            if OPS_PATH.search(lpath) and not block_protected(block):
                lno = text[:pos].count("\n") + 1
                findings.append(("위험", "OPS-PATH-PUBLIC", lno,
                                 f"location {lpath} — 접근 통제 없음"))
        for (pos, lpath, block) in apache_locations(text):
            if OPS_PATH.search(lpath) and not block_protected(block):
                lno = text[:pos].count("\n") + 1
                findings.append(("위험", "OPS-PATH-PUBLIC", lno,
                                 f"<Location {lpath}> — 접근 통제 없음"))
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
    tmp = tempfile.mkdtemp(prefix="log_pii_selftest_")
    eq = "="
    email = "user" + "@" + "example" + "." + "com"
    card = "4111" + "1111" + "1111" + "1111"
    bad_card = "4111" + "1111" + "1111" + "1112"
    cases = {
        "bad_login.log": ("2026-12-11 03:12:45 INFO signup email" + eq + email + "\n", "LOG-EMAIL"),
        "bad_payment.log": ("2026-12-11 03:15:02 INFO paid card " + card + "\n", "LOG-CARD"),
        "bad_card_last4.log": ("2026-12-11 03:16:00 INFO card_last4" + eq + "4242\n", "CARD-LAST4"),
        "bad_expiry.log": ("2026-12-11 03:16:01 INFO card_expiry" + eq + "12/28\n", "CARD-EXPIRY"),
        "bad_nginx.conf": ("server {\n  location /ops-admin {\n    proxy_pass http://127.0.0.1:8080;\n  }\n}\n",
                           "OPS-PATH-PUBLIC"),
        "bad_log_format.conf": (
            "http {\n  log_format main '$remote_addr \"$request\" $request_body';\n"
            "  access_log /var/log/nginx/access.log main;\n}\n", "REQUEST-BODY-LOG"),
        "bad_debug.env": ("DEBUG" + eq + "true\n", "DEBUG-ON"),
        "bad_node.env": ("NODE_ENV" + eq + "development\n", "DEBUG-ON"),
        "bad_export.csv": ("email,card\n" + email + "," + card + "\n", "LOG-CARD"),
        "good_nginx.conf": (
            "server {\n  location /ops {\n    auth_basic \"restricted\";\n"
            "    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_nginx_ip.conf": (
            "server {\n  location /admin {\n    allow 10.0.0.0/8;\n    deny all;\n"
            "    proxy_pass http://127.0.0.1:8080;\n  }\n}\n", None),
        "good_app.log": ("2026-12-11 INFO order_id" + eq + "12345 email_hash=9f86d081\n", None),
        "good_invoice.log": ("2026-12-11 INFO invoice 202612110000001 card " + bad_card + "\n", None),
        "good_readme.md": ("contact " + email + "\n", None),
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
    if len(all_files) == len(cases) and "bad_login.log" in found and "good_readme.md" not in found:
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
        print("── 로그·설정 PII / 사내 운영 경로 노출 점검 ─────────────────────")
        print(f"대상: {' '.join(args)}  ·  스캔 파일 {len(files)}개")
        print()
        for tag, arr in (("위험", risks), ("경고", warns)):
            for (sev, rule, fp, lno, ex) in arr:
                print(f"[{tag}] {rule:<18} {fp}:{lno}")
                print(f"        {ex}")
        for fp, err in errors:
            print(f"[오류] {fp}: {err}")
        print()
    print(f"요약: 위험 {len(risks)} · 경고 {len(warns)} · 읽기 오류 {len(errors)}")
    if risks or warns:
        print("조치: 업무용 로그·설정에서 이메일·카드정보를 마스킹·삭제하고, 사내 운영 경로는")
        print("      VPN·IP 허용목록·SSO+MFA·auth_request 등 접근 통제 뒤에 두세요.")
sys.exit(1 if (risks or warns) else (2 if errors else 0))
PY
