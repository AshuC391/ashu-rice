import QtQuick

// [ashu] 2026-12-14: the full-screen catcher behind a centre window
// (calendar, music, notifications, reminders, to-do, notes, EVE). A click
// outside closes it, as before. The pointer outside the island (and off the
// bar strip) for 350 ms also closes it — unless `keep` says the window is in
// use: text typed in its box, or work going on. Armed once the pointer has
// been on the island, so one opened from the keyboard stays put until then.
MouseArea {
    id: lc
    anchors.fill: parent
    hoverEnabled: true
    property Item island: null
    property bool open: false
    property bool keep: false
    signal leave()
    property bool _armed: false
    onOpenChanged: { _armed = false; t.stop() }
    onKeepChanged: if (keep) t.stop()
    function at(x, y) {
        if (!open) return
        const i = island, m = 6
        const inside = i !== null && x >= i.x - m && x < i.x + i.width + m
                       && y >= i.y - m && y < i.y + i.height + m
        const onBar = y < 44 && (i === null || i.y < 10)
        if (inside || onBar) { t.stop(); if (inside) _armed = true }
        else if (_armed && !keep) t.restart()
    }
    onPositionChanged: mouse => at(mouse.x, mouse.y)
    onEntered: at(mouseX, mouseY)
    onExited: t.stop()   // onto the window's own items, which sit on the island
    Timer { id: t; interval: 350; onTriggered: if (lc.open && !lc.keep) lc.leave() }
}
