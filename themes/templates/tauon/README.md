# Tauon

Generate a Kohaku theme for Tauon Music Box, covering panels, playlists, menus, controls, and dialogs.

Enable **Tauon** in **Kohaku Settings → Templates**. The theme is written to `$XDG_DATA_HOME/TauonMusicBox/theme/Kohaku.ttheme` (normally `~/.local/share/TauonMusicBox/theme/Kohaku.ttheme`). Select the generated **Kohaku** theme in Tauon's theme controls.

The manifest targets this user-data path only; installations using another data directory need the generated theme placed in their own theme directory. No hook selects the theme or reloads Tauon. The file is overwritten on regeneration, so keep custom edits elsewhere.
