// Copyright (C) 2026 eos
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Analog: the layout of Wear OS's Analog face (watch_face_analogclassic.xml, AnalogClassicWatchFaceService), our own
 * drawing (A-10). A minimal analog face (preview_analogclassic.png):
 *  - a thick bar in the colour for the hour (30 px, round ends), a white minute hand (7 px), a thin second hand in the
 *    colour's dark tone over a dot of it;
 *  - one bulb low in the middle (Center: Heart rate);
 *  - Styles None (default), Numerals I (small numerals and a tick every minute), Numerals II (larger grey numerals),
 *    Dashes (12 dashes), Dots I (4 dots); they are white or grey whatever the colour, as stock draws the bitmaps
 *    untinted; Seconds on; Color: the long list of 51, default Ocean.
 * Always-on: the AP draws it once a minute (no hub drawing of hands yet, A-05), as the other analog faces
 * (eosHubDrawn false). As stock (gma.j: the hour hand's fill at opacity 0, gla 17), the hour hand is its outline, 3 px
 * in the colour with the inside black at 40 %, as wide as awake; the minute hand thin, the second hand goes; the kit's
 * always-on look dims them (Kit.AMBIENT_DIM), the style's marks and the bulb dim.
 * The numbers are Kit.ANALOG.
 */
EosFace {
    id: face

    eosHubDrawn: false
    readonly property bool eosUsesSeconds: true

    eosOptions: [
        Kit.colorOption("ocean", Kit.ALL_COLORS),
        Kit.listOption("styles", Kit.ANALOG_STYLES, Kit.ANALOG_STYLE_NAMES, "none"),
        Kit.boolOption("seconds", true)
    ]
    readonly property var geo: Kit.ANALOG
    readonly property string style: opt("styles")
    readonly property bool awake: blend < 0.5
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    // the always-on look: the kit's (Kit.AMBIENT_DIM, Kit.HAND_AMBIENT_WIDTH)
    readonly property real thin: awake ? 1 : Kit.HAND_AMBIENT_WIDTH
    function lit(c) { return awake ? c : Kit.ambientColor(c) }
    // the colour's dark tone (role d: the dark ramp, the second tone of a two-tone one)
    readonly property color dark: Kit.colorRole(opt("color"), "d", "ocean")

    // ---- the style's marks (white or grey, dimmed always-on) ----
    Item {
        objectName: "eosAnalogMarks"
        anchors.fill: parent
        opacity: face.awake ? 1 : Kit.AMBIENT_SLOT_ALPHA
        // Numerals I and II: 1 ... 12 upright
        Repeater {
            model: face.style === "numerals1" || face.style === "numerals2" ? 12 : 0
            delegate: Text {
                objectName: "eosAnalogNumeral"
                readonly property var g: face.style === "numerals1" ? face.geo.numerals1 : face.geo.numerals2
                readonly property real a: (index + 1) * 30 * Math.PI / 180
                text: String(index + 1)
                color: face.style === "numerals1" ? "white" : g.color
                opacity: face.style === "numerals1" ? g.alpha : 1
                renderType: Text.NativeRendering
                font.family: Kit.FONT
                font.pixelSize: Math.round(g.size * face.k)
                x: face.cx + g.radius * face.k * Math.sin(a) - width / 2
                y: face.cy - g.radius * face.k * Math.cos(a) - Kit.DIGIT_CENTER * font.pixelSize
            }
        }
        // Numerals I: a tick every minute, longer at the hours
        Repeater {
            model: face.style === "numerals1" ? 60 : 0
            delegate: Item {
                objectName: index % 5 === 0 ? "eosAnalogHourTick" : "eosAnalogMinuteTick"
                readonly property bool hour: index % 5 === 0
                readonly property var span: hour ? face.geo.numerals1.hour : face.geo.numerals1.minute
                x: face.cx
                y: face.cy
                width: 0
                height: 0
                rotation: index * 6
                Rectangle {
                    x: -width / 2
                    y: -parent.span[1] * face.k
                    width: (parent.hour ? face.geo.numerals1.hourWidth : face.geo.numerals1.minuteWidth) * face.k
                    height: (parent.span[1] - parent.span[0]) * face.k
                    color: "white"
                    opacity: face.geo.numerals1.alpha
                    antialiasing: true
                }
            }
        }
        // Dashes: 12
        Repeater {
            model: face.style === "dashes" ? 12 : 0
            delegate: Item {
                objectName: "eosAnalogDash"
                x: face.cx
                y: face.cy
                width: 0
                height: 0
                rotation: index * 30
                Rectangle {
                    x: -width / 2
                    y: -face.geo.dashes.r[1] * face.k
                    width: face.geo.dashes.width * face.k
                    height: (face.geo.dashes.r[1] - face.geo.dashes.r[0]) * face.k
                    color: "white"
                    antialiasing: true
                }
            }
        }
        // Dots I: 4
        Repeater {
            model: face.style === "dots" ? 4 : 0
            delegate: Rectangle {
                objectName: "eosAnalogDot"
                readonly property real a: index * 90 * Math.PI / 180
                width: face.geo.dots.d * face.k
                height: width
                radius: width / 2
                color: "white"
                antialiasing: true
                x: face.cx + face.geo.dots.r * face.k * Math.sin(a) - width / 2
                y: face.cy - face.geo.dots.r * face.k * Math.cos(a) - height / 2
            }
        }
    }

    // ---- the slot ----
    EosSlot {
        owner: face; slotId: "center"; shape: "bulb"; defaultSource: "heartrate"; spec: face.geo.bulb
    }

    // ---- the hands ----
    // a bar from the middle out to `length` px, `w` px wide, round ends; with an `outline` (px) only its outline in the
    // colour, the inside black at `inside`
    component Bar: Item {
        id: bar
        property real length: 100
        property real w: 8
        property color color: "white"
        property real outline: 0
        property real inside: 0
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        Rectangle {
            x: -width / 2
            y: -(bar.length * face.k + width / 2)
            width: Math.max(1, bar.w * face.k)
            height: bar.length * face.k + width
            radius: width / 2
            color: bar.outline > 0 ? Qt.rgba(0, 0, 0, bar.inside) : bar.color
            border.width: bar.outline * face.k
            border.color: bar.color
            antialiasing: true
        }
    }
    // the hour: a 30 px bar in the colour; always-on its outline (Kit.ANALOG: gma.j, gly 10/11, gla 17, glx 17)
    Bar {
        objectName: "eosAnalogHourHand"
        length: face.geo.hands.hour
        w: face.geo.hands.hourWidth
        outline: face.awake ? 0 : face.geo.hands.hourOutline
        inside: face.geo.hands.hourInside
        color: face.lit(face.accent)
        rotation: Kit.hourAngle(face.hour24, face.minute)
    }
    Bar {
        objectName: "eosAnalogMinuteHand"
        length: face.geo.hands.minute
        w: face.geo.hands.minuteWidth * face.thin
        color: face.lit(face.white)
        rotation: Kit.minuteAngle(face.minute, face.second)
    }
    Item {
        id: secondHand
        objectName: "eosAnalogSecondHand"
        x: face.cx
        y: face.cy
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
