#!/usr/bin/env bash
# screenshot.sh        -> select an area, open it in the island markup panel
# screenshot.sh full   -> capture the whole screen, open it in the markup panel
set -eu

mode="${1:-area}"
dir="$HOME/Pictures/Screenshots"
out="$dir/shot_$(date +%Y-%m-%d_%H-%M-%S).png"
mkdir -p "$dir"

if [ "$mode" = full ]; then
  grim "$out"
else
  region=$(slurp) || exit 0
  [ -n "$region" ] || exit 0
  grim -g "$region" "$out"
fi

qs ipc call island shotFile "$out"
