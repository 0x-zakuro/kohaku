#!/usr/bin/env bash
set -euo pipefail

THEME_NAME="${1:-}"
MODE="${2:-dark}"
WALLPAPER="${3:-}"
[[ -n "$THEME_NAME" ]] || exit 1
[[ "$MODE" == "light" ]] || MODE="dark"

SLUG="$(printf '%s' "$THEME_NAME" | tr '[:upper:]' '[:lower:]' | tr ' ' '-')"

if [[ "$SLUG" == "wallpaper" && -n "$WALLPAPER" ]]; then
  GEN_SCRIPT="$HOME/.config/quickshell/scripts/gen-wallpaper-theme.py"
  [[ -f "$GEN_SCRIPT" ]] && python3 "$GEN_SCRIPT" "$WALLPAPER"
fi

THEME_DIR=""
for base in "$HOME/.config/quickshell/themes" "$HOME/kohaku/themes"; do
  if [[ -d "$base/$SLUG/$MODE" ]]; then
    THEME_DIR="$base/$SLUG/$MODE"
    break
  fi
done
[[ -n "$THEME_DIR" ]] || exit 0

# Copy .config files (everything except .gemini and .local)
for entry in "$THEME_DIR"/*; do
  [[ -e "$entry" ]] || continue
  name="$(basename "$entry")"
  [[ "$name" == ".gemini" || "$name" == ".local" ]] && continue
  if [[ -d "$entry" ]]; then
    mkdir -p "$HOME/.config/$name"
    cp -r "$entry/." "$HOME/.config/$name/"
  else
    cp "$entry" "$HOME/.config/$name"
  fi
done

[[ -d "$THEME_DIR/.gemini" ]] && mkdir -p "$HOME/.gemini" && cp -r "$THEME_DIR/.gemini/." "$HOME/.gemini/"
[[ -d "$THEME_DIR/.local" ]] && mkdir -p "$HOME/.local" && cp -r "$THEME_DIR/.local/." "$HOME/.local/"

# Antigravity: merge theme.json seeds into ~/.gemini/config/config.json
ANTIGRAVITY_THEME="$HOME/.gemini/config/theme.json"
ANTIGRAVITY_CFG="$HOME/.gemini/config/config.json"
if [[ -f "$ANTIGRAVITY_THEME" ]] && command -v jq &>/dev/null; then
  if [[ -f "$ANTIGRAVITY_CFG" ]]; then
    tmp_cfg="$(mktemp "${ANTIGRAVITY_CFG}.tmp.XXXXXX")"
    if jq -s '
      .[0].userSettings.customThemeSeedsDark = .[1].userSettings.customThemeSeedsDark
      | .[0].userSettings.customThemeSeedsLight = .[1].userSettings.customThemeSeedsLight
      | .[0]
    ' "$ANTIGRAVITY_CFG" "$ANTIGRAVITY_THEME" >"$tmp_cfg"; then
      cmp -s "$ANTIGRAVITY_CFG" "$tmp_cfg" || cat "$tmp_cfg" >"$ANTIGRAVITY_CFG"
    fi
    rm -f "$tmp_cfg"
  else
    cp "$ANTIGRAVITY_THEME" "$ANTIGRAVITY_CFG"
  fi
fi

# Chromium / Helium: update user-owned BrowserThemeColor policy and refresh live
POLICY_FILE="/etc/chromium/policies/managed/noctalia-color.json"
if [[ -w "$POLICY_FILE" && -f "$THEME_DIR/kitty/themes/noctalia.conf" ]]; then
  BG_HEX="$(awk '/^background /{print $2; exit}' "$THEME_DIR/kitty/themes/noctalia.conf")"
  if [[ -n "$BG_HEX" ]]; then
    printf '{ "BrowserThemeColor": "%s" }\n' "$BG_HEX" >"$POLICY_FILE"
    if command -v helium-browser &>/dev/null; then
      timeout --kill-after=1s 5s helium-browser --refresh-platform-policy --no-startup-window >/dev/null 2>&1 &
    fi
  fi
fi

# Update GTK dark/light preference and force GTK3 CSS reload
if command -v gsettings &>/dev/null; then
  gtk_theme="adw-gtk3-dark"
  [[ "$MODE" == "light" ]] && gtk_theme="adw-gtk3"
  gsettings set org.gnome.desktop.interface color-scheme "prefer-$MODE" 2>/dev/null || true
  gsettings set org.gnome.desktop.interface gtk-theme '' 2>/dev/null || true
  gsettings set org.gnome.desktop.interface gtk-theme "$gtk_theme" 2>/dev/null || true
fi

# Live-reload running apps
pkill -USR1 -x kitty 2>/dev/null || true
