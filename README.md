# ashu-rice

A glassy Hyprland desktop for Arch Linux, drawn entirely by [Quickshell](https://quickshell.outfoxxed.me/):
a notch-style top bar, a matching dock, an app launcher, a wallpaper carousel, a lock screen and login
screen, notifications, a settings menu, and EVE, an AI panel that can drive the desktop for you.

Pick a wallpaper and **everything recolours itself to match**: the bar, dock, menus, window borders,
terminal, GTK and Qt apps, Spotify, Discord, Firefox and the login screen.

[![Demo: bar dropdowns, then the wallpaper carousel recolouring the desktop](docs/demo.gif)](docs/demo.mp4)

*Click the preview for the full 50-second demo ([`docs/demo.mp4`](docs/demo.mp4)).*

> 65 wallpapers come with it, in [`wallpapers/`](wallpapers) (previews and sources there).
> The installer offers to copy them into `~/Pictures/wallpapers`.

## Screenshots

![The desktop: glass bar islands over the wallpaper](docs/screenshots/desktop.jpg)

| Wallpaper carousel (SUPER+Y) | Power menu (SUPER+Escape) |
|---|---|
| ![Wallpaper carousel](docs/screenshots/wallpapers.jpg) | ![Power menu](docs/screenshots/power-menu.jpg) |

| Settings (SUPER+SHIFT+Y) | Battery panel | Display panel |
|---|---|---|
| ![Settings menu](docs/screenshots/settings.jpg) | ![Battery panel: charge limit, power profiles, idle switches](docs/screenshots/battery.jpg) | ![Display panel: brightness, night light, scale](docs/screenshots/display.jpg) |

*Wallpaper: [`wallhaven-6lpdjl`](wallpapers/wallhaven-6lpdjl_3840x2160.png), included in `wallpapers/`.*

---

## Contents

1. [What you get](#what-you-get)
2. [Install](#install)
3. [First steps](#first-steps)
4. [Keyboard shortcuts](#keyboard-shortcuts)
5. [What's where](#whats-where)
6. [Changing things](#changing-things)
7. [Optional extras](#optional-extras)
8. [Troubleshooting](#troubleshooting)
9. [Undo / uninstall](#undo--uninstall)
10. [Using an AI agent to install it](#using-an-ai-agent-to-install-it)
11. [License](#license)

---

## What you get

| Part | What it does |
|---|---|
| **Top bar** | Frosted glass "islands": workspaces on the left, a clock notch in the middle, system icons on the right. Hover between icons and their dropdowns switch; move the mouse away and they close. |
| **Centre windows** | Calendar, to-do list, notes, reminders, music player and notifications drop out of the clock notch. |
| **Dock** | Same glass as the bar, hides when not in use, window previews on hover, a Downloads/Recent files stack. |
| **Launcher** (SUPER+SPACE) | Apps, files, calculator, emoji, clipboard history. |
| **Wallpaper carousel** (SUPER+Y) | A tilted card carousel of `~/Pictures/wallpapers`; picking one recolours the whole desktop. |
| **Settings** (SUPER+SHIFT+Y) | Wallpapers and colour palettes, bar modules, dock, keybindings, window look, monitors, default apps, AI. |
| **Lock + login screen** | A matching blurred lock screen (SUPER+L) and an SDDM login theme that follows your wallpaper. |
| **EVE** (CTRL+SPACE) | An AI assistant panel using Claude or Codex, with tools to control the desktop. Optional. |
| **Little things** | Screenshots, OCR, screen recording, colour picker, night light, battery charge limit, voice typing, VPN and Tailscale panels. |

## Install

**You need:** Arch Linux (or an Arch-based distro), an AUR helper (`yay` or `paru`) and about 2 GB of space.
Hyprland 0.57 or newer is required: this setup uses Hyprland's Lua config (`hyprland.lua`).

```bash
git clone https://github.com/AshuC391/ashu-rice
cd ashu-rice
./install.sh --dry-run    # optional: see exactly what it will do, changes nothing
./install.sh
```

The installer, step by step:

1. installs the required packages ([`packages/pacman.txt`](packages/pacman.txt), [`packages/aur.txt`](packages/aur.txt));
2. offers each optional extra ([`packages/optional.txt`](packages/optional.txt)) one by one;
3. **backs up** every config it will replace to `~/ashu-rice-backup-<date>/`;
4. copies [`config/`](config) into `~/.config`;
5. offers to copy the wallpapers from [`wallpapers/`](wallpapers) into `~/Pictures/wallpapers`;
6. sets a first wallpaper, which builds the colour palette;
7. asks before each step that needs `sudo` (login screen theme, battery charge limit);
8. sets up the optional apps you installed (Spotify and Discord colours, voice typing).

Other options: `--no-packages` (configs only), `--yes` (answer yes to everything), `--help`.

Then **log out, choose Hyprland on the login screen, and log in.**

## First steps

| Press | To |
|---|---|
| **SUPER+SHIFT+Y** | open Settings: start here |
| **SUPER+Y** | pick a wallpaper (the colours follow) |
| **SUPER+SPACE** | open the launcher |
| **SUPER+Return** | open a terminal |
| **SUPER+Escape** | power menu (L lock, E sleep, S shut down, R reboot, O log out) |

SUPER is the Windows key.

## Keyboard shortcuts

The full list, with a search box, is in **Settings › Setup › Keybindings**, where you can also change any of them.
The most used ones:

| Keys | Action |
|---|---|
| SUPER+Return | Terminal (kitty) |
| SUPER+SPACE | App launcher |
| SUPER+D | File manager |
| ALT+F | File search |
| SUPER+W | Close window |
| SUPER+V | Float / unfloat window |
| SUPER+F | Fullscreen |
| SUPER+E | Maximise window |
| SUPER+Arrows | Move focus |
| SUPER+1…0 | Go to workspace 1…10 |
| SUPER+SHIFT+1…0 | Move window to workspace 1…10 |
| SUPER+S | Scratchpad (hidden workspace) |
| ALT+Tab | Window switcher |
| SUPER+drag / SUPER+right-drag | Move / resize a window with the mouse |
| SUPER+scroll | Next / previous workspace (1–10, empty ones too). While dragging a window, scroll to carry it to another workspace |
| SUPER+SHIFT+L | Window mode: floating, tiling, scrolling |
| SUPER+Y | Wallpaper carousel |
| SUPER+SHIFT+Y | Settings |
| SUPER+SHIFT+C / T / W / M / N | Calendar / to-do / notes / music / notifications |
| SUPER+ALT+R | Reminders |
| SUPER+K | Battery panel: charge limit, power profile, "Sleep when idle", "Keep screen on" |
| SUPER+period | Emoji picker |
| SUPER+SHIFT+V | Clipboard history |
| Print / ALT+Print / SHIFT+Print | Screenshot: region / window / whole screen |
| SUPER+Print | Start / stop screen recording |
| ALT+F11 | Copy text from a screen region (OCR) |
| ALT+C | Colour picker |
| CTRL+SPACE / CTRL+SHIFT+SPACE | EVE: last / new conversation |
| SUPER+A | Talk to EVE by voice |
| SUPER+Z, or hold Right Alt | Voice typing |
| SUPER+I | Keep awake (no idle lock or sleep) |
| SUPER+L | Lock screen |
| SUPER+Escape | Power menu |
| SUPER+R | Restart the bar, dock and launcher |
| SUPER+SHIFT+R | Reload the Hyprland config |
| CTRL+SHIFT+Escape | Task manager (btop) |

<details>
<summary>All 93 shortcuts</summary>

| Keys | Action |
|---|---|
| SUPER + Return | Opens the terminal |
| SUPER + D | Opens the file manager |
| SUPER + SPACE | Opens the app launcher |
| ALT + F | Opens file search |
| CTRL + SHIFT + SPACE | Asks EVE, new conversation |
| CTRL + SPACE | Asks EVE, last conversation |
| SUPER + A | Talks to EVE (voice), new conversation |
| SUPER + SHIFT + A | Shows or hides EVE's response |
| SUPER + ALT + E | Sends the selected text to EVE |
| SUPER + W | Closes the focused window |
| SUPER + V | Toggles floating on the focused window |
| SUPER + E | Fills the screen with the focused window (scrolling: toggles its column full/half width) |
| SUPER + F | Toggles fullscreen |
| SUPER + Left | Moves focus left |
| SUPER + Right | Moves focus right |
| SUPER + Up | Moves focus up |
| SUPER + Down | Moves focus down |
| SUPER + SHIFT + Left | Scrolling: swaps the window's column with the one on its left |
| SUPER + SHIFT + Right | Scrolling: swaps the window's column with the one on its right |
| SUPER + SHIFT + Up | Scrolling: moves the window up within its column |
| SUPER + SHIFT + Down | Scrolling: moves the window down within its column |
| SUPER + 1 | Switches to workspace 1 |
| SUPER + 2 | Switches to workspace 2 |
| SUPER + 3 | Switches to workspace 3 |
| SUPER + 4 | Switches to workspace 4 |
| SUPER + 5 | Switches to workspace 5 |
| SUPER + 6 | Switches to workspace 6 |
| SUPER + 7 | Switches to workspace 7 |
| SUPER + 8 | Switches to workspace 8 |
| SUPER + 9 | Switches to workspace 9 |
| SUPER + 0 | Switches to workspace 10 |
| SUPER + SHIFT + 1 | Moves the window to workspace 1 |
| SUPER + SHIFT + 2 | Moves the window to workspace 2 |
| SUPER + SHIFT + 3 | Moves the window to workspace 3 |
| SUPER + SHIFT + 4 | Moves the window to workspace 4 |
| SUPER + SHIFT + 5 | Moves the window to workspace 5 |
| SUPER + SHIFT + 6 | Moves the window to workspace 6 |
| SUPER + SHIFT + 7 | Moves the window to workspace 7 |
| SUPER + SHIFT + 8 | Moves the window to workspace 8 |
| SUPER + SHIFT + 9 | Moves the window to workspace 9 |
| SUPER + SHIFT + 0 | Moves the window to workspace 10 |
| SUPER + S | Toggles the scratchpad workspace |
| SUPER + SHIFT + S | Moves the window to the scratchpad |
| SUPER + X | Sends the window to the scratchpad without following it |
| SUPER + scroll down | Next workspace |
| SUPER + scroll up | Previous workspace |
| ALT + Tab | Next window in the switcher |
| ALT + SHIFT + Tab | Previous window in the switcher |
| ALT + Alt_L | Confirms the switcher selection |
| SUPER + left-drag | Drags the window with the mouse |
| SUPER + right-drag | Resizes the window with the mouse |
| SUPER + SHIFT + L | Cycles the window mode: floating, tiling, scrolling |
| SUPER + period | Opens the emoji picker |
| SUPER + ALT + R | Toggles the reminders |
| SUPER + SHIFT + N | Toggles the notification center |
| SUPER + SHIFT + C | Toggles the calendar |
| SUPER + SHIFT + T | Toggles the todo list |
| SUPER + SHIFT + W | Toggles quick notes |
| SUPER + SHIFT + M | Toggles the music player |
| SUPER + Z | Toggles voice typing on/off |
| Right Alt (hold) | Push-to-talk: hold to dictate, release to type it |
| Print | Screenshots a region |
| ALT + Print | Screenshots the focused window |
| SHIFT + Print | Screenshots the whole screen |
| SUPER + Print | Starts or stops a screen recording |
| ALT + F11 | Extracts text from a selected region (OCR) |
| ALT + C | Picks a colour from the screen |
| SUPER + SHIFT + V | Opens clipboard history |
| SUPER + Escape | Opens the power menu |
| SUPER + I | Toggles the idle inhibitor (Always Awake) |
| SUPER + L | Locks the screen (also relaunches a crashed lock screen while locked) |
| SUPER + Y | Wallpaper carousel |
| SUPER + M | Exits Hyprland |
| SUPER + P | Toggles pseudo-tiling |
| SUPER + J | Toggles split direction |
| SUPER + R | Restarts the bar, dock and launcher |
| SUPER + SHIFT + R | Reloads the Hyprland config |
| SUPER + SHIFT + Y | Opens settings (wallpapers, palettes, theme) |
| SUPER + K | Opens the battery panel (charge limit, power profiles) |
| XF86TouchpadToggle | Toggles the touchpad |
| CTRL + SHIFT + Escape | Opens btop |
| XF86AudioRaiseVolume | Volume up |
| XF86AudioLowerVolume | Volume down |
| XF86AudioMute | Mute |
| XF86AudioMicMute | Mic mute |
| XF86MonBrightnessUp | Brightness up |
| XF86MonBrightnessDown | Brightness down |
| XF86AudioNext | Next track |
| XF86AudioPause | Play / pause (dedicated Pause key) |
| XF86AudioPlay | Play / pause |
| XF86AudioPrev | Previous track |
| XF86KbdBrightnessUp | Keyboard backlight up |
| XF86KbdBrightnessDown | Keyboard backlight down |

</details>

## What's where

Everything in [`config/`](config) is copied to `~/.config/` with the same name.

| In this repo | Installed to | What it is |
|---|---|---|
| `config/hypr/hyprland.lua` | `~/.config/hypr/` | **Hyprland config** (Lua): startup, look, input, window rules, every shortcut |
| `config/hypr/hypridle.conf` | `~/.config/hypr/` | Dim after 3 min, lock and screen off after 5, sleep after 30. The Battery panel's switches turn off idle sleep or keep the screen on |
| `config/shell/` | `~/.config/shell/` | **The Quickshell desktop**: bar (`Bar.qml`), dock (`Dock.qml`, `MacShell.qml`), launcher (`Finder.qml`), settings (`Settings.qml`), carousel (`WallCarousel.qml`), panels, EVE (`EvePanel.qml`) |
| `config/lockscreen/` | `~/.config/lockscreen/` | The lock screen (a separate small Quickshell program) |
| `config/scripts/` | `~/.config/scripts/` | Helper scripts **and your preference files** (see below) |
| `config/jarvis/` | `~/.config/jarvis/` | EVE's backend (Python) |
| `config/wal/` | `~/.config/wal/` | Colour templates pywal fills from the wallpaper |
| `config/kitty`, `fastfetch`, `btop`, `cava`, `starship.toml` | `~/.config/` | Terminal and terminal tools |
| `config/gtk-3.0`, `gtk-4.0`, `xsettingsd`, `kded6rc` | `~/.config/` | Make GTK and Qt apps follow the wallpaper colours |
| `config/vesktop/themes/` | `~/.config/vesktop/themes/` | Discord (Vesktop) theme, rewritten on every wallpaper change |
| `config/voxtype/` | `~/.config/voxtype/` | Voice typing settings |
| `local/share/ashu-rice-sddm/` | `~/.local/share/` (+ `/usr/share/sddm/themes/` if you agree) | Login screen theme |
| `state/ashu-rice/dock-pins.json` | `~/.local/state/ashu-rice/` | The dock's starting apps (first install only) |
| `system/etc/sddm.conf.d/` | `/etc/sddm.conf.d/` (if you agree) | Selects the login theme |
| `wallpapers/` | `~/Pictures/wallpapers/` (if you agree) | The 65 wallpapers; previews, sources and licenses in its README |
| `packages/` | | Package lists the installer reads |

**Preference files** in `~/.config/scripts/`. The Settings menu edits these for you, and changes apply live:

| File | Holds |
|---|---|
| `ui.conf` | Fonts, icon and GTK theme, default apps, dock and bar position, autohide, notifications, AI model |
| `window.conf` | Gaps, borders, rounding, blur, opacity, animations, window mode (tiling / scrolling / floating) |
| `keybinds.conf` | Your changes to shortcuts (`KB_<original>="new keys"`, or `"@unbound"`) |
| `monitors.conf` | Monitor layout, resolution, refresh rate, scale |
| `hardware.env` | Machine bits: monitor scale, touchpad name |

From a terminal: `~/.config/scripts/ui-prefs.sh set KEY VALUE` (e.g. `ui-prefs.sh set DOCK_AUTOHIDE never`).

**How the colours work:** choosing a wallpaper runs `shell/apply-wallpaper.sh` → `scripts/palette.sh`, which runs
pywal on the image (colours go to `~/.cache/wal/`), then `scripts/theme-apps.py` (KDE/Qt colour scheme, GTK CSS,
Spotify, Discord) and `scripts/sddm-sync.sh` (login screen). The bar, dock and terminals watch `~/.cache/wal/` and
update by themselves.

## Changing things

| I want to… | Do this |
|---|---|
| Change a shortcut | Settings › Setup › Keybindings, or add a line to `~/.config/scripts/keybinds.conf` |
| Add my own shortcut | Add an `hl.bind(...)` line to `hyprland.lua`, with a `-- desc:` comment above it so Settings lists it; then SUPER+SHIFT+R |
| Change gaps, blur, rounding, transparency | Settings › Setup › Window rules, or `~/.config/scripts/window.conf` |
| Change the dock's apps | Right-click an icon: pins a running app, or unpins a pinned one |
| Hide bar icons | Settings › Setup › Shell › Bar › Modules |
| Stop the screen dimming or turning off when idle | SUPER+K › Keep screen on (it still locks after 5 min) |
| Add wallpapers | Drop images into `~/Pictures/wallpapers`; they show up in the carousel |
| Use a fixed colour palette instead of the wallpaper's | Settings › Theme › Palette |
| Set my mouse speed / acceleration | In `hyprland.lua`, the `hl.device({ name = ..., sensitivity = ... })` block; get your mouse's name from `hyprctl devices` |
| Set up monitors | Settings › Setup › Monitors |
| Change the bar or dock's look | The QML in `~/.config/shell/` (`Bar.qml`, `Dock.qml`, `Theme.qml` holds the shared sizes and glass colours). SUPER+R restarts it |

Lines marked `[ashu]` in the code are my own changes and explain why they are there.

## Optional extras

The installer offers each of these; all are off unless installed.

| Extra | Needs | Notes |
|---|---|---|
| **EVE** (AI panel) | `claude-code` (Claude) or `openai-codex` | Sign in once with `claude` or `codex login`. Choose the model in Settings › Setup › AI. Codex runs sandboxed in bubblewrap. |
| **Voice typing** | `voxtype-bin` | SUPER+Z toggles; hold Right Alt to dictate. Right Alt stops being an Alt key (`kb_options` in `hyprland.lua`). |
| **Spotify colours** | `spotify`, `spicetify-cli` | The installer fetches the Dribbblish theme; then run `spicetify backup apply` once. |
| **Discord colours** | `vesktop-bin` | Enabled automatically (Settings › Themes in Vesktop shows it). |
| **Firefox colours** | `python-pywalfox` + the [Pywalfox add-on](https://addons.mozilla.org/firefox/addon/pywalfox/) | Run `pywalfox install` once. |
| **Proton VPN** | `proton-vpn-cli` | Shield icon in the bar; right-click toggles. The free plan connects to the fastest free server. |
| **Tailscale** | `tailscale` | Panel in the bar. Run `sudo tailscale up --operator=$USER` once so the panel works without sudo. |
| **Battery charge limit** | a laptop that supports it | SUPER+K; the installer offers the sudo rule it needs. |

## Troubleshooting

| Problem | Try |
|---|---|
| Bar or dock missing / frozen | SUPER+R, or `setsid ~/.config/shell/shell-launch.sh </dev/null >/dev/null 2>&1 &` |
| Shell errors | `qs log $(ls -t /run/user/$(id -u)/quickshell/by-id/*/log.qslog \| head -1)` |
| Hyprland config errors | `hyprctl configerrors` (empty = fine) |
| Everything is grey / uncoloured | Pick a wallpaper with SUPER+Y (that builds the palette) |
| "Quickshell was built against Qt …" warning | Rebuild/update the `quickshell` package after a Qt update |
| Login screen looks wrong | Test it safely: `sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/ashu-rice`. To go back to the default from a TTY: `sudo rm /etc/sddm.conf.d/zz-ashu-rice.conf && sudo systemctl restart sddm` |
| Slow or choppy mouse in browser games | Keep the mouse's `sensitivity` at 0 in `hyprland.lua` and set speed with the mouse's DPI instead |

## Undo / uninstall

Your previous configs are in `~/ashu-rice-backup-<date>/`, in the same layout as your home folder. To restore them:

```bash
cp -a ~/ashu-rice-backup-<date>/. ~/
```

If you installed the login theme: `sudo rm /etc/sddm.conf.d/zz-ashu-rice.conf`.

## Using an AI agent to install it

[`AGENTS.md`](AGENTS.md) is written for AI coding agents (Claude Code, Codex, …): point your agent at this repo and
ask it to install or customise the setup. It explains the layout, the safe order of steps and how to check the result.

## License

[MIT](LICENSE), except the images in `wallpapers/`, which belong to their artists. Some parts come from other
MIT/CC projects; their notices, and the wallpaper sources, are in [THIRD-PARTY.md](THIRD-PARTY.md).
