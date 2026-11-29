// Copyright (C) 2026 eos
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Pilot Bold: the layout of Wear OS's Pilot Bold face (watch_face_pilotbold.xml, PilotBoldWatchFaceService), our own
 * drawing (A-10). A pilot's analog face (preview_pilotbold.png):
 *  - bold numerals at the quarters in the colour (PilotBoldTextElement: the layout leaves out the one where the date
 *    or a bulb goes; a wide Google Sans, drawn digit by digit in Roboto to stock's places and widths, EosNumeral), a
 *    date window at 3 (an outline in the colour, the day in two white digits, StandardDateElement), a ring of dashes:
 *    a tick each minute, bars at the hours (tickstyle_cardinal_iv, in the colour);
 *  - Analog's hands (the same stock hands): a thick bar in the colour for the hour, a white minute hand, the second
 *    hand in the colour's dark tone;
 *  - Layout Date (default), Numerals (12, 3, 6, 9), Info I (a bulb at the bottom: Weather), Info II (bulbs left and
 *    right: Weather, Date and month); Styles Dashes (default), None; Seconds on; Color: the 35, default Sage.
 * Always-on: the AP draws it once a minute (no hub drawing of hands yet, A-05), as the other analog faces (eosHubDrawn
 * false): the numerals thin (stock's wght 200 typeface) and dim, the date window goes, the bars become outlines, the
 * hour hand its outline as stock (gma.j: the fill at opacity 0, gla 17), the minute hand thin and dim, no second hand.
 * The numbers are Kit.pilotBold, Kit.PILOT_BOLD and Kit.ANALOG.hands.
 */
EosFace {
    id: face

    eosHubDrawn: false
    readonly property bool eosUsesSeconds: true

    eosOptions: [
        Kit.colorOption("sage"),
        Kit.listOption("layout", Kit.PILOT_BOLD_LAYOUTS, Kit.PILOT_BOLD_LAYOUT_NAMES, "date"),
        Kit.listOption("styles", Kit.PILOT_BOLD_STYLES, Kit.PILOT_BOLD_STYLE_NAMES, "dashes"),
        Kit.boolOption("seconds", true)
    ]
    readonly property var g: Kit.pilotBold(opt("layout"))
    readonly property var geo: Kit.PILOT_BOLD
    readonly property var hands: Kit.ANALOG.hands
    readonly property bool awake: blend < 0.5
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    readonly property real thin: awake ? 1 : Kit.HAND_AMBIENT_WIDTH
    function lit(c) { return awake ? c : Kit.ambientColor(c) }
    readonly property color dark: Kit.colorRole(opt("color"), "d", "sage")

    // ---- the dashes ----
    Repeater {
        model: face.opt("styles") === "dashes" ? 60 : 0
        delegate: Item {
            readonly property bool hour: index % 5 === 0
            readonly property bool quarter: index % 15 === 0
            readonly property var span: quarter ? face.geo.dashes.quarter : hour ? face.geo.dashes.hour : face.geo.dashes.minute
            objectName: quarter ? "eosPilotQuarterBar" : hour ? "eosPilotHourBar" : "eosPilotTick"
            x: face.cx
            y: face.cy
            width: 0
            height: 0
            rotation: index * 6
            Rectangle {
                x: -width / 2
                y: -parent.span[1] * face.k
                width: (parent.hour ? face.geo.dashes.hourWidth : face.geo.dashes.minuteWidth) * face.k
                height: (parent.span[1] - parent.span[0]) * face.k
                radius: parent.hour ? width / 2 : 0
                // always-on the bars are outlines (tickstyle_cardinal_iv_ambient)
                color: !parent.hour || face.awake ? face.lit(face.accent) : "transparent"
                border.width: parent.hour && !face.awake ? 1.5 * face.k : 0
                border.color: face.accentAmbient
                opacity: parent.hour ? 1 : face.geo.dashes.minuteAlpha
                antialiasing: true
            }
        }
    }

    // ---- the numerals ----
    Repeater {
        model: face.g.numerals
        delegate: EosNumeral {
            objectName: "eosPilotNumeral"
            readonly property real a: (modelData % 12) * 30 * Math.PI / 180
            // PilotBoldTextElement centres the numeral's ink on the ellipse
            x: face.cx + face.geo.numerals.rx * face.k * Math.sin(a)
            y: face.cy - face.geo.numerals.ry * face.k * Math.cos(a)
            text: String(modelData)
            size: face.geo.numerals.size * face.k
            weight: face.awake ? Font.Medium : Font.Light
            color: face.awake ? face.accent : face.accentAmbient
            metrics: face.awake ? Kit.GS_DIGITS.pilotBold : Kit.GS_DIGITS.pilotBoldAmbient
        }
    }

    // ---- the date window (Date) ----
    Rectangle {
        objectName: "eosPilotWindow"
        visible: face.g.window !== null && face.awake
        x: face.g.window ? face.g.window.x * face.k : 0
        y: face.g.window ? face.g.window.y * face.k : 0
        width: face.g.window ? face.g.window.w * face.k : 0
        height: face.g.window ? face.g.window.h * face.k : 0
        radius: face.geo.window.radius * face.k
        color: "transparent"
        border.width: face.geo.window.stroke * face.k
        border.color: face.accent
        antialiasing: true
        // StandardDateElement: the day of the month in two white digits (a 0 before days 1-9), centred
        EosNumeral {
            objectName: "eosPilotDate"
            x: parent.width / 2
            y: parent.height / 2
            text: (face.now.getDate() < 10 ? "0" : "") + face.now.getDate()
            size: face.geo.window.size * face.k
            weight: Font.Bold
            color: face.white
            metrics: Kit.GS_DIGITS.date
        }
    }

    // ---- the slots (Info I, Info II) ----
    EosSlot {
        owner: face; slotId: "center"; shape: "bulb"; defaultSource: "weather"
        spec: face.g.bulbs && face.g.bulbs.center ? face.g.bulbs.center : null; eosActive: spec !== null
    }
    EosSlot {
        owner: face; slotId: "left"; shape: "bulb"; defaultSource: "weather"
        spec: face.g.bulbs && face.g.bulbs.left ? face.g.bulbs.left : null; eosActive: spec !== null
    }
    EosSlot {
        owner: face; slotId: "right"; shape: "bulb"; defaultSource: "datemonth"
        spec: face.g.bulbs && face.g.bulbs.right ? face.g.bulbs.right : null; eosActive: spec !== null
    }

    // ---- the hands (Analog's) ----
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
        objectName: "eosPilotHourHand"
        length: face.hands.hour
        w: face.hands.hourWidth
        outline: face.awake ? 0 : face.hands.hourOutline
        inside: face.hands.hourInside
        color: face.lit(face.accent)
        rotation: Kit.hourAngle(face.hour24, face.minute)
    }
    Bar {
        objectName: "eosPilotMinuteHand"
        length: face.hands.minute
        w: face.hands.minuteWidth * face.thin
        color: face.lit(face.white)
        rotation: Kit.minuteAngle(face.minute, face.second)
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
