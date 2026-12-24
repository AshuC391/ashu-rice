// [ashu] 2026-12-13 — PowerOrbs.qml: the power menu (SUPER+Escape) as a
// column of round glass buttons at the right edge, after 43PR's power menu
// (github.com/43PR/dotfiles, .config/quickshell/modules/powermenu, MIT,
// © 2026 43PR): the dimmed backdrop, the round items with a 1 px outline on
// the focused one, the 1.1× OutBack hover grow, and the "Label (K)" tooltip.
//
// The actions are still PowerMenu.qml's (items + run()), so the hotkeys stay
// L lock, E sleep, S shutdown, R reboot, O logout. Also: ↑/↓/Tab move,
// Enter/Space run the focused one, Esc or a click outside closes.
// Opened by Finder.openMode("powermenu") — the SUPER+Escape socket message
// and Settings › System › Power both go through it.
import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland

Scope {
    id: root

    property bool mounted: false
    property bool reveal: false
    Connections {
        target: PowerMenu
        function onOpenChanged() {
            if (PowerMenu.open) { unmount.stop(); root.mounted = true }
            else { root.reveal = false; unmount.restart() }
        }
    }
    Timer { id: unmount; interval: root.animMs + 120; onTriggered: root.mounted = false }

    // ---- look (43PR's defaults × its 185 % menu size) ---------------------
    readonly property int animMs: 200
    readonly property int orb: 96          // button diameter
    readonly property int gap: 22
    readonly property int sideGap: 44      // from the right edge
    readonly property int iconSize: 30
    readonly property real dim: 0.40
    readonly property real orbAlpha: 0.70
    readonly property real hoverBoost: 0.25

    property int current: 0

    function runAt(i) {
        const it = PowerMenu.items[i]
        if (!it) return
        PowerMenu.hide()
        // after the close has started, so lock/suspend don't capture the menu
        Qt.callLater(() => PowerMenu.run(it.key))
    }

    LazyLoader {
        active: root.mounted

        PanelWindow {
            id: win
            screen: Quickshell.screens.find(s => s.name === (Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "")) ?? Quickshell.screens[0]
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "quickshell-powermenu"
            WlrLayershell.keyboardFocus: PowerMenu.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Component.onCompleted: {
                root.current = 0
                keys.forceActiveFocus()
                // one frame later, so the fade has a "from"
                Qt.callLater(() => { root.reveal = Qt.binding(() => PowerMenu.open) })
            }

            Item {
                id: keys
                anchors.fill: parent
                focus: true
                Keys.onPressed: event => {
                    const n = PowerMenu.items.length
                    if (event.key === Qt.Key_Escape) { PowerMenu.hide(); event.accepted = true; return }
                    if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab || event.key === Qt.Key_Left) {
                        root.current = (root.current - 1 + n) % n; event.accepted = true; return
                    }
                    if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab || event.key === Qt.Key_Right) {
                        root.current = (root.current + 1) % n; event.accepted = true; return
                    }
                    if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter || event.key === Qt.Key_Space) {
                        root.runAt(root.current); event.accepted = true; return
                    }
                    if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return
                    const t = (event.text || "").toUpperCase()
                    const i = PowerMenu.items.findIndex(p => p.hotkey === t)
                    if (t.length === 1 && i >= 0) { root.current = i; root.runAt(i); event.accepted = true }
                }

                // backdrop
                Rectangle {
                    anchors.fill: parent
                    color: "black"
                    opacity: root.reveal ? root.dim : 0
                    Behavior on opacity { NumberAnimation { duration: root.animMs } }
                }
                MouseArea { anchors.fill: parent; onClicked: PowerMenu.hide() }

                Column {
                    id: column
                    anchors.right: parent.right
                    anchors.rightMargin: root.sideGap
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: root.gap
                    opacity: root.reveal ? 1 : 0
                    Behavior on opacity { NumberAnimation { duration: root.animMs * 0.9; easing.type: Easing.OutCubic } }

                    Repeater {
                        model: PowerMenu.items
                        delegate: Rectangle {
                            id: entry
                            required property var modelData
                            required property int index
                            readonly property bool focused: index === root.current
                            readonly property bool active: area.pressed || area.containsMouse || focused

                            width: root.orb
                            height: root.orb
                            radius: root.orb / 2
                            color: Theme.alpha(Theme.bg, root.orbAlpha + (active ? root.hoverBoost : 0))
                            Behavior on color { ColorAnimation { duration: 120 } }
                            border.width: 1
                            border.color: focused ? Theme.alpha(Theme.text, 0.85) : Theme.alpha(Theme.accent, 0.15)
                            scale: active ? 1.1 : 1.0
                            Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }

                            Text {
                                anchors.centerIn: parent
                                text: entry.modelData.icon
                                font.family: Theme.font
                                font.pixelSize: root.iconSize
                                color: Theme.alpha(Theme.text, entry.active ? 1.0 : 0.5)
                                Behavior on color { ColorAnimation { duration: 120 } }
                            }

                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: root.current = entry.index
                                onClicked: root.runAt(entry.index)
                            }

                            // "Label (K)" to the left, for the focused or hovered one
                            Rectangle {
                                readonly property bool shown: entry.active
                                anchors.right: parent.left
                                anchors.rightMargin: 14
                                anchors.verticalCenter: parent.verticalCenter
                                width: tip.implicitWidth + 20
                                height: tip.implicitHeight + 10
                                radius: Theme.glassInnerRadius
                                color: Theme.glassBg
                                border.width: 1
                                border.color: Theme.glassLine
                                opacity: shown ? 1 : 0
                                scale: shown ? 1 : 0.96
                                Behavior on opacity { NumberAnimation { duration: 120 } }
                                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                                Text {
                                    id: tip
                                    anchors.centerIn: parent
                                    text: entry.modelData.label + " (" + entry.modelData.hotkey + ")"
                                    font.family: Theme.font
                                    font.pixelSize: 12
                                    color: Theme.text
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
