# Zellij

Generates a `kohaku` theme for Zellij and the built-in Zellij terminal from Kohaku's terminal colors.

## Setup

Install Zellij and enable **Zellij** in **Kohaku Settings -> Templates**. Select the generated theme in `$XDG_CONFIG_HOME/zellij/config.kdl`:

```kdl
theme "kohaku"
```

For the Zellij terminal, colors set under `terminal { theme { ... } }` in `config.kdl` override the generated ones.

## Output

- `$XDG_CONFIG_HOME/zellij/themes/kohaku.kdl`

Back up any existing custom theme at this path before enabling it. The template does not edit `config.kdl` and runs no hooks.
