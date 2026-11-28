// Copyright (C) 2026 eos
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import QtQuick.Shapes
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Adventure: the layout of Wear OS's Adventure face (watch_face_adventure.xml, AdventureWatchFaceService), a
 * favourite of the CP3A fresh carousel; our own drawing (A-08). A tool watch (preview_adventure.png):
 *  - a graduated bezel: a tick at every hour and small ones every 3 degrees, a triangle at 12 and markers at 3, 6
 *    and 9 (dots on the digital layouts, the numerals on the analog ones), the second markers between them (dots;
 *    analog: and the minutes 5 ... 55) or, with the arcs, the dots that end the arcs;
 *  - an inner circle with a box for the day and one for the date: digital, a "DIGITAL MODE" box between them, the
 *    time above it in the colour (monospaced in stock: Google Sans Mono; ours Roboto, tabular digits) and an AM/PM
 *    box; analog, a cross through the middle and hollow needle hands, a thin second hand with a ring;
 *  - Layout: Analog Minimal (no slot), Analog Max (four bulbs), Analog Arcs (four bulbs, four arcs), Digital (two
 *    bulbs), Digital Arcs (default: two bulbs, four arcs); bulbs Health, Weather, Heart rate, Steps; thin arcs on
 *    the rim (RWF giu(0): radius 162, 2 px, the text and the icon on the ring) Sunrise and sunset, UV, Calories,
 *    Moon phase; the slots' ring in the colourway's light tone, their values and icons in its accent (gja, giy);
 *  - Color: Adventure's own seven colourways and the 35 (42, default Submarine); no Seconds option.
 * Always-on (the elements' ambient blocks): the bezel and the markers go, the boxes become outlines with a line
 * across (inner_outlines_aod), the day, the date, the AM/PM box and the time stay as they are, the Digital and
 * analog layouts without arcs show 60, 15, 30 and 45 at the cardinal points. The sensor hub draws the digital
 * layouts' time (eosHubHour, eosHubMinute), so the AP sleeps through the minutes; the analog layouts are drawn by
 * the AP once a minute (no hub drawing of hands yet, A-05), as Classic and Analog Arcs.
 * The numbers and the colour rules are Kit.ADVENTURE, Kit.adventure and Kit.adventureColor.
 */
EosFace {
    id: face

    eosHubDrawn: g.digital
    readonly property bool eosUsesSeconds: true

    eosOptions: [
        Kit.colorOption("submarine", Kit.ADVENTURE_COLORS),
        Kit.listOption("layout", Kit.ADVENTURE_LAYOUTS, Kit.ADVENTURE_LAYOUT_NAMES, "digital-arcs")
    ]
    readonly property var g: Kit.adventure(opt("layout"))
    readonly property var adv: Kit.ADVENTURE
    readonly property var d: Kit.SLOT_DEFAULTS.adventure
    readonly property string colorId: opt("color")
    function col(element) { return Kit.adventureColor(colorId, element) }
    readonly property bool awake: blend < 0.5
    readonly property real cx: width / 2
    readonly property real cy: height / 2

    // a disc of the bezel's markers, centred at (x, y) px of the 384 px face
    component Dot: Rectangle {
        property real px
        property real py
        x: px * face.k - width / 2
        y: py * face.k - height / 2
        width: face.adv.dot * face.k
        height: width
        radius: width / 2
        antialiasing: true
    }
    // a box of the inner outlines (b: a box of facekit.js), filled, or a 2 px outline
    component Box: Rectangle {
        property var b
        property bool outline: false
        x: b.x * face.k
        y: b.y * face.k
        width: b.w * face.k
        height: b.h * face.k
        color: outline ? "transparent" : face.col("outline")
        border.width: outline ? 2 * face.k : 0
        border.color: face.col("outline")
        antialiasing: true
    }
    // one line of the texts (day, date, mode, AM/PM): its capitals' middle at (cx, cy)
    component Label: Text {
        property real lx
        property real ly
        x: lx * face.k - width / 2
        y: ly * face.k - Kit.DIGIT_CENTER * font.pixelSize
        renderType: Text.NativeRendering
        font.family: Kit.FONT
        font.pixelSize: Math.round(face.adv.text * face.k)
    }
    // a hollow needle (adventure_hour_hand.png, adventure_minute_hand.png): its base on the middle, its tip at length
    component Needle: Item {
        id: needle
        property real length: 120
        property color color: "white"
        // the outline's width and the half base along its middle, px on this screen
        readonly property real s: face.adv.hands.outline * face.k
        readonly property real w: (face.adv.hands.base * face.k - s) / 2
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        Shape {
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: needle.color
                strokeWidth: needle.s
                fillColor: "transparent"
                joinStyle: ShapePath.MiterJoin
                startX: -needle.w
                startY: -needle.s / 2
                PathLine { x: needle.w; y: -needle.s / 2 }
                PathLine { x: 0; y: -(needle.length * face.k - needle.s) }
                PathLine { x: -needle.w; y: -needle.s / 2 }
            }
        }
    }

    // ---- the bezel (awake only): 12 hour ticks, 108 small ones ----
    Repeater {
        model: face.awake ? 120 : 0
        delegate: Item {
            objectName: index % 10 === 0 ? "eosAdvCardinalTick" : "eosAdvSmallTick"
            readonly property var span: index % 10 === 0 ? face.adv.cardinal : face.adv.small
            x: face.cx
            y: face.cy
            width: 0
            height: 0
            rotation: index * 3
            Rectangle {
                x: -width / 2
                y: -parent.span[1] * face.k
                width: face.adv.tickWidth * face.k
                height: (parent.span[1] - parent.span[0]) * face.k
                color: index % 10 === 0 ? face.col("label") : face.col("minor")
                antialiasing: true
            }
        }
    }

    // ---- the cardinal markers: the triangle at 12, dots (digital) or 3, 6, 9 (analog) ----
    Shape {
        objectName: "eosAdvTriangle"
        visible: face.awake
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: "transparent"
            fillColor: face.col("marker")
            startX: face.adv.triangle.x * face.k
            startY: face.adv.triangle.y * face.k
            PathLine { x: (face.adv.triangle.x + face.adv.triangle.w) * face.k; y: face.adv.triangle.y * face.k }
            PathLine { x: (face.adv.triangle.x + face.adv.triangle.w / 2) * face.k; y: (face.adv.triangle.y + face.adv.triangle.h) * face.k }
            PathLine { x: face.adv.triangle.x * face.k; y: face.adv.triangle.y * face.k }
        }
    }
    Repeater {
        model: face.awake && face.g.digital ? [90, 180, 270] : []
        delegate: Dot {
            objectName: "eosAdvCardinalDot"
            px: 192 + face.adv.dotRadius * Math.sin(modelData * Math.PI / 180)
            py: 192 - face.adv.dotRadius * Math.cos(modelData * Math.PI / 180)
            color: face.col("marker")
        }
    }
    Repeater {
        model: face.awake && !face.g.digital ? face.adv.numerals : []
        delegate: Text {
            objectName: "eosAdvNumeral"
            text: modelData.text
            color: face.col("marker")
            renderType: Text.NativeRendering
            font.family: Kit.FONT
            font.pixelSize: Math.round(face.adv.numeralSize * face.k)
            x: modelData.cx * face.k - width / 2
            y: modelData.cy * face.k - Kit.DIGIT_CENTER * font.pixelSize
        }
    }

    // ---- the second markers (no arcs): dots every 15 degrees but the cardinals (digital), or every 30 degrees
    // between the hours with the minutes 5 ... 55 at the hours (analog) ----
    Repeater {
        model: face.awake && face.g.seconds ? (face.g.digital ? 24 : 12) : 0
        delegate: Dot {
            readonly property real a: face.g.digital ? index * 15 : 15 + index * 30
            objectName: "eosAdvSecondDot"
            visible: a % 90 !== 0
            px: 192 + face.adv.secondRadius * Math.sin(a * Math.PI / 180)
            py: 192 - face.adv.secondRadius * Math.cos(a * Math.PI / 180)
            color: face.col("minor")
        }
    }
    Repeater {
        model: face.awake && face.g.seconds && !face.g.digital ? [1, 2, 4, 5, 7, 8, 10, 11] : []
        delegate: Text {
            objectName: "eosAdvMinuteNumeral"
            readonly property real a: modelData * 30
            readonly property bool lower: a > 90 && a < 270
            text: String(modelData * 5)
            color: face.col("minor")
            renderType: Text.NativeRendering
            font.family: Kit.FONT
            font.pixelSize: Math.round(face.adv.minuteNumeralSize * face.k)
            x: face.cx + face.adv.minuteNumeralRadius * face.k * Math.sin(a * Math.PI / 180) - width / 2
            y: face.cy - face.adv.minuteNumeralRadius * face.k * Math.cos(a * Math.PI / 180) - height / 2
            rotation: lower ? a - 180 : a
        }
    }
    // ---- the arc markers (with the arcs): the dots at the arcs' ends ----
    Repeater {
        model: face.awake && face.g.arcs ? face.adv.arcDots : []
        delegate: Dot {
            objectName: "eosAdvArcDot"
            px: modelData[0]
            py: modelData[1]
            color: face.col("outline")
        }
    }
    // ---- always-on: 60, 15, 30, 45 at the cardinal points (no arcs) ----
    Repeater {
        model: !face.awake && face.g.seconds ? face.adv.ambientNumerals : []
        delegate: Label {
            objectName: "eosAdvAmbientNumeral"
            text: modelData.text
            lx: modelData.cx
            ly: modelData.cy
            color: face.col("minor")
        }
    }

    // ---- the inner outlines ----
    Rectangle {
        objectName: "eosAdvCircle"
        x: face.cx - width / 2
        y: face.cy - height / 2
        width: 2 * (face.adv.circle.r + face.adv.circle.stroke / 2) * face.k
        height: width
        radius: width / 2
        color: "transparent"
        border.width: face.adv.circle.stroke * face.k
        border.color: face.col("outline")
        antialiasing: true
    }
    // digital, awake: the three boxes, the joins, the stem
    Item {
        objectName: "eosAdvDigitalOutlines"
        anchors.fill: parent
        visible: face.awake && face.g.digital
        Box { b: face.adv.digital.day; radius: face.adv.digital.radius * face.k }
        Box { b: face.adv.digital.mode; radius: face.adv.digital.modeRadius * face.k }
        Box { b: face.adv.digital.date; radius: face.adv.digital.radius * face.k }
        Box { b: face.adv.digital.joins[0] }
        Box { b: face.adv.digital.joins[1] }
        Box { b: face.adv.digital.stem }
    }
    // analog, awake: the two boxes and the cross
    Item {
        objectName: "eosAdvAnalogOutlines"
        anchors.fill: parent
        visible: face.awake && !face.g.digital
        Box { b: face.adv.analog.across }
        Box { b: face.adv.analog.down }
        Box { b: face.adv.analog.day; radius: face.adv.analog.radius * face.k }
        Box { b: face.adv.analog.date; radius: face.adv.analog.radius * face.k }
    }
    // always-on, every layout: the day and date boxes outlined, a line across, the stem
    Item {
        objectName: "eosAdvAmbientOutlines"
        anchors.fill: parent
        visible: !face.awake
        Box { b: face.adv.ambient.line }
        Box { b: face.adv.ambient.stem }
        Box { b: face.adv.digital.day; outline: true; color: "black"; radius: face.adv.digital.radius * face.k }
        Box { b: face.adv.digital.date; outline: true; color: "black"; radius: face.adv.digital.radius * face.k }
    }

    // ---- the texts: the day and the date (awake and always-on), the mode label (digital, awake) ----
    Label {
        objectName: "eosAdvDay"
        lx: face.adv.dayX
        ly: face.adv.textY
        text: face.now.toLocaleString(Qt.locale(), "ddd").toUpperCase()
        color: face.col("label")
    }
    Label {
        objectName: "eosAdvDate"
        lx: face.adv.dateX
        ly: face.adv.textY
        text: face.now.toLocaleString(Qt.locale(), "MMM").toUpperCase() + " " + face.now.getDate()
        color: face.col("label")
    }
    Label {
        objectName: "eosAdvMode"
        visible: face.awake && face.g.digital
        lx: face.adv.modeX
        ly: face.adv.textY
        text: "DIGITAL MODE"
        color: face.col("label")
    }

    // ---- digital: the AM/PM box (its text in 12 h only) and the time ----
    Rectangle {
        objectName: "eosAdvMeridian"
        visible: face.g.digital
        x: face.adv.meridian.x * face.k
        y: face.adv.meridian.y * face.k
        width: face.adv.meridian.w * face.k
        height: face.adv.meridian.h * face.k
        radius: face.adv.meridianRadius * face.k
        color: face.col("meridian")
        antialiasing: true
        Label {
            objectName: "eosAdvMeridianText"
            visible: face.use12
            lx: face.adv.meridian.w / 2
            ly: face.adv.meridian.h / 2
            text: face.hour24 < 12 ? "AM" : "PM"
            color: "black"
        }
    }
    EosTimeRow {
        objectName: "eosTime"
        visible: face.g.digital
        owner: face
        hub: face.g.digital
        box: face.adv.time.box
        size: face.adv.time.size
        color: face.col("time")
        ambientColor: face.col("time")
        liveWeight: Font.Normal
        ambientWeight: Font.Normal
    }

    // ---- the slots: bulbs, and the thin arcs on the rim ----
    EosSlot {
        owner: face; slotId: "northwest"; shape: "bulb"; defaultSource: face.d.northwest
        spec: face.g.bulbs && face.g.bulbs.northwest ? face.g.bulbs.northwest : null
        eosActive: spec !== null
        tint: face.col("slot"); valueColor: face.col("slotText"); iconColor: face.col("slotText")
    }
    EosSlot {
        owner: face; slotId: "northeast"; shape: "bulb"; defaultSource: face.d.northeast
        spec: face.g.bulbs && face.g.bulbs.northeast ? face.g.bulbs.northeast : null
        eosActive: spec !== null
        tint: face.col("slot"); valueColor: face.col("slotText"); iconColor: face.col("slotText")
    }
    EosSlot {
        owner: face; slotId: "southwest"; shape: "bulb"; defaultSource: face.d.southwest
        spec: face.g.bulbs ? face.g.bulbs.southwest : null
        eosActive: spec !== null
        tint: face.col("slot"); valueColor: face.col("slotText"); iconColor: face.col("slotText")
    }
    EosSlot {
        owner: face; slotId: "southeast"; shape: "bulb"; defaultSource: face.d.southeast
        spec: face.g.bulbs ? face.g.bulbs.southeast : null
        eosActive: spec !== null
        tint: face.col("slot"); valueColor: face.col("slotText"); iconColor: face.col("slotText")
    }
    EosSlot {
        owner: face; slotId: "arcNorthwest"; shape: "arc"; defaultSource: face.d.arcNorthwest
        arcStart: 180; arcSweep: 90; x: 0; y: 0; width: face.width; height: face.height
        arcRadius: face.adv.arc.radius; arcStroke: face.adv.arc.stroke; arcTextSize: face.adv.arc.text; arcInline: true
        eosActive: face.g.arcs
        tint: face.col("slot"); valueColor: face.col("slotText"); iconColor: face.col("slotText")
    }
    EosSlot {
        owner: face; slotId: "arcNortheast"; shape: "arc"; defaultSource: face.d.arcNortheast
        arcStart: -90; arcSweep: 90; x: 0; y: 0; width: face.width; height: face.height
        arcRadius: face.adv.arc.radius; arcStroke: face.adv.arc.stroke; arcTextSize: face.adv.arc.text; arcInline: true
        eosActive: face.g.arcs
        tint: face.col("slot"); valueColor: face.col("slotText"); iconColor: face.col("slotText")
    }
    EosSlot {
        owner: face; slotId: "arcSouthwest"; shape: "arc"; defaultSource: face.d.arcSouthwest
        arcStart: 90; arcSweep: 90; x: 0; y: 0; width: face.width; height: face.height
        arcRadius: face.adv.arc.radius; arcStroke: face.adv.arc.stroke; arcTextSize: face.adv.arc.text; arcInline: true
        eosActive: face.g.arcs
        tint: face.col("slot"); valueColor: face.col("slotText"); iconColor: face.col("slotText")
    }
    EosSlot {
        owner: face; slotId: "arcSoutheast"; shape: "arc"; defaultSource: face.d.arcSoutheast
        arcStart: 0; arcSweep: 90; x: 0; y: 0; width: face.width; height: face.height
        arcRadius: face.adv.arc.radius; arcStroke: face.adv.arc.stroke; arcTextSize: face.adv.arc.text; arcInline: true
        eosActive: face.g.arcs
        tint: face.col("slot"); valueColor: face.col("slotText"); iconColor: face.col("slotText")
    }

    // ---- analog: the hands (always-on dimmed, no second hand) ----
    Item {
        objectName: "eosAdvHands"
        anchors.fill: parent
        visible: !face.g.digital
        Needle {
            objectName: "eosAdvHourHand"
            length: face.adv.hands.hour
            color: face.awake ? face.col("hour") : Kit.ambientColor(face.col("hour"))
            rotation: Kit.hourAngle(face.hour24, face.minute)
        }
        Needle {
            objectName: "eosAdvMinuteHand"
            length: face.adv.hands.minute
            color: face.awake ? face.col("minute") : Kit.ambientColor(face.col("minute"))
            rotation: Kit.minuteAngle(face.minute, face.second)
        }
        // the middle: a ring in the accent round a black cover
        Rectangle {
            objectName: "eosAdvCentreRing"
            x: face.cx - width / 2
            y: face.cy - height / 2
            width: 2 * (face.adv.hands.ring + face.adv.hands.ringStroke / 2) * face.k
            height: width
            radius: width / 2
            color: "black"
            border.width: face.adv.hands.ringStroke * face.k
            border.color: face.col("ring")
            antialiasing: true
        }
        Item {
            id: secondHand
            objectName: "eosAdvSecondHand"
            x: face.cx
            y: face.cy
            width: 0
            height: 0
            visible: face.awake
            rotation: Kit.secondAngle(face.second, 0)
            Rectangle {
                x: -width / 2
                y: -face.adv.hands.second * face.k
                width: face.adv.hands.secondWidth * face.k
                height: (face.adv.hands.second + face.adv.hands.tail) * face.k
                radius: width / 2
                color: face.col("second")
                antialiasing: true
            }
            Rectangle {
                x: -width / 2
                y: -face.adv.hands.secondRingAt * face.k - height / 2
                width: 2 * (face.adv.hands.secondRing + face.adv.hands.secondWidth / 2) * face.k
                height: width
                radius: width / 2
                color: "black"
                border.width: face.adv.hands.secondWidth * face.k
                border.color: face.col("second")
                antialiasing: true
            }
            Rectangle {
                x: -width / 2
                y: -height / 2
                width: face.adv.hands.secondDot * face.k
                height: width
                radius: width / 2
                color: face.col("second")
                antialiasing: true
            }
        }
    }
}
