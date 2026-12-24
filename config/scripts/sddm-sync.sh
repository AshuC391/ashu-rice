#!/usr/bin/env bash
# sddm-sync.sh — keep the SDDM login screen on the current wallpaper and colours.
#
# [ashu] Added 2026-12-03; not part of upstream hyprahaan.
#
# The login theme lives in /usr/share/sddm/themes/hyprahaan (root-owned) and is
# drawn by the `sddm` user, which cannot read anything under ~ (mode 700). So it
# reads its overrides from theme.conf.user, which is a symlink (made once, with
# sudo) into /var/lib/hyprahaan-sddm/ — a directory owned by this user and
# readable by everyone. This script refreshes that directory: a copy of the
# current wallpaper and a theme.conf.user naming it plus the pywal foreground
# and accent. SDDM follows the symlink and lets .user override theme.conf
# (verified with sddm-greeter-qt6 --test-mode, 2026-12-03).
#
# Run by shell/apply-wallpaper.sh after a wallpaper change and by palette.sh's
# fanout after a palette change. Safe to run any time; does nothing (exit 0)
# if the directory was never set up.
set -uo pipefail
DEST=/var/lib/hyprahaan-sddm
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/hyprahaan/wallpaper"
COLORS="$HOME/.cache/wal/colors.json"

[ -d "$DEST" ] && [ -w "$DEST" ] || exit 0

wp="$(head -1 "$STATE" 2>/dev/null)"
[ -n "$wp" ] && [ -f "$wp" ] || exit 0
ext="${wp##*.}"; ext="${ext,,}"
case "$ext" in png|jpg|jpeg|webp) ;; *) ext=img ;; esac
bg="$DEST/background.$ext"

# Copy only when the wallpaper actually changed (a palette change re-runs this
# with the same image, and these files run to ~10 MB). The stamp records the
# source path and its mtime.
stamp="$wp|$(stat -c %Y "$wp")"
if [ "$(cat "$DEST/.source" 2>/dev/null)" != "$stamp" ] || [ ! -f "$bg" ]; then
    tmp="$(mktemp "$DEST/.bg.XXXXXX")" || exit 0
    cp -- "$wp" "$tmp" && chmod 644 "$tmp" && mv -f "$tmp" "$bg" || { rm -f "$tmp"; exit 0; }
    # Drop a previous wallpaper with a different extension.
    for old in "$DEST"/background.*; do [ "$old" = "$bg" ] || rm -f -- "$old"; done
    printf '%s\n' "$stamp" > "$DEST/.source"
fi

fg="$(jq -r '.special.foreground // empty' "$COLORS" 2>/dev/null)"
acc="$(jq -r '.colors.color9 // empty' "$COLORS" 2>/dev/null)"

# Written whole and mv'd so SDDM never reads a half-written file.
tmp="$(mktemp "$DEST/.conf.XXXXXX")" || exit 0
{
    echo "# Written by ~/.config/scripts/sddm-sync.sh — overrides theme.conf."
    echo "[General]"
    echo "background=$bg"
    [ -n "$fg" ]  && echo "foreground=$fg"
    [ -n "$acc" ] && echo "accent=$acc"
} > "$tmp" && chmod 644 "$tmp" && mv -f "$tmp" "$DEST/theme.conf.user"
exit 0
