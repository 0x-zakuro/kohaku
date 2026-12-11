#!/usr/bin/env bash
# ══════════════════════════════════════════════════════════════
#  K O H A K U   —   dotfiles & system installer
# ══════════════════════════════════════════════════════════════
set -euo pipefail

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_USER="$(id -un)"
TARGET_HOME="$HOME"
TOTAL_STEPS=8

# ── Color palette (respects NO_COLOR / non-tty) ──────────────
if [[ -t 1 && -z "${NO_COLOR:-}" ]]; then
  B=$'\033[1m'
  D=$'\033[2m'
  R=$'\033[0m'
  GREEN=$'\033[38;5;71m'
  YELLOW=$'\033[38;5;178m'
  RED=$'\033[38;5;167m'
  BLUE=$'\033[38;5;110m'
  GRAY=$'\033[38;5;244m'
  # banner gradient (top → bottom)
  G=($'\033[38;5;223m' $'\033[38;5;216m' $'\033[38;5;209m' $'\033[38;5;208m' $'\033[38;5;172m' $'\033[38;5;130m')
else
  B='' D='' R='' GREEN='' YELLOW='' RED='' BLUE='' GRAY=''
  G=('' '' '' '' '' '')
fi

# ── Printers ─────────────────────────────────────────────────
line() { printf "  ${GRAY}%s${R}\n" "──────────────────────────────────────────────────────"; }
info() { printf "  ${BLUE}●${R} %s\n" "$1"; }
ok() { printf "  ${GREEN}✔${R} %s\n" "$1"; }
warn() { printf "  ${YELLOW}▲${R} %s\n" "$1"; }
err() { printf "  ${RED}✖${R} %s\n" "$1" >&2; }

step() {
  printf "\n  ${BLUE}${B}%d${R}${GRAY}/%d${R}  ${B}%s${R}\n" "$1" "$TOTAL_STEPS" "$2"
  line
}

die() {
  err "$1"
  exit 1
}

# ── Cleanup (single trap, covers sudo keepalive + temp dir) ──
SUDO_KEEPALIVE=""
TMPDIR_YAY=""
cleanup() {
  [[ -n "$SUDO_KEEPALIVE" ]] && kill "$SUDO_KEEPALIVE" 2>/dev/null || true
  [[ -n "$TMPDIR_YAY" ]] && rm -rf "$TMPDIR_YAY" || true
}
trap cleanup EXIT

# ── Pre-flight checks ─────────────────────────────────────────
clear 2>/dev/null || true
BANNER=(
  "██╗  ██╗ ██████╗ ██╗  ██╗ █████╗ ██╗  ██╗██╗   ██╗"
  "██║ ██╔╝██╔═══██╗██║  ██║██╔══██╗██║ ██╔╝██║   ██║"
  "█████╔╝ ██║   ██║███████║███████║█████╔╝ ██║   ██║"
  "██╔═██╗ ██║   ██║██╔══██║██╔══██║██╔═██╗ ██║   ██║"
  "██║  ██╗╚██████╔╝██║  ██║██║  ██║██║  ██╗╚██████╔╝"
  "╚═╝  ╚═╝ ╚═════╝ ╚═╝  ╚═╝╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝ "
)
printf "\n"
for i in "${!BANNER[@]}"; do
  printf "  ${G[$i]}%s${R}\n" "${BANNER[$i]}"
done
printf "\n  ${GRAY}%s${R}\n\n" "dotfiles & system installer  ·  Arch Linux  ·  Umbriel  ·  Quickshell"
printf "  ${GRAY}%-9s${R} %s\n" "dotfiles" "$DOTFILES_DIR"
printf "\n"

[[ $EUID -eq 0 ]] && die "Do NOT run as root — run as your normal user."
command -v pacman &>/dev/null || die "This script targets Arch Linux (pacman not found)."
ping -c1 -W3 archlinux.org &>/dev/null || die "No network connection detected."

# Cache sudo + keep it alive for the whole script
sudo -v
(while true; do
  sudo -n true
  sleep 55
done) 2>/dev/null &
SUDO_KEEPALIVE=$!

# ─────────────────────────────────────────────────────────────
step 1 "Dotfiles → home"
mkdir -p "$TARGET_HOME/.config" "$TARGET_HOME/.local"
cp -r "$DOTFILES_DIR/.config/." "$TARGET_HOME/.config/"
if [[ -d "$DOTFILES_DIR/.local" ]]; then
  cp -r "$DOTFILES_DIR/.local/." "$TARGET_HOME/.local/"
fi
if [[ -d "$DOTFILES_DIR/themes" ]]; then
  mkdir -p "$TARGET_HOME/.config/quickshell/themes"
  cp -r "$DOTFILES_DIR/themes/." "$TARGET_HOME/.config/quickshell/themes/"
fi
chmod +x "$TARGET_HOME/.config/quickshell/scripts/screenshot.sh" "$TARGET_HOME/.config/quickshell/scripts/apply-theme.sh" "$TARGET_HOME/.config/quickshell/scripts/gen-wallpaper-theme.py" 2>/dev/null || true
ok "user configs in place"

# ─────────────────────────────────────────────────────────────
step 2 "System config → /etc"
if [[ -d "$DOTFILES_DIR/etc" ]]; then
  sudo cp -r "$DOTFILES_DIR/etc/." /etc/
  for f in /etc/greetd/config.toml /etc/polkit-1/rules.d/49-noctalia-greeter.rules; do
    [[ -f "$f" ]] && sudo sed -i "s/__USER__/$TARGET_USER/g" "$f"
  done
  ok "/etc merged"
else
  warn "etc/ not found — skipped"
fi

info "setting up user-writable Chromium/Helium theme policy…"
sudo install -d -m 755 /etc/chromium/policies/managed
sudo touch /etc/chromium/policies/managed/noctalia-color.json
sudo chown "$TARGET_USER:$TARGET_USER" /etc/chromium/policies/managed/noctalia-color.json
ok "Chromium/Helium theme policy ready"

info "enabling NVIDIA runtime power management…"
echo 'ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{power/control}="auto"' |
  sudo tee /etc/udev/rules.d/80-nvidia-pm.rules >/dev/null
ok "NVIDIA power rule installed"

info "refreshing font cache…"
fc-cache -f "$TARGET_HOME/.local/share/fonts" 2>/dev/null || true
ok "font cache refreshed"

# ─────────────────────────────────────────────────────────────
step 3 "Official packages"
# Already provided by archinstall (skipped from download):
#   amd-ucode (or intel-ucode), base, bluez, bluez-utils, btrfs-progs,
#   efibootmgr, gst-plugin-pipewire, libpulse, linux, linux-firmware,
#   mkinitcpio, networkmanager, pipewire, pipewire-alsa, pipewire-jack,
#   pipewire-pulse, power-profiles-daemon, snapper, sof-firmware, sudo,
#   wireplumber, wpa_supplicant, zram-generator

sudo pacman -Syu --needed --noconfirm \
  adw-gtk-theme base-devel brightnessctl cliphist ffmpeg grim gvfs gvfs-mtp \
  jq kitty libnotify libva-mesa-driver loupe luciole mesa mpv neovim obsidian \
  psmisc python quickshell slurp starship udisks2 umbriel vulkan-radeon \
  wf-recorder wl-clipboard wlsunset zed zsh zsh-autosuggestions zsh-syntax-highlighting
ok "pacman packages installed"

# ─────────────────────────────────────────────────────────────
step 4 "yay (AUR helper)"
if command -v yay &>/dev/null; then
  info "yay already installed — skipping"
else
  TMPDIR_YAY="$(mktemp -d)"
  git clone --quiet https://aur.archlinux.org/yay.git "$TMPDIR_YAY/yay"
  (cd "$TMPDIR_YAY/yay" && makepkg -si --noconfirm)
  rm -rf "$TMPDIR_YAY" "$HOME/.cache/go"
  TMPDIR_YAY=""
  if pacman -Qi go &>/dev/null &&
    [[ "$(pacman -Qi go | awk -F': ' '/Install Reason/{print $2}')" == *"dependency"* ]]; then
    sudo pacman -Rns --noconfirm go
  fi
  ok "yay built & installed"
fi

# ─────────────────────────────────────────────────────────────
step 5 "AUR packages"
yay -S --needed --noconfirm \
  activate-linux deckcraft-bin gridcraft-bin helium-browser-bin localsend-bin \
  mpv-uosc rayburst-bin wordcraft-bin
ok "AUR packages installed"

# ─────────────────────────────────────────────────────────────
step 6 "Snapper tuning"
for cfg in /etc/snapper/configs/root /etc/snapper/configs/home; do
  if [[ -f "$cfg" ]]; then
    sudo sed -i \
      -e 's/^TIMELINE_LIMIT_HOURLY=.*/TIMELINE_LIMIT_HOURLY="4"/' \
      -e 's/^TIMELINE_LIMIT_DAILY=.*/TIMELINE_LIMIT_DAILY="0"/' \
      -e 's/^TIMELINE_LIMIT_WEEKLY=.*/TIMELINE_LIMIT_WEEKLY="3"/' \
      -e 's/^TIMELINE_LIMIT_MONTHLY=.*/TIMELINE_LIMIT_MONTHLY="3"/' \
      -e 's/^TIMELINE_LIMIT_QUARTERLY=.*/TIMELINE_LIMIT_QUARTERLY="0"/' \
      -e 's/^TIMELINE_LIMIT_YEARLY=.*/TIMELINE_LIMIT_YEARLY="0"/' \
      "$cfg"
    ok "tuned $(basename "$cfg")"
  else
    warn "$(basename "$cfg") not found — skipped"
  fi
done

if systemctl cat snapper-timeline.timer &>/dev/null; then
  sudo mkdir -p /etc/systemd/system/snapper-timeline.timer.d
  sudo tee /etc/systemd/system/snapper-timeline.timer.d/override.conf >/dev/null <<'TIMER'
[Timer]
OnCalendar=
OnCalendar=00/6:00
TIMER
  sudo systemctl daemon-reload
  sudo systemctl restart snapper-timeline.timer
  ok "timeline timer → every 6h"
else
  warn "snapper not installed — timer override skipped"
fi

# ─────────────────────────────────────────────────────────────
step 7 "Services"
for svc in NetworkManager bluetooth fstrim.timer power-profiles-daemon udisks2; do
  if sudo systemctl enable --now "$svc" &>/dev/null; then
    ok "enabled ${D}$svc${R}"
  else
    warn "could not enable $svc"
  fi
done
if sudo systemctl enable greetd &>/dev/null; then
  ok "enabled ${D}greetd${R}"
else
  warn "could not enable greetd"
fi

# ─────────────────────────────────────────────────────────────
step 8 "Zsh as default shell"
if [[ ! -f /etc/zsh/zshenv ]] || ! grep -q 'ZDOTDIR' /etc/zsh/zshenv; then
  sudo mkdir -p /etc/zsh
  # shellcheck disable=SC2016  # literal $HOME is intended, expanded at login
  echo 'export ZDOTDIR=$HOME/.config/zsh' | sudo tee -a /etc/zsh/zshenv >/dev/null
fi
sudo chsh -s /usr/bin/zsh "$USER"
ok "shell → zsh"

# ─────────────────────────────────────────────────────────────
printf "\n"
printf "  %s%s%s\n" "$GREEN" "╭────────────────────────────────────────────────────╮" "$R"
printf "  %s│%s  %s✔%s %sKohaku installed%s                                %s│%s\n" "$GREEN" "$R" "$GREEN" "$R" "$B" "$R" "$GREEN" "$R"
printf "  %s%s%s\n" "$GREEN" "╰────────────────────────────────────────────────────╯" "$R"
printf "\n  Press %sEnter%s to reboot now, or %sCtrl+C%s to reboot later… " "$B" "$R" "$B" "$R"
read -r
sudo reboot
