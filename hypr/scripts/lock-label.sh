#!/usr/bin/env bash
action=$(cat "$XDG_RUNTIME_DIR/lock-action" 2>/dev/null)
if [ "$1" = status ]; then
    case "$action" in
        logout)   echo "Enter password to log out" ;;
        poweroff) echo "Enter password to shut down" ;;
        reboot)   echo "Enter password to restart" ;;
        *)        echo "" ;;
    esac
elif [ "$1" = "$action" ]; then
    echo "<span foreground='#89b4fa'>$2</span>"
else
    echo "<span foreground='#6c7086'>$2</span>"
fi
