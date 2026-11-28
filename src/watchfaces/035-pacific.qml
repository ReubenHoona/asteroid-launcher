// Copyright (C) 2026 eos
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import QtQuick.Shapes
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Pacific: the layout of Wear OS's Pacific face (watch_face_pacific.xml, PacificWatchFaceService), our own drawing
 * (A-10). A diver's analog face (preview_pacific.png):
 *  - a ring of ticks in the colour, the minutes at half (pacific_indices.png);
 *  - the hour indices in the colour (the pacific_indices_* drawables): a rounded triangle at 12, capsules at 3, 6 and
 *    9, round markers at the other hours at 30 %;
 *  - Analog's hands (the same stock hands as Pilot Bold): the hour a 30 px bar in the colour, the minute white, the
 *    second hand in the colour's dark tone;
 *  - Layout Markers (default), Date (the window at 3), Numerals I (12 and 6 as numerals), Numerals II (small numerals
 *    where the round markers were), Info (bulbs left and right: Weather, Date and month; larger round markers; 12 and
 *    6 as numerals); Seconds on; Color: the 35, default Ocean. No Styles.
 * Always-on: the AP draws it once a minute (no hub drawing of hands yet, A-05), as the other analog faces (eosHubDrawn
 * false). As stock (the *_ambient drawables, the hour hand's fill at opacity 0): the triangle and the capsules become
 * outlines with the inside at 30 %, the hour hand an outline, the ticks, round markers, numerals and the window stay;
 * the kit's always-on look dims them (Kit.AMBIENT_DIM), the minute hand thin and dim, no second hand.
 * The numbers are Kit.pacific, Kit.PACIFIC and Kit.ANALOG.hands.
 */
EosFace {
    id: face

    eosHubDrawn: false
    readonly property bool eosUsesSeconds: true

    eosOptions: [
        Kit.colorOption("ocean"),
        Kit.listOption("layout", Kit.PACIFIC_LAYOUTS, Kit.PACIFIC_LAYOUT_NAMES, "markers"),
        Kit.boolOption("seconds", true)
    ]
    readonly property var g: Kit.pacific(opt("layout"))
    readonly property var geo: Kit.PACIFIC
    readonly property var hands: Kit.ANALOG.hands
    readonly property bool awake: blend < 0.5
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real thin: awake ? 1 : Kit.HAND_AMBIENT_WIDTH
    function lit(c) { return awake ? c : Kit.ambientColor(c) }
    readonly property color ink: lit(accent)
    readonly property color dark: Kit.colorRole(opt("color"), "d", "ocean")
    // the always-on outline of the triangle and the capsules, px on this screen
    readonly property real stroke: geo.outline.stroke * k

    // ---- the ring of ticks ----
    Repeater {
        model: 60
        delegate: Item {
            readonly property bool hour: index % 5 === 0
            readonly property var span: hour ? face.geo.ticks.hour : face.geo.ticks.minute
            objectName: hour ? "eosPacificHourTick" : "eosPacificTick"
            x: face.cx
            y: face.cy
            width: 0
            height: 0
            rotation: index * 6
            Rectangle {
                x: -width / 2
                y: -parent.span[1] * face.k
                width: face.geo.ticks.width * face.k
                height: (parent.span[1] - parent.span[0]) * face.k
                color: face.ink
                opacity: parent.hour ? 1 : face.geo.ticks.minuteAlpha
                antialiasing: true
            }
        }
    }

    // ---- the round markers (30 %) ----
    Repeater {
        model: face.g.markers !== "" ? Kit.PACIFIC_MARKER_HOURS : []
        delegate: Rectangle {
            objectName: "eosPacificMarker"
            readonly property var m: face.g.markers === "large" ? face.geo.markers.large : face.geo.markers.small
            readonly property real a: modelData * 30 * Math.PI / 180
            width: 2 * m.r * face.k
            height: width
            radius: width / 2
            x: face.cx + m.at * face.k * Math.sin(a) - width / 2
            y: face.cy - m.at * face.k * Math.cos(a) - height / 2
            color: Qt.rgba(face.ink.r, face.ink.g, face.ink.b, face.geo.markers.alpha)
            antialiasing: true
        }
    }

    // ---- the capsules at 3, 6, 9 (an outline always-on) ----
    Repeater {
        model: face.g.bars
        delegate: Item {
            objectName: "eosPacificBar"
            x: face.cx
            y: face.cy
            width: 0
            height: 0
            rotation: modelData * 30
            Rectangle {
                x: -width / 2
                y: -face.geo.bar.outer * face.k
                width: face.geo.bar.width * face.k
                height: (face.geo.bar.outer - face.geo.bar.inner) * face.k
                radius: width / 2
                color: face.awake ? face.ink : Qt.rgba(face.ink.r, face.ink.g, face.ink.b, face.geo.outline.alpha)
                border.width: face.awake ? 0 : face.stroke
                border.color: face.ink
                antialiasing: true
            }
        }
    }

    // ---- the triangle at 12 (an outline always-on) ----
    Shape {
        id: triangle
        objectName: "eosPacificTriangle"
        // the path: the shape itself awake; always-on half the outline inside it, so the outline's outer edge is the
        // shape's
        readonly property var t: Kit.pacificTriangle(face.awake ? 0 : face.geo.outline.stroke / 2)
        readonly property real r: t.r * face.k
        function px(i) { return face.cx + t.pts[i][0] * face.k }
        function py(i) { return face.cy + t.pts[i][1] * face.k }
        visible: face.g.triangle
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: face.awake ? "transparent" : face.ink
            strokeWidth: face.awake ? 0 : face.stroke
            fillColor: face.awake ? face.ink : Qt.rgba(face.ink.r, face.ink.g, face.ink.b, face.geo.outline.alpha)
            joinStyle: ShapePath.RoundJoin
            startX: triangle.px(0)
            startY: triangle.py(0)
            PathLine { x: triangle.px(1); y: triangle.py(1) }
            PathArc { x: triangle.px(2); y: triangle.py(2); radiusX: triangle.r; radiusY: triangle.r; direction: PathArc.Clockwise }
            PathLine { x: triangle.px(3); y: triangle.py(3) }
            PathArc { x: triangle.px(4); y: triangle.py(4); radiusX: triangle.r; radiusY: triangle.r; direction: PathArc.Clockwise }
            PathLine { x: triangle.px(5); y: triangle.py(5) }
            PathArc { x: triangle.px(0); y: triangle.py(0); radiusX: triangle.r; radiusY: triangle.r; direction: PathArc.Clockwise }
        }
    }

    // ---- the numerals (in the colour): 12 and 6 (Numerals I, Info), the small ones (Numerals II) ----
    Repeater {
        model: face.g.medium ? ["12", "6"] : face.g.small ? ["1", "2", "4", "5", "7", "8", "10", "11"] : []
        delegate: EosNumeral {
            objectName: "eosPacificNumeral"
            readonly property var spec: face.g.medium ? face.geo.medium : face.geo.small
            // TextElement centres the numeral in its box (the box's middle here)
            x: spec.at[modelData][0] * face.k
            y: spec.at[modelData][1] * face.k
            text: modelData
            size: spec.size * face.k
            weight: face.g.medium ? Font.Medium : Font.Bold
            color: face.ink
            metrics: face.g.medium ? Kit.GS_DIGITS.pacificMedium : Kit.GS_DIGITS.pacificSmall
        }
    }

    // ---- the date window (Date) ----
    Rectangle {
        objectName: "eosPacificWindow"
        readonly property var b: face.g.window
        readonly property real s: face.geo.window.stroke * face.k
        visible: b !== null
        x: b ? b.x * face.k - s / 2 : 0
        y: b ? b.y * face.k - s / 2 : 0
        width: b ? b.w * face.k + s : 0
        height: b ? b.h * face.k + s : 0
        radius: face.geo.window.radius * face.k
        color: "transparent"
        border.width: s
        border.color: face.ink
        antialiasing: true
        EosNumeral {
            objectName: "eosPacificDate"
            x: parent.width / 2
            y: parent.height / 2
            text: (face.now.getDate() < 10 ? "0" : "") + face.now.getDate()
            size: face.geo.window.size * face.k
            weight: Font.Bold
            color: face.lit(face.white)
            metrics: Kit.GS_DIGITS.date
        }
    }

    // ---- the slots (Info) ----
    EosSlot {
        owner: face; slotId: "left"; shape: "bulb"; defaultSource: "weather"
        spec: face.g.bulbs ? face.g.bulbs.left : null; eosActive: spec !== null
    }
    EosSlot {
        owner: face; slotId: "right"; shape: "bulb"; defaultSource: "datemonth"
        spec: face.g.bulbs ? face.g.bulbs.right : null; eosActive: spec !== null
    }

    // ---- the hands (Analog's) ----
    // the hour: a 30 px bar in the colour; always-on its outline (the fill at opacity 0, gla 17)
    Item {
        objectName: "eosPacificHourHand"
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        rotation: Kit.hourAngle(face.hour24, face.minute)
        Rectangle {
            x: -width / 2
            y: -(face.hands.hour * face.k + width / 2)
            width: face.hands.hourWidth * face.k
            height: face.hands.hour * face.k + width
            radius: width / 2
            color: face.awake ? face.ink : "transparent"
            border.width: face.awake ? 0 : face.geo.hourOutline * face.k
            border.color: face.ink
            antialiasing: true
        }
    }
    Item {
        objectName: "eosPacificMinuteHand"
        readonly property real w: Math.max(1, face.hands.minuteWidth * face.thin * face.k)
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        rotation: Kit.minuteAngle(face.minute, face.second)
        Rectangle {
            x: -width / 2
            y: -(face.hands.minute * face.k + width / 2)
            width: parent.w
            height: face.hands.minute * face.k + width
            radius: width / 2
            color: face.lit(face.white)
            antialiasing: true
        }
    }
    Item {
        id: secondHand
        objectName: "eosPacificSecondHand"
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        visible: face.awake
        rotation: Kit.secondAngle(face.second, 0)
        Rectangle {
            x: -width / 2
            y: -face.hands.second * face.k
            width: face.hands.secondWidth * face.k
            height: face.hands.second * face.k
            color: face.dark
            antialiasing: true
        }
        Rectangle {
            x: -width / 2
            y: -height / 2
            width: face.hands.dot * face.k
            height: width
            radius: width / 2
            color: face.dark
            antialiasing: true
        }
    }
}
