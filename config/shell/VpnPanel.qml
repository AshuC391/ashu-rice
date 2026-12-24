// [ashu] 2026-12-05 — VpnPanel.qml: the Proton VPN dropdown under the bar's
// shield button. Same Pk* pieces as the Tailscale, Wi-Fi and Bluetooth panels.
// The free plan cannot pick a country (Proton picks the fastest free server),
// so this is a switch, what you're connected to, and "Switch server".
// State and commands: VpnState.qml.
import QtQuick
import QtQuick.Layouts

PkPanel {
    id: p

    readonly property string gOn:   String.fromCodePoint(0xf099d)   // shield + lock
    readonly property string gOff:  String.fromCodePoint(0xf099e)   // shield, struck
    readonly property string gWait: String.fromCodePoint(0xf0499)   // shield outline
    readonly property string gGlobe: String.fromCodePoint(0xf01e7)

    title: "Proton VPN"
    glyph: VpnState.connected ? gOn : VpnState.connecting ? gWait : gOff
    sub: !VpnState.installed ? "Not installed"
       : !VpnState.read || !VpnState.accountRead && !VpnState.connected ? "Reading…"
       : VpnState.state === "connecting" ? "Connecting…"
       : VpnState.state === "disconnecting" ? "Disconnecting…"
       : VpnState.connected ? "Connected · " + (VpnState.location || VpnState.server)
       : !VpnState.signedIn ? "Signed out"
       : "Off"
    hasSwitch: VpnState.installed && (VpnState.signedIn || VpnState.connected)
    checked: VpnState.connected || VpnState.state === "connecting"
    switchBusy: VpnState.connecting
    onToggled: (v) => VpnState.setOn(v)

    PkReveal {
        shown: !VpnState.installed
        PkNote {
            text: "Proton VPN is not installed. In a terminal: sudo pacman -S proton-vpn-cli"
            horizontalAlignment: Text.AlignHCenter
        }
    }

    PkReveal {
        shown: VpnState.installed && VpnState.accountRead && !VpnState.signedIn && !VpnState.connected
        PkSeg {
            items: [{ label: "Sign in" }]
            current: 0
            onPicked: { VpnState.signIn(); p.bar.vpnVisible = false }
        }
    }

    PkAlert {
        text: VpnState.error
        dismissable: true
        onDismissed: VpnState.error = ""
    }

    PkReveal {
        shown: VpnState.connected
        PkList {
            width: parent.width
            PkRow { glyph: p.gGlobe; label: "Location"; trail: VpnState.location || "—" }
            PkRow { glyph: String.fromCodePoint(0xf048b); label: "Server"; trail: VpnState.server || "—" }
            PkRow { glyph: String.fromCodePoint(0xf0a5f); label: "IP address"; trail: VpnState.ip || "—"; visible: VpnState.ip !== "" }
            PkRow { glyph: String.fromCodePoint(0xf04c5); label: "Server load"; trail: VpnState.load || "—" }
            PkRow { glyph: String.fromCodePoint(0xf0582); label: "Protocol"; trail: VpnState.protocol || "—" }
        }
    }

    // A fresh `connect` while connected moves to the then-fastest free server.
    PkReveal {
        shown: VpnState.connected && VpnState.signedIn
        PkSeg {
            items: [{ label: "Switch server" }]
            current: -1
            onPicked: VpnState.connect()
        }
    }

    PkReveal {
        shown: VpnState.installed && VpnState.signedIn && !VpnState.connected && !VpnState.connecting
        PkNote {
            text: "Free plan: Proton picks the fastest free server for you."
            horizontalAlignment: Text.AlignHCenter
        }
    }
}
