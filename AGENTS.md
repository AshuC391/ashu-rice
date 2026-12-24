# AGENTS.md: notes for AI agents installing or changing ashu-rice

You are helping a user install or customise this Hyprland + Quickshell desktop on Arch Linux.
Read this whole file first. README.md has the user-facing version of the same facts.

## Rules

1. **Ask before anything that needs `sudo`** or touches the system: packages, `/etc`, `/usr`,
   systemd units, the login manager. Show the exact command and say what it does.
2. **Never touch the bootloader, `/boot`, the kernel, drivers or other disks.**
3. **Back up before replacing a file.** `install.sh` does this itself (`~/ashu-rice-backup-<date>/`);
   if you edit files by hand, copy the original first and tell the user where.
4. **Dry-run first:** `./install.sh --dry-run` prints every action and changes nothing. Show the user.
5. **Don't kill the lock screen** (`~/.config/lockscreen`) while the session is locked.
6. **Verify after every change** (see "Checking your work").

## Installing

```bash
git clone https://github.com/AshuC391/ashu-rice && cd ashu-rice
./install.sh --dry-run          # review with the user
./install.sh                    # interactive; --no-packages = configs only; --yes = no questions
```

`install.sh` reads `packages/pacman.txt`, `packages/aur.txt` (needs `yay` or `paru`) and offers
`packages/optional.txt` item by item. It backs up, copies `config/` to `~/.config/`, replaces the
`@HOME@` placeholder in a few files with the real home path, links
`~/.config/hypr/colors-hyprland.lua` → `~/.cache/wal/colors-hyprland.lua`, offers the wallpapers
(the repo's `wallpapers/` → `~/Pictures/wallpapers`, images only), applies a first wallpaper (this builds the
palette), then asks about the sudo steps (SDDM theme, battery charge-limit sudoers rule).

If you can't run it interactively, run `./install.sh --no-packages --yes` only after the user has
approved the package installs and sudo steps, or do the steps by hand in the same order.

After installing, the user logs out and picks Hyprland in SDDM. Requirements: Hyprland ≥ 0.57 (Lua
config), Quickshell 0.3.x.

## Layout (repo → installed path)

| Repo | Installed | Notes |
|---|---|---|
| `config/hypr/hyprland.lua` | `~/.config/hypr/` | Active Hyprland config (Lua, not hyprlang). Startup in `hl.on("hyprland.start")`. |
| `config/hypr/hypridle.conf` | same | Idle: dim 3 min, lock 5, screen off, sleep 30. Sleep is skipped while `~/.local/state/ashu-rice/idle-sleep-off` exists; dim and screen-off go through `scripts/idle-screen.sh` and are skipped while `keep-screen-on` exists there (Battery panel switches). |
| `config/shell/` | `~/.config/shell/` | Quickshell desktop. Entry `shell.qml`; launched by `shell-launch.sh`. |
| `config/lockscreen/` | `~/.config/lockscreen/` | Separate Quickshell config (WlSessionLock), started by `lockscreen-launch.sh`. |
| `config/scripts/` | `~/.config/scripts/` | Helpers + preference files `ui.conf`, `window.conf`, `keybinds.conf`, `monitors.conf`, `hardware.env`. |
| `config/jarvis/` | `~/.config/jarvis/` | EVE backend: `chat.py` (sessions, engines), `broker.py` (desktop tools), `policy.py` (secret filter). |
| `config/wal/templates/` | `~/.config/wal/templates/` | pywal templates (Hyprland colours, etc.). |
| `local/share/ashu-rice-sddm/` | `~/.local/share/` | SDDM theme source; installed copy is `/usr/share/sddm/themes/ashu-rice/`. |
| `system/etc/sddm.conf.d/` | `/etc/sddm.conf.d/` | Selects the SDDM theme (sudo step). |
| `state/ashu-rice/dock-pins.json` | `~/.local/state/ashu-rice/` | Initial dock pins; only copied if missing. |

Runtime state: `~/.local/state/ashu-rice/` (`wallpaper` = current image path, dock pins, todos, notes,
reminders, EVE history in `eve/`). Colours: `~/.cache/wal/`.

## How things connect

- **Wallpaper → colours:** `shell/apply-wallpaper.sh <image>` records the path, then `scripts/palette.sh`
  runs pywal and `fanout()`: `scripts/theme-apps.py` (KDE scheme via `plasma-apply-colorscheme`, GTK CSS
  in `~/.cache/wal/gtk-wal*.css`, Spicetify Dribbblish `[pywal]` + `spicetify refresh`, Vesktop theme
  file) and `scripts/sddm-sync.sh`. QML (`WalColors.qml`) watches `~/.cache/wal/` itself.
- **Preferences:** change with `~/.config/scripts/ui-prefs.sh set KEY VALUE` (validates and applies
  live; same path the Settings menu uses). Window look: `window-rules.sh set`. Shortcuts: `keybinds.sh set`.
- **Shortcuts:** declared in `hyprland.lua` with `hl.bind(...)` and a `-- desc:` comment above (the
  Settings › Keybindings list reads both via `scripts/list-keybinds.sh`). `keybinds.conf` remaps them:
  `KB_SUPER_Q="SUPER + Return"` moves the bind declared on SUPER+Q.
- **Glass look:** shared tokens in `shell/Theme.qml` (`glass*`); the bar's islands in `Bar.qml`,
  dock in `Dock.qml` + `GlassNotch.qml`. Hyprland blurs the shell's layers via `hl.layer_rule` lines in
  `hyprland.lua` (namespaces `quickshell`, `macdock`, `finder`, …).
- **IPC:** `qs -p ~/.config/shell ipc show` lists targets; e.g. `qs -p ~/.config/shell ipc call wallpicker open all`,
  `… ipc call panel toggle net`.

## Checking your work

- Hyprland: `luac -p ~/.config/hypr/hyprland.lua`, then `hyprctl reload`, then `hyprctl configerrors` (must be empty).
- Shell: restart with `setsid ~/.config/shell/shell-launch.sh </dev/null >/dev/null 2>&1 &`, then read the log:
  `qs log $(ls -t /run/user/$(id -u)/quickshell/by-id/*/log.qslog | head -1)`.
- Screenshots: `grim /tmp/shot.png` (then look at it).
- Login theme, without logging out: `sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/ashu-rice`.

## Gotchas

- Per-device input settings must be `hl.device({ name = ..., ... })`; a `device` key inside `hl.config` is ignored.
- `hyprctl dispatch` takes a Lua expression here, e.g. `hyprctl dispatch 'hl.dsp.exec_cmd("kitty")'`.
- Bind flags are `repeating`, `locked`, `release`, `transparent`.
- Any key press ends a mouse drag (hard-coded in Hyprland 0.57), so SUPER+1…0 can't carry a
  dragged window; SUPER+scroll doesn't end it (`scroll_workspace()` in `hyprland.lua`).
- `list-keybinds.sh` expects a function bind's body on the following lines: write
  `hl.bind(key, function()` / body / `end)`, not on one line.
- `pgrep -f` / `pkill -f` match their own wrapper shell; use PIDs or `pgrep -x`.
- To test QML changes, copy `~/.config/shell` to a temp dir and run `qs -p <copy>`, but **remove
  `Launcher {}` and `MacShell {}` from the copy's `shell.qml`**: they delete and re-create the live
  sockets `/tmp/finder.sock` and `/tmp/macswitcher.sock` and would break the running launcher and dock.
- Apps started by the dock/launcher keep the environment the shell started with; after changing
  `hl.env(...)`, a re-login is needed.
- `hypridle.conf` needs absolute paths (hyprlang treats `$HOME` as its own variable); the installer
  writes them via `@HOME@`.
- NVIDIA: `hyprland.lua` only sets `LIBVA_DRIVER_NAME`/`__GLX_VENDOR_LIBRARY_NAME` when
  `/proc/driver/nvidia/version` exists.
- Mouse in browser games: keep `sensitivity = 0` in the mouse's `hl.device` block (other values give
  fractional pixel steps that browsers round, making slow aim choppy); adjust DPI on the mouse instead.
- Lines marked `[ashu]` are deliberate customisations with the reason next to them; keep them unless
  the user asks otherwise.
