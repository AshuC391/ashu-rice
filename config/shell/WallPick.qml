// [ashu] 2026-12-13 — WallPick.qml: open/closed state of the wallpaper
// carousel (WallCarousel.qml). A singleton so Settings (Theme › Wallpapers),
// the keybind (SUPER+CTRL+W through IPC) and the carousel itself share it.
//
//   qs -p ~/.config/shell ipc call wallpicker toggle
//   qs -p ~/.config/shell ipc call wallpicker open all|by-palette
//   qs -p ~/.config/shell ipc call wallpicker close
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool open: false
    // scripts/wallpapers.sh collection: "all" or "by-palette"
    property string collection: "all"

    function show(c) {
        root.collection = (c === "by-palette") ? "by-palette" : "all"
        root.open = true
    }
    function hide() { root.open = false }
    function toggle() { if (root.open) hide(); else show("all") }

    IpcHandler {
        target: "wallpicker"
        function toggle(): void { root.toggle() }
        function open(collection: string): void { root.show(collection) }
        function close(): void { root.hide() }
    }
}
