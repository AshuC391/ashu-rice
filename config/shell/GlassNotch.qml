import QtQuick
import QtQuick.Shapes

// [ashu] 2026-12-15 — the top bar's glass (Bar.qml GlassFill + GlassRim,
// centre-notch form) as a standalone piece, for surfaces outside Bar.qml —
// the dock. A body joined to a screen edge: square on that edge, with a small
// outward flare at each end, rounded corners on the free side, the wallpaper-
// tinted glass fill, a white sheen from the edge, and a 1px rim along the free
// outline. Drawn with the edge at the TOP, like the bar; `flip` mirrors it so
// the edge is at the bottom (the dock), sheen included.
Item {
    id: g
    property real rb: 12              // corner radius on the free side
    property real f: 10               // flare radius at the edge (0 = none)
    property bool flareL: true        // flare at the left end / right end; off where
    property bool flareR: true        // two pieces sit side by side (the dock's two parts)
    property color fill: "black"
    property color line: "white"
    property bool flip: false

    readonly property real _w: width
    readonly property real _h: height

    transform: Scale { origin.x: g.width / 2; origin.y: g.height / 2; yScale: g.flip ? -1 : 1 }

    Shape {
        id: body
        width: Math.max(1, g._w); height: Math.max(1, g._h)
        preferredRendererType: Shape.CurveRenderer
        readonly property string d: {
            const w = g._w, h = g._h, f = g.f < 0.5 ? 0 : g.f
            const fl = g.flareL ? f : 0, fr = g.flareR ? f : 0
            const rb = Math.max(0, Math.min(g.rb, h, w / 2))
            if (w < 1 || h < 1) return ""
            const A = (r, x, y, s) => " A " + r + " " + r + " 0 0 " + s + " " + x + " " + y
            return (fl > 0 ? "M " + (-fl) + " 0" + A(fl, 0, fl, 1) : "M 0 0")
                 + " L 0 " + (h - rb) + A(rb, rb, h, 0)
                 + " L " + (w - rb) + " " + h + A(rb, w, h - rb, 0)
                 + (fr > 0 ? " L " + w + " " + fr + A(fr, w + fr, 0, 1) : " L " + w + " 0") + " Z"
        }
        ShapePath {
            strokeWidth: -1
            fillColor: g.fill
            PathSvg { path: body.d }
        }
        ShapePath {
            strokeWidth: -1
            fillGradient: LinearGradient {
                x1: 0; y1: 0; x2: 0; y2: g._h
                GradientStop { position: 0; color: Qt.rgba(1, 1, 1, 0.07) }
                GradientStop { position: 1; color: Qt.rgba(1, 1, 1, 0.015) }
            }
            PathSvg { path: body.d }
        }
    }

    // the rim: the free outline only, not along the edge
    Shape {
        id: rim
        width: Math.max(1, g._w); height: Math.max(1, g._h)
        preferredRendererType: Shape.CurveRenderer
        readonly property string d: {
            const w = g._w, h = g._h, o = 0.5
            const rb = Math.max(0.5, Math.min(g.rb, h - 1, w / 2))
            const f = g.f < 0.5 ? 0 : g.f
            const fl = g.flareL ? f : 0, fr = g.flareR ? f : 0
            if (w < 2 || h < 2) return ""
            let s = fl > 0 ? "M " + (-fl) + " " + o + " A " + (fl - o) + " " + (fl - o) + " 0 0 1 " + o + " " + fl
                          : "M " + o + " 0"
            s += " L " + o + " " + (h - rb) + " A " + (rb - o) + " " + (rb - o) + " 0 0 0 " + rb + " " + (h - o)
            s += " L " + (w - rb) + " " + (h - o) + " A " + (rb - o) + " " + (rb - o) + " 0 0 0 " + (w - o) + " " + (h - rb)
            s += fr > 0 ? " L " + (w - o) + " " + fr + " A " + (fr - o) + " " + (fr - o) + " 0 0 1 " + (w + fr) + " " + o
                       : " L " + (w - o) + " 0"
            return s
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: g.line
            strokeWidth: 1
            capStyle: ShapePath.FlatCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: rim.d }
        }
    }
}
