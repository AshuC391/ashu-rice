import QtQuick
import QtQuick.Layouts

// A bar dropdown's card: the round header icon, title, one line under it, an
// optional big value or switch on the right, then whatever the panel puts in.
// Bar.qml owns the PanelWindow (catcher, layer, keyboard focus) and places
// this with root.panelX/panelY, by x/y and never anchors (see batPanel there).
Rectangle {
    id: p

    required property var bar            // Bar.qml's root: state and commands
    property string title: ""
    property string sub: ""
    property string glyph: ""
    property string value: ""            // big, at the right of the header
    property bool hasSwitch: false
    property bool checked: false
    property bool switchBusy: false
    property bool glyphButton: false     // the header icon opens something
    property alias headerRight: right.data
    default property alias content: body.data
    signal toggled(bool on)
    signal glyphClicked()

    width: Pk.width
    // Never past the screen: the rest scrolls. 56 is the bar's zone and a gap.
    readonly property real want: col.implicitHeight + 2 * Pk.pad
    readonly property real room: parent && parent.height > 200 ? parent.height - 56 : 700
    height: Math.min(want, room)
    radius: Pk.radius
    // [ashu] 2026-12-13 notch: the bar draws this card's ground as the right
    // island grown down (Bar.qml dropBody), so the card itself is only its
    // contents, fading and scaling in as the body grows out (the video's
    // notch: contents start as a small copy inside the notch).
    readonly property bool notched: bar && bar.notch
    color: notched ? "transparent" : Pk.bg
    border.width: notched ? 0 : 1.5
    opacity: notched ? Math.max(0, Math.min(1, (bar.dropAmt - 0.3) / 0.7)) : 1
    scale: notched ? 0.9 + 0.1 * bar.dropAmt : 1
    transformOrigin: Item.TopRight
    // the pointer on the card keeps it open (Bar.qml closes a dropdown the
    // pointer has left, bar and card both)
    HoverHandler { onHoveredChanged: if (p.bar) p.bar.cardHover = hovered }
    border.color: Theme.line

    MouseArea { anchors.fill: parent }   // swallow: the catcher below closes

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: Pk.pad
        contentHeight: col.implicitHeight
        // Only while it has to: a clip is a render target (map, traps).
        clip: contentHeight > height + 0.5
        interactive: p.want > p.room + 0.5
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: col
            width: flick.width
            spacing: 0                   // everything in here brings its own gap (PkReveal)

            RowLayout {
                Layout.fillWidth: true
                Layout.bottomMargin: 2
                spacing: 11
                Rectangle {
                    implicitWidth: 38; implicitHeight: 38; radius: 19
                    color: orbHover.hovered && p.glyphButton ? Pk.dim : Pk.text
                    Behavior on color { ColorAnimation { duration: Pk.motionHover } }
                    PkText {
                        anchors.centerIn: parent
                        text: p.glyph; color: Pk.bg; font.pixelSize: 18
                    }
                    HoverHandler { id: orbHover; enabled: p.glyphButton; cursorShape: Qt.PointingHandCursor }
                    TapHandler { enabled: p.glyphButton; onTapped: p.glyphClicked() }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    PkText {
                        Layout.fillWidth: true
                        text: p.title; font.pixelSize: Pk.fsTitle; font.weight: Font.Bold
                    }
                    PkText {
                        Layout.fillWidth: true
                        visible: text !== ""
                        text: p.sub; color: Pk.dim; font.pixelSize: Pk.fsSmall
                    }
                }
                RowLayout { id: right; Layout.fillWidth: false; spacing: 8 }
                PkText {
                    visible: p.value !== ""
                    text: p.value; font.pixelSize: 27; font.weight: Font.Bold
                    font.letterSpacing: -1
                }
                PkSwitch {
                    visible: p.hasSwitch
                    checked: p.checked
                    opacity: p.switchBusy ? 0.6 : 1
                    onToggled: (v) => p.toggled(v)
                }
            }

            ColumnLayout { id: body; Layout.fillWidth: true; spacing: 0 }
        }
    }
}
