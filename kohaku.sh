#!/usr/bin/env bash
# Kohaku installer
# Default: copy files into place (backing up anything that exists).
# --link : symlink files back into this repo instead.

set -euo pipefail

# ---------------------------------------------------------------- config
# Repo layout: this repo itself is deployed to ~/.config/quickshell
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="$HOME/.config/quickshell"

# Packages (official repos). Compositors are not installed here.
PACKAGES=(
  # Core
  quickshell python jq
  # Capture and clipboard
  grim slurp wf-recorder wl-clipboard cliphist libnotify
  # Audio
  pipewire wireplumber pipewire-pulse ffmpeg
  # System controls
  networkmanager bluez-utils power-profiles-daemon wlsunset brightnessctl pciutils iproute2
  # Terminal and shell
  foot zsh
  # UI sounds
  sound-theme-freedesktop
  # Nerd Font glyphs
  ttf-nerd-fonts-symbols
  # Optional, uncomment if wanted:
  # matugen zenity kdialog yad
)

# System services to enable
SERVICES=(
  NetworkManager.service
  bluetooth.service
  power-profiles-daemon.service
)

# User services to enable
USER_SERVICES=(
  pipewire.socket
  pipewire-pulse.socket
  wireplumber.service
)

BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

MODE=copy
INSTALL_PKGS=1
ENABLE_SERVICES=1
BACKUP=1
DRY_RUN=0
ASSUME_YES=0

# ---------------------------------------------------------------- output
log()  { printf '[info]  %s\n' "$*"; }
warn() { printf '[warn]  %s\n' "$*" >&2; }
err()  { printf '[error] %s\n' "$*" >&2; exit 1; }
run()  { if [ "$DRY_RUN" -eq 1 ]; then printf '[dry]   %s\n' "$*"; else "$@"; fi; }

print_banner() {
  local lines=(
    "██╗  ██╗ ██████╗ ██╗  ██╗ █████╗ ██╗  ██╗██╗   ██╗"
    "██║ ██╔╝██╔═══██╗██║  ██║██╔══██╗██║ ██╔╝██║   ██║"
    "█████╔╝ ██║   ██║███████║███████║█████╔╝ ██║   ██║"
    "██╔═██╗ ██║   ██║██╔══██║██╔══██║██╔═██╗ ██║   ██║"
    "██║  ██╗╚██████╔╝██║  ██║██║  ██║██║  ██╗╚██████╔╝"
    "╚═╝  ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝ "
  )
  # Vertical gradient: royal violet (#8b5cf6) -> electric blue -> ice blue (#7dd3fc)
  local colors=(
    "139;92;246"
    "124;109;249"
    "99;130;251"
    "75;155;253"
    "56;189;248"
    "125;211;252"
  )
  local i
  printf '\n'
  for i in "${!lines[@]}"; do
    printf '\033[1;38;2;%sm%s\033[0m\n' "${colors[$i]}" "${lines[$i]}"
  done
  printf '\n'
}

usage() {
  cat <<EOF
Usage: ./kohaku.sh [options]

  --link          Symlink ~/.config/quickshell to this repo (default: copy)
  --no-packages   Skip package installation
  --no-services   Skip enabling system services
  --dry-run       Show what would happen without changing anything
  -y, --yes       Do not prompt for confirmation
  -h, --help      Show this help
EOF
}

# ---------------------------------------------------------------- args
while [ $# -gt 0 ]; do
  case "$1" in
    --link)        MODE=link ;;
    --no-packages) INSTALL_PKGS=0 ;;
    --no-services) ENABLE_SERVICES=0 ;;
    --dry-run)     DRY_RUN=1 ;;
    -y|--yes)      ASSUME_YES=1 ;;
    -h|--help)     usage; exit 0 ;;
    *)             usage; err "Unknown option: $1" ;;
  esac
  shift
done

[ "$(id -u)" -ne 0 ] || err "Do not run as root. sudo is used when needed."

# ---------------------------------------------------------------- packages
install_packages() {
  [ -f /etc/arch-release ] || { warn "Not Arch Linux, skipping packages"; return; }
  log "Installing packages"
  run sudo pacman -S --needed --noconfirm "${PACKAGES[@]}"
}

enable_services() {
  command -v systemctl >/dev/null 2>&1 || { warn "systemd not found, skipping services"; return; }
  local s
  for s in "${SERVICES[@]}"; do
    if systemctl is-enabled --quiet "$s" 2>/dev/null; then
      log "Already enabled: $s"
    elif [ "$s" = NetworkManager.service ]; then
      # Enabled but not started now, so the current connection is not dropped.
      run sudo systemctl enable "$s" && log "Enabled $s (starts on next boot)"
    else
      run sudo systemctl enable --now "$s" && log "Enabled $s"
    fi
  done
  for s in "${USER_SERVICES[@]}"; do
    if systemctl --user is-enabled --quiet "$s" 2>/dev/null; then
      log "Already enabled (user): $s"
    elif run systemctl --user enable --now "$s"; then
      log "Enabled (user) $s"
    else
      warn "Could not enable user service $s (no user session?). Run: systemctl --user enable --now $s"
    fi
  done
}

# ---------------------------------------------------------------- environment
setup_env() {
  local f="$HOME/.config/environment.d/kohaku.conf"
  if [ -f "$f" ] && grep -qx 'QSG_RENDER_LOOP=basic' "$f"; then
    return
  fi
  [ -e "$f" ] && backup "$f"
  run mkdir -p "$(dirname "$f")"
  if [ "$DRY_RUN" -eq 1 ]; then
    printf '[dry]   write %s\n' "$f"
  else
    printf 'QSG_RENDER_LOOP=basic\n' > "$f"
  fi
  log "Wrote $f"
}

# ---------------------------------------------------------------- files
backup() {
  local dst="$1" rel
  if [ "$BACKUP" -eq 0 ]; then
    run rm -rf "$dst"
    return
  fi
  rel="${dst#/}"
  run mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
  run mv "$dst" "$BACKUP_DIR/$rel"
  log "Backed up $dst"
}

# deploy_file <src> <dst> <use_sudo:0|1> <mode:copy|link>
deploy_file() {
  local src="$1" dst="$2" sudo_cmd="" how="$4"
  [ "$3" -eq 1 ] && sudo_cmd="sudo"

  if [ "$how" = link ]; then
    if [ -L "$dst" ] && [ "$(readlink -f "$dst")" = "$(readlink -f "$src")" ]; then
      return
    fi
  else
    if [ -f "$dst" ] && [ ! -L "$dst" ] && cmp -s "$src" "$dst"; then
      return
    fi
  fi

  if [ -e "$dst" ] || [ -L "$dst" ]; then
    if [ -z "$sudo_cmd" ]; then backup "$dst"; else
      if [ "$BACKUP" -eq 0 ]; then
        run sudo rm -rf "$dst"
      else
        run sudo mkdir -p "$BACKUP_DIR/$(dirname "${dst#/}")"
        run sudo mv "$dst" "$BACKUP_DIR/${dst#/}"
        log "Backed up $dst"
      fi
    fi
  fi

  run $sudo_cmd mkdir -p "$(dirname "$dst")"
  if [ "$how" = link ]; then
    run $sudo_cmd ln -sfn "$src" "$dst"
    log "Linked $dst"
  else
    run $sudo_cmd install -m "$(stat -c %a "$src")" "$src" "$dst"
    log "Copied $dst"
  fi
}

# ---------------------------------------------------------------- main
print_banner
log "Mode: $MODE   Repo: $REPO_DIR"
if [ "$ASSUME_YES" -eq 0 ] && [ "$DRY_RUN" -eq 0 ]; then
  read -r -p "Back up existing files to $BACKUP_DIR? [y/N] " ans
  case "$ans" in y|Y|yes) BACKUP=1 ;; *) BACKUP=0; log "Skipping backup" ;; esac
fi

[ "$INSTALL_PKGS" -eq 1 ] && install_packages
[ "$ENABLE_SERVICES" -eq 1 ] && enable_services

log "Deploying user config to $TARGET_DIR"
if [ "$MODE" = link ]; then
  if [ -L "$TARGET_DIR" ] && [ "$(readlink -f "$TARGET_DIR")" = "$(readlink -f "$REPO_DIR")" ]; then
    log "Already linked: $TARGET_DIR"
  else
    [ -e "$TARGET_DIR" ] || [ -L "$TARGET_DIR" ] && backup "$TARGET_DIR"
    run mkdir -p "$(dirname "$TARGET_DIR")"
    run ln -sfn "$REPO_DIR" "$TARGET_DIR"
    log "Linked $TARGET_DIR -> $REPO_DIR"
  fi
else
  while IFS= read -r -d '' f; do
    rel="${f#"$REPO_DIR"/}"
    case "$rel" in .git/*|kohaku.sh|*/__pycache__/*|__pycache__/*|*.pyc|state.json|themes/current.json) continue ;; esac
    deploy_file "$f" "$TARGET_DIR/$rel" 0 copy
  done < <(find "$REPO_DIR" -type f -print0)
fi

# Deploy Umbriel config
UMBRIEL_CFG="$HOME/.config/umbriel/config.toml"
if [ -e "$UMBRIEL_CFG" ] || [ -L "$UMBRIEL_CFG" ]; then
  backup "$UMBRIEL_CFG"
fi
run mkdir -p "$(dirname "$UMBRIEL_CFG")"
if [ "$DRY_RUN" -eq 1 ]; then
  printf '[dry]   write %s\n' "$UMBRIEL_CFG"
else
  cat >"$UMBRIEL_CFG" <<'EOF'
# =============================================================================
# Umbriel configuration
# Docs: `umbriel --help`   Outputs: `umbriel outputs`   Layers: `umbriel layers`
# =============================================================================


# -----------------------------------------------------------------------------
# General
# -----------------------------------------------------------------------------
[general]
autostart = [
    "quickshell",
    "sh -c 'sleep 2 && qs ipc call lock lock'",
    "~/.config/quickshell/scripts/umbriel.sh apply",
    "activate-linux",
]
xwayland = false                  # Xwayland support; needs xwayland-satellite. Restart to apply
show_cheatsheet = false           # Show the keybind cheatsheet on startup
focus_on_activate = false         # Let apps request focus via the activation protocol
honor_restored_maximize = false   # Restore saved maximized state on session restore


# -----------------------------------------------------------------------------
# Includes (missing files are skipped silently)
# -----------------------------------------------------------------------------
[include]
files = []                        # Always-loaded config fragments

[include.optional]
files = ["kohaku-theme.toml", "kohaku-rules.toml"]   # Managed by Quickshell


# -----------------------------------------------------------------------------
# Outputs
# -----------------------------------------------------------------------------
[output.eDP-1]                    # Section name is the connector name (see `umbriel outputs`)
mode = "2560x1440@144"            # "WIDTHxHEIGHT" or "WIDTHxHEIGHT@HZ"
scale = 1.25                      # Logical size = physical size / scale
vrr = "fullscreen"                # disabled | always | fullscreen
hdr = "auto"                      # off | on | auto | fullscreen
workspaces = 5                    # Fixed workspace slots on this output (omit for dynamic)
workspace_axis = "vertical"       # horizontal | vertical: layout and switch direction


# -----------------------------------------------------------------------------
# Workspaces
# -----------------------------------------------------------------------------
[workspaces]
back_and_forth = false            # Switching to the active workspace jumps to the previous one
empty_above = false               # Keep one empty workspace above the highest occupied index


# -----------------------------------------------------------------------------
# Appearance
# -----------------------------------------------------------------------------
[colors.border]
focused = "#e46767"               # Border color of the focused window


# -----------------------------------------------------------------------------
# Input
# -----------------------------------------------------------------------------
[input]
middle_click_paste = true         # Paste primary selection on middle click
window_drag_toggle = "none"       # none | floating | pinned: state a dragged window switches to

[input.keyboard]
layout = ""                       # XKB layout(s), e.g. "us,de". Empty = system default
variant = ""                      # XKB variant per layout, e.g. ",nodeadkeys"
options = ""                      # XKB options, e.g. "grp:alt_shift_toggle"
repeat_rate = 25                  # Key repeats per second (0-1000)
repeat_delay = 600                # Delay before a held key repeats, in ms (0-10000)
numlock_toggle = true             # Force numlock on when a keyboard connects
track_layout = "global"           # global | window: scope of the active layout

[input.touchpad]
tap = true                        # Tap to click

[input.mouse]
sensitivity = 0.0                 # Pointer acceleration (-1.0 to 1.0)
scroll_wheel_step = 60            # Logical px scrolled per wheel notch (1-1000)

[input.tablet]
enabled = true                    # false disables all tablet tools and pads

[input.cursor]
theme = "Bibata-Modern-Ice"       # Xcursor theme. Empty = system default
size = 24                         # Cursor size in logical px (1-512)
hardware_cursor = true            # false forces a software-composited cursor
follows_focus = true              # Warp the cursor to a window when it gains focus
hide_when_typing = false          # Hide the cursor while typing
hide_timeout_ms = 0               # Hide after this much idle time in ms (0 disables)

[input.focus]
follows_mouse = "always"          # Focus the window under the pointer


# -----------------------------------------------------------------------------
# Keybinds
# Mod = Super. Entries are "Modifier+Key" = action, or a table with extra options.
# -----------------------------------------------------------------------------
[keybinds]

# Island & Launcher
"Mod"         = "spawn qs ipc call island launcher"
"Mod+Space"   = "spawn qs ipc call island toggle"

# Top row: window management
"Mod+Q" = "window-close"
"Mod+W" = "window-toggle-floating"
"Mod+E" = "window-toggle-fullscreen"
"Mod+R" = "window-cycle-primary-extent"          # Cycles layout.extent_presets

# Home row: apps
"Mod+A" = "spawn foot"
"Mod+S" = "spawn foot -e nvim"
"Mod+D" = "spawn helium-browser"
"Mod+F" = "spawn luciole"

# Bottom row: Umbriel & wallpaper
"Mod+X"       = "spawn qs ipc call island umbriel"
"Mod+C"       = { action = "spawn qs ipc call island wallRandom" }
"Mod+Shift+C" = { action = "spawn qs ipc call island wallpaper" }

# Special keys: cheatsheet, session, overview, screenshots, lock
"Mod+Return"  = "cheatsheet-toggle"
"Mod+Escape"  = "session-quit"
"Mod+O"       = { action = "overview-toggle", repeat = false }
"Mod+P"       = { action = "spawn qs ipc call island shotFull" }
"Mod+Shift+P" = { action = "spawn qs ipc call island shotArea" }
"Mod+L"       = "spawn qs ipc call island power"
"Mod+Shift+L" = { action = "spawn qs ipc call island lock" }

# Focus movement
"Mod+Left"  = "window-focus-left"
"Mod+Down"  = "window-focus-down"
"Mod+Up"    = "window-focus-up"
"Mod+Right" = "window-focus-right"

# Moving and resizing windows and columns
"Mod+Shift+Left"  = "column-move-left"
"Mod+Shift+Down"  = "window-move-down"
"Mod+Shift+Up"    = "window-move-up"
"Mod+Shift+Right" = "column-move-right"
"Mod+Ctrl+Left"   = "window-modify-primary-extent -0.05"
"Mod+Ctrl+Right"  = "window-modify-primary-extent +0.05"
"Mod+Ctrl+Up"     = "window-modify-secondary-extent +0.05"
"Mod+Ctrl+Down"   = "window-modify-secondary-extent -0.05"

# Workspaces: Mod+N switches, Mod+Shift+N moves the focused window
"Mod+1" = "workspace-switch 1"
"Mod+2" = "workspace-switch 2"
"Mod+3" = "workspace-switch 3"
"Mod+4" = "workspace-switch 4"
"Mod+5" = "workspace-switch 5"
"Mod+6" = "workspace-switch 6"
"Mod+7" = "workspace-switch 7"
"Mod+8" = "workspace-switch 8"
"Mod+9" = "workspace-switch 9"
"Mod+Shift+1" = "window-move-to-workspace 1"
"Mod+Shift+2" = "window-move-to-workspace 2"
"Mod+Shift+3" = "window-move-to-workspace 3"
"Mod+Shift+4" = "window-move-to-workspace 4"
"Mod+Shift+5" = "window-move-to-workspace 5"
"Mod+Shift+6" = "window-move-to-workspace 6"
"Mod+Shift+7" = "window-move-to-workspace 7"
"Mod+Shift+8" = "window-move-to-workspace 8"
"Mod+Shift+9" = "window-move-to-workspace 9"

# Volume, brightness (work when locked), and wheel-based focus
"XF86AudioRaiseVolume"  = "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+"
"XF86AudioLowerVolume"  = "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
"XF86AudioMute"         = "spawn wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
"XF86MonBrightnessDown" = { action = "spawn brightnessctl set 10%-", allow_when_locked = true }
"XF86MonBrightnessUp"   = { action = "spawn brightnessctl set 10%+", allow_when_locked = true }
"Mod+WheelDown"         = "window-focus-left"
"Mod+WheelUp"           = "window-focus-right"


# -----------------------------------------------------------------------------
# Layout
# -----------------------------------------------------------------------------
[layout]
extent_presets = [0.4, 0.6, 0.8, 1.0]  # Width/height fractions of the screen, cycled by window-cycle-primary-extent

[layout.scrolling]                # Active while layout.mode = "scrolling"
default_extent_fraction = 0.6     # Initial width of a new column, as a fraction of the screen (0.1-1.0)
center_underfull_strip = true     # Center the strip when narrower than the viewport
center_focused = "never"          # never | always | on_overflow: when to re-center the focused column


# -----------------------------------------------------------------------------
# Window rules
# Rules apply top to bottom; later rules override earlier ones.
# -----------------------------------------------------------------------------

# Applies to every window
[[window_rule]]
blur_optimized = true             # true uses the shared cached blur pass; false uses a per-window pass
default_floating_size_px = { width = 900, height = 600 }
default_position = { x = 0, y = 0, anchor = "center" }

# Picture-in-picture (browsers expose no PiP role, so match by title)
[[window_rule]]
match.title = "^(Picture-in-Picture|Picture in picture)$"
default_floating = true
default_maximize = false
default_position = { x = 20, y = 20, anchor = "bottom_right" }

# Steam notification toasts: pinned bottom-right, never steal focus
[[window_rule]]
match.title = "^notificationtoasts_.+_desktop"
default_position = { x = 0, y = 0, anchor = "bottom_right" }
default_focused = false
default_pinned = true


# -----------------------------------------------------------------------------
# Animations
# One shared bezier curve; durations in ms.
# -----------------------------------------------------------------------------
[animation]
duration_ms = 380
curve = "smooth"

[animation.windows_in]            # Window open: pop-in with a soft settle
enabled = true
duration_ms = 300
curve = "smooth"
style = "popin"
scale = 0.93

[animation.windows_out]           # Window close: slide down and fade
enabled = true
duration_ms = 260
curve = "smooth"
style = "slide"

[animation.windows_move]          # Tiling reflow
enabled = true
duration_ms = 360
curve = "smooth"

[animation.workspaces]            # Workspace switch  horizontal slide with edge rebound
enabled = true
duration_ms = 430
curve = "smooth"

[animation.overview]              # Workspace overview zoom
enabled = true
duration_ms = 380
curve = "smooth"
workspace_curve = "smooth"

[animation.layers]                # Launcher and notification pop-in
enabled = true
duration_ms = 270
curve = "smooth"

[animation.border]                # Focus border transition
enabled = true
duration_ms = 340
curve = "smooth"

[animation.beziers]
smooth = [0.13, 0.95, 0.22, 1.015]  # Fast launch with a slight overshoot on settle


# -----------------------------------------------------------------------------
# Overview
# -----------------------------------------------------------------------------
[overview]
zoom = 0.70                       # Workspace scale while the overview is open (0.1-0.75)
scroll_factor_horizontal = 1.0    # Wheel and gesture multiplier, horizontal (0.1-10.0)
scroll_factor_vertical = 1.0      # Wheel and gesture multiplier, vertical (0.1-10.0)
EOF
  log "Wrote $UMBRIEL_CFG"
fi

# Keep scripts executable (skip library modules without a shebang)
run find "$TARGET_DIR" -type f \( -name '*.sh' -o \( -name '*.py' ! -name 'color_expand.py' \) \) -exec chmod +x {} + || true

setup_env

[ "$BACKUP" -eq 1 ] && log "Done. Backups (if any): $BACKUP_DIR" || log "Done."
log "Next: log out and back in so environment.d and Umbriel autostart apply."
[ "$MODE" = link ] && log "Do not delete or move this repo, the configs point into it."
exit 0
