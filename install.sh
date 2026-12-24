#!/usr/bin/env bash
# ashu-rice installer: a glassy Hyprland + Quickshell desktop for Arch Linux.
#
#   ./install.sh               install everything, asking before each optional or sudo step
#   ./install.sh --dry-run     only print what it would do; changes nothing
#   ./install.sh --no-packages skip installing packages (copy the configs only)
#   ./install.sh --yes         answer "yes" to every question
#   ./install.sh --help
#
# What it does, in order:
#   1. installs the packages in packages/pacman.txt and packages/aur.txt
#   2. offers the extras in packages/optional.txt, one by one
#   3. backs up every config it is about to replace, to ~/ashu-rice-backup-<date>/
#   4. copies config/ into ~/.config, and the login-screen theme into ~/.local/share
#   5. copies the wallpapers (the repo's wallpapers/ folder) if you have none
#   6. sets a first wallpaper, which also builds the colour palette
#   7. asks about the steps that need sudo: login screen, battery charge limit
#   8. sets up the optional apps you installed (Spotify, Discord, voice typing)
#
# Safe to run again: it backs up first every time, and only ever writes inside
# your home folder unless you say yes to a sudo step.

set -uo pipefail

REPO="$(cd "$(dirname "$0")" && pwd)"
STAMP="$(date +%Y-%m-%d-%H%M%S)"
BACKUP="$HOME/ashu-rice-backup-$STAMP"
FIRST_WALLPAPER="wallhaven-6lpdjl_3840x2160.png"

DRY=0; YES=0; PACKAGES=1
for a in "$@"; do
    case "$a" in
        --dry-run)     DRY=1 ;;
        --yes|-y)      YES=1 ;;
        --no-packages) PACKAGES=0 ;;
        --help|-h)     sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) echo "unknown option: $a (try --help)" >&2; exit 2 ;;
    esac
done

# ── helpers ──────────────────────────────────────────────────────────────────
bold() { printf '\n\033[1m%s\033[0m\n' "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '  \033[33m! %s\033[0m\n' "$*"; }
run()  { if [ $DRY = 1 ]; then printf '  [dry-run] %s\n' "$*"; else "$@"; fi; }
ask()  {  # ask "question" -> 0 for yes
    [ $YES = 1 ] && return 0
    [ $DRY = 1 ] && { printf '  [dry-run] would ask: %s\n' "$1"; return 1; }
    local r; read -r -p "  $1 [y/N] " r; [[ "$r" =~ ^[Yy] ]]
}
pkgs() {  # pkgs file -> package names, without comments, blank lines or "aur:"
    sed 's/#.*//; s/^aur://' "$1" | tr -s ' \t' '\n' | grep -v '^$'
}

# ── 0. checks ────────────────────────────────────────────────────────────────
bold "ashu-rice installer"
[ $DRY = 1 ] && info "dry run: nothing will be changed"
[ "$(id -u)" = 0 ] && { echo "Run this as your normal user, not root (it asks for sudo when needed)." >&2; exit 1; }
command -v pacman >/dev/null || { echo "This installer is for Arch Linux (pacman not found)." >&2; exit 1; }
[ -d "$REPO/config/shell" ] || { echo "Run it from inside the ashu-rice folder." >&2; exit 1; }

AUR=""
for h in yay paru; do command -v $h >/dev/null && { AUR=$h; break; }; done

# ── 1-2. packages ────────────────────────────────────────────────────────────
if [ $PACKAGES = 1 ]; then
    bold "1. Required packages"
    info "$(pkgs "$REPO/packages/pacman.txt" | wc -l) from the Arch repos, $(pkgs "$REPO/packages/aur.txt" | wc -l) from the AUR"
    run sudo pacman -S --needed $(pkgs "$REPO/packages/pacman.txt")
    if [ -n "$AUR" ]; then
        run $AUR -S --needed $(pkgs "$REPO/packages/aur.txt")
    else
        warn "No AUR helper (yay or paru) found. Install these yourself: $(pkgs "$REPO/packages/aur.txt" | tr '\n' ' ')"
    fi

    bold "2. Optional extras"
    while IFS= read -r line; do
        name="$(printf '%s' "$line" | sed 's/#.*//' | tr -d ' \t')"
        [ -z "$name" ] && continue
        note="$(printf '%s' "$line" | sed -n 's/.*# *//p')"
        pkg="${name#aur:}"
        pacman -Qq "$pkg" >/dev/null 2>&1 && { info "$pkg: already installed"; continue; }
        ask "Install $pkg? ($note)" || continue
        if [ "$name" != "$pkg" ]; then
            [ -n "$AUR" ] && run $AUR -S --needed "$pkg" || warn "$pkg is in the AUR; install it with an AUR helper"
        else
            run sudo pacman -S --needed "$pkg"
        fi
    done < "$REPO/packages/optional.txt"
else
    bold "1-2. Packages skipped (--no-packages)"
fi

# ── 3-4. back up, then copy the configs ──────────────────────────────────────
bold "3. Backing up what will be replaced → $BACKUP"
backup() {  # backup <path under $HOME>
    [ -e "$HOME/$1" ] || return 0
    run mkdir -p "$BACKUP/$(dirname "$1")"
    run cp -a "$HOME/$1" "$BACKUP/$1"
    info "saved ~/$1"
}
for p in "$REPO"/config/*; do backup ".config/$(basename "$p")"; done
backup ".local/share/ashu-rice-sddm"

bold "4. Copying the configs"
run mkdir -p "$HOME/.config" "$HOME/.local/share" "$HOME/.local/state/ashu-rice"
run cp -a "$REPO/config/." "$HOME/.config/"
run cp -a "$REPO/local/share/." "$HOME/.local/share/"
# Your dock: only the first time, so a re-run never resets your pins.
[ -e "$HOME/.local/state/ashu-rice/dock-pins.json" ] || run cp "$REPO/state/ashu-rice/dock-pins.json" "$HOME/.local/state/ashu-rice/"
# A few files need your real home folder written into them.
if [ $DRY = 0 ]; then
    grep -rl '@HOME@' "$REPO/config" | while read -r f; do
        sed -i "s|@HOME@|$HOME|g" "$HOME/.config/${f#"$REPO/config/"}"
    done
fi
info "configs are in ~/.config (hypr, shell, lockscreen, scripts, …)"
# Hyprland reads its window colours from the palette pywal writes.
run ln -sfn "$HOME/.cache/wal/colors-hyprland.lua" "$HOME/.config/hypr/colors-hyprland.lua"

# ── 5-6. wallpapers and the first palette ────────────────────────────────────
bold "5. Wallpapers"
WALLDIR="$HOME/Pictures/wallpapers"
if [ -n "$(ls -A "$WALLDIR" 2>/dev/null)" ]; then
    info "$WALLDIR already has wallpapers; leaving it alone"
elif ask "Copy the 65 wallpapers (about 245 MB) into $WALLDIR?"; then
    # images only: the folder's README, license and previews stay in the repo
    walls=()
    for f in "$REPO"/wallpapers/*; do
        case "${f,,}" in *.jpg|*.jpeg|*.png|*.webp) walls+=("$f") ;; esac
    done
    run mkdir -p "$WALLDIR" && run cp "${walls[@]}" "$WALLDIR/"
else
    info "Put your own images in $WALLDIR; the carousel (SUPER+Y) shows that folder."
fi

bold "6. First wallpaper and colours"
first="$WALLDIR/$FIRST_WALLPAPER"
[ -f "$first" ] || first="$(find "$WALLDIR" -maxdepth 1 -type f \( -iname '*.jpg' -o -iname '*.png' -o -iname '*.jpeg' -o -iname '*.webp' \) 2>/dev/null | head -1)"
if [ -n "$first" ] && command -v wal >/dev/null; then
    run "$HOME/.config/shell/apply-wallpaper.sh" "$first" >/dev/null 2>&1 || warn "could not apply $first; pick one with SUPER+Y after logging in"
    info "wallpaper: $first"
else
    warn "no wallpaper or no pywal yet; pick one with SUPER+Y after logging in"
fi

# ── 7. steps that need sudo ──────────────────────────────────────────────────
bold "7. System steps (each asks first; they need sudo)"
if pacman -Qq sddm >/dev/null 2>&1 && ask "Install the matching login screen (SDDM theme)?"; then
    run sudo cp -r "$HOME/.local/share/ashu-rice-sddm/ashu-rice" /usr/share/sddm/themes/
    run sudo mkdir -p /etc/sddm.conf.d /var/lib/ashu-rice-sddm
    run sudo chown "$USER": /var/lib/ashu-rice-sddm
    run sudo cp "$REPO/system/etc/sddm.conf.d/zz-ashu-rice.conf" /etc/sddm.conf.d/
    run "$HOME/.config/scripts/sddm-sync.sh" || true
    run sudo ln -sf /var/lib/ashu-rice-sddm/theme.conf.user /usr/share/sddm/themes/ashu-rice/theme.conf.user
    info "test it without logging out: sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/ashu-rice"
    if ! systemctl is-enabled -q sddm 2>/dev/null; then
        warn "SDDM is not your login manager yet. To switch: sudo systemctl disable <your current one> && sudo systemctl enable sddm"
    fi
fi
LIMIT=/sys/class/power_supply/BAT0/charge_control_end_threshold
if [ -e "$LIMIT" ]; then
    if ask "Let the battery panel set a charge limit (65/80/100 %) without a password?"; then
        rule="$USER ALL=(ALL) NOPASSWD: /usr/bin/tee $LIMIT"
        run sudo sh -c "printf '%s\n' '$rule' > /etc/sudoers.d/charge-limit && chmod 440 /etc/sudoers.d/charge-limit && visudo -cf /etc/sudoers.d/charge-limit"
    fi
fi

# ── 8. optional apps ─────────────────────────────────────────────────────────
bold "8. Optional apps"
if command -v spicetify >/dev/null; then
    if [ ! -d "$HOME/.config/spicetify/Themes/Dribbblish" ] && ask "Theme Spotify with your wallpaper colours (Spicetify + Dribbblish)?"; then
        tmp="$(mktemp -d)"
        run git clone --depth 1 --filter=blob:none --sparse https://github.com/spicetify/spicetify-themes "$tmp/st" \
          && run git -C "$tmp/st" sparse-checkout set Dribbblish \
          && run mkdir -p "$HOME/.config/spicetify/Themes" \
          && run cp -r "$tmp/st/Dribbblish" "$HOME/.config/spicetify/Themes/"
        rm -rf "$tmp"
        run spicetify config current_theme Dribbblish color_scheme pywal inject_css 1 replace_colors 1
        info "now run once:  spicetify backup apply   (Spotify must have been opened once before)"
    fi
fi
if command -v vesktop >/dev/null || [ -d "$HOME/.config/vesktop" ]; then
    s="$HOME/.config/vesktop/settings/settings.json"
    run mkdir -p "$(dirname "$s")"
    if [ $DRY = 0 ]; then
        if [ -s "$s" ]; then
            tmpf="$(mktemp)"; jq '.enabledThemes = ((.enabledThemes // []) + ["ashu-rice-wal.theme.css"] | unique)' "$s" > "$tmpf" && mv "$tmpf" "$s"
        else
            printf '{"enabledThemes": ["ashu-rice-wal.theme.css"]}\n' > "$s"
        fi
    fi
    info "Discord (Vesktop) uses the wallpaper theme"
fi
if command -v voxtype >/dev/null && ask "Turn on voice typing now (SUPER+Z, or hold Right Alt)?"; then
    run systemctl --user enable --now voxtype
fi
[ "$(basename "${SHELL:-}")" = zsh ] || info "Tip: the setup was made with zsh as the shell:  chsh -s /usr/bin/zsh"

bold "Done"
info "Backup of your old configs: $BACKUP"
info "Log out, pick Hyprland on the login screen, and press SUPER+SHIFT+Y for Settings."
info "Keyboard shortcuts: Settings > Setup > Keybindings, or see README.md."
