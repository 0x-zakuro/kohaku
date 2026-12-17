# Tern

Keeps [Tern](https://stencil.so/tern)'s terminal colors, cursor, 16 ANSI colors, and interface accents in sync with Kohaku. Tested with Tern 0.9.44 on Linux.

![Tern with the Kohaku dark palette](screenshot.png)

![Tern with the Kohaku light palette](light-screenshot.png)

## Setup

1. Enable **Tern** under **Settings → Templates → Community** and apply your Kohaku theme.
2. In Tern's **Settings → Appearance**, select dark appearance and choose `kohaku-dark` under **Theme**. Switch to light appearance and choose `kohaku-light`.
3. Set Tern's appearance to **System** to follow the desktop's light/dark preference.

Kohaku writes `kohaku-dark.css` and `kohaku-light.css` to `$XDG_CONFIG_HOME/tern/themes/` (normally `~/.config/tern/themes/`). This requires Tern's default config location, without a `TERN_CONFIG_DIR` override. Kohaku replaces these two generated files when the palette changes; Tern reloads them without a restart. No hooks run, and the template does not edit Tern's settings.
