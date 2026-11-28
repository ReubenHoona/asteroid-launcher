// Copyright (C) 2026 eos
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Radial: the layout of Wear OS's Radial face (watch_face_timeintime.xml, TimeInTimeWatchFaceService), our own drawing
 * (A-10). A small filled dial at the left with its own hands, three bulbs down the right (preview_timeintime.png):
 *  - the dial: centre (126, 192), r 116 px, filled with the colour at 15 %; the hour a capsule in the colour, the
 *    minute white, the seconds thin in the colour's dark tone over a dot of it;
 *  - bulbs: Top Weather, Center Date and month, Bottom Heart rate;
 *  - Styles None (default), Numerals (grey 1 ... 12 in the dial), Dashes I (12 dashes), Dashes II (and a tick each
 *    minute), white or grey whatever the colour, as stock's bitmaps; Seconds on; Color: the 35, default Bubble Gum.
 * Always-on: the dial is an outline (5.7 px) instead of the fill (gqn "circularborder-frame-stroke-ambient"); the AP
 * draws it once a minute (no hub drawing of hands yet, A-05), as the other analog faces (eosHubDrawn false): the
 * hands thin and dim, the second hand goes, the style's marks and the bulbs dim.
 * The numbers are Kit.RADIAL.
 */
EosFace {
    id: face

    eosHubDrawn: false
    readonly property bool eosUsesSeconds: true

    eosOptions: [
        Kit.colorOption("bubble-gum"),
        Kit.listOption("styles", Kit.RADIAL_STYLES, Kit.RADIAL_STYLE_NAMES, "none"),
        Kit.boolOption("seconds", true)
    ]
    readonly property var geo: Kit.RADIAL
    readonly property string style: opt("styles")
    readonly property bool awake: blend < 0.5
    // the dial's centre on this screen
    readonly property real dx: geo.dial.cx * k
    readonly property real dy: geo.dial.cy * k
    readonly property real thin: awake ? 1 : Kit.HAND_AMBIENT_WIDTH
    function lit(c) { return awake ? c : Kit.ambientColor(c) }
    readonly property color dark: Kit.colorRole(opt("color"), "d", "bubble-gum")

    // ---- the dial: filled awake, an outline always-on ----
    Rectangle {
        objectName: "eosRadialDial"
        x: face.dx - width / 2
        y: face.dy - height / 2
        width: 2 * face.geo.dial.r * face.k
        height: width
        radius: width / 2
        // the colour at 15 % as stock paints it (alpha 38/255 over the black)
        color: face.awake ? Qt.rgba(face.accent.r, face.accent.g, face.accent.b, Math.round(face.geo.dial.fill * 255) / 255)
                          : "transparent"
        border.width: face.awake ? 0 : face.geo.dial.ring * face.k
        border.color: face.accentAmbient
        antialiasing: true
    }

    // ---- the style's marks in the dial ----
    Item {
        objectName: "eosRadialMarks"
        anchors.fill: parent
        opacity: face.awake ? 1 : Kit.AMBIENT_SLOT_ALPHA
        Repeater {
            model: face.style === "numerals" ? 12 : 0
            delegate: Text {
                objectName: "eosRadialNumeral"
                readonly property real a: (index + 1) * 30 * Math.PI / 180
                text: String(index + 1)
                color: face.geo.numerals.color
                renderType: Text.NativeRendering
                font.family: Kit.FONT
                font.pixelSize: Math.round(face.geo.numerals.size * face.k)
                x: face.dx + face.geo.numerals.radius * face.k * Math.sin(a) - width / 2
                y: face.dy - face.geo.numerals.radius * face.k * Math.cos(a) - Kit.DIGIT_CENTER * font.pixelSize
            }
        }
        Repeater {
            model: face.style === "dashes1" ? 12 : face.style === "dashes2" ? 60 : 0
            delegate: Item {
                readonly property bool hour: face.style === "dashes1" || index % 5 === 0
                readonly property var span: hour ? face.geo.dashes.r : face.geo.dashes.minute
                objectName: hour ? "eosRadialDash" : "eosRadialTick"
                x: face.dx
                y: face.dy
                width: 0
                height: 0
                rotation: face.style === "dashes1" ? index * 30 : index * 6
                Rectangle {
                    x: -width / 2
                    y: -parent.span[1] * face.k
                    width: (parent.hour ? face.geo.dashes.width : face.geo.dashes.minuteWidth) * face.k
                    height: (parent.span[1] - parent.span[0]) * face.k
                    color: "white"
                    antialiasing: true
                }
            }
        }
    }

    // ---- the slots ----
    EosSlot {
        owner: face; slotId: "top"; shape: "bulb"; defaultSource: "weather"; spec: face.geo.top
    }
    EosSlot {
        owner: face; slotId: "center"; shape: "bulb"; defaultSource: "datemonth"; spec: face.geo.center
    }
    EosSlot {
        owner: face; slotId: "bottom"; shape: "bulb"; defaultSource: "heartrate"; spec: face.geo.bottom
    }

    // ---- the hands, on the dial's centre ----
    // a bar from the centre out to `length` px, `w` px wide, round ends
    component Bar: Item {
        id: bar
        property real length: 60
        property real w: 8
        property color color: "white"
        x: face.dx
        y: face.dy
        width: 0
        height: 0
        Rectangle {
            x: -width / 2
            y: -(bar.length * face.k + width / 2)
            width: Math.max(1, bar.w * face.k)
            height: bar.length * face.k + width
            radius: width / 2
            color: bar.color
            antialiasing: true
        }
    }
    Bar {
        objectName: "eosRadialHourHand"
        length: face.geo.hands.hour
        w: face.geo.hands.hourWidth * face.thin
        color: face.lit(face.accent)
        rotation: Kit.hourAngle(face.hour24, face.minute)
    }
    Bar {
        objectName: "eosRadialMinuteHand"
        length: face.geo.hands.minute
        w: face.geo.hands.minuteWidth * face.thin
        color: face.lit(face.white)
        rotation: Kit.minuteAngle(face.minute, face.second)
    }
    Item {
        id: secondHand
        objectName: "eosRadialSecondHand"
        x: face.dx
        y: face.dy
        width: 0
        height: 0
        visible: face.awake
        rotation: Kit.secondAngle(face.second, 0)
        Rectangle {
            x: -width / 2
            y: -face.geo.hands.second * face.k
            width: face.geo.hands.secondWidth * face.k
            height: face.geo.hands.second * face.k
            color: face.dark
            antialiasing: true
        }
        Rectangle {
            x: -width / 2
            y: -height / 2
            width: face.geo.hands.dot * face.k
            height: width
            radius: width / 2
            color: face.dark
            antialiasing: true
        }
    }
}
