# Zed

Generates a Kohaku theme family for Zed and Gram, including interface and syntax colors in four variants:

- `Kohaku Dark`
- `Kohaku Light`
- `Kohaku Dark Transparent`
- `Kohaku Light Transparent`

## Setup

Install Zed or Gram, enable **Zed** in **Kohaku Settings -> Templates**, then select a generated Kohaku variant in your editor's theme selector. The file contains both dark and light palettes rather than only the active mode.

## Output paths

- Zed: `$XDG_CONFIG_HOME/zed/themes/kohaku.json`
- Gram: `$XDG_CONFIG_HOME/gram/themes/kohaku.json`

Both outputs are configured by this template. Back up any hand-written files at these paths before enabling it. No hooks change editor settings or request a reload.
