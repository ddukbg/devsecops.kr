#!/usr/bin/env bash
# check_pin_storage_hygiene.sh — 읽기 전용 4자리 PIN 저장·노출 위생 점검
#
# 배경: 2026-12-18 상상인플러스저축은행 고객 정보 유출 안내
#   유출(가능) 항목에 성명·사용자 ID·계좌번호와 함께 통장 비밀번호(4자리)가 포함됐다.
#   전자금융감독규정 제34조의3(이용자 비밀번호 관리) 제1항은 이용자 비밀번호를
#   암호화해 저장하고 조회할 수 없도록 규정한다(일방향 암호화 원칙).
#   4자리 PIN은 경우의 수가 0000~9999 1만 가지다. 솔트만 붙인 해시도 해시와
#   솔트가 함께 유출되면 전수 계산으로 복원된다. 서버/KMS/HSM 밖으로 나가지 않는
#   페퍼(pepper)와 온라인 시도 제한이 함께 있어야 한다.
#
# 이 스크립트는 아무것도 바꾸지 않습니다. 지정한 경로의 텍스트 파일만 읽고,
# 4자리 PIN 평문 저장·단순 해시·로그 평문·전자결재/이관 파일의 계좌·PIN 패턴을 찾습니다.
#   사용법:
#     ./check_pin_storage_hygiene.sh                 # 현재 디렉터리 스캔
#     ./check_pin_storage_hygiene.sh /srv/app /var/log/myapp
#     ./check_pin_storage_hygiene.sh --self-test     # 탐지 규칙 자체 점검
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
    --self-test|--) ;;
    -*) echo "알 수 없는 옵션: $a" >&2; usage; exit 3 ;;
  esac
done

"$PYBIN" - "$@" <<'PY'
import os, re, sys, tempfile, shutil

PIN_KW = (r"(?:pin(?:[_\- ]?(?:no|num|number|code))?|acct[_\- ]?pin|account[_\- ]?pin|"
          r"통장\s*비밀번호|통장\s*비번|통장비번|비밀번호|비번|password|passwd)")
RE_PIN_KV = re.compile(
    r"(?i)(?:^|[^0-9A-Za-z])['\"]?" + PIN_KW +
    r"['\"]?\s*[:=]\s*['\"]?(\d{4})['\"]?(?![0-9A-Za-z])"
)
RE_PIN_LOG = re.compile(r"(?i)(" + PIN_KW + r")[^\n]{0,24}?(?<![0-9])(\d{4})(?![0-9])")
RE_HASH_CODE = re.compile(
    r"(?i)(?:hashlib\.|crypto\.|digestutils\.)?(md5|sha1|sha256|sha512)\s*\(\s*[^\n]{0,60}?"
    r"(?:pin|password|passwd|비밀번호|비번)"
)
RE_INSERT = re.compile(r"(?is)\bINSERT\s+INTO\s+[^;]{0,400}?\bVALUES\s*\([^;]{0,400}?\)")
RE_ACCT = re.compile(r"(?<![0-9])[0-9]{10,14}(?![0-9])")
RE_PIN4 = re.compile(r"(?<![0-9])[0-9]{4}(?![0-9])")
RE_HEX = re.compile(r"(?i)\b[0-9a-f]{32}\b|\b[0-9a-f]{40}\b|\b[0-9a-f]{64}\b")
SAFE_WORDS = ("salt", "pepper", "argon2", "bcrypt", "pbkdf2", "scrypt", "kms", "hsm")
MIGRATION_NAME = re.compile(r"(?i)(결재|전자결재|approval|groupware|migration|이관|export|dump|backup|백업)")
TEXT_EXT = {".txt", ".log", ".csv", ".tsv", ".sql", ".json", ".jsonl", ".yml", ".yaml",
            ".env", ".ini", ".conf", ".cfg", ".properties", ".xml", ".md",
            ".py", ".js", ".ts", ".java", ".kt", ".php", ".rb", ".go", ".cs", ".sh"}
SKIP_DIRS = {".git", "node_modules", ".venv", "venv", "__pycache__", ".cache"}
MAX_BYTES = 2_000_000


def read_lines(path):
    with open(path, "rb") as fh:
        data = fh.read(MAX_BYTES)
    return data.decode("utf-8", errors="replace").splitlines()


def csv_pin_hits(lines):
    hits = []
    for i, ln in enumerate(lines[:200]):
        if ln.lower().startswith("#") or not ln.strip():
            continue
        if "," in ln or "\t" in ln:
            parts = [p.strip().strip('"') for p in (ln.split(",") if "," in ln else ln.split("\t"))]
            idx = None
            for j, p in enumerate(parts):
                if re.search(r"(?i)^(?:pin|pin_?no|pin_?number|pin_?code|acct_?pin|account_?pin|통장\s*비밀번호|통장\s*비번|비밀번호)$", p):
                    idx = j
                    break
            if idx is None:
                continue
            for k in range(i + 1, min(len(lines), i + 200)):
                if not lines[k].strip():
                    continue
                if "," in lines[k]:
                    row = [p.strip().strip('"') for p in lines[k].split(",")]
                elif "\t" in lines[k]:
                    row = [p.strip() for p in lines[k].split("\t")]
                else:
                    break
                if idx < len(row) and re.fullmatch(r"\d{4}", row[idx]):
                    hits.append((k + 1, lines[k][:120]))
            break
    return hits


def scan_file(path):
    findings = []
    base = os.path.basename(path)
    ext = os.path.splitext(base)[1].lower()
    lines = read_lines(path)
    for i, ln in enumerate(lines):
        low = ln.lower()
        if RE_PIN_KV.search(ln) and not any(w in low for w in SAFE_WORDS):
            if not re.search(r"(?i)(md5|sha1|sha256|sha512|encrypt|decrypt)\s*\(", ln):
                findings.append(("위험", "PIN-KV", i + 1, ln.strip()[:120]))
    if ext in (".csv", ".tsv", ".txt") or "csv" in base.lower():
        for (lno, ex) in csv_pin_hits(lines):
            findings.append(("위험", "PIN-CSV", lno, ex))
    if ext == ".log" or "log" in base.lower() or os.path.sep + "log" in path:
        for i, ln in enumerate(lines):
            if RE_PIN_KV.search(ln):
                continue
            m = RE_PIN_LOG.search(ln)
            if m and not any(w in ln.lower() for w in SAFE_WORDS):
                findings.append(("위험", "PIN-LOG", i + 1, ln.strip()[:120]))
    if ext == ".sql":
        text = "\n".join(lines)
        for m in RE_INSERT.finditer(text):
            seg = m.group(0)
            if re.search(r"(?i)(pin|통장\s*비번|비밀번호|password)", seg) and re.search(r"'(\d{4})'", seg):
                lno = text[:m.start()].count("\n") + 1
                findings.append(("위험", "PIN-SQL", lno, " ".join(seg.split())[:120]))
    if ext in (".py", ".js", ".ts", ".java", ".kt", ".php", ".rb", ".go", ".cs", ".sh", ".sql"):
        for i, ln in enumerate(lines):
            if RE_HASH_CODE.search(ln) and not any(w in ln.lower() for w in SAFE_WORDS):
                ctx = ln + " " + (lines[i + 1] if i + 1 < len(lines) else "")
                if not any(w in ctx.lower() for w in ("salt", "pepper")):
                    findings.append(("위험", "SIMPLE-HASH", i + 1, ln.strip()[:120]))
    if ext == ".sql":
        text = "\n".join(lines)
        for m in re.finditer(r"(?is)CREATE\s+TABLE\s+[^;]{0,2000}?;", text):
            blk = m.group(0)
            if re.search(r"(?i)(pin|password|passwd)_?hash", blk) and not re.search(r"(?i)salt|pepper", blk):
                lno = text[:m.start()].count("\n") + 1
                findings.append(("경고", "UNSALTED-SCHEMA", lno, " ".join(blk.split())[:120]))
    if MIGRATION_NAME.search(base):
        for i, ln in enumerate(lines):
            if RE_ACCT.search(ln) and RE_PIN4.search(ln):
                findings.append(("위험", "MIGRATION-PIN", i + 1, ln.strip()[:120]))
    for i, ln in enumerate(lines):
        if re.search(r"(?i)(pin|password|passwd)[_\-]?hash", ln) and RE_HEX.search(ln) and \
                not any(w in ln.lower() for w in SAFE_WORDS):
            findings.append(("경고", "UNSALTED-HASH-VALUE", i + 1, ln.strip()[:120]))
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
                    if ext in TEXT_EXT or f in (".env", "Dockerfile") or "결재" in f or "이관" in f:
                        yield fp


def self_test():
    tmp = tempfile.mkdtemp(prefix="pin_hygiene_selftest_")
    # 픽스처는 실행 시 조립한다(이 스크립트 자신이 스캔 대상이 돼도 오탐이 없도록)
    eq = "="
    v4 = "12" + "34"
    cases = {
        "bad_env.env": ("ACCT_PIN" + eq + v4 + "\n", "PIN-KV"),
        "bad.json": ('{"pin": "' + v4 + '", "acct_no": "110123456789"}\n', "PIN-KV"),
        "bad_approval.csv": ("acct_no,account_pin\n110-123-456789," + v4 + "\n", "PIN-CSV"),
        "bad.log": ("2026-12-18 10:00:01 INFO login pin " + v4 + " user=kim\n", "PIN-LOG"),
        "bad.sql": ("INSERT INTO accounts (acct_no, pin) VALUES ('110123456789', '9999');\n", "PIN-SQL"),
        "bad_hash.py": ("import hashlib\nd = hashlib.md5(pin.encode()).hexdigest()\n", "SIMPLE-HASH"),
        "bad_schema.sql": ("CREATE TABLE card_pin (\n  id INT,\n  pin_hash CHAR(64)\n);\n", "UNSALTED-SCHEMA"),
        "결재_이관_export.csv": ("acct_no,pin\n110123456789,2468\n", "MIGRATION-PIN"),
        "bad_hash_value.txt": ("pin_hash = 81dc9bdb52d04dc20036dbd8313ed055\n", "UNSALTED-HASH-VALUE"),
        "good_note.txt": ("PIN_HASH=$argon2id$v=19$m=65536,t=3,p=4$abc$def ; pepper in KMS\n", None),
        "good_code.py": ("import hashlib\nh = hashlib.pbkdf2_hmac('sha256', pin.encode(), salt, 210000)\n", None),
        "good_schema.sql": ("CREATE TABLE accounts (\n  acct_no VARCHAR(20),\n  pin_hash VARCHAR(255),\n  salt VARCHAR(32),\n  pepper_id INT\n);\n", None),
        "plain_numbers.txt": ("shipping order 12345, room 1234, invoice 20261218000123\n", None),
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
    if len(all_files) == len(cases) and "bad_env.env" in found and "good_note.txt" not in found:
        ok += 1
    else:
        print("  FAIL integrated scan", len(all_files), found)
    shutil.rmtree(tmp, ignore_errors=True)
    print(f"self-test: {ok}/{total} 통과")
    return 0 if ok == total else 1


if "--self-test" in sys.argv:
    sys.exit(self_test())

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

print("── 4자리 PIN 저장·노출 위생 점검 ──────────────────────────────")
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
    print("조치: 4자리 PIN은 평문·단순 해시로 저장하지 말고 고유 솔트 + 서버/KMS·HSM 페퍼로")
    print("      검증하며, 로그·전자결재 문서·이관 덤프에 남지 않게 마스킹·스캔하세요.")
sys.exit(1 if (risks or warns) else (2 if errors else 0))
PY
