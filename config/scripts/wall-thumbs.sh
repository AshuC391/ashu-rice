#!/usr/bin/env bash
# [ashu] 2026-12-13 — wall-thumbs.sh: thumbnails for the wallpaper carousel
# (shell/WallCarousel.qml).
#
#   wall-thumbs.sh list all|by-palette
#
# Prints scripts/wallpapers.sh's listing as   path <TAB> image <TAB> current
# where `image` is a cached card-sized thumbnail when one exists, else the
# original (the carousel then decodes it at a reduced size). Missing thumbnails
# are made in the background after the listing is printed, so the carousel
# never waits for them; the next open uses them.
#
# [ashu] 2026-12-15, for a faster open:
#  - thumbnails are pre-cropped to the card's shape, 178x480 (the card is
#    185:500, drawn at most 148x400 on 1080p). The carousel showed only that
#    centre crop of the old 1422x800 ones anyway, and Qt decodes them one at a
#    time, so 13x fewer pixels is ~0.7 s less before the cards appear;
#  - one python pass hashes every path (was stat + md5sum + cut per file,
#    ~330 ms for 65 wallpapers).
#
# Cache: ~/.cache/hyprahaan/wall-cards/<md5 of "path mtime">.jpg — a changed
# file gets a new thumbnail, and stale ones are harmless. (The old 800 px
# ones in wall-thumbs/ are no longer used.)

set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
cache="${XDG_CACHE_HOME:-$HOME/.cache}/hyprahaan/wall-cards"
mkdir -p "$cache"

coll="${2:-all}"
[[ "$coll" == "by-palette" ]] || coll="all"

"$here/wallpapers.sh" list "$coll" | python3 -I -c '
import hashlib, os, sys, subprocess
cache = sys.argv[1]
missing = []
out = []
for line in sys.stdin:
    f = line.rstrip("\n").split("\t")
    path = f[0]
    current = f[3] if len(f) > 3 else ""
    try:
        mtime = int(os.stat(path).st_mtime)
    except OSError:
        continue
    key = hashlib.md5(f"{path} {mtime}".encode()).hexdigest()
    thumb = os.path.join(cache, key + ".jpg")
    if os.path.isfile(thumb) and os.path.getsize(thumb) > 0:
        out.append(f"{path}\t{thumb}\t{current}")
    else:
        out.append(f"{path}\t{path}\t{current}")
        missing.append(f"{path}\t{thumb}")
sys.stdout.write("\n".join(out) + ("\n" if out else ""))
sys.stdout.flush()
if missing:
    job = r"""
while IFS=$'"'"'\t'"'"' read -r src dst; do
    tmp="${dst%.jpg}.tmp.jpg"
    vipsthumbnail "$src" --size 178x480 --smartcrop centre -o "$tmp[Q=88,strip]" 2>/dev/null \
        && mv -f "$tmp" "$dst" || rm -f "$tmp"
done"""
    subprocess.Popen(["setsid", "-f", "bash", "-c", job], stdin=subprocess.PIPE,
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                     text=True).communicate("\n".join(missing) + "\n")
' "$cache"
