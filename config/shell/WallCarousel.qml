// [ashu] 2026-12-13 — WallCarousel.qml: the wallpaper switcher as a curved 3D
// carousel of tall cards across the middle of the screen.
//
// Ported from 43PR's wallpaper picker (github.com/43PR/dotfiles,
// .config/quickshell/modules/wallpapers/shell.qml, MIT licence, © 2026 43PR):
// the infinite strip, the size falloff, the edge pull-in, the perspective tilt
// matrix, the shadow and the intro. Left out: its settings panel, vertical and
// two-lane layouts, GIF/video previews and the awww transitions.
//
// Wired to this desktop instead of 43PR's: the listing is scripts/wallpapers.sh
// (through wall-thumbs.sh, which adds cached thumbnails), and choosing one runs
// Wallpapers.apply() -> apply-wallpaper.sh, so pywal, SDDM sync and the rest
// of the colour pipeline happen exactly as from Settings.
//
// Open: SUPER+CTRL+W, Settings › Theme › Wallpapers, or IPC `wallpicker`.
// Keys: ←/→ (or A/D, wheel) move, Enter/Space/click apply, Esc closes.
// Hovering a card selects it; clicking empty space closes.
import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    // Kept mounted for the close animation, then unloaded.
    property bool mounted: false
    property bool shown: false
    Connections {
        target: WallPick
        function onOpenChanged() {
            if (WallPick.open) { unmount.stop(); root.mounted = true; root.shown = true }
            else { root.shown = false; unmount.restart() }
        }
    }
    Timer { id: unmount; interval: 220; onTriggered: root.mounted = false }

    LazyLoader {
        active: root.mounted

        PanelWindow {
            id: main
            screen: Quickshell.screens.find(s => s.name === (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "")) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.namespace: "quickshell-wallpicker"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            // ---- scale: 1.0 at 1920×1080 -------------------------------------
            readonly property real ui: height / 1080
            readonly property real uiW: width / 1920
            readonly property real axisLen: width
            readonly property real axisU: axisLen / 1920

            // ---- look (values measured from the video's frames) --------------
            // Card size falls off geometrically with the distance from the
            // centre, in slots u:  scale(u) = edge + (centre - edge) * falloff^u.
            // Fitted to the video: heights 398, 355, 315, 270, 237 … 153 px.
            readonly property real refHeight: 500      // card height at scale 1
            readonly property real refWidth: 185       // card width at scale 1
            readonly property real zoomScale: 0.8      // centre card
            readonly property real edgeScale: 0.22     // the size cards approach far out
            readonly property real falloff: 0.8
            readonly property real gap: 12             // px between cards, at any size
            readonly property real slotsPerSide: 12    // cards built on each side
            // Unlike 43PR's linear pull-in, each card is placed from the summed
            // widths of the cards between it and the centre, so the strip stays
            // packed edge to edge with one even gap as the cards shrink.
            function packedOffset(u) {
                const r = falloff, e = edgeScale, z = zoomScale
                return (refWidth * (e * u + (z - e) * (Math.pow(r, u) - 1) / Math.log(r)) + gap * u) * ui
            }
            readonly property real tiltAngle: -25      // degrees at the edge
            readonly property real tiltDepth: 3
            readonly property real tiltCurve: 1.25
            readonly property real activeOpacity: 1.0
            readonly property real inactiveOpacity: 0.8
            readonly property real shadowOpacity: 0.2
            // [ashu] scroll follow rate, 1/s: the strip covers ~95% of the
            // way to its target in 3/rate s (≈170 ms at 18)
            readonly property real followRate: 18

            // ---- intro / outro ----------------------------------------------
            property real intro: 0
            NumberAnimation on intro { from: 0; to: 1; duration: 300; easing.type: Easing.OutCubic; running: true }
            property real fade: root.shown ? intro : 0
            Behavior on fade { NumberAnimation { duration: 180; easing.type: Easing.InOutQuad } }

            // ---- data -------------------------------------------------------
            property var entries: []      // [{ path, image, current }]
            Process {
                id: lister
                running: true
                command: [(Quickshell.env("HOME") || "") + "/.config/scripts/wall-thumbs.sh", "list", WallPick.collection]
                stdout: StdioCollector {
                    onStreamFinished: {
                        const out = []
                        for (const line of (this.text || "").split("\n")) {
                            const f = line.split("\t")
                            if (f.length >= 2 && f[0] !== "") out.push({ path: f[0], image: f[1], current: f[2] === "current" })
                        }
                        main.entries = out
                    }
                }
            }

            function apply(i) {
                const e = entries[i]
                if (!e) return
                Wallpapers.apply(e.path)
                WallPick.hide()
            }

            // Click on empty space closes.
            MouseArea {
                anchors.fill: parent
                z: 0
                onClicked: WallPick.hide()
            }
            // The wheel scrolls wherever the pointer is, gaps included.
            MouseArea {
                anchors.fill: parent
                z: 2
                acceptedButtons: Qt.NoButton
                onWheel: wheel => list.wheelScroll(wheel)
            }

            Text {
                anchors.centerIn: parent
                z: 3
                visible: lister.running === false && main.entries.length === 0
                opacity: main.fade
                text: WallPick.collection === "by-palette" ? "No wallpapers sorted into this palette yet"
                                                         : "No wallpapers found in ~/Pictures/wallpapers"
                color: "#ffffff"
                font.family: Theme.font
                font.pixelSize: 18 * main.ui
            }

            ListView {
                id: list

                // Slots are evenly spaced; cards are drawn packed toward the
                // centre, so the list must hold slotsPerSide slots each side.
                width: 2 * main.slotsPerSide * step + tileLen
                height: tileCross
                anchors.centerIn: parent
                z: 1
                focus: true
                orientation: ListView.Horizontal
                spacing: 0
                clip: false
                // a whole copy each side stays built, so the loop's jump
                // back to the middle copy reuses delegates instead of making
                // new ones (whose images would load a frame late)
                cacheBuffer: n * step + tileLen
                boundsBehavior: Flickable.StopAtBounds
                interactive: false

                // ---- infinite loop ------------------------------------------
                // The wallpapers repeated `reps` times (odd, so there is a
                // middle copy); `index` is virtual, the real one is index % n.
                // Before each move the view is shifted by whole copies back to
                // the middle copy — copies look identical, so it never ends.
                readonly property int n: main.entries.length
                readonly property int halfVisible: Math.ceil(viewportCenter / Math.max(1, step)) + 2
                readonly property int sideCopies: n > 0 ? Math.ceil(halfVisible / n) + 1 : 0
                readonly property int reps: 2 * sideCopies + 1
                readonly property int midStart: sideCopies * n
                model: n > 0 ? n * reps : 0

                opacity: main.fade
                scale: 0.94 + 0.06 * main.intro
                transformOrigin: Item.Center
                transform: Translate { y: (1 - main.intro) * 24 * main.ui }

                property int selectedIndex: 0
                property int scrollIndex: 0

                readonly property real tileCross: main.refHeight * main.ui
                readonly property real tileLen: 150 * main.ui     // slot width (scroll distance per card)
                readonly property real viewportCenter: width / 2
                readonly property real falloffRadius: main.axisLen / 2
                readonly property real step: tileLen
                readonly property real sideMargin: Math.max(0, viewportCenter - tileLen / 2)
                property bool ready: false
                property bool jumping: false
                property real lastMouseX: -1
                property real lastMouseY: -1
                property real wheelAcc: 0
                property real lastNotch: 0
                // [ashu] scroll position in slots: `pos` is drawn, `target` is
                // where it is heading; follow() moves pos toward target each
                // frame and is the only writer of contentX while scrolling.
                property real pos: 0
                property real target: 0

                leftMargin: sideMargin
                rightMargin: sideMargin

                function mod(a, m) { return ((a % m) + m) % m }
                function centerX(i) { return i * step - sideMargin }

                // Opens on the wallpaper that is up.
                function centerOnStart() {
                    if (n <= 0) return
                    let cur = main.entries.findIndex(e => e.current)
                    if (cur < 0) cur = 0
                    selectedIndex = midStart + cur
                    scrollIndex = selectedIndex
                    target = selectedIndex
                    pos = target
                    contentX = centerX(pos)
                    ready = true
                }
                // Shift target, pos and the selection by whole copies back
                // to the middle copy. All of them move together, and copies
                // look identical, so nothing on screen jumps.
                function normalize() {
                    if (n <= 0 || step <= 0) return
                    // never trail the target by more than one copy
                    while (target - pos > n) pos += n
                    while (pos - target > n) pos -= n
                    const k = Math.floor((Math.round(target) - midStart) / n)
                    if (k === 0) return
                    const shift = k * n
                    target -= shift
                    pos -= shift
                    selectedIndex -= shift
                    scrollIndex -= shift
                    contentX = centerX(pos)
                }
                function moveSelection(delta) {
                    if (n <= 0) return
                    selectedIndex += delta
                    scrollIndex = selectedIndex
                    target = selectedIndex
                    normalize()
                }
                function follow(dt) {
                    const d = target - pos
                    if (Math.abs(d) < 0.001) pos = target
                    else pos += d * (1 - Math.exp(-dt * main.followRate))
                    contentX = centerX(pos)
                }
                // One wheel notch (120) = one card; notches closer than 60 ms
                // (a fast spin) = two.
                function wheelScroll(wheel) {
                    const d = wheel.angleDelta.y !== 0 ? wheel.angleDelta.y : wheel.angleDelta.x
                    wheelAcc += d
                    while (Math.abs(wheelAcc) >= 120) {
                        const dir = wheelAcc > 0 ? -1 : 1
                        const now = Date.now()
                        moveSelection(dir * (now - lastNotch < 60 ? 2 : 1))
                        lastNotch = now
                        wheelAcc += dir * 120
                    }
                    wheel.accepted = true
                }

                onCountChanged: if (count > 0) Qt.callLater(centerOnStart)

                FrameAnimation {
                    running: list.ready && list.pos !== list.target
                    onTriggered: list.follow(Math.min(frameTime, 0.05))
                }

                delegate: Item {
                    id: cell
                    required property int index
                    width: list.tileLen
                    height: list.tileCross

                    readonly property int realIndex: list.n > 0 ? index % list.n : 0
                    readonly property var entry: main.entries[realIndex] || ({})
                    readonly property bool active: index === list.selectedIndex

                    readonly property real baseCenter: x - list.contentX + list.tileLen / 2
                    // signed distance from the centre in slots (fractional while scrolling)
                    readonly property real slot: (baseCenter - list.viewportCenter) / list.step
                    readonly property real u: Math.abs(slot)
                    readonly property real scaleFactor: main.edgeScale + (main.zoomScale - main.edgeScale) * Math.pow(main.falloff, u)
                    readonly property real drawnCenter: list.viewportCenter + (slot < 0 ? -1 : 1) * main.packedOffset(u)
                    readonly property real edgeOffset: drawnCenter - baseCenter
                    readonly property real drawnFraction: Math.min(1, Math.abs(drawnCenter - list.viewportCenter) / list.falloffRadius)
                    readonly property real contentW: main.refWidth * main.ui * scaleFactor
                    readonly property real contentH: main.refHeight * main.ui * scaleFactor
                    visible: drawnFraction < 1 || u < main.slotsPerSide

                    // Rotation about the vertical axis with perspective, growing
                    // toward the screen edges (43PR's matrix, horizontal case).
                    readonly property real tiltRad: (drawnCenter < list.viewportCenter ? -1 : 1)
                                                    * main.tiltAngle * Math.pow(drawnFraction, main.tiltCurve) * Math.PI / 180
                    readonly property matrix4x4 tiltMatrix: {
                        const a = tiltRad
                        if (Math.abs(a) < 1e-4) return Qt.matrix4x4()
                        const c = Math.cos(a), sn = Math.sin(a)
                        const cx = contentW / 2, cy = contentH / 2
                        const d = Math.max(1, contentW * main.tiltDepth)
                        return Qt.matrix4x4(
                            c + cx * sn / d, 0, sn - cx * c / d, cx * (1 - c) - cx * cx * sn / d,
                            cy * sn / d,     1, -cy * c / d,     -cy * sn * cx / d,
                            0,               0, 1,               0,
                            sn / d,          0, -c / d,          1 - sn * cx / d)
                    }

                    z: active ? 1000 : Math.round(scaleFactor * 100)

                    Item {
                        id: card
                        width: cell.contentW
                        height: cell.contentH
                        x: (cell.width - width) / 2 + cell.edgeOffset
                        y: (cell.height - height) / 2
                        transform: Matrix4x4 { matrix: cell.tiltMatrix }

                        // [ashu] shadow: the cards are opaque rectangles, so a
                        // black rectangle is the same silhouette 43PR drew with
                        // a per-card MultiEffect layer (redrawn every frame as
                        // the cards resize — the main cost while scrolling)
                        Rectangle {
                            x: 4 * main.uiW
                            y: 4 * main.ui
                            width: parent.width
                            height: parent.height
                            color: "black"
                            opacity: main.shadowOpacity
                            visible: img.status === Image.Ready
                        }
                        Image {
                            id: img
                            anchors.fill: parent
                            opacity: cell.active ? main.activeOpacity : main.inactiveOpacity
                            Behavior on opacity { NumberAnimation { duration: 150 } }
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                            smooth: true
                            mipmap: true
                            source: cell.entry.image ? "file://" + cell.entry.image : ""
                            sourceSize.height: 480   // [ashu] 2026-12-15: the card thumbnails' height (was 800); see wall-thumbs.sh
                        }

                        MouseArea {
                            anchors.fill: parent
                            z: 20
                            hoverEnabled: list.ready
                            // Hover selects only on real pointer motion, so a
                            // card under a still pointer never steals the keys.
                            onPositionChanged: function (mouse) {
                                const p = mapToItem(null, mouse.x, mouse.y)
                                if (p.x === list.lastMouseX && p.y === list.lastMouseY) return
                                list.lastMouseX = p.x
                                list.lastMouseY = p.y
                                list.selectedIndex = cell.index
                            }
                            onClicked: main.apply(cell.realIndex)
                            onWheel: wheel => list.wheelScroll(wheel)
                        }
                    }
                }

                Keys.onPressed: function (event) {
                    switch (event.key) {
                    case Qt.Key_Left: case Qt.Key_A: case Qt.Key_H: case Qt.Key_Up:
                        moveSelection(-1); break
                    case Qt.Key_Right: case Qt.Key_D: case Qt.Key_L: case Qt.Key_Down:
                        moveSelection(1); break
                    case Qt.Key_Return: case Qt.Key_Enter: case Qt.Key_Space:
                        main.apply(mod(selectedIndex, n)); break
                    case Qt.Key_Escape: case Qt.Key_Q:
                        WallPick.hide(); break
                    default:
                        return
                    }
                    event.accepted = true
                }
            }
        }
    }
}
