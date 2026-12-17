# fzf

Generates shell snippets that add Kohaku colors to `FZF_DEFAULT_OPTS`.

Enable the appropriate **fzf** entries in **Kohaku Settings -> Templates**:

- Bash: `$XDG_CONFIG_HOME/fzf/themes/kohaku.sh`
- Fish: `$XDG_CONFIG_HOME/fzf/themes/kohaku.fish`

`$XDG_CONFIG_HOME` defaults to `~/.config`. Install fzf and source the appropriate generated file after your other fzf options. For example, with the default paths:

```bash
# Add to ~/.bashrc
source "$HOME/.config/fzf/themes/kohaku.sh"
```

```fish
# Add to ~/.config/fish/config.fish
source "$HOME/.config/fzf/themes/kohaku.fish"
```

Adjust the paths if you use a custom config directory. There is no hook to edit your shell startup files or reload an existing shell; source the file yourself to apply newly generated colors.

Both snippets split `FZF_DEFAULT_OPTS` with shell-word rules, drop previous `--color` options (`--color=*` and `--color <spec>`), and keep every other option, so re-sourcing is idempotent and `FZF_DEFAULT_OPTS` stays bounded. Quoted values and `#` comments are preserved verbatim; for example, `--preview 'bat --color=always {}'` is not mistaken for a color option. The Fish snippet uses a global exported variable rather than a universal one; it applies to the current shell and is re-applied whenever the file is sourced.
