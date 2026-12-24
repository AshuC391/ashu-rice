#!/usr/bin/env bash
# [ashu] 2026-12-24: hypridle's dim and screen-off steps, made skippable.
# The battery panel's (SUPER+K) "Keep screen on" switch creates the flag file;
# while it exists, idle neither dims nor turns off the display. The lock and
# "Sleep when idle" are separate and unaffected.
#
#   idle-screen.sh dim     3 min: dim to 10 (saves the brightness first)
#   idle-screen.sh undim   on activity: restore brightness, only if WE dimmed
#   idle-screen.sh off     5 min: display off
#   idle-screen.sh on      on activity: display on, then undim
#
# Why the marker file: hypridle runs on-resume even when on-timeout chose to do
# nothing, and a bare `brightnessctl -r` would then restore whatever value was
# saved at some earlier dim, overriding brightness changed since.
set -u
FLAG="$HOME/.local/state/ashu-rice/keep-screen-on"
MARK="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/hypridle-dimmed"

case "${1:-}" in
  dim)   [ -e "$FLAG" ] && exit 0
         brightnessctl -s set 10 >/dev/null && : > "$MARK" ;;
  undim) [ -e "$MARK" ] || exit 0
         rm -f "$MARK"; brightnessctl -r >/dev/null ;;
  off)   [ -e "$FLAG" ] && exit 0
         hyprctl dispatch 'hl.dsp.dpms({ action = "off" })' >/dev/null ;;
  on)    hyprctl dispatch 'hl.dsp.dpms({ action = "on" })' >/dev/null
         "$0" undim ;;
  *)     echo "usage: $0 dim|undim|off|on" >&2; exit 2 ;;
esac
