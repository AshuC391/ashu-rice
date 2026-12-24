import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// [ashu] 2026-12-13 — the lock screen's look, after 43PR's lock
// (github.com/43PR/dotfiles, .config/quickshell/modules/lock/Lock.qml, MIT,
// © 2026 43PR), as in the video the user picked: the blurred wallpaper, a
// 24-hour clock and the date at the top, an outlined pill password field in
// the middle with dots that pop in, the keyboard layout under it, and the
// song with prev/play/next near the bottom. Everything but the clock, the
// date and the song stays hidden until a key is pressed (or the pointer
// moves), and hides again after 5 s idle — 43PR's "hide until key press".
//
// Display only. Unlocking is still LockContext.qml (PAM "vlock", fingerprint)
// and shell.qml, exactly as before; the one addition there is a `failed()`
// signal so the outline can turn red. The previous look (a port of
// hyprlock.conf) is in ~/rice-backup-2026-12-03/before-video-rice-2026-12-13/.
//
// Kept from the previous surface, for the reasons written there:
//   - the wallpaper decodes synchronously (asynchronous: false), so the first
//     frame the lock commits already has it — no black flash;
//   - LOCKSCREEN_INSTANT=1 (lockscreen-launch.sh --instant, used before
//     sleep) paints the final state at once, so a lock frozen by suspend
//     mid-animation doesn't "load in two halves" on wake;
//   - the clock runs on SystemClock, and woke() repaints it and re-takes
//     keyboard focus after a resume.
Item {
    id: root
    required property var context

    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string stateHome: Quickshell.env("XDG_STATE_HOME") || ""
    readonly property bool instantIntro: Quickshell.env("LOCKSCREEN_INSTANT") === "1"

    // 1.0 at 1080 px tall, like 43PR's `lv.ui`
    readonly property real ui: height / 1080

    // ---- look (43PR's defaults) ------------------------------------------
    readonly property color cText:    "#ffffff"
    readonly property color cDim:     "#c2c2c2"
    readonly property color cOutline: Qt.rgba(1, 1, 1, 0.85)
    readonly property color cFail:    "#e0796f"
    readonly property string font: UiConfig.fontFamily
    readonly property real blurAmount: 0.85   // of blurMax 48
    readonly property int idleHideMs: 5000
    readonly property int revealMs: 300

    // ---- state -----------------------------------------------------------
    property bool checking: false
    property bool failed: false
    property bool awake: false
    readonly property bool uiShown: awake || root.context.currentText !== "" || checking || failed
    property real uiP: uiShown ? 1 : 0
    Behavior on uiP { enabled: !root.instantIntro; NumberAnimation { duration: root.revealMs; easing.type: Easing.Linear } }

    function wake() {
        root.awake = true
        idleTimer.restart()
    }
    Timer {
        id: idleTimer
        interval: root.idleHideMs
        onTriggered: {
            if (root.context.currentText !== "" || root.checking) restart()
            else { root.awake = false; root.failed = false }
        }
    }
    // PAM has been seen to hang on a later attempt (LockContext.qml); don't
    // leave the field in its "checking" look forever if it does.
    Timer { id: checkingTimeout; interval: 10000; onTriggered: root.checking = false }

    Connections {
        target: root.context
        function onWoke() {
            clock.refresh()
            passwordField.forceActiveFocus()
        }
        function onFailed() {
            checkingTimeout.stop()
            root.checking = false
            root.failed = true
            root.wake()
        }
        function onCurrentTextChanged() {
            if (passwordField.text !== root.context.currentText)
                passwordField.text = root.context.currentText
        }
    }

    // The pointer stays hidden; moving it shows the field like a key does.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.BlankCursor
        property point last: Qt.point(-1, -1)
        onPositionChanged: mouse => {
            if (last.x >= 0 && (Math.abs(mouse.x - last.x) + Math.abs(mouse.y - last.y)) > 2) root.wake()
            last = Qt.point(mouse.x, mouse.y)
        }
        onClicked: { root.wake(); passwordField.forceActiveFocus() }
    }

    Rectangle { anchors.fill: parent; color: "black" }

    // ---- wallpaper, blurred ----------------------------------------------
    property string wallpaperPath: {
        const p = String(wallpaperFile.text()).trim()
        return p !== "" ? p : (root.home + "/Pictures/wallpapers/dune.jpg")
    }
    FileView {
        id: wallpaperFile
        path: (root.stateHome !== "" ? root.stateHome : root.home + "/.local/state")
              + "/ashu-rice/wallpaper"
        blockLoading: true
        blockAllReads: true
        watchChanges: true
        onFileChanged: reload()
    }
    Image {
        id: bg
        anchors.fill: parent
        source: "file://" + root.wallpaperPath
        fillMode: Image.PreserveAspectCrop
        asynchronous: false
        cache: false
    }
    MultiEffect {
        anchors.fill: bg
        source: bg
        autoPaddingEnabled: false
        blurEnabled: true
        blurMax: 48
        blur: root.blurAmount
    }
    // 43PR darkens a little while the field is up
    Rectangle {
        anchors.fill: parent
        color: "black"
        opacity: root.uiP * 0.25
    }

    // ---- everything else fades in once ------------------------------------
    Item {
        id: foreground
        anchors.fill: parent
        opacity: root.instantIntro ? 1 : 0
        NumberAnimation on opacity {
            running: !root.instantIntro
            to: 1
            duration: 200
            easing.type: Easing.Linear
        }

        QtObject {
            id: clock
            property string timeText: "00:00"
            property string dateText: ""
            function refresh() {
                const d = new Date()
                clock.timeText = Qt.formatDateTime(d, "HH:mm")
                clock.dateText = Qt.formatDateTime(d, "dddd, MMMM dd, yyyy")
            }
            Component.onCompleted: refresh()
        }
        SystemClock {
            precision: SystemClock.Seconds
            onDateChanged: clock.refresh()
        }

        Text {
            id: timeLbl
            anchors.horizontalCenter: parent.horizontalCenter
            y: 130 * root.ui
            text: clock.timeText
            font.family: root.font
            font.pixelSize: 70 * root.ui
            color: root.cText
            renderType: Text.NativeRendering
        }
        Text {
            id: dateLbl
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(250 * root.ui, timeLbl.y + timeLbl.height + 10 * root.ui)
            text: clock.dateText
            font.family: root.font
            font.pixelSize: 18 * root.ui
            color: root.cDim
            renderType: Text.NativeRendering
        }

        // ---- the password field: an outlined pill ---------------------------
        Rectangle {
            id: field
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 - height / 2
            width: parent.width * 0.20
            height: parent.height * 0.05
            radius: 25 * root.ui
            color: "transparent"
            border.width: Math.max(1, Math.round(3 * root.ui))
            // checking: the outline breathes while PAM answers
            property real pulse: 1.0
            border.color: root.failed ? root.cFail
                                      : Qt.rgba(root.cOutline.r, root.cOutline.g, root.cOutline.b, root.cOutline.a * pulse)
            Behavior on border.color { enabled: !root.checking; ColorAnimation { duration: 120 } }
            opacity: root.uiP
            SequentialAnimation on pulse {
                running: root.checking
                loops: Animation.Infinite
                NumberAnimation { to: 0.35; duration: 380; easing.type: Easing.InOutQuad }
                NumberAnimation { to: 1.0; duration: 380; easing.type: Easing.InOutQuad }
            }
            Connections {
                target: root
                function onCheckingChanged() { if (!root.checking) field.pulse = 1.0 }
            }

            readonly property real dotPx: height * 0.20
            readonly property real dotGap: dotPx * 0.30
            readonly property int maxDots: Math.max(1, Math.floor((width - 2 * radius) / Math.max(1, dotPx + dotGap)))
            readonly property int dotCount: Math.min(root.context.currentText.length, maxDots)

            Row {
                anchors.centerIn: parent
                spacing: field.dotGap
                visible: !root.failed || field.dotCount > 0
                Repeater {
                    model: field.dotCount
                    delegate: Rectangle {
                        width: field.dotPx
                        height: field.dotPx
                        radius: width / 2
                        color: root.cText
                        scale: 0.4
                        opacity: 0
                        Component.onCompleted: { scale = 1; opacity = 1 }
                        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutBack; easing.overshoot: 2.2 } }
                        Behavior on opacity { NumberAnimation { duration: 90; easing.type: Easing.OutQuad } }
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                visible: root.failed && field.dotCount === 0
                text: "Wrong password"
                font.family: root.font
                font.pixelSize: 14 * root.ui
                color: root.cFail
            }
        }

        // keyboard layout, two letters, under the field
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 + 70 * root.ui - height / 2
            text: layoutProc.short
            font.family: root.font
            font.pixelSize: 14 * root.ui
            color: root.cDim
            opacity: 0.8 * root.uiP
        }
        Process {
            id: layoutProc
            property string short: ""
            running: true
            command: ["hyprctl", "devices", "-j"]
            stdout: StdioCollector {
                onStreamFinished: {
                    try {
                        const kb = (JSON.parse(this.text).keyboards || []).find(k => k.main) || {}
                        const m = /\(([A-Za-z]+)\)/.exec(kb.active_keymap || "")
                        layoutProc.short = m ? m[1].toLowerCase() : String(kb.active_keymap || "").slice(0, 2).toLowerCase()
                    } catch (e) { layoutProc.short = "" }
                }
            }
        }

        // ---- media: the song, and prev / play / next --------------------------
        readonly property var player: {
            const ps = Mpris.players.values
            return ps.find(p => p.isPlaying) || ps[0] || null
        }
        readonly property string nowPlaying: {
            const p = foreground.player
            if (!p) return ""
            const t = p.trackTitle || ""
            const a = p.trackArtist || ""
            return a !== "" && t !== "" ? t + " - " + a : (t || a)
        }
        Text {
            visible: foreground.nowPlaying !== ""
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 + 300 * root.ui - height / 2
            width: parent.width * 0.15
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight
            text: foreground.nowPlaying
            font.family: root.font
            font.pixelSize: 15 * root.ui
            color: root.cDim
        }
        Row {
            visible: foreground.player !== null
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height / 2 + 345 * root.ui - height / 2
            spacing: 50 * root.ui
            Repeater {
                model: [
                    { glyph: "󰒮", act: "prev" },
                    { glyph: foreground.player && foreground.player.isPlaying ? "󰏤" : "󰐊", act: "toggle" },
                    { glyph: "󰒭", act: "next" }
                ]
                delegate: Text {
                    required property var modelData
                    text: modelData.glyph
                    font.family: root.font
                    font.pixelSize: 18 * root.ui
                    color: root.cText
                    opacity: ctl.containsMouse ? 1.0 : 0.7
                    Behavior on opacity { NumberAnimation { duration: 120 } }
                    MouseArea {
                        id: ctl
                        anchors.fill: parent
                        anchors.margins: -10 * root.ui
                        hoverEnabled: true
                        cursorShape: Qt.BlankCursor
                        onClicked: {
                            const p = foreground.player
                            if (!p) return
                            if (modelData.act === "prev" && p.canGoPrevious) p.previous()
                            else if (modelData.act === "next" && p.canGoNext) p.next()
                            else if (modelData.act === "toggle" && p.canTogglePlaying) p.togglePlaying()
                            passwordField.forceActiveFocus()
                        }
                    }
                }
            }
        }

        // ---- the input itself: invisible, over the field ------------------------
        TextInput {
            id: passwordField
            anchors.fill: field
            color: "transparent"
            cursorVisible: false
            cursorDelegate: Item {}
            echoMode: TextInput.Password
            focus: true
            clip: true
            // Any key (Shift, arrows, …) shows the field, then the input does
            // its own thing with it.
            Keys.onPressed: event => {
                root.wake()
                if (event.key === Qt.Key_Escape) { passwordField.text = ""; event.accepted = true; return }
                event.accepted = false
            }
            onTextChanged: {
                root.context.currentText = text
                if (text !== "") root.failed = false
            }
            onAccepted: {
                if (text === "") return
                root.failed = false
                root.checking = true
                checkingTimeout.restart()
                root.context.tryUnlock()
            }
        }
    }
}
