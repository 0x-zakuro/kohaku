#!/usr/bin/env bash
# shot-area        -> select an area, open it in the island markup panel
# shot-area full   -> capture the whole screen, open it in the markup panel
set -eu

mode="${1:-area}"
dir="$HOME/Pictures/Screenshots"
out="$dir/shot_$(date +%Y-%m-%d_%H-%M-%S).png"
mkdir -p "$dir"

if [ "$mode" = full ]; then
  grim "$out"
else
  g=$(slurp) || exit 0
  [ -n "$g" ] || exit 0
  grim -g "$g" "$out"
fi

qs ipc call island shotFile "$out"
