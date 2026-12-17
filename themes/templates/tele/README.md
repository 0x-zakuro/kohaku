# tele

Themes [tele](https://github.com/sorokin-vladimir/tele), a terminal Telegram client, with the active Kohaku palette.

## What it themes

Renders all 62 tele theme tokens (surfaces, text, accents, status colors, borders, sender names, markup and the logo gradient) from the Kohaku Material palette. `background` and `text` are `none`, so the terminal's own background and foreground show through. Colors are picked against Kohaku's terminal background, so use a Kohaku-themed terminal in the same mode. In light mode each accent color is lowered by 10 points of lightness to gain contrast against a light background.

## Prerequisites

tele 2.1.3, with `~/.config/tele` present. Kohaku skips the template when that directory is missing.

## Setup

Enable **tele** in **Kohaku Settings -> Templates**. Kohaku writes `~/.config/tele/themes/kohaku.yml`. tele reads `~/.config/tele` regardless of `XDG_CONFIG_HOME`, so the template writes there too. Select the theme once in `~/.config/tele/config.yml`:

```yaml
ui:
  theme:
    dark: kohaku
    light: kohaku
```

`tele theme check` lists 62 tokens from `kohaku` in each slot. The template has no hook and does not edit your tele config.

## How changes take effect

Kohaku rewrites the file on every palette change, and tele reads it at startup. To apply a new palette without restarting, bind `reload_config` and press the key:

```yaml
keybindings:
  global:
    reload_config: ctrl+t
```

## Screenshots

The screenshots show tele 2.1.3 rendering a sample Linux chat with the generated theme. tele draws photos through the Kitty graphics protocol, so the two pictures are placed where tele reserves their cells. They are the Kohaku wallpaper from kohaku-dev/kohaku (MIT) and NASA's Apollo 8 Earthrise photo (public domain).

Kohaku dark palette:
![tele with the Kohaku dark palette](tele-kohaku-dark.png)

Kohaku light palette:
![tele with the Kohaku light palette](tele-kohaku-light.png)

Gruvbox dark palette:
![tele with the Gruvbox dark palette](tele-gruvbox-dark.png)

Gruvbox light palette:
![tele with the Gruvbox light palette](tele-gruvbox-light.png)

Palette generated from the Kohaku wallpaper, dark:
![tele with a palette generated from the Kohaku wallpaper, dark](tele-wallpaper-dark.png)

Palette generated from the Kohaku wallpaper, light:
![tele with a palette generated from the Kohaku wallpaper, light](tele-wallpaper-light.png)
