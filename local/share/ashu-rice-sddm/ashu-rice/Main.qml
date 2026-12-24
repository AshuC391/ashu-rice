import QtQuick
import QtQuick.Effects

// SDDM login screen in the same look as the lock screen
// (~/.config/lockscreen/LockSurface.qml), which since 2026-12-13 follows
// 43PR's lock (github.com/43PR/dotfiles, MIT): the blurred wallpaper, a
// 24-hour clock and the date at the top, an outlined pill password field in
// the middle, the user name under it. The field and the name stay hidden
// until a key is pressed or the pointer moves, and hide again after 5 s idle.
//
// The login itself is unchanged from the previous theme: Enter calls
// sddm.login(user, password, session) — `sddm`, not `sdm` (a typo there once
// locked the user out) — and onLoginFailed turns the outline red. The session
// picker (bottom left) and the power buttons (bottom right) are kept.
Rectangle {
    id: root
    width: 1920; height: 1080
    color: "black"

    readonly property real ui: height / 1080
    readonly property string fontFamily: config.font || "JetBrainsMono Nerd Font"
    readonly property color cText:    "#ffffff"
    readonly property color cDim:     "#c2c2c2"
    readonly property color cOutline: Qt.rgba(1, 1, 1, 0.85)
    readonly property color cFail:    "#e0796f"

    property string user: userModel.lastUser || ""
    property int session: sessionModel.lastIndex
    property bool failed: false
    property bool checking: false

    // hide until a key / pointer move, like the lock screen
    property bool awake: false
    readonly property bool uiShown: awake || password.text !== "" || failed || checking
    property real uiP: uiShown ? 1 : 0
    Behavior on uiP { NumberAnimation { duration: 300; easing.type: Easing.Linear } }
    function wake() { root.awake = true; idleTimer.restart() }
    Timer {
        id: idleTimer
        interval: 5000
        onTriggered: { if (password.text !== "" || root.checking) restart(); else root.awake = false }
    }

    // display only: stop the outline pulsing if SDDM never answers
    Timer { id: checkingTimeout; interval: 10000; onTriggered: root.checking = false }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.checking = false
            root.failed = true
            password.text = ""
            shake.restart()
            root.wake()
            password.forceActiveFocus()
        }
    }

    // ---- wallpaper, blurred ----------------------------------------------
    Image {
        id: bg
        anchors.fill: parent
        source: config.background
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
        blur: 0.85
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: root.uiP * 0.25 }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        property point last: Qt.point(-1, -1)
        onPositionChanged: mouse => {
            if (last.x >= 0 && (Math.abs(mouse.x - last.x) + Math.abs(mouse.y - last.y)) > 2) root.wake()
            last = Qt.point(mouse.x, mouse.y)
        }
        onClicked: { root.wake(); password.forceActiveFocus() }
    }

    // ---- clock -----------------------------------------------------------
    property date now: new Date()
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    Text {
        id: timeLbl
        anchors.horizontalCenter: parent.horizontalCenter
        y: 130 * root.ui
        text: Qt.formatTime(root.now, "HH:mm")
        font.family: root.fontFamily
        font.pixelSize: 70 * root.ui
        color: root.cText
    }
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(250 * root.ui, timeLbl.y + timeLbl.height + 10 * root.ui)
        text: Qt.formatDate(root.now, "dddd, MMMM dd, yyyy")
        font.family: root.fontFamily
        font.pixelSize: 18 * root.ui
        color: root.cDim
    }

    // ---- the password field: an outlined pill ----------------------------
    Rectangle {
        id: field
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 - height / 2
        width: parent.width * 0.20
        height: parent.height * 0.05
        radius: 25 * root.ui
        color: "transparent"
        border.width: Math.max(1, Math.round(3 * root.ui))
        property real pulse: 1.0
        border.color: root.failed ? root.cFail
                                  : Qt.rgba(root.cOutline.r, root.cOutline.g, root.cOutline.b, root.cOutline.a * pulse)
        opacity: root.uiP
        SequentialAnimation on pulse {
            running: root.checking
            loops: Animation.Infinite
            NumberAnimation { to: 0.35; duration: 380; easing.type: Easing.InOutQuad }
            NumberAnimation { to: 1.0; duration: 380; easing.type: Easing.InOutQuad }
        }

        SequentialAnimation {
            id: shake
            NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: -12; duration: 50 }
            NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 12; duration: 50 }
            NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: -6; duration: 50 }
            NumberAnimation { target: field; property: "anchors.horizontalCenterOffset"; to: 0; duration: 50 }
        }

        readonly property real dotPx: height * 0.20
        readonly property real dotGap: dotPx * 0.30
        readonly property int maxDots: Math.max(1, Math.floor((width - 2 * radius) / Math.max(1, dotPx + dotGap)))
        readonly property int dotCount: Math.min(password.text.length, maxDots)

        Row {
            anchors.centerIn: parent
            spacing: field.dotGap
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
            visible: root.failed && password.text === ""
            text: "Wrong password"
            font.family: root.fontFamily
            font.pixelSize: 14 * root.ui
            color: root.cFail
        }

        // The real field: invisible, on top, so it keeps focus and clicks.
        TextInput {
            id: password
            anchors.fill: parent
            echoMode: TextInput.Password
            color: "transparent"
            selectionColor: "transparent"
            selectedTextColor: "transparent"
            cursorDelegate: Item {}
            focus: true
            clip: true
            Keys.onPressed: event => {
                root.wake()
                if (event.key === Qt.Key_Escape) { password.text = ""; event.accepted = true; return }
                event.accepted = false
            }
            onTextEdited: root.failed = false
            onAccepted: {
                if (password.text === "") return
                root.failed = false
                root.checking = true
                checkingTimeout.restart()
                sddm.login(root.user, password.text, root.session)
            }
        }
    }

    // who is logging in, under the field
    Text {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height / 2 + 70 * root.ui - height / 2
        text: root.user
        font.family: root.fontFamily
        font.pixelSize: 14 * root.ui
        color: root.cDim
        opacity: 0.8 * root.uiP
    }

    // ---- power buttons, bottom right --------------------------------------
    Row {
        anchors.bottom: parent.bottom; anchors.right: parent.right
        anchors.bottomMargin: 24 * root.ui; anchors.rightMargin: 40 * root.ui
        spacing: 26 * root.ui
        Repeater {
            model: [
                { glyph: "\u{F04B2}", label: "Suspend",  ok: sddm.canSuspend,  act: function() { sddm.suspend() } },
                { glyph: "\u{F0709}", label: "Restart",  ok: sddm.canReboot,   act: function() { sddm.reboot() } },
                { glyph: "\u{F0425}", label: "Shut down", ok: sddm.canPowerOff, act: function() { sddm.powerOff() } }
            ]
            delegate: Text {
                visible: modelData.ok
                text: modelData.glyph
                color: root.cText
                opacity: mouse.containsMouse ? 1 : 0.6
                Behavior on opacity { NumberAnimation { duration: 120 } }
                font.family: root.fontFamily; font.pixelSize: 20 * root.ui
                MouseArea { id: mouse; anchors.fill: parent; anchors.margins: -8 * root.ui; hoverEnabled: true; onClicked: modelData.act() }
            }
        }
    }

    // ---- session picker, bottom left: what Enter will start; click to cycle ----
    property var sessionNames: []
    Repeater {
        model: sessionModel
        delegate: Item {
            Component.onCompleted: {
                var n = root.sessionNames.slice(); n[index] = model.name; root.sessionNames = n
            }
        }
    }
    Text {
        anchors.bottom: parent.bottom; anchors.left: parent.left
        anchors.bottomMargin: 24 * root.ui; anchors.leftMargin: 40 * root.ui
        color: root.cDim
        opacity: sessionMouse.containsMouse ? 1 : 0.7
        Behavior on opacity { NumberAnimation { duration: 120 } }
        font.family: root.fontFamily; font.pixelSize: 15 * root.ui
        text: "\u{F0379}  " + (root.sessionNames[root.session] || "session")
        MouseArea {
            id: sessionMouse; anchors.fill: parent; anchors.margins: -8 * root.ui; hoverEnabled: true
            onClicked: {
                if (root.sessionNames.length > 0)
                    root.session = (root.session + 1) % root.sessionNames.length
                password.forceActiveFocus()
            }
        }
    }

    // No last user (first boot, or SDDM's test mode): take the first account.
    Repeater {
        model: userModel
        delegate: Item {
            Component.onCompleted: if (index === 0 && root.user === "") root.user = model.name
        }
    }

    Component.onCompleted: {
        console.log("ashu-rice-sddm: loaded, sddm.login is " + typeof sddm.login)
        password.forceActiveFocus()
    }
}
