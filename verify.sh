#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"

echo "[1/8] Syntax checking shell and Python tools..."
bash -n "${SCRIPT_DIR}/bootstrap.sh"
bash -n "${SCRIPT_DIR}/install.sh"
bash -n "${SCRIPT_DIR}/uninstall.sh"
bash -n "${SCRIPT_DIR}/gnome-terminal/apply-yoriichi.sh"
bash -n "${SCRIPT_DIR}/bin/sun-workspace"
bash -n "${SCRIPT_DIR}/bin/sun-setup"
bash -n "${SCRIPT_DIR}/verify.sh"
zsh -n "${SCRIPT_DIR}/zsh/yoriichi.zsh"
python3 -m py_compile \
  "${SCRIPT_DIR}/scripts/build_assets.py" \
  "${SCRIPT_DIR}/lib/quadrant.py" \
  "${SCRIPT_DIR}/lib/slayer_stats.py" \
  "${SCRIPT_DIR}/bin/y" \
  "${SCRIPT_DIR}/bin/yoriichi-fire" \
  "${SCRIPT_DIR}/bin/nichirin-3d" \
  "${SCRIPT_DIR}/bin/tw" \
  "${SCRIPT_DIR}/bin/sunfetch" \
  "${SCRIPT_DIR}/bin/hinokami" \
  "${SCRIPT_DIR}/bin/tcb" \
  "${SCRIPT_DIR}/bin/sun-hub" \
  "${SCRIPT_DIR}/bin/sun-tmux-status" \
  "${SCRIPT_DIR}/bin/sun-notify" \
  "${SCRIPT_DIR}/bin/sun-palette"

echo "[2/8] Validating TOML, JSON, XML, Konsole INI, and portrait assets..."
python3 - <<PY
import configparser, json, tomllib, xml.etree.ElementTree as ET
from pathlib import Path

root = Path("${SCRIPT_DIR}")

with (root / "starship/starship.toml").open("rb") as f:
    toml_data = tomllib.load(f)
assert toml_data.get("palette") == "yoriichi", "Starship palette mismatch"

with (root / "fastfetch/config.jsonc").open("r", encoding="utf-8") as f:
    ff_data = json.load(f)
assert ff_data["logo"]["type"] == "file", "Fastfetch logo config invalid"

with (root / "ide/vscode-yoriichi-terminal.json").open("r", encoding="utf-8") as f:
    ide_data = json.load(f)
assert ide_data["workbench.colorCustomizations"]["terminal.background"] == "#0D0A0B"

ET.parse(root / "bat/Yoriichi.tmTheme")

cp = configparser.ConfigParser()
cp.read(root / "konsole/Yoriichi.colorscheme")
assert "Background" in cp and "Foreground" in cp, "Konsole colorscheme missing sections"

for asset in [
    "yoriichi.jpg",
    "yoriichi-mark.jpg",
    "yoriichi-mark.png",
    "yoriichi-face.ansi",
    "yoriichi-bg.png",
    "yoriichi-portrait.ansi",
    "yoriichi-portrait-compact.ansi",
    "yoriichi-portrait-large.ansi",
    "yoriichi-portrait-ultra.ansi",
    "nichirin-strike.wav",
    "icons/sun.png",
    "icons/mark.png",
    "icons/focus.png",
    "icons/sheathe.png",
]:
    p = root / "assets" / asset
    assert p.is_file() and p.stat().st_size > 0, f"Missing or empty asset: {p}"
PY

echo "[3/8] Testing tmux configuration syntax..."
TEST_HOME="$(mktemp -d)"
trap 'rm -rf "${TEST_HOME}"' EXIT
chmod 700 "${TEST_HOME}"
tmux -S "${TEST_HOME}/tmux.sock" -f "${SCRIPT_DIR}/tmux/tmux.conf" start-server \; kill-server

echo "[4/8] Running Senior QA checks across every README command & flag..."
"${SCRIPT_DIR}/bin/y" --startup --fast | grep -F "YORIICHI TSUGIKUNI" >/dev/null
"${SCRIPT_DIR}/bin/y" --fetch --fast | grep -F "YORIICHI TSUGIKUNI" >/dev/null
"${SCRIPT_DIR}/bin/y" --large --fast | grep -F "YORIICHI TSUGIKUNI" >/dev/null
"${SCRIPT_DIR}/bin/y" --ultra --fast | grep -F "YORIICHI TSUGIKUNI" >/dev/null
"${SCRIPT_DIR}/bin/y" --sound --fast | grep -F "日ノ呼吸" >/dev/null
"${SCRIPT_DIR}/bin/y" --no-sound --fast | grep -F "日ノ呼吸" >/dev/null
"${SCRIPT_DIR}/bin/y" 13 --fast | grep -F "Thirteenth Form" >/dev/null
if "${SCRIPT_DIR}/bin/y" 13 --fast | grep -F "YORIICHI TSUGIKUNI" >/dev/null; then
  echo "Expected plain y without --startup/--fetch/--large/--ultra not to repeat sunfetch" >&2
  exit 1
fi
if "${SCRIPT_DIR}/bin/y" 99 --fast 2>/dev/null; then
  echo "Expected y 99 to fail" >&2
  exit 1
fi
"${SCRIPT_DIR}/bin/sunfetch" | grep -F "YORIICHI TSUGIKUNI" >/dev/null
"${SCRIPT_DIR}/bin/sunfetch" --hd | grep -F "YORIICHI TSUGIKUNI" >/dev/null
"${SCRIPT_DIR}/bin/sunfetch" --large | grep -F "YORIICHI TSUGIKUNI" >/dev/null
"${SCRIPT_DIR}/bin/sunfetch" --ultra | grep -F "YORIICHI TSUGIKUNI" >/dev/null
"${SCRIPT_DIR}/bin/sunfetch" --compact | grep -F "YORIICHI TSUGIKUNI" >/dev/null
"${SCRIPT_DIR}/bin/sunfetch" --face | grep -F "YORIICHI TSUGIKUNI" >/dev/null
python3 - <<PY
import re
from pathlib import Path
# Ensure white background was stripped cleanly and Burgundy wine tone is active
mark_ansi = Path("${SCRIPT_DIR}/assets/yoriichi-portrait.ansi").read_text(encoding="utf-8")
assert "255;255;255m" not in mark_ansi, "White background leaked into Mark portrait"
rgb_matches = [tuple(map(int, m)) for m in re.findall(r"\033\[38;2;(\d+);(\d+);(\d+)m", mark_ansi)]
assert any(r >= 100 and b >= 28 and r > b * 2 for r, g, b in rgb_matches), "Expected Burgundy RGB undertone"
PY
"${SCRIPT_DIR}/bin/hinokami" --fast | grep -F "Form" >/dev/null
"${SCRIPT_DIR}/bin/hinokami" --all --fast | grep -F "Thirteenth Form" >/dev/null
"${SCRIPT_DIR}/bin/hinokami" 1 --fast | grep -F "First Form" >/dev/null
if "${SCRIPT_DIR}/bin/hinokami" 99 --fast 2>/dev/null; then
  echo "Expected hinokami 99 to fail" >&2
  exit 1
fi
if "${SCRIPT_DIR}/bin/tcb" 0 2>/dev/null || "${SCRIPT_DIR}/bin/tcb" 481 2>/dev/null; then
  echo "Expected out-of-range tcb to fail" >&2
  exit 1
fi
"${SCRIPT_DIR}/bin/sun-setup" --help | grep -F "Usage: sun-setup" >/dev/null
"${SCRIPT_DIR}/bin/sun-workspace" --help | grep -F "Usage: sun-workspace" >/dev/null
TMUX_TMPDIR="${TEST_HOME}" bash -c '
  tmux -S "${TMUX_TMPDIR}/ws.sock" new-session -d -s dummy
  TMUX="${TMUX_TMPDIR}/ws.sock,1,0" "'"${SCRIPT_DIR}"'/bin/sun-workspace" --no-attach
  panes="$(tmux -S "${TMUX_TMPDIR}/ws.sock" list-panes -t sun-breathing | wc -l)"
  tmux -S "${TMUX_TMPDIR}/ws.sock" kill-server
  [[ "${panes}" -eq 3 ]] || { echo "Expected 3 panes, got ${panes}" >&2; exit 1; }
'
"${SCRIPT_DIR}/bin/sun-palette" | grep -F "#DC2626" >/dev/null
"${SCRIPT_DIR}/bin/sun-hub" --list | grep -F "Full-Screen Sun Strike" >/dev/null
python3 - <<PY
import importlib.machinery, importlib.util, re
loader = importlib.machinery.SourceFileLoader("sun_hub", "${SCRIPT_DIR}/bin/sun-hub")
spec = importlib.util.spec_from_loader("sun_hub", loader)
mod = importlib.util.module_from_spec(spec)
loader.exec_module(mod)
assert mod.parse_escape_seq("[A") == ("UP", None)
assert mod.parse_escape_seq("OB") == ("DOWN", None)
assert mod.parse_escape_seq("[<0;20;7M") == ("CLICK", 7)
assert mod.parse_escape_seq("[<64;20;7M") == ("UP", None)
ansi = re.compile(r"\033\[[0-9;]*m")
rendered = mod.render_menu_lines(0)
widths = [mod.disp_width(ansi.sub("", ln)) for ln in rendered[1:15]]
assert len(set(widths)) == 1, f"Misaligned hub box widths: {widths}"
PY
"${SCRIPT_DIR}/bin/sun-tmux-status" | grep -F "⚡" >/dev/null
"${SCRIPT_DIR}/bin/sun-notify" --dry-run --kind success --cmd "make build && test <1>" --elapsed 18 | grep -F "sun.png" >/dev/null
"${SCRIPT_DIR}/bin/sun-notify" --dry-run --kind error --cmd "bad <cmd>" --elapsed 16 --exit-code 2 | grep -F "&lt;cmd&gt;" >/dev/null
"${SCRIPT_DIR}/bin/sun-notify" --dry-run --kind cancel --cmd "ping 1.1.1.1" --elapsed 15 --exit-code 130 | grep -F "URGENCY=normal" >/dev/null
"${SCRIPT_DIR}/bin/sun-notify" --dry-run --kind focus --detail "25 min" | grep -F "focus.png" >/dev/null
"${SCRIPT_DIR}/bin/sun-notify" --dry-run --kind rank --detail "Hashira" | grep -F "Hashira" >/dev/null
"${SCRIPT_DIR}/bin/sun-notify" --dry-run --kind sever --detail "node (PID 99)" | grep -F "mark.png" >/dev/null
"${SCRIPT_DIR}/bin/sunfetch" | grep -F "Rank" >/dev/null
"${SCRIPT_DIR}/bin/tw" --once | grep -F "TRANSPARENT WORLD" >/dev/null
python3 - <<PY
import os, pty
for tool_args in (["yoriichi-fire", "--frames", "3"], ["nichirin-3d", "--frames", "3"]):
    pid, fd = pty.fork()
    if pid == 0:
        os.execv(f"${SCRIPT_DIR}/bin/{tool_args[0]}", tool_args)
    else:
        chunks = []
        while True:
            try:
                d = os.read(fd, 4096)
                if not d:
                    break
                chunks.append(d)
            except OSError:
                break
        _, st = os.waitpid(pid, 0)
        assert os.WEXITSTATUS(st) == 0, f"PTY {tool_args} exited {os.WEXITSTATUS(st)}"
        out = b"".join(chunks).decode("utf-8", "replace")
        assert "\033[?1049h" in out and "\033[?1049l" in out
PY
python3 - <<PY
import importlib.machinery, importlib.util
loader = importlib.machinery.SourceFileLoader("yfire", "${SCRIPT_DIR}/bin/yoriichi-fire")
spec = importlib.util.spec_from_loader("yfire", loader)
mod = importlib.util.module_from_spec(spec)
loader.exec_module(mod)
_, mask, _ = mod.load_yoriichi_layer(200, 60)
ys, xs = mod.np.where(mask)
w_sub = int(xs.max() - xs.min() + 1)
h_sub = int(ys.max() - ys.min() + 1)
ratio = w_sub / max(1, h_sub)
assert 1.75 <= ratio <= 2.25, f"Expected ~2:1 sub-pixel ratio (1:1 visual square), got {ratio:.2f}"
PY
python3 - <<PY
import os, pty, time

def run_pty(cmd, send_bytes=None):
    pid, fd = pty.fork()
    if pid == 0:
        env = dict(os.environ)
        env["YORIICHI_NO_SOUND"] = "1"
        os.execvpe(cmd[0], cmd, env)
    chunks = []
    if send_bytes:
        time.sleep(0.18)
        os.write(fd, send_bytes)
    while True:
        try:
            d = os.read(fd, 4096)
            if not d:
                break
            chunks.append(d)
        except OSError:
            break
    _, st = os.waitpid(pid, 0)
    return os.WEXITSTATUS(st), b"".join(chunks).decode("utf-8", "replace")

# Test all 7 strike choreographies + Reality Slash --cut
for args in (["1"], ["3"], ["6"], ["8"], ["10"], ["11"], ["13"], ["1", "--cut"]):
    rc, out = run_pty(["${SCRIPT_DIR}/bin/y", *args, "--no-fetch"])
    assert rc == 0, f"PTY y {args} exited {rc}"
    assert "日ノ呼吸" in out and "\033[?25h" in out
    assert "\033[?1049h" in out and "\033[?1049l" in out, "expected alternate screen wrapper"
    assert "\033[2J" not in out, "unexpected main-screen erase causing scrollback gap"

# Test interactive quit ('q') for tw, sun-hub, and tcb
rc, out = run_pty(["${SCRIPT_DIR}/bin/tw"], b"q")
assert rc == 0 and "\033[?1006l" in out and "\033[?1049l" in out, f"tw quit failed: {rc}"

rc, out = run_pty(["${SCRIPT_DIR}/bin/sun-hub"], b"q")
assert rc == 0 and "\033[?1006l" in out and "\033[?1049l" in out, f"sun-hub quit failed: {rc}"

rc, out = run_pty(["${SCRIPT_DIR}/bin/tcb", "1"], b"q")
assert rc == 130 and "\033[?25h" in out, f"tcb quit failed: {rc}"

# Verify sound hook fires by default when y animates (mocking sound player)
import unittest.mock, importlib.machinery, importlib.util
loader = importlib.machinery.SourceFileLoader("y_mod", "${SCRIPT_DIR}/bin/y")
spec = importlib.util.spec_from_loader("y_mod", loader)
y_mod = importlib.util.module_from_spec(spec)
loader.exec_module(y_mod)
with unittest.mock.patch.object(y_mod.subprocess, "Popen") as mock_popen:
    y_mod.play_sound_async()
    if y_mod.shutil.which("pw-play") or y_mod.shutil.which("paplay"):
        assert mock_popen.called, "Expected play_sound_async to invoke audio player"
PY

echo "[5/8] Running interactive zsh hooks and powerline prompt smoke tests..."
touch "${TEST_HOME}/.zshrc"
ZDOTDIR="${TEST_HOME}" HOME="${TEST_HOME}" YORIICHI_NO_BANNER=1 zsh -i -c '
  source "'"${SCRIPT_DIR}"'/zsh/yoriichi.zsh" || exit 1
  _yoriichi_preexec "echo hello" || exit 1
  _yoriichi_precmd || exit 1
  if typeset -f _yoriichi_powerline_prompt >/dev/null; then
    cd "${TEST_HOME}"
    _yoriichi_powerline_prompt || exit 1
    case "${PROMPT}" in
      *"%k%f"*) ;;
      *) echo "Expected PROMPT to reset background/foreground before input" >&2; exit 1 ;;
    esac
  fi
  _yoriichi_is_dangerous "rm -rf /" || exit 1
  if _yoriichi_is_dangerous "ls -la"; then
    echo "Expected ls -la not to trigger Mark Guard" >&2
    exit 1
  fi
  echo "zsh hooks ok"
' </dev/null

echo "[6/8] Testing install.sh --configs-only idempotency..."
HOME="${TEST_HOME}" bash "${SCRIPT_DIR}/install.sh" --configs-only
HOME="${TEST_HOME}" bash "${SCRIPT_DIR}/install.sh" --configs-only

FENCE_COUNT="$(grep -c '^# >>> yoriichi-terminal >>>$' "${TEST_HOME}/.zshrc")"
if [[ "${FENCE_COUNT}" -ne 1 ]]; then
  echo "Expected exactly 1 zshrc fence after 2 installs, got ${FENCE_COUNT}" >&2
  exit 1
fi

for expected in \
  "${TEST_HOME}/.config/kitty/kitty.conf" \
  "${TEST_HOME}/.config/kitty/yoriichi.conf" \
  "${TEST_HOME}/.config/kitty/yoriichi-bg.png" \
  "${TEST_HOME}/.config/starship.toml" \
  "${TEST_HOME}/.tmux.conf" \
  "${TEST_HOME}/.config/fastfetch/config.jsonc" \
  "${TEST_HOME}/.config/btop/themes/yoriichi.theme" \
  "${TEST_HOME}/.config/bat/themes/Yoriichi.tmTheme" \
  "${TEST_HOME}/.local/share/konsole/Yoriichi.colorscheme" \
  "${TEST_HOME}/.config/yoriichi/yoriichi.zsh" \
  "${TEST_HOME}/.local/bin/y" \
  "${TEST_HOME}/.local/bin/yoriichi-fire" \
  "${TEST_HOME}/.local/bin/nichirin-3d" \
  "${TEST_HOME}/.local/bin/tw" \
  "${TEST_HOME}/.local/bin/sun-hub" \
  "${TEST_HOME}/.local/bin/sun-tmux-status" \
  "${TEST_HOME}/.local/bin/sunfetch" \
  "${TEST_HOME}/.local/bin/hinokami" \
  "${TEST_HOME}/.local/bin/tcb"
do
  [[ -e "${expected}" ]] || { echo "Missing installed file: ${expected}" >&2; exit 1; }
done

echo "[7/8] Testing uninstall.sh cleanup..."
HOME="${TEST_HOME}" bash "${SCRIPT_DIR}/uninstall.sh"
if grep -q 'yoriichi-terminal' "${TEST_HOME}/.zshrc"; then
  echo "zshrc fence still present after uninstall" >&2
  exit 1
fi
if [[ -e "${TEST_HOME}/.config/kitty/yoriichi.conf" || -e "${TEST_HOME}/.local/bin/sunfetch" ]]; then
  echo "Yoriichi files still present after uninstall" >&2
  exit 1
fi

echo "[8/8] Testing bootstrap.sh clone & update against local git repo..."
BOOT_SRC="${TEST_HOME}/src-repo"
BOOT_HOME="${TEST_HOME}/boot-home"
mkdir -p "${BOOT_SRC}" "${BOOT_HOME}"
cp -a "${SCRIPT_DIR}/." "${BOOT_SRC}/"
rm -rf "${BOOT_SRC}/.git"
git -C "${BOOT_SRC}" init -q
git -C "${BOOT_SRC}" config user.email "verify@yoriichi.local"
git -C "${BOOT_SRC}" config user.name "Yoriichi Verify"
git -C "${BOOT_SRC}" add -A
git -C "${BOOT_SRC}" commit -q -m "initial"

HOME="${BOOT_HOME}" YORIICHI_REPO="file://${BOOT_SRC}" bash "${SCRIPT_DIR}/bootstrap.sh" --configs-only
HOME="${BOOT_HOME}" YORIICHI_REPO="file://${BOOT_SRC}" bash "${SCRIPT_DIR}/bootstrap.sh" --configs-only
[[ -d "${BOOT_HOME}/.local/share/yoriichi-terminal/.git" ]] || { echo "bootstrap clone missing .git" >&2; exit 1; }
[[ -L "${BOOT_HOME}/.local/bin/y" ]] || { echo "bootstrap symlink y missing" >&2; exit 1; }
FENCE_BOOT="$(grep -c '^# >>> yoriichi-terminal >>>$' "${BOOT_HOME}/.zshrc")"
[[ "${FENCE_BOOT}" -eq 1 ]] || { echo "Expected 1 zshrc fence after 2 bootstrap runs, got ${FENCE_BOOT}" >&2; exit 1; }

echo "All Yoriichi Terminal Suite v2 checks passed."
