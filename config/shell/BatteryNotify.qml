import QtQuick
import Quickshell
import Quickshell.Services.UPower

// [ashu] Charging / low-battery notifications. Replaces
// scripts/battery_notify.sh, a bash loop that re-read sysfs every second; this
// only runs when UPower reports a change. Same messages and levels.
Scope {
    id: root
    property var device: UPower.displayDevice
    readonly property var levels: [20, 10, 5]
    // -1 until UPower has answered: a fresh device reads 0 %, which is not low
    readonly property int percent: device && device.ready && device.percentage > 0
                                   ? Math.round(device.percentage * 100) : -1
    readonly property int state: device && device.ready ? device.state : UPowerDeviceState.Unknown

    property int _last: 100
    property int _prevState: -1

    property var send: function(urgency, title, body) {
        Quickshell.execDetached(["notify-send", "-u", urgency, "-t", "3000", title, body,
            "-h", "string:x-canonical-private-synchronous:battery"])
    }

    // callLater: percentage and state often change together
    onPercentChanged: Qt.callLater(root._check)
    onStateChanged: Qt.callLater(root._check)
    Component.onCompleted: Qt.callLater(root._check)

    function _check() {
        if (percent < 0 || state === UPowerDeviceState.Unknown) return
        // not on the first reading, so restarting the shell stays quiet
        if (state === UPowerDeviceState.Charging && _prevState !== -1 && _prevState !== state)
            send("normal", "Charging Started ⚡️", percent + "% battery, now charging.")
        if (state === UPowerDeviceState.Discharging) {
            if (percent > _last) _last = percent
            let hit = false
            for (const n of levels) if (percent <= n && n < _last) hit = true
            if (hit) {
                send("critical", "Low Battery ❗", percent + "% battery remaining.")
                _last = percent
            }
        } else _last = 100
        _prevState = state
    }
}
