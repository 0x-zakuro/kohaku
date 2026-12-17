# TideMail

Keeps [TideMail](https://github.com/allisonhere/tidemail), the terminal email client, in sync with the Kohaku palette.

![TideMail with the Kohaku theme, dark palette](screenshot.png)

![TideMail with the Kohaku theme, light palette](screenshot-light.png)

Screenshots use TideMail's fictional showcase mailbox (`demoseed -showcase`), not real mail.

## What it themes

TideMail's custom-theme file sets every color a theme can change:

| TideMail key | Kohaku color | Used for |
| --- | --- | --- |
| `background` | `surface` | Panes |
| `foreground` | `on_surface` | Message and list text |
| `accent` | `primary` | Focused pane border, selection, links |
| `muted` | `on_surface_variant` | Secondary text, dates, inactive borders |
| `selection` | `secondary_container` | Selected rows |
| `surface` | `surface_container` | Status bar, dialogs, command palette, inputs |
| `unread` | `tertiary` | Unread counts and badges |

TideMail derives link, quote, search-match, tag and cursor colors from these, and
nudges any color that falls below its contrast minimums, so every Kohaku
scheme stays readable. Success, warning and error use TideMail's fixed alert
colors and are not themeable.

## Setup

1. Enable **TideMail** in **Kohaku Settings -> Templates**. The entry is skipped
   unless `~/.config/tidemail` exists, so run TideMail once first.
2. In TideMail press `T`, choose **Kohaku** under **Custom**, and press `Enter`.
   (Or set `theme = "user/kohaku"` at the top of `~/.config/tidemail/config.toml`.)

That one selection is the only manual step. There is no hook, and your
`config.toml` is never touched.

## Generated file

`$XDG_CONFIG_HOME/tidemail/themes/kohaku.toml` (`~/.config/tidemail/themes/kohaku.toml` by default).
Kohaku overwrites it on every theme change; don't edit it by hand.

## How changes take effect

TideMail reads the themes folder at startup and each time the theme picker (`T`)
or Settings opens. After a Kohaku theme change, restart TideMail or open and
close the picker to repaint. TideMail does not watch the file, so a running
instance won't change by itself.

Works with both dark and light Kohaku schemes. Custom themes need TideMail on
Linux, macOS or BSD.
