// Copyright (C) 2026 eos
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Abstract: the layout of Wear OS's Abstract face (watch_face_abstract.xml, AbstractWatchFaceService), our own drawing
 * (A-10). The time as three shapes (preview_abstract.png):
 *  - the hour: Analog's bar in the colour (30 px, round ends);
 *  - the minute: a short white capsule floating near the rim (12.2 px across, r 118-163);
 *  - the seconds: a 23 px dot going round on r 176.5 in the colour's light tone (gly 4, glz 7: gdo.d(), the light ramp,
 *    else the second tone of a two-tone colour; Dial's dot is the same element);
 *  - no hands' middle; Styles None (default), Numerals (1 ... 12 upright in grey, untinted as stock's bitmap); one bulb
 *    low in the middle (Center), empty until a source is chosen (stock gives it none); Seconds on; Color: the long list
 *    of 51, default Charcoal.
 * Always-on: the AP draws it once a minute (no hub drawing of hands yet, A-05), as the other analog faces (eosHubDrawn
 * false). As stock (gma.j's fill at opacity 0): the hour bar becomes its 3 px outline; the minute capsule (as wide:
 * stock gives it no always-on state) and the numerals stay, dimmed by the kit's always-on look; no seconds dot.
 * The numbers are Kit.ABSTRACT and Kit.ANALOG.hands.
 */
EosFace {
    id: face

    eosHubDrawn: false
    readonly property bool eosUsesSeconds: true

    eosOptions: [
        Kit.colorOption("charcoal", Kit.ALL_COLORS),
        Kit.listOption("styles", Kit.ABSTRACT_STYLES, Kit.ABSTRACT_STYLE_NAMES, "none"),
        Kit.boolOption("seconds", true)
    ]
    readonly property var geo: Kit.ABSTRACT
    readonly property var hands: Kit.ANALOG.hands
    readonly property bool awake: blend < 0.5
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    function lit(c) { return awake ? c : Kit.ambientColor(c) }
    // the seconds dot's colour: the light tone, else the second tone of a two-tone colour (role l: Charcoal #A0A3AB)
    readonly property color light: Kit.colorRole(opt("color"), "l", "charcoal")

    // ---- Numerals (grey whatever the colour, as stock draws the bitmap untinted) ----
    Repeater {
        model: face.opt("styles") === "numerals" ? 12 : 0
        delegate: Text {
            id: numeral
            objectName: "eosAbstractNumeral"
            readonly property var at: face.geo.numerals.at[index]
            text: String(index + 1)
            color: face.lit(face.geo.numerals.color)
            renderType: Text.NativeRendering
            font.family: Kit.FONT
            font.weight: Font.Medium
            font.pixelSize: Math.round(face.geo.numerals.size * face.k)
            // the ink's middle on the bitmap's
            x: at[0] * face.k - (ink.tightBoundingRect.x + ink.tightBoundingRect.width / 2)
            y: at[1] * face.k - Kit.DIGIT_CENTER * font.pixelSize
            TextMetrics { id: ink; font: numeral.font; text: numeral.text }
        }
    }

    // ---- the slot ----
    EosSlot {
        owner: face; slotId: "center"; shape: "bulb"; defaultSource: "empty"; spec: face.geo.bulb
    }

    // ---- the hour: Analog's bar; always-on its outline ----
    Item {
        objectName: "eosAbstractHourHand"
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
            color: face.awake ? face.accent : "transparent"
            border.width: face.awake ? 0 : Kit.PACIFIC.hourOutline * face.k
            border.color: face.lit(face.accent)
            antialiasing: true
        }
    }
    // ---- the minute: a short capsule near the rim ----
    Item {
        objectName: "eosAbstractMinute"
        readonly property real w: face.geo.minute.width * face.k
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        rotation: Kit.minuteAngle(face.minute, face.second)
        Rectangle {
            x: -width / 2
            y: -face.geo.minute.to * face.k
            width: parent.w
            height: (face.geo.minute.to - face.geo.minute.from) * face.k
            radius: width / 2
            color: face.lit(face.white)
            antialiasing: true
        }
    }
    // ---- the seconds: a dot going round ----
    Item {
        id: secondHand
        objectName: "eosAbstractSecond"
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        visible: face.awake
        rotation: Kit.secondAngle(face.second, 0)
        Rectangle {
            x: -width / 2
            y: -(face.geo.second.at * face.k + height / 2)
            width: face.geo.second.d * face.k
            height: width
            radius: width / 2
            color: face.light
            antialiasing: true
        }
    }
}
