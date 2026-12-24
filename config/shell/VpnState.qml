// [ashu] 2026-12-05 — VpnState.qml: Proton VPN behind the bar's shield button
// and its dropdown (VpnPanel.qml). Drives Proton's official CLI, `protonvpn`
// (Arch package proton-vpn-cli, extra), as the user; no sudo. Read from its
// source (github.com/ProtonVPN/proton-vpn-cli, proton/vpn/cli/commands):
//
//   status      "Status: Connected" / "Server: NL-FREE#12 in Amsterdam,
//               Netherlands" / "Load: 41%" / "Protocol: wireguard",
//               or just "Status: Disconnected". No JSON.
//   connect     blocks until connected; prints "Connected to … in …." and
//               "Your new IP address is …". Free plan: ONLY a bare `connect`
//               (fastest free server); --country/--city/server/--random are
//               refused with "… not available on the free plan".
//   disconnect  "Disconnected."
//   info        "Account: '<name>'" once signed in.
//   signin USER asks for the password (getpass) on a terminal.
//
// One command at a time here (they share NetworkManager and the keyring).
// Polled every 3 s while the panel is open or a change is under way, 30 s
// otherwise, so the bar icon follows a connection made elsewhere.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool open: false
    onOpenChanged: { error = ""; if (open) { checkAccount(); refresh() } }

    property bool installed: true
    property bool signedIn: false
    property bool read: false          // status has been read once
    property bool accountRead: false
    property string state: ""          // "connected" | "disconnected" | "connecting" | "disconnecting"
    property string server: ""         // "NL-FREE#12"
    property string location: ""       // "Amsterdam, Netherlands"
    property string load: ""
    property string protocol: ""
    property string ip: ""             // from the last connect's output
    property string error: ""

    readonly property bool connected: state === "connected"
    readonly property bool connecting: state === "connecting" || state === "disconnecting"
    readonly property bool busy: act.running || status.running || acct.running

    Timer {
        interval: root.open || root.connecting ? 3000 : 30000
        running: true; repeat: true; triggeredOnStart: true
        onTriggered: root.refresh()
    }
    // Status may run beside an action: `protonvpn disconnect` keeps running
    // ~12 s after the tunnel is already down (measured 2026-12-05), and the
    // panel should say so as soon as it is.
    function refresh() { if (!status.running && !acct.running) status.running = true }
    function checkAccount() { if (!root.busy && root.installed) acct.running = true }

    Process {
        id: status
        command: ["sh", "-c", "command -v protonvpn >/dev/null || { echo __MISSING__; exit 0; }; timeout 15 protonvpn status 2>&1"]
        stdout: StdioCollector { onStreamFinished: root.readStatus(this.text) }
    }
    function readStatus(text) {
        root.read = true
        if (text.indexOf("__MISSING__") >= 0) { root.installed = false; return }
        if (!root.installed) { root.installed = true; checkAccountSoon.start() }
        const f = {}
        for (const line of text.split("\n")) {
            const i = line.indexOf(":")
            if (i > 0) f[line.slice(0, i).trim().toLowerCase()] = line.slice(i + 1).trim()
        }
        const st = (f["status"] || "").toLowerCase()
        if (st === "") return                       // an error; keep what we had
        // While an action is under way, only a status that shows its result
        // counts (no flash of the old state). Switch server = connect while
        // connected, so there the old "Connected" is not the result either.
        if (root.connecting && (act.running || root._pending !== null)) {
            const want = root.state === "connecting" ? "connected" : "disconnected"
            if (st !== want || (want === "connected" && root._fromConnected)) return
        }
        root.state = st === "connected" ? "connected" : "disconnected"
        const sv = f["server"] || ""
        const at = sv.indexOf(" in ")
        root.server   = at < 0 ? sv : sv.slice(0, at)
        root.location = at < 0 ? "" : sv.slice(at + 4)
        root.load     = f["load"] || ""
        root.protocol = f["protocol"] || ""
        if (!root.connected) root.ip = ""
    }
    Timer { id: checkAccountSoon; interval: 200; onTriggered: root.checkAccount() }

    Process {
        id: acct
        command: ["sh", "-c", "timeout 15 protonvpn info 2>&1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const m = /Account:\s*'([^']*)'/.exec(this.text || "")
                root.signedIn = !!m && m[1] !== "" && m[1] !== "None"
                root.accountRead = true
            }
        }
    }

    // ── actions ─────────────────────────────────────────────────────────
    Process {
        id: act
        stdout: StdioCollector {
            onStreamFinished: {
                const t = this.text || ""
                const nl = t.indexOf("\n")
                const code = parseInt(nl < 0 ? t : t.slice(0, nl))
                const msg = (nl < 0 ? "" : t.slice(nl + 1)).trim()
                const ipm = /new IP address is ([0-9a-fA-F.:]+?)\.?$/m.exec(msg)
                if (ipm) root.ip = ipm[1]
                if (code !== 0) {
                    const errLine = msg.split("\n").find(l => l.indexOf("Error:") === 0)
                    root.error = (errLine || msg.split("\n").pop() || "protonvpn failed").replace(/^Error:\s*/, "")
                    if (/sign in|Authentication required/i.test(msg)) root.signedIn = false
                }
                if (code !== 0) root.state = ""       // failed: the next status decides
                // Still "connecting"/"disconnecting" otherwise, until a status
                // read after the exit confirms it (no flash of the old state).
            }
        }
        // The handler above runs while the process is still `running`, so the
        // follow-up read waits for the exit.
        onExited: afterAct.start()
    }
    Timer { id: afterAct; interval: 50; onTriggered: root.refresh() }
    property var _pending: null
    function perform(args) {
        // Busy CLI: the latest request waits its turn (a newer click replaces it).
        if (act.running || status.running || acct.running) { _pending = args; pendingTimer.restart(); return true }
        root.error = ""
        act.command = ["sh", "-c", "out=$(timeout 60 \"$@\" 2>&1); echo $?; printf '%s' \"$out\"", "sh"].concat(args)
        act.running = true
        return true
    }
    Timer {
        id: pendingTimer; interval: 150; repeat: true
        onTriggered: {
            if (root._pending === null) { stop(); return }
            if (status.running || acct.running || act.running) return
            const a = root._pending; root._pending = null; stop(); root.perform(a)
        }
    }

    // Free plan: a bare connect, Proton picks the fastest free server.
    property bool _fromConnected: false
    function connect()    { root._fromConnected = root.connected; root.state = "connecting"; perform(["protonvpn", "connect"]) }
    function disconnect() { root.state = "disconnecting"; perform(["protonvpn", "disconnect"]) }
    function setOn(v) {
        if (!root.signedIn) { signIn(); return }
        v ? connect() : disconnect()
    }
    // Asks the username, then protonvpn asks the password; a terminal of its
    // own (floated by hyprland.lua's settings-tools-float rule).
    function signIn() {
        Quickshell.execDetached(["kitty", "--title", "protonvpn-signin", "sh", "-c",
            "printf 'Proton username or email: '; read u; protonvpn signin \"$u\"; echo; echo 'Press Enter to close.'; read _"])
        signInWatch.restart()
    }
    // Pick the sign-in up without reopening the panel.
    Timer { id: signInWatch; interval: 4000; repeat: true
        property int left: 45
        onRunningChanged: if (running) left = 45
        onTriggered: { if (root.signedIn || --left <= 0) stop(); else root.checkAccount() }
    }
}
