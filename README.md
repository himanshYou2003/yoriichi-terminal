# Yoriichi Tsugikuni Terminal Suite (Sun Breathing)

![Yoriichi Tsugikuni Terminal Preview](assets/preview-burgundy.png)

Full-stack Yoriichi Tsugikuni Linux terminal theme & interactive suite: real-time NumPy fire silhouette, 3D spinning Nichirin katana, full-screen Sun Breathing strikes, Reality Slash screen cleaver, Transparent World system cockpit, styled GNOME notifications, powerline prompt, and `tmux` popups.

## Global One-Line Install (Any Linux Distro)
```bash
curl -fsSL https://raw.githubusercontent.com/himanshYou2003/yoriichi-terminal/main/bootstrap.sh | bash
```

Optional lightweight modes:
```bash
# Core dependencies only (zsh, tmux, python3, numpy, pillow, font, configs — skips kitty/starship/btop)
curl -fsSL https://raw.githubusercontent.com/himanshYou2003/yoriichi-terminal/main/bootstrap.sh | bash -s -- --core-only

# Also theme GNOME Terminal's default profile
curl -fsSL https://raw.githubusercontent.com/himanshYou2003/yoriichi-terminal/main/bootstrap.sh | bash -s -- --with-gnome
```

## Commands
- `y` (`y [1-13]`, `y --cut`, `y --sound`, `y --no-sound`, `y --fetch`, `y --large`, `y --ultra`): Triggers one of 7 Sun Breathing strike choreographies across all 13 Forms with katana audio enabled by default (`y --cut` runs Reality Slash; `--no-sound` or `YORIICHI_NO_SOUND=1` mutes audio).
- `yoriichi-fire`: Real-time NumPy 2D Hinokami fire simulation burning behind Yoriichi's silhouette.
- `nichirin-3d`: Real-time 3D spinning Nichirin katana wrapped in a helical flame vortex.
- `tw`: Transparent World X-Ray system cockpit (CPU/MEM/Net rates, open listening ports, clickable process table with `[s]` Sever).
- `sun-hub` (or press `Alt+Y` in `zsh`, or `prefix + y` in `tmux`): Clickable + keyboard interactive launcher for all tools.
- `sunfetch` (`--hd` in Kitty for native pixel graphics, `--face` for Yoriichi face portrait, `--large`, `--ultra`): Displays your 24-bit Burgundy Demon Slayer Mark alongside system vitals and Slayer Rank progression.
- `hinokami [1-13 | --all]`: Animated Sun Breathing katana slash & showcase of the 13 Forms.
- `tcb [minutes] [--bg]`: Total Concentration Breathing interactive live countdown bar (`q` to stop, syncs countdown to the `tmux` top bar, styled desktop notification on completion).
- `sun-palette`: True-color palette preview, Nerd Font glyph check, and installed CLI diagnostics.
- `sun-workspace`: Launches a 3-pane `tmux` Sun Breathing workspace.
- `sun-setup`: Installs optional Kali/Debian CLI packages (`kitty`, `starship`, `fastfetch`, `fzf`, `zoxide`, `eza`, `bat`, `btop`).

## `tmux` Keybindings
- `prefix + |` / `prefix + -`: Split horizontal / vertical in current directory.
- `prefix + x`: Floating `tw` Transparent World cockpit popup.
- `prefix + y`: Floating `sun-hub` launcher popup.
- `prefix + g`: Floating git status & log popup.
- `prefix + b`: Floating `btop` / `top` system monitor popup.
- `prefix + h`: Floating 13 Forms of Sun Breathing reference popup.
- `prefix + d`: Floating `sunfetch` dashboard popup.

## IDE Integrated Terminal Parity
Copy the JSON from [vscode-yoriichi-terminal.json](file:///home/spekctrum/.local/share/yoriichi-terminal/ide/vscode-yoriichi-terminal.json) into your VS Code / IDE `settings.json` to match Kitty's obsidian background, crimson/gold ANSI palette, and `JetBrainsMono Nerd Font`.

## Verify or Uninstall
```bash
yoriichi-verify
yoriichi-uninstall
```
