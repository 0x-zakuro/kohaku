# Kohaku

Modular Quickshell configuration structured to mirror `$HOME` for easy deployment or GNU Stow usage.

## Structure

- `.config/quickshell/`
  - `shell.qml` & `state.json`
  - `components/` & `services/`
  - `scripts/screenshot.sh`
  - `wallpaper/` (default `wallDir`, includes `wallpaper/avatar/`)

## Install on a New PC

Copy or stow the contents into your `$HOME` directory:

```bash
cp -r .config ~/
chmod +x ~/.config/quickshell/scripts/screenshot.sh
```

Or using GNU Stow:

```bash
stow .
```

## Dependencies

- **Shell & Compositor**: `quickshell`, `hyprland` (`hyprctl`)
- **Screenshots & Recording**: `grim`, `slurp`, `wf-recorder`, `wl-clipboard`, `cliphist`
- **Audio & Brightness**: `pipewire`, `wireplumber` (`wpctl`), `pactl`, `brightnessctl`
- **Networking & Power**: `networkmanager` (`nmcli`), `bluez-utils` (`bluetoothctl`), `power-profiles-daemon` (`powerprofilesctl`), `systemd`
- **Display & Misc**: `wlsunset`, `libnotify` (`notify-send`), `python3`, `psmisc` (`fuser`), `foot`, `zenity` (or `kdialog` / `yad`)
