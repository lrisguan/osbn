#!/bin/bash
# All scripts source this file
set -euo pipefail

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'
info() { echo -e "${GREEN}[INFO] $*${NC}"; }
warn() { echo -e "${YELLOW}[WARN] $*${NC}"; }
error() { echo -e "${RED}[ERRO] $*${NC}" >&2; }

# ---------- Package Manager ----------
if command -v apt &>/dev/null; then
  PKG_MGR="apt"
elif command -v dnf &>/dev/null; then
  PKG_MGR="dnf"
elif command -v pacman &>/dev/null; then
  PKG_MGR="pacman"
elif command -v zypper &>/dev/null; then
  PKG_MGR="zypper"
else
  error "unknown package manager"
  exit 1
fi

# ---------- Distribution / Package Type ----------
. /etc/os-release
case "$ID" in
debian | ubuntu | linuxmint | deepin | pop) PKG_TYPE="deb" ;;
fedora | rhel | centos | rocky | almalinux | opensuse*) PKG_TYPE="rpm" ;;
*)
  error "unknown package type for ID=$ID"
  exit 1
  ;;
esac

# ---------- Architecture ----------
ARCH=$(uname -m)
case "$ARCH" in
x86_64) ARCH_KEY="x64" ;;
aarch64 | arm64) ARCH_KEY="aarch64" ;;
*)
  error "unsupported architecture: $ARCH"
  exit 1
  ;;
esac

# ---------- Package Manager Operations (with flock to avoid race in make -j) ----------
install_pkg() {
  local pkg="$1"
  local -a pkgs
  local is_file=0

  if [[ -f "$pkg" ]]; then
    is_file=1
    pkgs=("$pkg")
  else
    read -ra pkgs <<<"$pkg"
  fi

  (
    flock -x 9
    if ((is_file)); then
      case "$PKG_MGR" in
      apt) sudo apt install -y "${pkgs[@]}" ;;
      dnf) sudo dnf install -y "${pkgs[@]}" ;;
      pacman) sudo pacman -U --noconfirm "${pkgs[@]}" ;;
      zypper) sudo zypper install -y "${pkgs[@]}" ;;
      esac
    else
      case "$PKG_MGR" in
      apt) sudo apt install -y "${pkgs[@]}" ;;
      dnf) sudo dnf install -y "${pkgs[@]}" ;;
      pacman) sudo pacman -S --noconfirm "${pkgs[@]}" ;;
      zypper) sudo zypper install -y "${pkgs[@]}" ;;
      esac
    fi
  ) 9>"/tmp/osbn-pkg.lock"
}

remove_pkg() {
  local -a pkgs=()
  local arg

  for arg in "$@"; do
    read -ra _split <<<"$arg"
    pkgs+=("${_split[@]}")
  done

  [[ ${#pkgs[@]} -eq 0 ]] && return 0

  (
    flock -x 9
    case "$PKG_MGR" in
    apt) sudo apt remove -y "${pkgs[@]}" ;;
    dnf) sudo dnf remove -y "${pkgs[@]}" ;;
    pacman) sudo pacman -R --noconfirm "${pkgs[@]}" ;;
    zypper) sudo zypper remove -y "${pkgs[@]}" ;;
    esac
  ) 9>"/tmp/osbn-pkg.lock"
}
