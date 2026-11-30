#!/usr/bin/env bash
set -euo pipefail

# Yoriichi Tsugikuni (Sun Breathing) Terminal Suite Installer
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
BACKUP_DIR="${HOME}/.yoriichi-backup-$(date +%Y%m%d-%H%M%S)"
CONFIGS_ONLY=0
CORE_ONLY=0
WITH_GNOME=1
BACKED_UP=0

for arg in "$@"; do
  case "${arg}" in
    --configs-only) CONFIGS_ONLY=1 ;;
    --core-only)    CORE_ONLY=1 ;;
    --with-gnome)   WITH_GNOME=1 ;;
    --no-gnome)     WITH_GNOME=0 ;;
    -h|--help)
      cat <<'EOF'
Usage: ./install.sh [--core-only] [--configs-only] [--no-gnome]
  --core-only     Install only required core packages (zsh, tmux, python3, numpy, pillow, libnotify) + font + configs.
  --configs-only  Install theme, tools, and shell configs without running package managers or downloading fonts.
  --no-gnome      Skip applying the Yoriichi palette to GNOME Terminal.
EOF
      exit 0
      ;;
    *)
      echo "Unknown option: ${arg}" >&2
      exit 1
      ;;
  esac
done

backup_if_exists() {
  local target="$1"
  if [[ -e "${target}" && ! -L "${target}" ]]; then
    local rel="${target#"${HOME}/"}"
    mkdir -p "${BACKUP_DIR}/$(dirname "${rel}")"
    cp -a "${target}" "${BACKUP_DIR}/${rel}"
    BACKED_UP=1
  fi
}

install_file() {
  local src="$1"
  local dst="$2"
  mkdir -p "$(dirname "${dst}")"
  backup_if_exists "${dst}"
  cp "${src}" "${dst}"
}

install_packages() {
  if command -v apt-get >/dev/null 2>&1; then
    echo "☀ Installing core dependencies via apt..."
    sudo apt-get update
    sudo apt-get install -y \
      zsh tmux python3 python3-numpy python3-pil libnotify-bin fontconfig curl \
      zsh-autosuggestions zsh-syntax-highlighting
    if (( CORE_ONLY == 0 )); then
      echo "☀ Installing optional Sun Breathing CLI enhancements (skipping any unavailable on your distro)..."
      for pkg in kitty starship fastfetch fzf zoxide eza bat btop; do
        sudo apt-get install -y "${pkg}" 2>/dev/null || echo "  Skipped optional package: ${pkg}"
      done
    fi
  elif command -v dnf >/dev/null 2>&1; then
    echo "☀ Installing core dependencies via dnf..."
    sudo dnf install -y zsh tmux python3 python3-numpy python3-pillow libnotify fontconfig curl
    if (( CORE_ONLY == 0 )); then
      for pkg in kitty fzf zoxide eza bat btop zsh-autosuggestions zsh-syntax-highlighting; do
        sudo dnf install -y "${pkg}" 2>/dev/null || echo "  Skipped optional package: ${pkg}"
      done
    fi
  elif command -v pacman >/dev/null 2>&1; then
    echo "☀ Installing core dependencies via pacman..."
    sudo pacman -Sy --noconfirm --needed zsh tmux python python-numpy python-pillow libnotify fontconfig curl
    if (( CORE_ONLY == 0 )); then
      for pkg in kitty starship fastfetch fzf zoxide eza bat btop zsh-autosuggestions zsh-syntax-highlighting; do
        sudo pacman -S --noconfirm --needed "${pkg}" 2>/dev/null || echo "  Skipped optional package: ${pkg}"
      done
    fi
  else
    echo "⚠ No supported package manager (apt/dnf/pacman) detected; ensure zsh, tmux, python3, numpy, and pillow are installed." >&2
  fi
}

if (( CONFIGS_ONLY == 0 )); then
  install_packages

  if ! fc-list : family 2>/dev/null | grep -qi "JetBrainsMono Nerd Font"; then
    echo "☀ Installing JetBrainsMono Nerd Font..."
    FONT_DIR="${HOME}/.local/share/fonts/JetBrainsMonoNerd"
    TMP_ZIP="$(mktemp --suffix=.zip)"
    mkdir -p "${FONT_DIR}"
    curl -fL "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip" -o "${TMP_ZIP}"
    python3 -m zipfile -e "${TMP_ZIP}" "${FONT_DIR}"
    rm -f "${TMP_ZIP}"
    fc-cache -f "${FONT_DIR}" >/dev/null 2>&1 || fc-cache -f >/dev/null 2>&1 || true
  fi
fi

echo "☀ Installing configs and assets..."
install_file "${SCRIPT_DIR}/kitty/kitty.conf" "${HOME}/.config/kitty/kitty.conf"
install_file "${SCRIPT_DIR}/kitty/yoriichi.conf" "${HOME}/.config/kitty/yoriichi.conf"
if [[ -f "${SCRIPT_DIR}/assets/yoriichi-bg.png" ]]; then
  install_file "${SCRIPT_DIR}/assets/yoriichi-bg.png" "${HOME}/.config/kitty/yoriichi-bg.png"
fi
install_file "${SCRIPT_DIR}/starship/starship.toml" "${HOME}/.config/starship.toml"
install_file "${SCRIPT_DIR}/tmux/tmux.conf" "${HOME}/.tmux.conf"
install_file "${SCRIPT_DIR}/fastfetch/config.jsonc" "${HOME}/.config/fastfetch/config.jsonc"
install_file "${SCRIPT_DIR}/fastfetch/hanafuda.txt" "${HOME}/.config/fastfetch/hanafuda.txt"
install_file "${SCRIPT_DIR}/btop/yoriichi.theme" "${HOME}/.config/btop/themes/yoriichi.theme"
install_file "${SCRIPT_DIR}/bat/Yoriichi.tmTheme" "${HOME}/.config/bat/themes/Yoriichi.tmTheme"
install_file "${SCRIPT_DIR}/konsole/Yoriichi.colorscheme" "${HOME}/.local/share/konsole/Yoriichi.colorscheme"
install_file "${SCRIPT_DIR}/zsh/yoriichi.zsh" "${HOME}/.config/yoriichi/yoriichi.zsh"

mkdir -p "${HOME}/.local/bin"
for tool in y yoriichi-fire nichirin-3d tw sunfetch hinokami tcb sun-hub sun-tmux-status sun-notify sun-palette sun-workspace sun-setup; do
  if [[ -f "${SCRIPT_DIR}/bin/${tool}" ]]; then
    ln -sf "${SCRIPT_DIR}/bin/${tool}" "${HOME}/.local/bin/${tool}"
  fi
done
ln -sf "${SCRIPT_DIR}/verify.sh" "${HOME}/.local/bin/yoriichi-verify"
ln -sf "${SCRIPT_DIR}/uninstall.sh" "${HOME}/.local/bin/yoriichi-uninstall"

BTOP_CONF="${HOME}/.config/btop/btop.conf"
if [[ -f "${BTOP_CONF}" ]]; then
  backup_if_exists "${BTOP_CONF}"
  if grep -q '^color_theme' "${BTOP_CONF}"; then
    sed -i 's|^color_theme.*|color_theme = "yoriichi"|' "${BTOP_CONF}"
  else
    printf '\ncolor_theme = "yoriichi"\n' >> "${BTOP_CONF}"
  fi
else
  printf 'color_theme = "yoriichi"\n' > "${BTOP_CONF}"
fi

if command -v bat >/dev/null 2>&1; then
  bat cache --build >/dev/null 2>&1 || true
elif command -v batcat >/dev/null 2>&1; then
  batcat cache --build >/dev/null 2>&1 || true
fi

ZSHRC="${HOME}/.zshrc"
touch "${ZSHRC}"
backup_if_exists "${ZSHRC}"
if ! grep -q '^# >>> yoriichi-terminal >>>$' "${ZSHRC}"; then
  cat >> "${ZSHRC}" <<'EOF'

# >>> yoriichi-terminal >>>
[[ -r "${HOME}/.config/yoriichi/yoriichi.zsh" ]] && source "${HOME}/.config/yoriichi/yoriichi.zsh"
# <<< yoriichi-terminal <<<
EOF
fi

if (( CONFIGS_ONLY == 0 )) && (( WITH_GNOME == 1 )); then
  bash "${SCRIPT_DIR}/gnome-terminal/apply-yoriichi.sh"
fi

ZSH_BIN="$(command -v zsh || true)"
CURRENT_SHELL="$(getent passwd "${USER:-$(id -un)}" 2>/dev/null | cut -d: -f7 || echo "${SHELL:-}")"
if (( CONFIGS_ONLY == 0 )) && [[ -n "${ZSH_BIN}" ]] && [[ "$(basename "${CURRENT_SHELL}")" != "zsh" ]]; then
  echo "☀ Setting default login shell to zsh (${ZSH_BIN})..."
  sudo chsh -s "${ZSH_BIN}" "${USER:-$(id -un)}" 2>/dev/null || chsh -s "${ZSH_BIN}" 2>/dev/null || true
fi

echo "☀ Yoriichi Tsugikuni terminal setup complete."
if (( BACKED_UP == 1 )); then
  echo "  Backups saved to: ${BACKUP_DIR}"
fi
if [[ "$(basename "${SHELL:-}")" != "zsh" ]]; then
  echo "  Run 'exec zsh' now (or log out/in for GNOME Terminal, or open 'kitty') to enter Sun Breathing mode."
else
  echo "  Open a new terminal tab (or run 'exec zsh' / 'kitty') to enter Sun Breathing mode."
fi
