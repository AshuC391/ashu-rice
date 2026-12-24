// EvePanel.qml — EVE in the bar's centre island, dropped down to ~45% of the
// screen ([ashu] 2026-12-04).
//
// SUPER+SPACE (ipc `jarvis resume`) opens the conversation last used,
// SUPER+SHIFT+SPACE (ipc `jarvis fresh`) a new one. The island grows down as
// one shape (Bar.qml sizes it from JarvisState.panelAmount/panelHeight, and
// turns its ground to frosted glass); this window draws the conversation over
// the grown part, the way every tenant does (Notes.qml has the pattern: a
// full-screen OnDemand catcher, a click outside closes it).
//
// Keys, in the input:
//   Enter        starts the conversation (Claude or Codex is started only now,
//                with or without text) and sends what was typed
//   Down / Up    the conversation list ("New conversation" first); Enter
//                switches to one (it starts on the next Enter), Esc closes it
//   PgUp / PgDn  scroll the conversation
//   Left / Right with a question from EVE on screen: No / Yes; Enter answers
//   Esc          closes the panel (a reply still coming drops from the bar's
//                orb when it lands, as before)

pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Wayland

Scope {
    id: scope

    // One message (the look the list's delegate had). body/web are plain
    // properties, so the reply in progress only changes text, never rebuilds.
    component EveMsg: Item {
        id: msg
        property string role: "status"
        property string body: ""
        property string web: ""
        property color hi: Theme.accent
        signal typed(string text)
        signal webAsked(string web)
        height: role === "user" ? bubble.height : bodyText.height + (webLink.visible ? webLink.height + 6 : 0)

        // What was asked: a bubble on the right.
        Rectangle {
            id: bubble
            visible: msg.role === "user"
            anchors.right: parent.right
            width: Math.min(msg.width * 0.78, userText.implicitWidth + 28)
            height: userText.implicitHeight + 18
            radius: 18
            color: Theme.alpha(msg.hi, 0.20)
            border.width: 1; border.color: Theme.alpha(msg.hi, 0.35)
            Text {
                id: userText
                x: 14; y: 9
                width: Math.min(msg.width * 0.78 - 28, implicitWidth)
                text: msg.body
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                font.family: Theme.font; font.pixelSize: Theme.fsRow
                color: Theme.text
            }
        }
        // What came back: Markdown, selectable.
        TextEdit {
            id: bodyText
            visible: msg.role !== "user"
            width: msg.width
            readOnly: true
            selectByMouse: true
            wrapMode: TextEdit.Wrap
            textFormat: msg.role === "assistant" ? TextEdit.MarkdownText : TextEdit.PlainText
            text: msg.role === "user" ? "" : msg.body
            font.family: Theme.font
            font.pixelSize: Theme.fsRow + 1
            font.italic: msg.role === "status"
            color: msg.role === "error" ? Theme.danger
                 : msg.role === "status" ? Theme.dim : Theme.text
            selectionColor: Theme.alpha(msg.hi, 0.45)
            // Selected and copied here; any other key goes back to
            // the input, so typing never lands nowhere.
            Keys.onPressed: event => {
                if (event.modifiers & Qt.ControlModifier) return
                msg.typed(event.text)
                event.accepted = true
            }
        }
        // A sealed reply's "continue on the web" request, as a
        // new conversation with it in the input (nothing is sent).
        Text {
            id: webLink
            visible: msg.role === "assistant" && msg.web !== ""
            anchors.top: bodyText.bottom; anchors.topMargin: 6
            text: "󰖟  Continue on the web"
            font.family: Theme.font; font.pixelSize: Theme.fsSub
            color: msg.hi
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    msg.webAsked(msg.web)
                }
            }
        }
    }

    PanelWindow {
        id: win
        visible: JarvisState.panel || JarvisState.panelAmount > 0.01
        color: "transparent"
        anchors { top: true; left: true; right: true; bottom: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "quickshell-eve"
        WlrLayershell.keyboardFocus: JarvisState.panel ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        mask: Region { item: JarvisState.panel ? everywhere : nothing }
        Item { id: everywhere; anchors.fill: parent }
        Item { id: nothing; width: 0; height: 0 }

        LeaveCatcher {
            island: JarvisState.island; open: JarvisState.panel
            keep: (input.activeFocus && input.text !== "") || JarvisState.busy || win.ask !== null
                  || win.listOpen || JarvisState.attachments.length > 0
            onLeave: JarvisState.closePanel(); onClicked: JarvisState.closePanel()
        }

        readonly property real pad: 18
        // The palette's accent can be dark (#384D6B here); lifted so it reads
        // on the glass.
        readonly property color hi: Qt.lighter(Theme.accent, Theme.accent.hslLightness < 0.5 ? 2.2 : 1.0)
        property bool listOpen: false
        property int listSel: 0
        // A question from EVE (read, write, an action): answered here. A
        // password ask closes the panel instead (JarvisState) — that box is
        // the island's.
        readonly property var ask: JarvisState.card && JarvisState.card.kind === "approve" && !JarvisState.card.privileged
                                   ? JarvisState.card : null
        // What is on its way for the conversation shown: the reply as it
        // streams, else the status words; an error for its few seconds.
        readonly property bool mine: JarvisState.runSid === JarvisState.sessionId
        readonly property var pending: {
            if (mine && JarvisState.busy)
                return JarvisState.live !== "" ? { role: "assistant", text: JarvisState.live, streaming: true }
                                               : { role: "status", text: JarvisState.status }
            const c = JarvisState.current
            if (mine && c && c.kind === "error") return { role: "error", text: c.msg || "Something went wrong" }
            return null
        }
        // [ashu] Finished messages, appended to rather than rebuilt (see the
        // conversation below). Only a history that is not an extension of
        // what is shown (another conversation) clears it.
        ListModel { id: msgModel }
        function syncHistory() {
            const h = JarvisState.history || []
            let same = 0
            while (same < msgModel.count && same < h.length
                   && msgModel.get(same).mrole === (h[same].role || "")
                   && msgModel.get(same).mtext === String(h[same].text || "")) same++
            while (msgModel.count > same) msgModel.remove(msgModel.count - 1)
            for (let i = same; i < h.length; i++)
                msgModel.append({ mrole: h[i].role || "", mtext: String(h[i].text || ""), mweb: h[i].web || "" })
        }
        Connections { target: JarvisState; function onHistoryChanged() { win.syncHistory() } }
        Component.onCompleted: syncHistory()
        readonly property bool landed: pending !== null && pending.role === "assistant"
                                       && msgModel.count > 0
                                       && msgModel.get(msgModel.count - 1).mtext === pending.text
        readonly property bool empty: msgModel.count === 0 && pending === null

        function ago(t) {
            const s = Math.max(0, Date.now() / 1000 - (t || 0))
            if (s < 60) return "now"
            if (s < 3600) return Math.floor(s / 60) + "m"
            if (s < 86400) return Math.floor(s / 3600) + "h"
            return Math.floor(s / 86400) + "d"
        }
        function openList() {
            const i = JarvisState.sessions.findIndex(x => x.id === JarvisState.sessionId)
            listSel = i < 0 ? 0 : i + 1
            listOpen = true
        }
        function pick(i) {
            listOpen = false
            JarvisState.switchSession(i === 0 ? null : JarvisState.sessions[i - 1])
            view.stick = true
            input.forceActiveFocus()
        }
        function answer() {
            if (!ask) return
            if (JarvisState.approvePick === 0) JarvisState.deny()
            else JarvisState.allow()
        }

        Connections {
            target: JarvisState
            function onPanelChanged() {
                if (!JarvisState.panel) return
                win.listOpen = false
                input.text = ""
                view.stick = true
                focusTimer.tries = 0
                focusTimer.start()
            }
        }
        Timer {
            id: focusTimer
            property int tries: 0
            interval: 40; repeat: true
            onTriggered: {
                input.forceActiveFocus()
                if (input.activeFocus || ++tries > 12) stop()
            }
        }

        // The glass: one soft sheen over the WHOLE island, clock row included,
        // fading top to bottom. Starting it under the row left a hard edge
        // there (the row is over the wallpaper, the panel over windows, so
        // the two halves of the glass never match on their own).
        Rectangle {
            readonly property var isl: JarvisState.island
            x: isl ? isl.x : 0
            y: isl ? isl.y : 0
            width: isl ? isl.width : 0
            height: isl ? isl.height : 0
            radius: isl ? isl.radius : 0
            // [ashu] the island's own corners: square on top where the notch
            // bar meets the screen edge, not rounded away from it
            topLeftRadius: isl ? isl.topLeftRadius : 0
            topRightRadius: isl ? isl.topRightRadius : 0
            bottomLeftRadius: isl ? isl.bottomLeftRadius : 0
            bottomRightRadius: isl ? isl.bottomRightRadius : 0
            opacity: Math.min(1, JarvisState.panelAmount * 1.4)
            gradient: Gradient {
                GradientStop { position: 0.0;  color: Qt.rgba(1, 1, 1, 0.06) }
                GradientStop { position: 0.18; color: Qt.rgba(1, 1, 1, 0.035) }
                GradientStop { position: 0.6;  color: Qt.rgba(1, 1, 1, 0.012) }
                GradientStop { position: 1.0;  color: Qt.rgba(1, 1, 1, 0.0) }
            }
        }

        Item {
            id: area
            readonly property var isl: JarvisState.island
            x: isl ? isl.areaX : 0
            y: isl ? isl.areaY : 0
            width: isl ? isl.areaW : 0
            height: isl ? isl.areaH : 0
            clip: true
            // The content arrives once the island has room for it, and goes
            // first on the way back up.
            opacity: Math.max(0, (JarvisState.panelAmount - 0.45) / 0.55)

            MouseArea { anchors.fill: parent; onPressed: input.forceActiveFocus() }

            // [ashu] 2026-12-05: everything is laid out at the OPEN size and
            // never resized while the island grows or shrinks; `area` (clip)
            // only reveals more or less of it. Sizing it from the island
            // made every message re-wrap on every frame of the 520 ms
            // animation: the text slid about and the frames came late.
            // fullW/fullH are the area's size the last time it was fully
            // open (the first open starts from JarvisState's numbers).
            property real fullW: JarvisState.panelWidth
            property real fullH: JarvisState.panelHeight
            function latch() {
                if (JarvisState.panelAmount < 0.999 || width < 1) return
                fullW = width; fullH = height
            }
            onWidthChanged: latch()
            onHeightChanged: latch()
            Connections { target: JarvisState; function onPanelAmountChanged() { area.latch() } }

            Item {
                id: stage
                x: Math.round((area.width - width) / 2)
                width: area.fullW
                height: area.fullH


                // ── the head ─────────────────────────────────────────────────
                Item {
                    id: head
                    x: win.pad; y: -1
                    width: parent.width - win.pad * 2
                    height: 30
                    // EVE's face (JarvisOrb.qml): blinks, glances, and changes
                    // with her mood — thinking while she works, wide-eyed on a
                    // question, a hop when a reply lands.
                    JarvisOrb {
                        id: headOrb
                        anchors.verticalCenter: parent.verticalCenter
                        headSize: 24
                        mood: JarvisState.mood
                    }
                    Text {
                        id: eveName
                        anchors.left: headOrb.right; anchors.leftMargin: 9
                        anchors.verticalCenter: parent.verticalCenter
                        text: "EVE"
                        font.family: Theme.font; font.pixelSize: Theme.fsRow; font.bold: true
                        font.letterSpacing: 1.5
                        color: win.hi
                    }
                    Text {
                        anchors.left: eveName.right; anchors.leftMargin: 10
                        anchors.right: modelChip.left; anchors.rightMargin: 10
                        anchors.verticalCenter: parent.verticalCenter
                        text: JarvisState.sessionTitle !== "" ? JarvisState.sessionTitle : "New conversation"
                        elide: Text.ElideRight
                        font.family: Theme.font; font.pixelSize: Theme.fsRow
                        color: Theme.alpha(Theme.text, 0.8)
                    }
                    Rectangle {
                        id: modelChip
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        height: 22; radius: 11
                        width: chipText.implicitWidth + 18
                        color: Theme.alpha(Theme.text, 0.08)
                        border.width: 1; border.color: Theme.alpha(Theme.text, 0.12)
                        Text {
                            id: chipText
                            anchors.centerIn: parent
                            text: JarvisState.modelLabel(JarvisState.model)
                            font.family: Theme.font; font.pixelSize: Theme.fsSub
                            color: Theme.alpha(Theme.text, 0.75)
                        }
                    }
                }
                Rectangle {
                    id: headLine
                    x: win.pad; y: head.y + head.height + 4
                    width: parent.width - win.pad * 2; height: 1
                    color: Theme.hairline
                }

                // ── the conversation ─────────────────────────────────────────
                // [ashu] 2026-12-05: a Flickable + Column, not a ListView. The
                // list used to take `history.concat(pending)` as its model: a NEW
                // array on every streamed word (and every status change), so the
                // ListView threw away and rebuilt every message, Markdown and all,
                // many times a second (the stutter while EVE answers or you type
                // during it). Now the finished messages live in msgModel, synced
                // by appending (unchanged ones are never rebuilt), and the reply
                // in progress is ONE item of its own whose text alone changes. A
                // Column also knows its exact height, where the ListView estimated
                // the height of messages it had not built (scroll jumps).
                Flickable {
                    id: view
                    x: win.pad
                    y: headLine.y + 12
                    width: parent.width - win.pad * 2
                    height: Math.max(0, askBox.y - y - 10)
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    contentWidth: width
                    contentHeight: convo.height
                    // Follows the end while it is at the end; scrolled up, it
                    // stays where it was put.
                    property bool stick: true
                    function positionViewAtEnd() { contentY = Math.max(0, contentHeight - height) }
                    onMovementEnded: stick = atYEnd
                    onContentHeightChanged: if (stick) positionViewAtEnd()
                    onHeightChanged: if (stick) positionViewAtEnd()

                    Column {
                        id: convo
                        width: view.width
                        spacing: 14
                        Repeater {
                            model: msgModel
                            delegate: EveMsg {
                                required property string mrole
                                required property string mtext
                                required property string mweb
                                role: mrole; body: mtext; web: mweb
                                width: convo.width; hi: win.hi
                                onTyped: (t) => win.typeIn(t)
                                onWebAsked: (w) => win.continueOnWeb(w)
                            }
                        }
                        // The reply on its way (or the status words, or an error).
                        // Hidden the moment the same text has landed in history,
                        // so it is never shown twice for a frame.
                        EveMsg {
                            visible: win.pending !== null && !win.landed
                            role: win.pending ? win.pending.role : "status"
                            body: win.pending ? win.pending.text : ""
                            width: convo.width; hi: win.hi
                            onTyped: (t) => win.typeIn(t)
                        }
                    }
                }

                // Nothing yet: her face, big, and what to do.
                JarvisOrb {
                    id: bigOrb
                    visible: win.empty
                    anchors.horizontalCenter: view.horizontalCenter
                    anchors.bottom: emptyText.top; anchors.bottomMargin: 16
                    headSize: 64
                    mood: JarvisState.mood
                }
                Text {
                    id: emptyText
                    anchors.horizontalCenter: view.horizontalCenter
                    anchors.verticalCenter: view.verticalCenter
                    anchors.verticalCenterOffset: 36
                    visible: win.empty
                    horizontalAlignment: Text.AlignHCenter
                    text: JarvisState.started ? "Ask away."
                        : "Nothing has started yet.\nType a message and press Enter, or just Enter."
                    font.family: Theme.font; font.pixelSize: Theme.fsRow
                    color: Theme.dim
                    lineHeight: 1.3
                }

                // ── a question from EVE ──────────────────────────────────────
                Rectangle {
                    id: askBox
                    x: win.pad
                    width: parent.width - win.pad * 2
                    height: win.ask ? askCol.implicitHeight + 20 : 0
                    y: inputBox.y - height - (win.ask ? 10 : 0)
                    visible: win.ask !== null
                    radius: 18
                    color: Theme.alpha(Theme.text, 0.06)
                    border.width: 1; border.color: Theme.alpha(win.hi, 0.5)
                    Column {
                        id: askCol
                        x: 14; y: 10
                        width: parent.width - 28
                        spacing: 6
                        Text {
                            width: parent.width
                            text: win.ask ? win.ask.msg + (win.ask.more > 0 ? "   (+" + win.ask.more + " more)" : "") : ""
                            wrapMode: Text.Wrap
                            font.family: Theme.font; font.pixelSize: Theme.fsRow
                            color: Theme.text
                        }
                        Text {
                            width: parent.width
                            visible: !!(win.ask && win.ask.command)
                            text: win.ask ? String(win.ask.command || "") : ""
                            wrapMode: Text.WrapAnywhere
                            maximumLineCount: 4; elide: Text.ElideRight
                            font.family: "monospace"; font.pixelSize: Theme.fsSub + 1
                            color: Theme.alpha(Theme.text, 0.75)
                        }
                        Row {
                            spacing: 8
                            Repeater {
                                model: win.ask ? (win.ask.always ? ["No", win.ask.yes || "Yes", "Yes, all of " + win.ask.always]
                                                                 : ["No", win.ask.yes || "Yes"]) : []
                                delegate: Rectangle {
                                    id: btn
                                    required property string modelData
                                    required property int index
                                    readonly property bool on: JarvisState.approvePick === index
                                    height: 28; radius: 9
                                    width: btnText.implicitWidth + 24
                                    color: on ? Theme.alpha(win.hi, 0.40) : Theme.alpha(Theme.text, 0.07)
                                    border.width: 1; border.color: on ? win.hi : Theme.alpha(Theme.text, 0.15)
                                    Text {
                                        id: btnText
                                        anchors.centerIn: parent
                                        text: btn.modelData
                                        font.family: Theme.font; font.pixelSize: Theme.fsSub + 1
                                        color: Theme.text
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (btn.index === 0) JarvisState.deny()
                                            else if (btn.index === 2) JarvisState.allowFolder()
                                            else JarvisState.allow()
                                            input.forceActiveFocus()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ── the input ────────────────────────────────────────────────
                Rectangle {
                    id: inputBox
                    x: win.pad
                    width: parent.width - win.pad * 2
                    height: 44
                    y: parent.height - height - 16
                    radius: 22
                    color: Theme.alpha(Theme.text, input.activeFocus ? 0.09 : 0.06)
                    border.width: 1
                    border.color: Theme.alpha(Theme.text, input.activeFocus ? 0.22 : 0.12)
                    Behavior on border.color { ColorAnimation { duration: Theme.motion } }

                    TextInput {
                        id: input
                        x: 16
                        width: hint.x - x - 12
                        anchors.verticalCenter: parent.verticalCenter
                        clip: true
                        font.family: Theme.font; font.pixelSize: Theme.fsInput
                        color: Theme.text
                        selectionColor: Theme.alpha(win.hi, 0.45)
                        selectByMouse: true
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: input.text === ""
                            text: JarvisState.started ? "Message EVE…" : "Message EVE… (Enter starts the conversation)"
                            font: input.font
                            color: Theme.dimmer
                        }
                        Keys.onReturnPressed: event => win.enter(event)
                        Keys.onEnterPressed: event => win.enter(event)
                        Keys.onEscapePressed: {
                            if (win.listOpen) win.listOpen = false
                            else if (win.ask) JarvisState.deny()
                            else JarvisState.closePanel()
                        }
                        Keys.onDownPressed: {
                            if (!win.listOpen) win.openList()
                            else win.listSel = Math.min(JarvisState.sessions.length, win.listSel + 1)
                        }
                        Keys.onUpPressed: {
                            if (!win.listOpen) return
                            if (win.listSel === 0) win.listOpen = false
                            else win.listSel -= 1
                        }
                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_PageUp || event.key === Qt.Key_PageDown) {
                                const d = (event.key === Qt.Key_PageUp ? -1 : 1) * view.height * 0.8
                                view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, view.contentY + d))
                                view.stick = view.atYEnd
                                event.accepted = true
                            } else if (win.ask && input.text === "" && (event.key === Qt.Key_Left || event.key === Qt.Key_Right)) {
                                const n = win.ask.always ? 3 : 2
                                JarvisState.approvePick = (JarvisState.approvePick + (event.key === Qt.Key_Right ? 1 : n - 1)) % n
                                event.accepted = true
                            }
                        }
                    }
                    Text {
                        id: hint
                        anchors.right: parent.right; anchors.rightMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: "↓ chats   ↵"
                        font.family: Theme.font; font.pixelSize: Theme.fsHint
                        color: Theme.dimmer
                    }
                }

                // ── the conversation list (Down) ─────────────────────────────
                Rectangle {
                    id: list
                    x: win.pad
                    y: headLine.y + 8
                    width: parent.width - win.pad * 2
                    height: Math.max(0, inputBox.y - y - 10)
                    radius: 18
                    color: Theme.alpha(Theme.bg, 0.72)
                    border.width: 1; border.color: Theme.alpha(Theme.text, 0.12)
                    opacity: win.listOpen ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: Theme.motion; easing.type: Easing.OutCubic } }
                    MouseArea { anchors.fill: parent }   // the conversation under it takes no clicks

                    ListView {
                        id: listView
                        anchors.fill: parent
                        anchors.margins: 8
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: JarvisState.sessions.length + 1
                        currentIndex: win.listSel
                        highlightMoveDuration: Theme.motion
                        onCurrentIndexChanged: positionViewAtIndex(currentIndex, ListView.Contain)
                        highlight: Rectangle { radius: Theme.rowRadius; color: Theme.rowSel }
                        delegate: Item {
                            id: row
                            required property int index
                            readonly property var s: index > 0 ? JarvisState.sessions[index - 1] : null
                            readonly property bool here: s ? s.id === JarvisState.sessionId : false
                            width: listView.width
                            height: 40
                            Text {
                                id: rowIcon
                                x: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.index === 0 ? "󰐕" : row.here ? "󰭻" : "󰍩"
                                font.family: Theme.font; font.pixelSize: Theme.fsRow
                                color: row.here ? win.hi : Theme.dim
                            }
                            Text {
                                anchors.left: rowIcon.right; anchors.leftMargin: 12
                                anchors.right: rowMeta.left; anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.index === 0 ? "New conversation"
                                    : (row.s.title || "New conversation")
                                elide: Text.ElideRight
                                font.family: Theme.font; font.pixelSize: Theme.fsRow
                                color: row.index === win.listSel || row.here ? Theme.text : Theme.alpha(Theme.text, 0.75)
                            }
                            Text {
                                id: rowMeta
                                anchors.right: parent.right; anchors.rightMargin: 12
                                anchors.verticalCenter: parent.verticalCenter
                                text: row.s ? (row.s.model ? JarvisState.modelLabel(row.s.model) + " · " : "") + win.ago(row.s.updated) : ""
                                font.family: Theme.font; font.pixelSize: Theme.fsSub
                                color: Theme.dimmer
                            }
                            MouseArea {
                                anchors.fill: parent
                                onClicked: win.pick(row.index)
                            }
                        }
                    }
                }
            }
        }

        function typeIn(t) {
            input.forceActiveFocus()
            if (t !== "") input.insert(input.cursorPosition, t)
        }
        function continueOnWeb(w) {
            JarvisState.openPanel(true)
            input.text = w
            input.forceActiveFocus()
        }
        function enter(event) {
            event.accepted = true
            if (listOpen) { pick(listSel); return }
            if (ask && input.text === "") { answer(); return }
            const t = input.text
            input.text = ""
            view.stick = true
            JarvisState.panelEnter(t)
        }
    }
}
