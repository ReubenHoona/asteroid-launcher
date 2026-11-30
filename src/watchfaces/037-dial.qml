// Copyright (C) 2026 eos-mainline contributors
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Dial: the layout of Wear OS's Dial face (watch_face_maniinvolo.xml, ManiInVoloWatchFaceService), our own drawing
 * (A-10). "Hands in flight" (preview_maniinvolo.png):
 *  - the hour: Pilot's hollow capsule (glx 8), a 3 px outline in the colour, black at 40 % inside;
 *  - the minute: Abstract's short white capsule floating near the rim (glx 11);
 *  - the seconds: Abstract's dot going round the rim (glx 15), in the colour's light tone (gdo.d());
 *  - four bulbs at Classic's places: Weather, Health, Date and month, Steps;
 *  - Styles: the minutes' numbers round the rim, turned along it (Numerals I: 00, 05 ... 55, the default; Numerals II:
 *    00, 10 ... 50), Numerals III (1 ... 12 upright, Abstract's bitmap), None; grey, untinted as stock's bitmaps;
 *  - Color: the 35, default Pear; Seconds on.
 * Always-on: the AP draws it once a minute (no hub drawing of hands yet, A-05), as the other analog faces (eosHubDrawn
 * false). As stock (the hollow hand has no fill to drop, the capsule and the bitmaps no always-on state): the hour hand
 * keeps its outline, the minute capsule its width, the numerals stay, all dimmed by the kit's always-on look; no seconds
 * dot. The numbers are Kit.DIAL, Kit.PILOT.hour and Kit.ABSTRACT.
 */
EosFace {
    id: face

    eosHubDrawn: false
    readonly property bool eosUsesSeconds: true

    eosOptions: [
        Kit.colorOption("pear"),
        Kit.listOption("styles", Kit.DIAL_STYLES, Kit.DIAL_STYLE_NAMES, "numerals1"),
        Kit.boolOption("seconds", true)
    ]
    readonly property var geo: Kit.DIAL
    readonly property var abstractGeo: Kit.ABSTRACT
    readonly property string style: opt("styles")
    readonly property bool awake: blend < 0.5
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    function lit(c) { return awake ? c : Kit.ambientColor(c) }
    // the seconds dot's colour: the light tone, else the second tone (Pear #E5FFC5)
    readonly property color light: Kit.colorRole(opt("color"), "l", "pear")

    // the numerals of the style: [{text, at: [x, y] of the ink's middle, turn}]
    readonly property var numerals: {
        var out = []
        var i
        if (style === "numerals1" || style === "numerals2") {
            var step = style === "numerals1" ? geo.wrap.step1 : geo.wrap.step2
            for (var m = 0; m < 60; m += step) {
                var a = m * Math.PI / 30
                out.push({ text: Kit.pad2(m), at: [192 + geo.wrap.radius * Math.sin(a), 192 - geo.wrap.radius * Math.cos(a)],
                           turn: Kit.dialTurn(m * 6) })
            }
        } else if (style === "numerals3") {
            for (i = 0; i < 12; i++)
                out.push({ text: String(i + 1), at: abstractGeo.numerals.at[i], turn: 0 })
        }
        return out
    }

    // ---- the numerals (grey whatever the colour, as stock draws the bitmaps untinted) ----
    Repeater {
        model: face.numerals
        delegate: Item {
            x: modelData.at[0] * face.k
            y: modelData.at[1] * face.k
            width: 0
            height: 0
            rotation: modelData.turn
            Text {
                id: numeral
                objectName: "eosDialNumeral"
                text: modelData.text
                color: face.lit(face.geo.wrap.color)
                renderType: Text.NativeRendering
                font.family: Kit.FONT
                font.weight: Font.Medium
                font.pixelSize: Math.round(face.geo.wrap.size * face.k)
                // the ink's middle on the holder's origin
                x: -(ink.tightBoundingRect.x + ink.tightBoundingRect.width / 2)
                y: -Kit.DIGIT_CENTER * font.pixelSize
                TextMetrics { id: ink; font: numeral.font; text: numeral.text }
            }
        }
    }

    // ---- the slots ----
    EosSlot {
        owner: face; slotId: "left"; shape: "bulb"; defaultSource: "weather"; spec: face.geo.left
    }
    EosSlot {
        owner: face; slotId: "top"; shape: "bulb"; defaultSource: "health"; spec: face.geo.top
    }
    EosSlot {
        owner: face; slotId: "right"; shape: "bulb"; defaultSource: "datemonth"; spec: face.geo.right
    }
    EosSlot {
        owner: face; slotId: "bottom"; shape: "bulb"; defaultSource: "steps"; spec: face.geo.bottom
    }

    // ---- the hour: Pilot's hollow capsule (glx 16, 17), the outline in the colour, black at 40 % inside ----
    Item {
        objectName: "eosDialHourHand"
        readonly property var h: Kit.PILOT.hour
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
            border.color: face.lit(face.accent)
            antialiasing: true
        }
    }
    // ---- the minute: Abstract's short capsule near the rim ----
    Item {
        objectName: "eosDialMinute"
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        rotation: Kit.minuteAngle(face.minute, face.second)
        Rectangle {
            x: -width / 2
            y: -face.abstractGeo.minute.to * face.k
            width: face.abstractGeo.minute.width * face.k
            height: (face.abstractGeo.minute.to - face.abstractGeo.minute.from) * face.k
            radius: width / 2
            color: face.lit(face.white)
            antialiasing: true
        }
    }
    // ---- the seconds: a dot going round ----
    Item {
        id: secondHand
        objectName: "eosDialSecond"
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        visible: face.awake
        rotation: Kit.secondAngle(face.second, 0)
        Rectangle {
            x: -width / 2
            y: -(face.abstractGeo.second.at * face.k + height / 2)
            width: face.abstractGeo.second.d * face.k
            height: width
            radius: width / 2
            color: face.light
            antialiasing: true
        }
    }
}
