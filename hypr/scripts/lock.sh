#!/usr/bin/env bash
f="$XDG_RUNTIME_DIR/lock-action"
pidof hyprlock >/dev/null && exit
rm -f "$f"
hyprlock || exit
action=$(cat "$f" 2>/dev/null)
rm -f "$f"
case "$action" in
    logout)   uwsm stop ;;
    poweroff) systemctl poweroff ;;
    reboot)   systemctl reboot ;;
esac
