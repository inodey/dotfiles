#!/usr/bin/env bash
f="$XDG_RUNTIME_DIR/lock-action"
[ "$(cat "$f" 2>/dev/null)" = "$1" ] && rm -f "$f" || echo "$1" > "$f"
pkill -USR2 -x hyprlock
