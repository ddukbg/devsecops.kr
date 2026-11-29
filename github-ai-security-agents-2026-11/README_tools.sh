#!/usr/bin/env bash
# README_tools.sh — GitHub AI 보안·에이전트 트렌드 4선 (2026-11-30)
# 환경 점검만 한다. 아무것도 설치·변경하지 않는다. (--print-install 로 설치 명령만 출력)
#
# 대상: elementalsouls/Claude-BugHunter, microsoft/PyRIT v1.2,
#       opensandbox-group/OpenSandbox, TencentCloud/CubeSandbox, astro-dally/Hody
#
# ⚠️ Claude-BugHunter·PyRIT는 '허가받은 대상'에만 사용한다.
#    소유했거나 서면 승인을 받은 자산·모델에만 실행하고, 사내 scope 문서를 먼저 만든다.

set -u

PRINT_INSTALL=0
[ "${1:-}" = "--print-install" ] && PRINT_INSTALL=1

ok()   { printf '  \033[32mOK\033[0m   %s\n' "$*"; }
no()   { printf '  \033[31mMISS\033[0m %s\n' "$*"; }
info() { printf '       %s\n' "$*"; }
head_() { printf '\n%s\n' "$*"; }

ver() { "$@" 2>/dev/null | head -n1; }

head_ "1) 공통 환경"
if command -v python3 >/dev/null 2>&1; then
  PYV=$(python3 -c 'import sys;print("%d.%d"%sys.version_info[:2])' 2>/dev/null)
  PYOK=$(python3 -c 'import sys;print(1 if sys.version_info[:2]>=(3,11) else 0)' 2>/dev/null)
  if [ "${PYOK:-0}" = "1" ]; then
    ok "python3 ${PYV} (PyRIT v1.2 요구: 3.11–3.14)"
  else
    no "python3 ${PYV:-?} — PyRIT v1.2는 3.11 이상 필요 (3.10 지원 종료)"
  fi
else
  no "python3 없음 (PyRIT)"
fi
command -v pipx >/dev/null 2>&1 && ok "pipx $(ver pipx --version)" || info "pipx 없음 — Claude-BugHunter CLI 설치 시 필요"
command -v go    >/dev/null 2>&1 && ok "go $(go version | awk '{print $3}')" || info "go 없음 — Hody 소스 빌드 시 Go 1.26+ 필요"

head_ "2) 컨테이너·클러스터 (Hody, 샌드박스)"
command -v docker  >/dev/null 2>&1 && ok "docker $(ver docker --version)" || no "docker 없음 — Hody 진단과 OpenSandbox 로컬 실행에 필요"
command -v kubectl >/dev/null 2>&1 && ok "kubectl $(kubectl version --client 2>/dev/null | head -n1)" || info "kubectl 없음 — K8s 파드 진단은 필요할 때만"

head_ "3) 가상화 (CubeSandbox)"
ARCH=$(uname -m)
info "arch: ${ARCH}"
if [ "${ARCH}" = "x86_64" ]; then ok "x86_64"; else no "x86_64 아님 — CubeSandbox Quick Start는 x86_64 Linux + KVM 기준"; fi
[ -e /dev/kvm ] && ok "/dev/kvm 존재 (중첩 가상화 없으면 PVM 배포 경로 사용)" || info "/dev/kvm 없음 — PVM(클라우드 VM) 배포 경로 검토"

head_ "4) 자격증명 노출 점검 (Hody 원칙: 로그를 모델에 그대로 붙이지 않는다)"
info "진단 로그를 외부 모델로 보내기 전에 최소한 아래가 마스킹되는지 확인:"
info "  · *_PASSWORD, *_TOKEN, *_KEY, Authorization 헤더, 쿠키"
info "  · 4자 미만 값과 hex-only 값은 자동 마스킹에서 빠질 수 있음 (Hody 공개 한계)"

if [ "${PRINT_INSTALL}" = "1" ]; then
  head_ "설치 명령 (직접 검토 후 수동 실행)"
  cat <<'EOF'
  # 1) Claude-BugHunter — 승인된 자산에만
  pipx install claude-bughunter
  #    또는 Claude Code 안에서: /plugin marketplace add elementalsouls/Claude-BugHunter

  # 2) PyRIT v1.2 — Python 3.11~3.14
  python3 -m pip install "pyrit==1.2.1"

  # 3) Hody v0.2.0 — macOS
  brew install astro-dally/tap/hody
  #    Linux/Windows: Releases 바이너리 + checksums.txt 검증

  # 4) OpenSandbox — 로컬 Docker로 시작
  uvx opensandbox-server init-config ~/.sandbox.toml --example docker
  uvx opensandbox-server
  #    운영: K8s 배포 가이드, 이미지는 digest로 고정 (umbrella 릴리스 서명 공백 유의)

  # 5) CubeSandbox — x86_64 + KVM, E2B 호환
  #    Quick Start: https://github.com/TencentCloud/CubeSandbox/blob/master/docs/guide/quickstart.md
EOF
  head_ "설치 후 공통 확인"
  info "레드팀 툴은 스테이징·내 모델에만, 범위 문서(scope)와 승인 기록을 먼저 남긴다."
fi

printf '\n완료. 이 스크립트는 시스템을 변경하지 않았습니다.\n'
