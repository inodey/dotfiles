#!/usr/bin/env bash
set -euo pipefail

CONFIG_FILE="$HOME/.local/share/osu/framework.ini"

if [[ -f "$CONFIG_FILE" ]]; then
    if grep -q '^Renderer' "$CONFIG_FILE"; then
        sed -i 's/^Renderer.*/Renderer = Vulkan/' "$CONFIG_FILE"
    else
        printf 'Renderer = Vulkan\n' >> "$CONFIG_FILE"
    fi
fi

export PIPEWIRE_LATENCY="128/44100"
exec /usr/bin/osu-lazer "$@"
