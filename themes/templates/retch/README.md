# retch

Themes [retch](https://github.com/l1a/retch), a fast concurrent system information fetcher written in Rust, with
colors from the Kohaku palette.

![retch with the Kohaku theme, dark palette](screenshot-dark.png)

![retch with the Kohaku theme, light palette](screenshot-light.png)

## What it themes

Kohaku renders a theme fragment at `$XDG_CONFIG_HOME/retch/themes/kohaku.toml` (`~/.config/retch/themes/kohaku.toml`
by default) setting `theme = "custom"` and `[custom_theme]`:

| `retch` key | Role | Kohaku token |
| --- | --- | --- |
| `label_color` | field labels (`OS`, `CPU`, …) and percentage highlights | `primary` |
| `value_color` | field values and host metadata | `on_surface` |
| `accent_color` | accent color field (populated in `Theme`) | `tertiary` |
| `title_color` | title color field (populated in `Theme`) | `secondary` |
| `separator_color` | label separator (`:`) and separators | `outline` |

`retch` currently renders `label_color`, `value_color`, and `separator_color` in terminal output; `accent_color` and
`title_color` are also populated so every `[custom_theme]` field stays in sync.

## Prerequisites

- **retch 0.23.0 or newer** (for `include_optional` support and CLI `--theme` override precedence).
- **Python 3.11 or newer** (`tomllib`, used by `apply.sh` and `undo.sh` to validate `config.toml` before replacing it).
- A retch config file at `$XDG_CONFIG_HOME/retch/config.toml` (`~/.config/retch/config.toml`). Generate the stock
  annotated config once if you do not have one yet:

  ```sh
  retch --write-config
  ```

## Setup

1. Enable **retch** in Kohaku under **Settings -> Templates** (community templates), or in `settings.toml` /
   `config.toml`:

   ```toml
   [theme.templates]
   community_ids = ["retch"]
   ```

2. Apply a theme (change wallpaper/palette, toggle dark/light mode, or run `kohaku msg templates-apply`).

3. Run `retch` — subsequent runs read `themes/kohaku.toml` automatically, so colors update immediately on every
   theme change.

> [!NOTE]
> Any top-level `theme` or `[custom_theme]` keys set directly in `config.toml` take precedence over included files. To
> temporarily preview a built-in theme while keeping the Kohaku include enabled, pass `retch --theme <name>` on the
> command line (e.g., `retch --theme solarized-dark`); `--theme custom` keeps `[custom_theme]` overrides active.

## What the hooks do

- **`apply.sh`** checks `$XDG_CONFIG_HOME/retch/config.toml` (failing loudly without creating a file if `config.toml` is
  missing) and ensures top-level `include_optional` references `"themes/kohaku.toml"`:
  - Inserts `include_optional = "themes/kohaku.toml"` before the first `[table]` header if unset.
  - Upgrades an existing scalar `include_optional = "other.toml"` into `["other.toml", "themes/kohaku.toml"]`, or
    appends `"themes/kohaku.toml"` to an existing array.
  - Leaves `config.toml` untouched (byte-identical no-op) if top-level `include_optional` already loads
    `"themes/kohaku.toml"`.
  - Parses and validates the rewritten TOML with `python3` (`tomllib`) before updating `config.toml`, leaving the live
    config untouched on any parse or validation error.
- **`undo.sh`** removes `"themes/kohaku.toml"` from top-level `include_optional` (preserving any other included files,
  or dropping `include_optional` if nothing remains), validates the rewritten TOML before modifying `config.toml`, and
  deletes `$XDG_CONFIG_HOME/retch/themes/kohaku.toml`.

## Tested against

- retch `0.23.0`
