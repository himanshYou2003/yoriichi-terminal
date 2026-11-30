#!/usr/bin/env bash
set -euo pipefail

# Apply the Yoriichi Tsugikuni color palette to GNOME Terminal's default profile.
if ! command -v gsettings >/dev/null 2>&1 || ! command -v dconf >/dev/null 2>&1; then
  echo "Skipping GNOME Terminal palette: requires 'gsettings' and 'dconf' (install dconf-cli if you use GNOME Terminal)." >&2
  exit 0
fi

DEFAULT_PROFILE=$(gsettings get org.gnome.Terminal.ProfilesList default 2>/dev/null | tr -d "'" || true)
if [[ -z "${DEFAULT_PROFILE}" ]]; then
  echo "No default GNOME Terminal profile found; skipping." >&2
  exit 0
fi

PROFILE_PATH="/org/gnome/terminal/legacy/profiles:/:${DEFAULT_PROFILE}/"

dconf write "${PROFILE_PATH}visible-name" "'Yoriichi Tsugikuni'"
dconf write "${PROFILE_PATH}use-theme-colors" "false"
dconf write "${PROFILE_PATH}background-color" "'#0D0A0B'"
dconf write "${PROFILE_PATH}foreground-color" "'#F5EFE6'"
dconf write "${PROFILE_PATH}bold-color-same-as-fg" "true"
dconf write "${PROFILE_PATH}cursor-colors-set" "true"
dconf write "${PROFILE_PATH}cursor-background-color" "'#F59E0B'"
dconf write "${PROFILE_PATH}cursor-foreground-color" "'#0D0A0B'"
dconf write "${PROFILE_PATH}palette" "['#1C1618', '#DC2626', '#22C55E', '#F59E0B', '#38BDF8', '#E11D48', '#2DD4BF', '#E7E5E4', '#57534E', '#EF4444', '#4ADE80', '#FBBF24', '#7DD3FC', '#FB7185', '#5EEAD4', '#FAF7F2']"

echo "Applied Yoriichi palette to GNOME Terminal profile (${DEFAULT_PROFILE})."
