#!/usr/bin/env bash
set -euo pipefail

# Cleanly remove Yoriichi Tsugikuni terminal configuration files and ~/.zshrc hook.
ZSHRC="${HOME}/.zshrc"

if [[ -f "${ZSHRC}" ]]; then
  TMP_ZSHRC="$(mktemp)"
  awk '
    /^# >>> yoriichi-terminal >>>$/ { skip=1; next }
    /^# <<< yoriichi-terminal <<<$/ { skip=0; next }
    !skip { print }
  ' "${ZSHRC}" > "${TMP_ZSHRC}"
  mv "${TMP_ZSHRC}" "${ZSHRC}"
fi

rm -f \
  "${HOME}/.config/kitty/kitty.conf" \
  "${HOME}/.config/kitty/yoriichi.conf" \
  "${HOME}/.config/kitty/yoriichi-bg.png" \
  "${HOME}/.config/starship.toml" \
  "${HOME}/.tmux.conf" \
  "${HOME}/.config/fastfetch/config.jsonc" \
  "${HOME}/.config/fastfetch/hanafuda.txt" \
  "${HOME}/.config/btop/themes/yoriichi.theme" \
  "${HOME}/.config/bat/themes/Yoriichi.tmTheme" \
  "${HOME}/.local/share/konsole/Yoriichi.colorscheme" \
  "${HOME}/.config/yoriichi/yoriichi.zsh" \
  "${HOME}/.local/bin/y" \
  "${HOME}/.local/bin/yoriichi-fire" \
  "${HOME}/.local/bin/nichirin-3d" \
  "${HOME}/.local/bin/tw" \
  "${HOME}/.local/bin/sunfetch" \
  "${HOME}/.local/bin/hinokami" \
  "${HOME}/.local/bin/tcb" \
  "${HOME}/.local/bin/sun-hub" \
  "${HOME}/.local/bin/sun-tmux-status" \
  "${HOME}/.local/bin/sun-notify" \
  "${HOME}/.local/bin/sun-palette" \
  "${HOME}/.local/bin/sun-workspace" \
  "${HOME}/.local/bin/sun-setup"

rmdir "${HOME}/.config/yoriichi" 2>/dev/null || true

if [[ -f "${HOME}/.config/btop/btop.conf" ]]; then
  sed -i 's|^color_theme = "yoriichi"$|color_theme = "Default"|' "${HOME}/.config/btop/btop.conf"
fi

echo "Removed Yoriichi terminal configs, CLI symlinks, and ~/.zshrc fence."
echo "Any prior backups remain in ~/.yoriichi-backup-* if you want to restore them."
