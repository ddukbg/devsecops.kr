#!/usr/bin/env bash
# check_k8s_138_upgrade_readiness.sh
# 쿠버네티스 v1.38 업그레이드 사전 점검 — 읽기 전용 (클러스터·파일을 바꾸지 않습니다)
#
# 확인 항목
#   1) kubelet 설정의 cgroupDriver 필드         (v1.38에서 거부, LegacyCgroupDriverFallback은 임시)
#   2) 노드 cgroup 버전                         (cgroup v1은 failCgroupV1: false 없이는 kubelet 기동 실패)
#   3) kubectl WebSocket opt-out 환경변수        (KUBECTL_REMOTE_COMMAND_WEBSOCKETS / KUBECTL_PORT_FORWARD_WEBSOCKETS 제거)
#   4) kuberc 크리덴셜 플러그인 allowlist의 name (v1 API에서 제거, command로 바꿔야 함)
#   5) admission webhook 규칙의 가상 리소스      (TokenReview·SubjectAccessReview 등은 웹훅에 전달되지 않음)
#   6) Pod 단위 자원(spec.resources) 사용        (LimitedSwap 노드에서 request==limit이면 스왑 0)
#
# 사용법
#   bash check_k8s_138_upgrade_readiness.sh --self-test
#   bash check_k8s_138_upgrade_readiness.sh                       # 기본 경로로 이 호스트 점검
#   bash check_k8s_138_upgrade_readiness.sh --kubelet-config /var/lib/kubelet/config.yaml \
#        --kuberc ~/.kube/kuberc --manifests ./deploy --env-files ./ci --json
#
# 종료 코드: 0 = 점검 완료(경고 유무와 무관), 2 = 사용법 오류
set -u

KUBELET_CONFIG="/var/lib/kubelet/config.yaml"
KUBELET_FLAGS="/var/lib/kubelet/kubeadm-flags.env"
KUBERC="$HOME/.kube/kuberc"
MANIFEST_DIR=""
ENV_DIR=""
JSON=0
SELF_TEST=0
WARN_COUNT=0
INFO_COUNT=0
RESULTS=""

usage() {
  sed -n '2,22p' "$0" | sed 's/^# \{0,1\}//'
}

while [ $# -gt 0 ]; do
  case "$1" in
    --self-test) SELF_TEST=1 ;;
    --kubelet-config) KUBELET_CONFIG="${2:-}"; shift ;;
    --kuberc) KUBERC="${2:-}"; shift ;;
    --manifests) MANIFEST_DIR="${2:-}"; shift ;;
    --env-files) ENV_DIR="${2:-}"; shift ;;
    --json) JSON=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage >&2; exit 2 ;;
  esac
  shift
done

record() { # record <level> <key> <message>
  local level="$1" key="$2" msg="$3"
  if [ "$level" = "WARN" ]; then WARN_COUNT=$((WARN_COUNT + 1)); else INFO_COUNT=$((INFO_COUNT + 1)); fi
  RESULTS="${RESULTS}${level}|${key}|${msg}
"
  if [ "$JSON" -eq 0 ]; then
    printf '[%s] %-22s %s\n' "$level" "$key" "$msg"
  fi
}

# ---------------------------------------------------------------- 1) cgroupDriver
check_cgroup_driver() { # <kubelet config> <kubeadm flags>
  local cfg="$1" flags="$2" hits=0
  if [ -f "$cfg" ] && grep -Eq '^[[:space:]]*cgroupDriver[[:space:]]*:' "$cfg" 2>/dev/null; then
    local val
    val=$(grep -E '^[[:space:]]*cgroupDriver[[:space:]]*:' "$cfg" | head -1 | sed 's/.*:[[:space:]]*//;s/[[:space:]]*$//')
    record WARN "cgroupDriver" "kubelet 설정에 cgroupDriver: ${val} — v1.38 kubelet은 이 필드를 거부합니다(런타임이 CRI RuntimeConfig로 보고해야 함)"
    hits=$((hits + 1))
  fi
  if [ -f "$flags" ] && grep -q -- '--cgroup-driver' "$flags" 2>/dev/null; then
    record WARN "cgroupDriver" "kubeadm-flags.env에 --cgroup-driver 인자 — v1.38에서는 런타임 보고값을 쓰도록 제거하세요"
    hits=$((hits + 1))
  fi
  return "$hits"
}

# ---------------------------------------------------------------- 2) cgroup 버전
check_cgroup_version() { # <cgroup mount point>
  local mp="${1:-/sys/fs/cgroup}" fstype=""
  if [ -r /proc/self/mountinfo ] && command -v findmnt >/dev/null 2>&1; then
    fstype=$(findmnt -no FSTYPE "$mp" 2>/dev/null || true)
  fi
  if [ -z "$fstype" ]; then
    fstype=$(stat -fc %T "$mp" 2>/dev/null || true)
  fi
  case "$fstype" in
    cgroup2fs|tmpfs2)
      record INFO "cgroup_version" "cgroup v2 (${fstype}) — v1.38 노드 요건 충족" ;;
    cgroup|tmpfs)
      record WARN "cgroup_version" "cgroup v1 (${fstype}) — failCgroupV1: false 없이는 v1.38 kubelet이 기동하지 않습니다. v2 마이그레이션 계획 필요" ;;
    "")
      record INFO "cgroup_version" "cgroup 파일시스템 유형을 읽지 못했습니다 (컨테이너 안이거나 권한 부족)" ;;
    *)
      record INFO "cgroup_version" "cgroup 파일시스템 유형: ${fstype} (판정 불가)" ;;
  esac
}

# ---------------------------------------------------------------- 3) kubectl WebSocket 환경변수
check_websocket_env() { # <dir>
  local dir="$1" hits=0 f
  [ -z "$dir" ] && return 0
  while IFS= read -r f; do
    if grep -qE 'KUBECTL_(REMOTE_COMMAND|PORT_FORWARD)_WEBSOCKETS' "$f" 2>/dev/null; then
      record WARN "kubectl_ws_env" "$f 에 KUBECTL_*_WEBSOCKETS 설정 — v1.38에서 제거되어 효과가 없습니다(지워도 동작 동일)"
      hits=$((hits + 1))
    fi
  done <<EOF
$(find "$dir" -maxdepth 3 -type f \( -name '*.sh' -o -name '*.yml' -o -name '*.yaml' -o -name '*.env' -o -name 'Dockerfile*' -o -name 'Makefile' \) 2>/dev/null | head -500)
EOF
  return "$hits"
}

# ---------------------------------------------------------------- 4) kuberc name 필드
check_kuberc_name() { # <kuberc file>
  local f="$1" hits=0
  [ -f "$f" ] || return 0
  local n
  n=$(grep -cE '^[[:space:]]*-?[[:space:]]*name[[:space:]]*:[[:space:]]*[A-Za-z0-9._/-]+[[:space:]]*$' "$f" 2>/dev/null || true)
  if [ "${n:-0}" -gt 0 ]; then
    record WARN "kuberc_name" "${f} 에 name 필드 ${n}건 — kubectl.config.k8s.io/v1에서 제거됩니다. command로 바꾸세요"
    hits=$n
  fi
  return "$hits"
}

# ---------------------------------------------------------------- 5) webhook 가상 리소스
check_webhook_virtual_resources() { # <manifest dir or file>
  local target="$1" hits=0
  [ -e "$target" ] || return 0
  local n
  n=$(grep -rEc 'tokenreviews|subjectaccessreviews|selfsubjectaccessreviews|selfsubjectreviews|selfsubjectrulesreviews|localsubjectaccessreviews' "$target" 2>/dev/null | awk -F: '{s+=$NF} END {print s+0}')
  if [ "${n:-0}" -gt 0 ]; then
    record WARN "webhook_virtual" "웹훅 규칙에 TokenReview·SubjectAccessReview 계열 ${n}건 — v1.37부터 이 요청은 웹훅에 전달되지 않습니다(ExcludeAdmissionWebhookVirtualResources 기본 on)"
    hits=$n
  fi
  return "$hits"
}

# ---------------------------------------------------------------- 6) Pod 단위 자원 + 스왑
check_pod_level_resources() { # <kubelet config> <manifest dir>
  local cfg="$1" dir="$2" hits=0
  if [ -f "$cfg" ] && grep -qi 'LimitedSwap' "$cfg" 2>/dev/null; then
    record WARN "pod_level_swap" "$cfg 에 LimitedSwap 설정 — v1.38은 Pod 단위 메모리로 스왑 한도를 계산합니다(Pod request == limit 이면 스왑 0)"
    hits=$((hits + 1))
  fi
  if [ -n "$dir" ] && [ -e "$dir" ]; then
    local n
    n=$(grep -rlE '^[[:space:]]{2,6}resources[[:space:]]*:' "$dir" 2>/dev/null | wc -l | tr -d ' ')
    if [ "${n:-0}" -gt 0 ]; then
      record INFO "pod_level_resources" "Pod 단위 resources(spec.resources) 후보 파일 ${n}개 — v1.38에서 Stable, 스왑·LimitRanger 동작 변화 확인 필요"
      hits=$((hits + 1))
    fi
  fi
  return "$hits"
}

# ---------------------------------------------------------------- self-test
self_test() {
  local tmp rc=0 fail=0
  tmp=$(mktemp -d) || { echo "임시 디렉터리를 만들지 못했습니다" >&2; return 1; }
  mkdir -p "$tmp/manifests" "$tmp/ci"
  cat > "$tmp/kubelet.yaml" <<'YAML'
apiVersion: kubelet.config.k8s.io/v1beta1
kind: KubeletConfiguration
cgroupDriver: systemd
failCgroupV1: false
memorySwap:
  swapBehavior: LimitedSwap
YAML
  printf 'KUBELET_KUBEADM_ARGS="--container-runtime-endpoint=unix:///run/containerd/containerd.sock --cgroup-driver=systemd"\n' > "$tmp/kubeadm-flags.env"
  cat > "$tmp/kuberc" <<'YAML'
apiVersion: kubectl.config.k8s.io/v1beta1
kind: Preference
credentialPluginPolicy: Allowlist
credentialPluginAllowlist:
  - name: aws-iam-authenticator
    command: aws-iam-authenticator
YAML
  cat > "$tmp/manifests/webhook.yaml" <<'YAML'
apiVersion: admissionregistration.k8s.io/v1
kind: ValidatingWebhookConfiguration
metadata:
  name: demo
webhooks:
  - name: demo.example.com
    rules:
      - apiGroups: ["authentication.k8s.io"]
        resources: ["tokenreviews"]
        operations: ["CREATE"]
      - apiGroups: ["authorization.k8s.io"]
        resources: ["subjectaccessreviews"]
        operations: ["CREATE"]
YAML
  cat > "$tmp/manifests/pod.yaml" <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: demo
spec:
  resources:
    requests:
      cpu: "2"
      memory: 4Gi
  containers:
    - name: app
      image: nginx:1.31
YAML
  printf 'export KUBECTL_REMOTE_COMMAND_WEBSOCKETS=false\nexport KUBECTL_PORT_FORWARD_WEBSOCKETS=false\n' > "$tmp/ci/build.sh"

  assert() { # assert <설명> <기대> <실제>
    if [ "$2" = "$3" ]; then
      printf 'PASS  %-46s (%s)\n' "$1" "$3"
    else
      printf 'FAIL  %-46s 기대 %s / 실제 %s\n' "$1" "$2" "$3"
      fail=$((fail + 1))
    fi
  }

  check_cgroup_driver "$tmp/kubelet.yaml" "$tmp/kubeadm-flags.env" >/dev/null; rc=$?
  assert "cgroupDriver 설정 탐지(파일 2곳)" 2 "$rc"

  check_kuberc_name "$tmp/kuberc" >/dev/null; rc=$?
  assert "kuberc name 필드 탐지" 1 "$rc"

  check_websocket_env "$tmp/ci" >/dev/null; rc=$?
  assert "kubectl WebSocket 환경변수 탐지" 1 "$rc"

  check_webhook_virtual_resources "$tmp/manifests" >/dev/null; rc=$?
  assert "웹훅 가상 리소스 규칙 탐지" 2 "$rc"

  check_cgroup_driver "/nonexistent/kubelet.yaml" "/nonexistent/flags.env" >/dev/null; rc=$?
  assert "설정 파일이 없으면 경고 없음" 0 "$rc"

  check_kuberc_name "/nonexistent/kuberc" >/dev/null; rc=$?
  assert "kuberc 파일이 없으면 경고 없음" 0 "$rc"

  check_pod_level_resources "$tmp/kubelet.yaml" "$tmp/manifests" >/dev/null; rc=$?
  assert "LimitedSwap · Pod 단위 resources 탐지" 2 "$rc"

  rm -rf "$tmp"
  if [ "$fail" -eq 0 ]; then
    echo "SELF-TEST OK (7/7)"
    return 0
  fi
  echo "SELF-TEST FAIL ${fail}건" >&2
  return 1
}

# ---------------------------------------------------------------- main
if [ "$SELF_TEST" -eq 1 ]; then
  self_test
  exit $?
fi

echo "Kubernetes v1.38 업그레이드 사전 점검 (읽기 전용) — $(date '+%Y-%m-%d %H:%M:%S %Z')"
echo "릴리스 기준: v1.38.0-rc.1 (정식 v1.38.0은 2026-12-16 UTC 예정)"
echo

check_cgroup_driver "$KUBELET_CONFIG" "$KUBELET_FLAGS" >/dev/null
check_cgroup_version /sys/fs/cgroup
check_websocket_env "$ENV_DIR" >/dev/null
check_kuberc_name "$KUBERC" >/dev/null
check_webhook_virtual_resources "$MANIFEST_DIR" >/dev/null
check_pod_level_resources "$KUBELET_CONFIG" "$MANIFEST_DIR" >/dev/null

if command -v kubectl >/dev/null 2>&1; then
  ver=$(kubectl version --request-timeout=5s -o json 2>/dev/null | grep -o '"gitVersion": *"[^"]*"' | head -1 | sed 's/.*"\(v[^"]*\)"/\1/')
  if [ -n "${ver:-}" ]; then
    record INFO "cluster_version" "kubectl이 본 서버 버전: ${ver} (1.37 이하에서 올린다면 위 3개 항목을 먼저 처리)"
  fi
else
  record INFO "cluster_version" "kubectl이 없어 클러스터 버전은 확인하지 않았습니다"
fi

echo
echo "요약: 경고 ${WARN_COUNT}건 · 참고 ${INFO_COUNT}건"

if [ "$JSON" -eq 1 ]; then
  python3 - "$WARN_COUNT" "$INFO_COUNT" "$RESULTS" <<'PY' 2>/dev/null || true
import json, sys
warn, info, raw = sys.argv[1], sys.argv[2], sys.argv[3]
items = []
for line in raw.splitlines():
    if line.strip():
        level, key, msg = line.split("|", 2)
        items.append({"level": level, "check": key, "message": msg})
print(json.dumps({"warnings": int(warn), "notes": int(info), "findings": items}, ensure_ascii=False, indent=2))
PY
fi

echo
echo "이 스크립트는 아무것도 바꾸지 않습니다. 판정 근거: kubernetes.io v1.38 Sneak Peek(2026-11-23), CHANGELOG-1.38.md, KEP-4033·5573·5793·2837·5419·4815·3157·4006·3104"
exit 0
