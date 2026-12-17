# Cressida

A native Cressida theme that follows the Kohaku palette. It covers backgrounds,
text, accents, button hover colors, status colors and code syntax highlighting.
The generated theme follows Kohaku's active light or dark mode.

## Requirements

Use a current Cressida build with custom TOML themes and the `hover` and
`on_hover` color keys. The theme uses Cressida's standard XDG configuration path.

## Setup

1. Enable **Cressida** in Kohaku's **Settings > Templates**.
2. In Cressida, open **Settings > Cressida > Themes** and select **Kohaku**.
3. Under Cressida's **Appearance** settings, choose **System** for desktop mode hints.

Kohaku creates the theme file and its directory automatically:

```text
$XDG_CONFIG_HOME/cressida/themes/kohaku.toml
```

When `XDG_CONFIG_HOME` is unset, this is
`~/.config/cressida/themes/kohaku.toml`.

Cressida watches the theme directory and reloads valid changes while running.
Palette and light/dark changes in Kohaku apply without restarting Cressida.
Both required Cressida palette sections use Kohaku's active colors, so they
follow Kohaku even if the desktop portal reports a different mode. Changing
Cressida's fixed light/dark mode does not select a different set of colors for
this theme. Select another theme if you want Cressida to choose its palette
independently.

Theme selection is per account, so select Kohaku separately for each account
you use.

No shell hook or manual configuration edit is needed. The template does not
change account preferences. Kohaku overwrites the generated file on subsequent
theme changes, so save any personal edits under another theme filename.

## Disable

Disable the template in Kohaku to stop updates. In Cressida, select another
theme. You can then remove `kohaku.toml` if you no longer need it.
