#!/usr/bin/env bash
# Power menu (CTRL+ALT+DELETE) using fuzzel in dmenu mode.
choice=$(printf '%s\n' "  Lock" "  Logout" "  Suspend" "  Reboot" "  Shutdown" |
  fuzzel --dmenu --prompt "Power: " --lines 5) || exit 0

case "$choice" in
  *Lock) hyprlock ;;
  *Logout) hyprctl dispatch exit ;;
  *Suspend) systemctl suspend ;;
  *Reboot) systemctl reboot ;;
  *Shutdown) systemctl poweroff ;;
esac
