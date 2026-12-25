#!/usr/bin/env bash
# check_k8s_admin_audit.sh — 읽기 전용 쿠버네티스 관리자 계정·인증 수단·RBAC·외부 접근 설정 점검
#
# 배경: 2026-12-25 네이버클라우드가 공공기관용 클라우드의 관리형 쿠버네티스(NKS)에서
#   외부 공격자의 비정상 접근을 인지하고 즉시 외부 접근을 차단·관리자 인증 수단을 파기했으며
#   일부 고객사 관리자 계정의 이메일 주소·전화번호 일부가 유출된 것으로 알려졌다.
#   이 스크립트는 kubeconfig·RBAC 매니페스트·API 서버 설정 파일에서 관리자 인증 수단 노출,
#   과권한(cluster-admin·와일드카드), 외부 접근 허용 설정을 정적으로 찾는 보조 도구다.
#
# 이 스크립트는 아무것도 바꾸지 않습니다. 지정한 경로의 텍스트 파일만 읽고
#   kubeconfig 권한·insecure-skip-tls-verify·정적 토큰/키, cluster-admin·system:masters 바인딩,
#   와일드카드 RBAC, 익명 인증·AlwaysAllow·레거시 토큰 인증, 0.0.0.0 바인딩·6443 전체 허용,
#   관리자 이메일/전화 평문, Secret stringData, 감사 로그 꺼짐, default ServiceAccount 바인딩을 찾습니다.
#   사용법:
#     ./check_k8s_admin_audit.sh                 # 현재 디렉터리 스캔
#     ./check_k8s_admin_audit.sh ~/.kube /srv/k8s/manifests
#     ./check_k8s_admin_audit.sh --json
#     ./check_k8s_admin_audit.sh --self-test     # 탐지 규칙 자체 점검 (20/20)
#
# 종료 코드: 0 발견 없음 / 1 위험·경고 발견 / 2 읽지 못한 경로 있음 / 3 사용법 오류

set -u

usage() { sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'; }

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

"$PYBIN" - "$0" "$@" <<'PY'
import os, re, sys, json, subprocess, tempfile, shutil, stat

SCRIPT_PATH = sys.argv[1]
ARGS = sys.argv[2:]

EXTS = {".yaml", ".yml", ".json", ".conf", ".cfg", ".ini", ".env", ".toml", ".properties",
        ".kubeconfig", ".config", ".txt", ".rc", ".list", ".csv", ".service"}
SKIP_DIRS = {".git", "node_modules", "vendor", "dist", "build", ".terraform", "__pycache__"}
SKIP_NAMES = {"check_k8s_admin_audit.sh"}
MAX_BYTES = 2 * 1024 * 1024


def is_kubeconfig_name(base):
    b = base.lower()
    return b == "kubeconfig" or b.endswith(".kubeconfig") or b == "admin.conf" or b.startswith("kubeconfig.")


def is_candidate(path):
    base = os.path.basename(path)
    if base in SKIP_NAMES or base.startswith("."):
        return False
    if base.lower().endswith(".md"):
        return False
    if is_kubeconfig_name(base):
        return True
    return os.path.splitext(base)[1].lower() in EXTS


def iter_files(targets, errors):
    for t in targets:
        if os.path.isfile(t):
            if is_candidate(t):
                yield t
        elif os.path.isdir(t):
            for root, dirs, files in os.walk(t):
                dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
                for f in sorted(files):
                    p = os.path.join(root, f)
                    if is_candidate(p):
                        yield p
        else:
            errors.append((t, "경로를 찾을 수 없음"))


LINE_RULES = [
    ("KUBECONFIG-INSECURE", "위험", re.compile(
        r"(?i)insecure[-_]skip[-_]tls[-_]verify\s*[:=]\s*[\"']?(true|1)\b")),
    ("ANON-AUTH", "위험", re.compile(
        r"(?i)(anonymous[-_ ]?auth\s*[:=]\s*[\"']?(true|1)\b|enableAnonymousAuthentication\s*[:=]\s*true"
        r"|--anonymous-auth\s*=\s*true)")),
    ("ALWAYS-ALLOW", "위험", re.compile(r"(?i)AlwaysAllow")),
    ("LEGACY-TOKEN", "위험", re.compile(
        r"(?i)(--?token[-_]auth[-_]file|--?basic[-_]auth[-_]file|tokenAuthFile|basicAuthFile)\s*[:=]")),
    ("PUBLIC-BIND", "경고", re.compile(
        r"(?i)(bind[-_]?address|bindAddress|listen[-_]address)\s*[:=]\s*[\"']?0\.0\.0\.0")),
    ("PUBLIC-API-OPEN", "경고", re.compile(
        r"(?i)(0\.0\.0\.0/0.*(6443|apiserver|api[-_]server|kube[-_]api)"
        r"|(6443|apiserver|api[-_]server|kube[-_]api).*0\.0\.0\.0/0)")),
    ("ADMIN-CONTACT", "경고", re.compile(
        r"(?i)(admin[_ .-]?(email|phone|tel|mobile)|관리자\s*(이메일|전화|연락처))\s*[:=]\s*\S")),
    ("AUDIT-OFF", "경고", re.compile(
        r"(?i)(audit[-_]log[-_]path\s*[:=]\s*[\"']?/dev/null"
        r"|audit(Log|ing)?\s*[:=]\s*[\"']?(off|false|disabled)\b)")),
]

CLUSTERADMIN_RE = re.compile(r"(?i)^\s*name\s*:\s*[\"']?(cluster-admin|system:masters)[\"']?\s*$")
WILDCARD_RE = re.compile(r"(?i)^\s*(?:-\s*[\"']?\*[\"']?\s*$|(?:resources|verbs|apiGroups)\s*:\s*\[?\s*[\"']?\*)")
SECRET_REF_RE = re.compile(r"(?i)^\s*stringData\s*:")
SA_DEFAULT_RE = re.compile(r"(?i)^\s*name\s*:\s*[\"']?default[\"']?\s*$")
SA_KIND_RE = re.compile(r"(?i)^\s*-?\s*kind\s*:\s*[\"']?ServiceAccount[\"']?\s*$")
OPEN_CIDR_RE = re.compile(r"0\.0\.0\.0/0")
API_HINT_RE = re.compile(r"(?i)(6443|apiserver|api[-_ ]server|kube[-_]api)")
KIND_BIND_RE = re.compile(r"(?i)^\s*kind\s*:\s*[\"']?(ClusterRoleBinding|RoleBinding)[\"']?\s*$")
KIND_ROLE_RE = re.compile(r"(?i)^\s*kind\s*:\s*[\"']?(ClusterRole|Role)[\"']?\s*$")
KIND_SECRET_RE = re.compile(r"(?i)^\s*kind\s*:\s*[\"']?Secret[\"']?\s*$")
KUBECONFIG_USER_CRED_RE = re.compile(
    r"(?i)^\s*(token|password|client-key-data|client-certificate-data)\s*:")


def scan_file(path):
    out = []
    base = os.path.basename(path)
    try:
        st = os.stat(path)
    except OSError:
        raise
    if is_kubeconfig_name(base) and (st.st_mode & 0o077):
        out.append(("위험", "KUBECONFIG-PERM", 0,
                    "kubeconfig 파일 권한이 %o (소유자 외 읽기/쓰기 가능)" % stat.S_IMODE(st.st_mode)))
    if st.st_size > MAX_BYTES:
        return out
    with open(path, "rb") as fh:
        raw = fh.read()
    if b"\x00" in raw[:4096]:
        return out
    try:
        lines = raw.decode("utf-8", "replace").splitlines()
    except Exception:
        return out
    text = "\n".join(lines)
    is_kube = is_kubeconfig_name(base) or ("kind: Config" in text and "clusters:" in text and "users:" in text)
    last_nonblank = ""
    for i, ln in enumerate(lines, 1):
        for rule, sev, rx in LINE_RULES:
            if rx.search(ln):
                out.append((sev, rule, i, ln.strip()[:140]))
        if is_kube and KUBECONFIG_USER_CRED_RE.search(ln):
            if "client-certificate-data" in ln.lower():
                pass
            else:
                out.append(("경고", "KUBECONFIG-STATIC-CRED", i, ln.strip()[:140]))
        if OPEN_CIDR_RE.search(ln) and API_HINT_RE.search(text) and not LINE_RULES[5][2].search(ln):
            out.append(("경고", "PUBLIC-API-OPEN", i, ln.strip()[:140]))
        if WILDCARD_RE.search(ln):
            # Role/ClusterRole 규칙 안의 와일드카드만
            if any(KIND_ROLE_RE.search(x) for x in lines[max(0, i - 40):i + 40]):
                out.append(("경고", "WILDCARD-RBAC", i, ln.strip()[:140]))
        if SECRET_REF_RE.search(ln) and any(KIND_SECRET_RE.search(x) for x in lines[max(0, i - 25):i + 25]):
            out.append(("경고", "SECRET-STRINGDATA", i, ln.strip()[:140]))
        if SA_KIND_RE.search(ln):
            last_nonblank = "sa"
        if KIND_BIND_RE.search(ln):
            # 같은 파일 안의 cluster-admin / system:masters 바인딩
            for j, x in enumerate(lines[:60], 1):
                if CLUSTERADMIN_RE.search(x):
                    out.append(("위험", "CLUSTERADMIN-BINDING", j, x.strip()[:140]))
            # default ServiceAccount 바인딩
            if any(SA_KIND_RE.search(x) for x in lines[:80]) and any(SA_DEFAULT_RE.search(x) for x in lines[:80]):
                out.append(("경고", "DEFAULT-SA-BINDING", i, ln.strip()[:140]))
    return out


def scan(targets):
    risks, warns, errors = [], [], []
    files = list(iter_files(targets, errors))
    for fp in files:
        try:
            for (sev, rule, lno, ex) in scan_file(fp):
                (risks if sev == "위험" else warns).append((sev, rule, fp, lno, ex))
        except Exception as e:  # noqa
            errors.append((fp, str(e)))
    return files, risks, warns, errors


def run_self_test():
    cases = [
        ("KUBECONFIG-PERM", "kubeconfig", "apiVersion: v1\nkind: Config\n", 0o644),
        ("KUBECONFIG-INSECURE", "k.kubeconfig",
         "apiVersion: v1\nkind: Config\nclusters:\n- cluster:\n    insecure-skip-tls-verify: true\n", 0o600),
        ("KUBECONFIG-STATIC-CRED", "admin.kubeconfig",
         "apiVersion: v1\nkind: Config\nusers:\n- user:\n    token: eyJhbGciOi\n", 0o600),
        ("CLUSTERADMIN-BINDING", "rbac.yaml",
         "kind: ClusterRoleBinding\nroleRef:\n  name: cluster-admin\nsubjects:\n- kind: User\n  name: ops\n", 0o644),
        ("WILDCARD-RBAC", "role.yaml",
         "kind: ClusterRole\nrules:\n- apiGroups: [\"*\"]\n  resources: [\"*\"]\n  verbs: [\"*\"]\n", 0o644),
        ("ANON-AUTH", "apiserver.conf", "--anonymous-auth=true\n", 0o644),
        ("ALWAYS-ALLOW", "apiserver.conf", "authorization-mode: Node,RBAC,AlwaysAllow\n", 0o644),
        ("LEGACY-TOKEN", "apiserver.conf", "--token-auth-file=/etc/kubernetes/token.csv\n", 0o644),
        ("PUBLIC-BIND", "apiserver.conf", "--bind-address=0.0.0.0\n", 0o644),
        ("PUBLIC-API-OPEN", "fw.yaml", "rules:\n- cidr: 0.0.0.0/0\n  port: 6443  # kube-apiserver\n", 0o644),
        ("ADMIN-CONTACT", "nks.env", "admin_email=ops@example.go.kr\n", 0o644),
        ("SECRET-STRINGDATA", "secret.yaml",
         "kind: Secret\nmetadata:\n  name: nks-admin\nstringData:\n  password: change-me\n", 0o644),
        ("AUDIT-OFF", "apiserver.conf", "--audit-log-path=/dev/null\n", 0o644),
        ("DEFAULT-SA-BINDING", "binding.yaml",
         "kind: RoleBinding\nsubjects:\n- kind: ServiceAccount\n  name: default\n  namespace: kube-system\n", 0o644),
    ]
    passed, failed = [], []
    tmp = tempfile.mkdtemp(prefix="k8s_admin_audit_selftest_")
    try:
        # 1) 각 규칙 양성 케이스 (14)
        for idx, (rule, fname, content, mode) in enumerate(cases):
            d = os.path.join(tmp, "p%02d" % idx)
            os.makedirs(d)
            fp = os.path.join(d, fname)
            with open(fp, "w", encoding="utf-8") as fh:
                fh.write(content)
            os.chmod(fp, mode)
            _, risks, warns, errors = scan([d])
            found = {r[1] for r in risks + warns}
            if rule in found and not errors:
                passed.append(rule)
            else:
                failed.append("%s 양성 케이스 미탐지 (found=%s)" % (rule, sorted(found)))
        # 2) 깨끗한 케이스: kubeconfig 600 + ConfigMap (1)
        d = os.path.join(tmp, "clean")
        os.makedirs(d)
        kc = os.path.join(d, "kubeconfig")
        with open(kc, "w", encoding="utf-8") as fh:
            fh.write("apiVersion: v1\nkind: Config\nclusters:\n- cluster:\n    server: https://10.0.0.1:6443\n"
                     "    certificate-authority-data: LS0t\nusers:\n- user:\n    client-certificate-data: LS0t\n")
        os.chmod(kc, 0o600)
        with open(os.path.join(d, "cm.yaml"), "w", encoding="utf-8") as fh:
            fh.write("apiVersion: v1\nkind: ConfigMap\ndata:\n  note: ok\n")
        _, risks, warns, errors = scan([d])
        if not risks and not warns and not errors:
            passed.append("CLEAN")
        else:
            failed.append("깨끗한 케이스에서 탐지됨: %s" % ([r[1] for r in risks + warns]))
        # 3) CLI 종료 코드: 깨끗한 폴더 0, 양성 폴더 1, 없는 경로 2, 잘못된 옵션 3 (4)
        def rc(*a):
            return subprocess.run(["bash", SCRIPT_PATH] + list(a), stdout=subprocess.DEVNULL,
                                  stderr=subprocess.DEVNULL).returncode
        checks = [
            ("EXIT-0", rc(d) == 0),
            ("EXIT-1", rc(os.path.join(tmp, "p00")) == 1),
            ("EXIT-2", rc(os.path.join(tmp, "does-not-exist")) == 2),
            ("EXIT-3", rc("--bogus-option") == 3),
        ]
        for name, ok in checks:
            (passed if ok else failed).append(name) if ok else failed.append(name + " 실패")
        # 4) --json 형식 (1)
        r = subprocess.run(["bash", SCRIPT_PATH, "--json", os.path.join(tmp, "p01")],
                           capture_output=True, text=True)
        try:
            data = json.loads(r.stdout)
            ok = r.returncode == 1 and isinstance(data.get("risks"), list) and data.get("risks")
            (passed.append("JSON") if ok else failed.append("JSON 출력 형식 실패"))
        except Exception as e:  # noqa
            failed.append("JSON 파싱 실패: %s" % e)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)

    total = len(passed) + len(failed)
    for f in failed:
        print("  FAIL:", f)
    print("self-test: %d/%d 통과" % (len(passed), total))
    return 0 if not failed else 1


if "--self-test" in ARGS:
    sys.exit(run_self_test())

as_json = "--json" in ARGS
quiet = "--quiet" in ARGS
targets = [a for a in ARGS if not a.startswith("-") and a != "--"]
if not targets:
    targets = ["."]
files, risks, warns, errors = scan(targets)

if as_json:
    print(json.dumps({
        "targets": targets,
        "scanned_files": len(files),
        "risks": [{"rule": r[1], "file": r[2], "line": r[3], "excerpt": r[4]} for r in risks],
        "warnings": [{"rule": r[1], "file": r[2], "line": r[3], "excerpt": r[4]} for r in warns],
        "errors": [{"file": e[0], "error": e[1]} for e in errors],
        "summary": {"risks": len(risks), "warnings": len(warns), "errors": len(errors)},
    }, ensure_ascii=False, indent=2))
else:
    if not quiet:
        print("── 쿠버네티스 관리자 계정·인증 수단·외부 접근 점검 ──────────────")
        print("대상: %s  ·  스캔 파일 %d개" % (" ".join(targets), len(files)))
        print()
        for tag, arr in (("위험", risks), ("경고", warns)):
            for (sev, rule, fp, lno, ex) in arr:
                loc = ("%s:%d" % (fp, lno)) if lno else fp
                print("[%s] %-22s %s" % (tag, rule, loc))
                print("        %s" % ex)
        for fp, err in errors:
            print("[오류] %s: %s" % (fp, err))
        print()
    print("요약: 위험 %d · 경고 %d · 읽기 오류 %d" % (len(risks), len(warns), len(errors)))
    if risks or warns:
        print("조치: kubeconfig는 600으로 두고 정적 토큰·키 대신 단기 자격 증명을 쓰세요. cluster-admin·와일드카드")
        print("      권한을 줄이고, 익명 인증·AlwaysAllow를 끄고, API 서버는 신뢰한 CIDR에서만 열고, 감사 로그를")
        print("      남기세요. 관리자 연락처가 노출됐다면 사칭 전화·문자에 대비해 관리자 인증 수단을 교체하세요.")
sys.exit(1 if (risks or warns) else (2 if errors else 0))
PY
