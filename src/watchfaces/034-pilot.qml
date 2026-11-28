// Copyright (C) 2026 eos
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Pilot: the layout of Wear OS's Pilot face (watch_face_pilot.xml, PilotWatchFaceService), our own drawing (A-10). A
 * pilot's analog face (preview_pilot.png):
 *  - all twelve numerals in the colour (PilotTextElement): the layout's set large and wide (12, 6, 9 in Date), the
 *    others small and turned along the dial; the layout leaves out the ones where the date or a bulb goes;
 *  - a date window at 3 (Date): an outline in the colour, the day in two white digits;
 *  - a ring of ticks in the colour: Dots (a tick each minute, bars at the hours, dots at the quarters) or Dashes (bars
 *    at every hour);
 *  - a hollow hour hand (an outline in the colour), Analog's white minute hand, the second hand in the colour's dark
 *    tone;
 *  - Layout Date (default), Numerals (12, 3, 6, 9 large), Info I (bulbs left and right: Weather, Date and month),
 *    Info II (four bulbs: Weather, Health, Date and month, Steps); Styles Dots (default), Dashes; Seconds on; Color:
 *    the 35, default Sage.
 * Always-on: the AP draws it once a minute (no hub drawing of hands yet, A-05), as the other analog faces (eosHubDrawn
 * false). As stock, the numerals, the window and the ticks stay, the hour hand is the same outline; the kit's
 * always-on look dims them (Kit.AMBIENT_DIM), the minute hand thin and dim, no second hand.
 * The numbers are Kit.pilot, Kit.PILOT and Kit.ANALOG.hands.
 */
EosFace {
    id: face

    eosHubDrawn: false
    readonly property bool eosUsesSeconds: true

    eosOptions: [
        Kit.colorOption("sage"),
        Kit.listOption("layout", Kit.PILOT_LAYOUTS, Kit.PILOT_LAYOUT_NAMES, "date"),
        Kit.listOption("styles", Kit.PILOT_STYLES, Kit.PILOT_STYLE_NAMES, "dots"),
        Kit.boolOption("seconds", true)
    ]
    readonly property var g: Kit.pilot(opt("layout"))
    readonly property var geo: Kit.PILOT
    readonly property var hands: Kit.ANALOG.hands
    readonly property string style: opt("styles")
    readonly property bool awake: blend < 0.5
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real thin: awake ? 1 : Kit.HAND_AMBIENT_WIDTH
    function lit(c) { return awake ? c : Kit.ambientColor(c) }
    readonly property color dark: Kit.colorRole(opt("color"), "d", "sage")

    // ---- the ticks (tinted with the colour) ----
    Repeater {
        model: 60
        delegate: Item {
            readonly property bool hour: index % 5 === 0
            readonly property bool quarter: index % 15 === 0
            readonly property bool dot: quarter && face.style === "dots"
            readonly property var spec: face.style === "dots" ? face.geo.dots : face.geo.dashes
            readonly property var span: hour ? spec.hour : spec.minute
            objectName: dot ? "eosPilotDot" : hour ? "eosPilotHourBar" : "eosPilotTick"
            x: face.cx
            y: face.cy
            width: 0
            height: 0
            rotation: index * 6
            Rectangle {
                readonly property real w: (parent.dot ? face.geo.dots.dot : parent.hour ? parent.spec.hourWidth : parent.spec.minuteWidth) * face.k
                x: -w / 2
                y: parent.dot ? -(face.geo.dots.dotRadius * face.k + w / 2) : -parent.span[1] * face.k
                width: w
                height: parent.dot ? w : (parent.span[1] - parent.span[0]) * face.k
                radius: parent.hour ? w / 2 : 0
                color: face.lit(face.accent)
                antialiasing: true
            }
        }
    }

    // ---- the numerals (in the colour) ----
    Repeater {
        model: face.g.numerals
        delegate: EosNumeral {
            objectName: "eosPilotNumeral"
            readonly property bool large: modelData.large
            readonly property var spec: large ? face.geo.large : face.geo.small
            readonly property real a: (modelData.n % 12) * 30 * Math.PI / 180
            readonly property real rx: !large && face.g.far ? spec.farRx : spec.rx
            readonly property real ry: !large && face.g.far ? spec.farRy : spec.ry
            // PilotTextElement centres the numeral's ink on the ellipse
            x: face.cx + rx * face.k * Math.sin(a)
            y: face.cy - ry * face.k * Math.cos(a)
            text: String(modelData.n)
            size: spec.size * face.k
            weight: large ? Font.Normal : Font.Medium
            color: face.lit(face.accent)
            metrics: large ? Kit.GS_DIGITS.pilotLarge : Kit.GS_DIGITS.pilotSmall
            turn: Kit.pilotTurn(modelData.n)
        }
    }

    // ---- the date window (Date) ----
    Rectangle {
        objectName: "eosPilotWindow"
        readonly property var b: face.g.window
        readonly property real s: face.geo.window.stroke * face.k
        visible: b !== null
        // the outline on the box's edge
        x: b ? b.x * face.k - s / 2 : 0
        y: b ? b.y * face.k - s / 2 : 0
        width: b ? b.w * face.k + s : 0
        height: b ? b.h * face.k + s : 0
        radius: face.geo.window.radius * face.k
        color: "transparent"
        border.width: s
        border.color: face.lit(face.accent)
        antialiasing: true
        // StandardDateElement: the day of the month in two white digits, centred
        EosNumeral {
            objectName: "eosPilotDate"
            x: parent.width / 2
            y: parent.height / 2
            text: (face.now.getDate() < 10 ? "0" : "") + face.now.getDate()
            size: face.geo.window.size * face.k
            weight: Font.Bold
            color: face.lit(face.white)
            metrics: Kit.GS_DIGITS.date
        }
    }

    // ---- the slots (Info I, Info II) ----
    EosSlot {
        owner: face; slotId: "left"; shape: "bulb"; defaultSource: "weather"
        spec: face.g.bulbs ? face.g.bulbs.left : null; eosActive: spec !== null
    }
    EosSlot {
        owner: face; slotId: "right"; shape: "bulb"; defaultSource: "datemonth"
        spec: face.g.bulbs ? face.g.bulbs.right : null; eosActive: spec !== null
    }
    EosSlot {
        owner: face; slotId: "top"; shape: "bulb"; defaultSource: "health"
        spec: face.g.bulbs && face.g.bulbs.top ? face.g.bulbs.top : null; eosActive: spec !== null
    }
    EosSlot {
        owner: face; slotId: "bottom"; shape: "bulb"; defaultSource: "steps"
        spec: face.g.bulbs && face.g.bulbs.bottom ? face.g.bulbs.bottom : null; eosActive: spec !== null
    }

    // ---- the hands ----
    // the hour: a hollow capsule (glx 16, 17), the outline in the colour, the inside black at 40 %
    Item {
        objectName: "eosPilotHourHand"
        readonly property var h: face.geo.hour
        readonly property color color: face.lit(face.accent)
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        rotation: Kit.hourAngle(face.hour24, face.minute)
        Rectangle {
            x: -width / 2
            y: -(parent.h.length * face.k + width / 2)
            width: parent.h.width * face.k
            height: parent.h.length * face.k + width
            radius: width / 2
            color: Qt.rgba(0, 0, 0, parent.h.inside)
            border.width: parent.h.stroke * face.k
            border.color: parent.color
            antialiasing: true
        }
    }
    // Analog's minute hand: white, round ends
    Item {
        objectName: "eosPilotMinuteHand"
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
        objectName: "eosPilotSecondHand"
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
