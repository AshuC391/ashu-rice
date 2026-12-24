#!/usr/bin/env python3
# [ashu] 2026-12-15 — theme-apps.py: the apps outside the shell follow the
# palette too. Run by palette.sh's fanout() after every `wal` run (a new
# wallpaper with the pywal palette, or a named palette), in the background.
#
# Reads ~/.cache/wal/colors.json and writes:
#   Qt/KDE apps (Dolphin, Okular, Kate…)  a KDE colour scheme, applied with
#       plasma-apply-colorscheme, which updates kdeglobals and tells running
#       apps to repaint. Two alternating names (HyprahaanWalA/B) because the
#       tool does nothing when asked for the scheme that is already set.
#   GTK apps  ~/.cache/wal/gtk-wal.css (libadwaita named colours + CSS vars),
#       @imported by ~/.config/gtk-{3,4}.0/gtk.css. GTK4/libadwaita apps take it
#       on their next start; GTK3 apps only with the adw-gtk3 theme.
#   Discord  a theme file for Vesktop / Vencord (hyprahaan-wal.theme.css),
#       live-reloaded by the client once enabled.
#   Spotify  a [pywal] scheme in Spicetify's Dribbblish color.ini, then
#       `spicetify refresh`; a running Spotify shows it after it restarts.
#
# The shell's own colours are untouched (shell/WalColors.qml). Each part is
# independent: one failing never stops the others.
import json, os, re, subprocess, sys
from pathlib import Path

H = Path.home()
WAL = H / ".cache/wal/colors.json"
LOG = H / ".cache/wal/theme-apps.log"


def hx(c):
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def mix(a, b, t):  # a→b by t
    return tuple(round(x + (y - x) * t) for x, y in zip(a, b))


def lum(c):
    def ch(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    r, g, b = (ch(v) for v in c)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def contrast(a, b):
    la, lb = sorted((lum(a), lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


def lift(c, against, want=3.0):
    """c pushed toward white/black until it reads on `against`."""
    tgt = (255, 255, 255) if lum(against) < 0.4 else (0, 0, 0)
    for i in range(21):
        out = mix(c, tgt, i / 20)
        if contrast(out, against) >= want:
            return out
    return tgt


def rgb(c):
    return "%d,%d,%d" % c


def hexs(c):
    return "%02x%02x%02x" % c


def palette():
    d = json.loads(WAL.read_text())
    s, c = d["special"], d["colors"]
    bg, fg = hx(s["background"]), hx(s["foreground"])
    p = {"bg": bg, "fg": fg}
    p["acc"] = lift(hx(c["color9"]), bg, 3.0)          # the shell's accent, made readable
    p["accfg"] = (255, 255, 255) if lum(p["acc"]) < 0.4 else (0, 0, 0)
    p["alt"] = mix(bg, fg, 0.05)
    p["view"] = mix(bg, (0, 0, 0), 0.25) if lum(bg) < 0.4 else mix(bg, (255, 255, 255), 0.5)
    p["button"] = mix(bg, fg, 0.10)
    p["header"] = mix(bg, fg, 0.03)
    p["dim"] = mix(fg, bg, 0.40)
    p["light"] = lum(bg) >= 0.4
    return p


# ── Qt / KDE ───────────────────────────────────────────────────────────────
def kde(p):
    exe = "plasma-apply-colorscheme"
    if subprocess.run(["which", exe], capture_output=True).returncode:
        return "kde: no plasma-apply-colorscheme"
    cur = ""
    kg = H / ".config/kdeglobals"
    if kg.exists():
        m = re.search(r"^ColorScheme=(.*)$", kg.read_text(errors="ignore"), re.M)
        cur = m.group(1).strip() if m else ""
    name = "HyprahaanWalB" if cur == "HyprahaanWalA" else "HyprahaanWalA"
    neg, neu, pos = (218, 68, 83), (246, 116, 0), (39, 174, 96)

    def sect(title, back, alt, fore):
        return "\n".join([
            "[%s]" % title,
            "BackgroundAlternate=" + rgb(alt),
            "BackgroundNormal=" + rgb(back),
            "DecorationFocus=" + rgb(p["acc"]),
            "DecorationHover=" + rgb(p["acc"]),
            "ForegroundActive=" + rgb(p["acc"]),
            "ForegroundInactive=" + rgb(p["dim"] if fore == p["fg"] else mix(fore, back, 0.35)),
            "ForegroundLink=" + rgb(p["acc"] if fore == p["fg"] else fore),
            "ForegroundNegative=" + rgb(neg),
            "ForegroundNeutral=" + rgb(neu),
            "ForegroundNormal=" + rgb(fore),
            "ForegroundPositive=" + rgb(pos),
            "ForegroundVisited=" + rgb(mix(p["acc"], p["fg"], 0.35)),
            ""])

    body = "\n".join([
        "[ColorEffects:Disabled]", "Color=56,56,56", "ColorAmount=0", "ColorEffect=0",
        "ContrastAmount=0.65", "ContrastEffect=1", "IntensityAmount=0.1", "IntensityEffect=2", "",
        "[ColorEffects:Inactive]", "ChangeSelectionColor=true", "Color=112,111,110",
        "ColorAmount=0.025", "ColorEffect=2", "ContrastAmount=0.1", "ContrastEffect=2",
        "Enable=false", "IntensityAmount=0", "IntensityEffect=0", "",
        sect("Colors:Button", p["button"], p["alt"], p["fg"]),
        sect("Colors:Complementary", p["bg"], p["alt"], p["fg"]),
        sect("Colors:Header", p["header"], p["alt"], p["fg"]),
        sect("Colors:Header][Inactive", p["bg"], p["alt"], p["fg"]),
        sect("Colors:Selection", p["acc"], mix(p["acc"], p["bg"], 0.2), p["accfg"]),
        sect("Colors:Tooltip", p["bg"], p["alt"], p["fg"]),
        sect("Colors:View", p["view"], p["alt"], p["fg"]),
        sect("Colors:Window", p["bg"], p["alt"], p["fg"]),
        "[General]", "ColorScheme=" + name, "Name=Hyprahaan (wallpaper)", "shadeSortColumn=true", "",
        "[KDE]", "contrast=4", "",
        "[WM]", "activeBackground=" + rgb(p["header"]), "activeBlend=" + rgb(p["fg"]),
        "activeForeground=" + rgb(p["fg"]), "inactiveBackground=" + rgb(p["bg"]),
        "inactiveBlend=" + rgb(p["dim"]), "inactiveForeground=" + rgb(p["dim"]), ""])
    d = H / ".local/share/color-schemes"
    d.mkdir(parents=True, exist_ok=True)
    (d / (name + ".colors")).write_text(body)
    r = subprocess.run([exe, name], capture_output=True, text=True, timeout=30)
    return "kde: %s rc=%d %s" % (name, r.returncode, (r.stdout + r.stderr).strip()[:200])


# ── GTK ────────────────────────────────────────────────────────────────────
GTK4_IMPORT = '@import url("file://%s/.cache/wal/gtk-wal-vars.css");  /* [ashu] GTK4 CSS variables */' % Path.home()
GTK_IMPORT = '@import url("file://%s/.cache/wal/gtk-wal.css");  /* [ashu] wallpaper colours: scripts/theme-apps.py */' % H


def gtk(p):
    c = lambda k: "#" + hexs(p[k])
    pairs = {
        "accent_color": c("acc"), "accent_bg_color": c("acc"), "accent_fg_color": c("accfg"),
        "window_bg_color": c("bg"), "window_fg_color": c("fg"),
        "view_bg_color": c("view"), "view_fg_color": c("fg"),
        "headerbar_bg_color": c("header"), "headerbar_fg_color": c("fg"),
        "headerbar_backdrop_color": c("bg"),
        "sidebar_bg_color": c("alt"), "sidebar_fg_color": c("fg"),
        "secondary_sidebar_bg_color": c("alt"), "secondary_sidebar_fg_color": c("fg"),
        "card_bg_color": c("alt"), "card_fg_color": c("fg"),
        "dialog_bg_color": c("bg"), "dialog_fg_color": c("fg"),
        "popover_bg_color": c("header"), "popover_fg_color": c("fg"),
        "thumbnail_bg_color": c("alt"), "thumbnail_fg_color": c("fg"),
    }
    lines = ["/* written by ~/.config/scripts/theme-apps.py from ~/.cache/wal; do not edit */"]
    lines += ["@define-color %s %s;" % kv for kv in pairs.items()]
    (H / ".cache/wal/gtk-wal.css").write_text("\n".join(lines) + "\n")
    # CSS variables: GTK4 only (GTK3 rejects :root), so a second file
    vars_ = [lines[0], ":root {"] + ["  --%s: %s;" % (k.replace("_", "-"), v) for k, v in pairs.items()] + ["}"]
    (H / ".cache/wal/gtk-wal-vars.css").write_text("\n".join(vars_) + "\n")
    for v, imports in (("gtk-3.0", [GTK_IMPORT]), ("gtk-4.0", [GTK_IMPORT, GTK4_IMPORT])):
        f = H / ".config" / v / "gtk.css"
        t = f.read_text() if f.exists() else ""
        add = [i for i in imports if i.split('"')[1] not in t]
        if add:
            f.parent.mkdir(parents=True, exist_ok=True)
            f.write_text(t.rstrip("\n") + ("\n" if t else "") + "\n".join(add) + "\n")
    return "gtk: ok"


# ── Spotify (Spicetify, Dribbblish) ────────────────────────────────────────
def spotify(p):
    if subprocess.run(["which", "spicetify"], capture_output=True).returncode:
        return "spotify: no spicetify"
    cfg = H / ".config/spicetify/config-xpui.ini"
    ini = H / ".config/spicetify/Themes/Dribbblish/color.ini"
    if not ini.exists() or not cfg.exists():
        return "spotify: no Dribbblish"
    if not re.search(r"^current_theme\s*=\s*Dribbblish\s*$", cfg.read_text(), re.M):
        return "spotify: theme is not Dribbblish, left alone"
    h = lambda k: hexs(p[k])
    sec = "\n".join([
        "[pywal]",
        "text               = " + h("fg"),
        "subtext            = " + h("dim"),
        "sidebar-text       = " + h("fg"),
        "main               = " + h("bg"),
        "sidebar            = " + h("header"),
        "player             = " + h("bg"),
        "card               = " + h("alt"),
        "shadow             = " + hexs(mix(p["bg"], (0, 0, 0), 0.5)),
        "selected-row       = " + h("dim"),
        "button             = " + h("acc"),
        "button-active      = " + h("acc"),
        "button-disabled    = " + h("button"),
        "tab-active         = " + h("button"),
        "notification       = " + h("acc"),
        "notification-error = da4453",
        "misc               = " + h("dim"), "", ""])
    raw = ini.read_bytes()
    crlf = b"\r\n" in raw                      # Dribbblish ships CRLF; keep it
    t = raw.decode().replace("\r\n", "\n")
    t = re.sub(r"(?ms)^\[pywal\]\n.*?(?=^\[|\Z)", "", t).rstrip("\n") + "\n\n" + sec
    ini.write_bytes((t.replace("\n", "\r\n") if crlf else t).encode())
    out = []
    if not re.search(r"^color_scheme\s*=\s*pywal\s*$", cfg.read_text(), re.M):
        r = subprocess.run(["spicetify", "config", "color_scheme", "pywal"], capture_output=True, text=True, timeout=30)
        out.append("config rc=%d" % r.returncode)
    r = subprocess.run(["spicetify", "refresh"], capture_output=True, text=True, timeout=120)
    out.append("refresh rc=%d" % r.returncode)
    return "spotify: " + " ".join(out)


# ── Discord (Vesktop / Vencord) ────────────────────────────────────────────
# A theme file in each client's themes folder that exists. Vesktop and
# Vencord reload an enabled theme file when it changes, so a running Discord
# recolours live. Enabling it once is a setting in the client (Settings ›
# Vencord › Themes, or "enabledThemes" in its settings.json).
DISCORD_THEME = "hyprahaan-wal.theme.css"


def discord(p):
    dirs = [H / ".config/vesktop/themes", H / ".config/Vencord/themes"]
    have = [d for d in dirs if d.parent.exists()]
    if not have:
        return "discord: no Vesktop/Vencord"
    c = lambda k: "#" + hexs(p[k])
    deep = "#" + hexs(mix(p["bg"], (0, 0, 0), 0.30))
    card = "#" + hexs(mix(p["bg"], p["fg"], 0.07))
    hover = "#" + hexs(mix(p["bg"], p["fg"], 0.12))
    css = "\n".join([
        "/**",
        " * @name Hyprahaan (wallpaper)",
        " * @description Desktop palette from ~/.cache/wal. Written by ~/.config/scripts/theme-apps.py; do not edit.",
        " * @author ashu",
        " * @version 1.0.0",
        " */",
        ":root, .theme-dark, .theme-light, .visual-refresh {",
        # classic variables
        "  --background-primary: %s;" % c("bg"),
        "  --background-secondary: %s;" % c("header"),
        "  --background-secondary-alt: %s;" % card,
        "  --background-tertiary: %s;" % deep,
        "  --background-floating: %s;" % deep,
        "  --background-mobile-primary: %s;" % c("bg"),
        "  --channeltextarea-background: %s;" % card,
        "  --background-modifier-hover: %s;" % hover,
        "  --background-modifier-active: %s;" % hover,
        "  --background-modifier-selected: %s;" % hover,
        "  --modal-background: %s;" % c("bg"),
        "  --text-normal: %s;" % c("fg"),
        "  --text-default: %s;" % c("fg"),
        "  --text-muted: %s;" % c("dim"),
        "  --header-primary: %s;" % c("fg"),
        "  --header-secondary: %s;" % c("dim"),
        "  --interactive-normal: %s;" % c("dim"),
        "  --interactive-hover: %s;" % c("fg"),
        "  --interactive-active: %s;" % c("fg"),
        "  --channels-default: %s;" % c("dim"),
        "  --text-link: %s;" % c("acc"),
        "  --brand-experiment: %s;" % c("acc"),
        "  --brand-500: %s;" % c("acc"),
        # the 2025 visual-refresh variables
        "  --background-base-lowest: %s;" % deep,
        "  --background-base-lower: %s;" % c("header"),
        "  --background-base-low: %s;" % c("bg"),
        "  --background-surface-high: %s;" % card,
        "  --background-surface-higher: %s;" % hover,
        "  --background-surface-highest: %s;" % hover,
        "  --chat-background-default: %s;" % c("bg"),
        "  --bg-base-primary: %s;" % c("bg"),
        "  --bg-base-secondary: %s;" % c("header"),
        "  --bg-base-tertiary: %s;" % deep,
        "  --bg-surface-raised: %s;" % card,
        "  --bg-surface-overlay: %s;" % deep,
        "  --bg-brand: %s;" % c("acc"),
        "  --text-strong: %s;" % c("fg"),
        "  --text-subtle: %s;" % c("dim"),
        "  --border-subtle: %s;" % hover,
        "}", ""])
    out = []
    for d in have:
        d.mkdir(parents=True, exist_ok=True)
        (d / DISCORD_THEME).write_text(css)
        out.append(str(d.parent.name))
    return "discord: " + ", ".join(out)


def main():
    try:
        p = palette()
    except Exception as e:  # no wal cache yet: nothing to do
        print("theme-apps: no palette:", e, file=sys.stderr)
        return 0
    only = set(sys.argv[1:])
    log = []
    for name, fn in (("kde", kde), ("gtk", gtk), ("spotify", spotify), ("discord", discord)):
        if only and name not in only:
            continue
        try:
            log.append(fn(p))
        except Exception as e:
            log.append("%s: FAILED %s" % (name, e))
    try:
        LOG.write_text("\n".join(log) + "\n")
    except OSError:
        pass
    print("\n".join(log))
    return 0


if __name__ == "__main__":
    sys.exit(main())
