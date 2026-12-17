#!/usr/bin/env sh

set -eu

conf_file="${XDG_CONFIG_HOME:-$HOME/.config}/rio/config.toml"

if [ ! -f "$conf_file" ]; then
    echo 'theme = "kohaku"' > "$conf_file"
    exit 0
fi

if grep -q '^[[:space:]]*theme[[:space:]]*=[[:space:]]*"kohaku"' "$conf_file"; then
    exit 0
elif grep -q '^[[:space:]]*theme[[:space:]]*=.*'; then
    sed -i 's/^[[:space:]]*theme[[:space:]]*=.*/theme = "kohaku"/' "$conf_file"
else
    sed -i '1i theme = "kohaku"' "$conf_file"
fi
