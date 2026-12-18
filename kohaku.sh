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
  quickshell python
  # Capture and clipboard
  grim slurp wf-recorder wl-clipboard cliphist libnotify
  # Audio
  pipewire wireplumber pipewire-pulse ffmpeg
  # System controls
  networkmanager bluez-utils power-profiles-daemon wlsunset
  # Terminal and shell
  foot zsh
  # UI sounds
  sound-theme-freedesktop
  # Nerd Font glyphs
  ttf-nerd-fonts-symbols
  # Optional, uncomment if wanted:
  # matugen brightnessctl zenity kdialog yad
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

deploy_tree() {
  local src_root="$1" dst_root="$2" use_sudo="$3" how="$4"
  [ -d "$src_root" ] || return 0
  while IFS= read -r -d '' f; do
    deploy_file "$f" "$dst_root/${f#"$src_root"/}" "$use_sudo" "$how"
  done < <(find "$src_root" -type f -print0)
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
    case "$rel" in .git/*|kohaku.sh) continue ;; esac
    deploy_file "$f" "$TARGET_DIR/$rel" 0 copy
  done < <(find "$REPO_DIR" -type f -print0)
fi

# Keep scripts executable
run find "$TARGET_DIR" -type f \( -name '*.sh' -o -name '*.py' \) -exec chmod +x {} + || true

setup_env

[ "$BACKUP" -eq 1 ] && log "Done. Backups (if any): $BACKUP_DIR" || log "Done."
log "Next: add 'qs' to your compositor autostart, then log out and back in."
[ "$MODE" = link ] && log "Do not delete or move this repo, the configs point into it."
exit 0
