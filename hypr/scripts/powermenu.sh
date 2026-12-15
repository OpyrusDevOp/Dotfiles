#!/usr/bin/env bash
# Power menu (CTRL+ALT+DELETE) using fuzzel in dmenu mode.
choice=$(printf '%s\n' "  Lock" "  Suspend" "  Logout" "  Reboot" "  Shutdown" |
  fuzzel --dmenu --prompt "Power: " --lines 5) || exit 0

case "$choice" in
  *Lock) pidof hyprlock || hyprlock ;;
  *Suspend) systemctl suspend ;; # hypridle locks the screen first
  *Logout) hyprctl dispatch 'hl.dsp.exit()' ;;
  *Reboot) systemctl reboot ;;
  *Shutdown) systemctl poweroff ;;
esac
