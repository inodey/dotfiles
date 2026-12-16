#!/usr/bin/env bash
mapfile -t groups < <(awk -F= '/^\[/ { g = /^\[Groups\/[0-9]+\]$/ } g && $1 == "Name" { print $2; g = 0 }' ~/.config/fcitx5/profile)
current=$(fcitx5-remote -q)
next=${groups[0]}
for i in "${!groups[@]}"; do
    [ "${groups[$i]}" = "$current" ] && next=${groups[$(( (i + 1) % ${#groups[@]} ))]}
done
fcitx5-remote -g "$next"
