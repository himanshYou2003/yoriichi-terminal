#!/usr/bin/env bash
set -euo pipefail

# One-line global installer for Yoriichi Tsugikuni Terminal Suite.
# Usage: curl -fsSL https://raw.githubusercontent.com/himanshYou2003/yoriichi-terminal/main/bootstrap.sh | bash

REPO_URL="${YORIICHI_REPO:-https://github.com/himanshYou2003/yoriichi-terminal.git}"
INSTALL_DIR="${YORIICHI_DIR:-${HOME}/.local/share/yoriichi-terminal}"

ensure_git() {
  if command -v git >/dev/null 2>&1; then
    return 0
  fi
  echo "☀ Installing git..."
  if command -v apt-get >/dev/null 2>&1; then
    sudo apt-get update && sudo apt-get install -y git
  elif command -v dnf >/dev/null 2>&1; then
    sudo dnf install -y git
  elif command -v pacman >/dev/null 2>&1; then
    sudo pacman -Sy --noconfirm git
  else
    echo "Error: 'git' is required. Please install git and re-run." >&2
    exit 1
  fi
}

ensure_git

mkdir -p "$(dirname "${INSTALL_DIR}")"

if [[ -d "${INSTALL_DIR}/.git" ]]; then
  echo "☀ Updating existing Yoriichi Terminal Suite in ${INSTALL_DIR}..."
  git -C "${INSTALL_DIR}" pull --ff-only
else
  if [[ -e "${INSTALL_DIR}" ]]; then
    BACKUP="${INSTALL_DIR}.bak-$(date +%Y%m%d-%H%M%S)"
    echo "☀ Backing up existing directory to ${BACKUP}..."
    mv "${INSTALL_DIR}" "${BACKUP}"
  fi
  echo "☀ Cloning Yoriichi Terminal Suite..."
  git clone --depth 1 "${REPO_URL}" "${INSTALL_DIR}"
fi

exec bash "${INSTALL_DIR}/install.sh" "$@"
