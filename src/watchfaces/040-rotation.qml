// Copyright (C) 2026 eos-mainline contributors
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Rotation: the layout of Wear OS's Rotation face (watch_face_rotation.xml, RotationWatchFaceService), our own drawing
 * (A-10) (preview_rotation.png):
 *  - a wide hour hand with the date on it ("MAY 24", stock's best "MMMd" pattern) and a wide minute hand with the
 *    weekday ("THURSDAY"), each text across its hand, reading outwards on one half of the dial and inwards on the other so
 *    it is never upside down (HandTextAnimationElement: the minute's from :05 to :35, the hour's from 1 to 7 o'clock);
 *  - a thin second hand with a tail and a disc at the middle;
 *  - twelve faint indices (at 30 %) and, where the second hand is, a disc with that hour's numeral (stock's indices
 *    Lottie), moving on every 5 s;
 *  - Layout Max (four bulbs: Heart rate, Weather, Steps, Health), Indices (default), Minimal (no indices);
 *  - Color: its own six colourways, then the 35 (Kit.rotationColors).
 * Stock's texts slide and turn over a few seconds when they flip; ours flip at once. Stock's index Lottie morphs; ours
 * steps. The texts are Roboto Black drawn 1.2 times wider (stock's is a wide Google face): THURSDAY as long as stock's.
 * Always-on: the AP draws it once a minute (no hub drawing of hands, A-05; eosHubDrawn false). As stock (gpf 16, 17;
 * gpc 19, 20): each hand is black with a 2 px outline, its text in the outline's colour; the indices stay; no disc, no
 * second hand; all dimmed by the kit's always-on look.
 */
EosFace {
    id: face

    eosHubDrawn: false
    readonly property bool eosUsesSeconds: true
    seedColor: colors.seed

    eosOptions: [
        Kit.colorOption("skyrise", Kit.ROTATION_COLORS),
        Kit.listOption("layout", Kit.ROTATION_LAYOUTS, Kit.ROTATION_LAYOUT_NAMES, "indices")
    ]
    readonly property var geo: Kit.ROTATION
    readonly property var colors: Kit.rotationColors(opt("color"))
    readonly property string layout: opt("layout")
    readonly property bool awake: blend < 0.5
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    function lit(c) { return awake ? c : Kit.ambientColor(c) }
    readonly property string dateText: Kit.rotationDateText(now, Qt.locale())
    readonly property string dayText: Qt.locale().dayName(now.getDay(), Locale.LongFormat).toUpperCase()

    // ---- the indices (not in Minimal) ----
    Repeater {
        model: 12
        delegate: Item {
            objectName: "eosRotationTick"
            visible: face.layout !== "minimal"
            x: face.cx
            y: face.cy
            width: 0
            height: 0
            rotation: index * 30
            Rectangle {
                x: -width / 2
                y: -face.geo.ticks.to * face.k
                width: face.geo.ticks.width * face.k
                height: (face.geo.ticks.to - face.geo.ticks.from) * face.k
                radius: width / 2
                color: face.lit(face.colors.ticksShown)
                antialiasing: true
            }
        }
    }

    // ---- the disc at the second hand's hour ----
    Item {
        id: disc
        objectName: "eosRotationDisc"
        readonly property int hour: Kit.rotationDiscHour(face.second)
        readonly property string numeral: String(hour === 0 ? 12 : hour)
        readonly property color color: face.colors.disc
        visible: face.awake
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        rotation: hour * 30
        Rectangle {
            x: -width / 2
            y: -(face.geo.disc.at * face.k + height / 2)
            width: 2 * face.geo.disc.r * face.k
            height: width
            radius: width / 2
            color: disc.color
            antialiasing: true
            Text {
                id: discNumeral
                text: disc.numeral
                color: "#000000"
                font.family: Kit.FONT
                font.weight: Font.Black
                font.italic: true
                font.pixelSize: Math.round(face.geo.disc.numeral * face.k)
                // the ink's middle on the disc's, upright
                x: parent.width / 2 - (numeralInk.tightBoundingRect.x + numeralInk.tightBoundingRect.width / 2)
                y: parent.height / 2 - Kit.DIGIT_CENTER * font.pixelSize
                transform: Rotation {
                    origin.x: numeralInk.tightBoundingRect.x + numeralInk.tightBoundingRect.width / 2
                    origin.y: Kit.DIGIT_CENTER * discNumeral.font.pixelSize
                    angle: -disc.rotation
                }
                TextMetrics { id: numeralInk; font: discNumeral.font; text: discNumeral.text }
            }
        }
    }

    // ---- the slots (Max) ----
    EosSlot {
        owner: face; slotId: "left"; shape: "bulb"; defaultSource: "heartrate"
        spec: face.geo.left; eosActive: face.layout === "max"
    }
    EosSlot {
        owner: face; slotId: "top"; shape: "bulb"; defaultSource: "weather"
        spec: face.geo.top; eosActive: face.layout === "max"
    }
    EosSlot {
        owner: face; slotId: "right"; shape: "bulb"; defaultSource: "steps"
        spec: face.geo.right; eosActive: face.layout === "max"
    }
    EosSlot {
        owner: face; slotId: "bottom"; shape: "bulb"; defaultSource: "health"
        spec: face.geo.bottom; eosActive: face.layout === "max"
    }

    // a wide hand with a text on it: awake the hand in its colour, the text black or white; always-on the hand black in
    // an outline, the text in the outline's colour
    component TextHand: Item {
        id: hand
        property var g
        property color fill
        property color textColor
        property color outline
        property string label
        property real textEnd
        property bool outward
        property string textName
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        Rectangle {
            readonly property real tip: face.awake ? hand.g.to : hand.g.outlineTo
            x: -width / 2
            y: -tip * face.k
            width: (face.awake ? hand.g.width : hand.g.outlineWidth) * face.k
            height: (tip - hand.g.from) * face.k
            radius: width / 2
            color: face.awake ? hand.fill : "#000000"
            border.width: face.awake ? 0 : hand.g.stroke * face.k
            border.color: face.lit(hand.outline)
            antialiasing: true
        }
        Text {
            id: label
            objectName: hand.textName
            text: hand.label
            color: face.awake ? hand.textColor : face.lit(hand.outline)
            font.family: Kit.FONT
            font.weight: Font.Black
            font.pixelSize: Math.round(face.geo.text.size * face.k)
            font.letterSpacing: face.geo.text.spacing * face.k
            // stock's face is wider (wdth 112, wght 1000): Roboto Black drawn wider
            readonly property real span: width * face.geo.text.stretch
            // its start along the hand: outwards it ends at textEnd, inwards it starts there
            readonly property real start: hand.outward ? hand.textEnd * face.k - span : hand.textEnd * face.k
            x: 0
            y: -start - height / 2
            transform: [
                Scale { origin.x: 0; origin.y: label.height / 2; xScale: face.geo.text.stretch },
                Rotation { origin.x: 0; origin.y: label.height / 2; angle: hand.outward ? -90 : 90 }
            ]
        }
    }

    // ---- the hands ----
    TextHand {
        objectName: "eosRotationHourHand"
        g: face.geo.hour
        fill: face.colors.hour
        textColor: face.colors.hourText
        outline: face.colors.hourOutline
        label: face.dateText
        textEnd: face.geo.text.hourEnd
        outward: Kit.rotationOutward("hour", face.hour24, face.minute)
        textName: "eosRotationHourText"
        rotation: Kit.hourAngle(face.hour24, face.minute)
    }
    TextHand {
        objectName: "eosRotationMinuteHand"
        g: face.geo.minute
        fill: face.colors.minute
        textColor: face.colors.minuteText
        outline: face.colors.minuteOutline
        label: face.dayText
        textEnd: face.geo.text.minuteEnd
        outward: Kit.rotationOutward("minute", face.hour24, face.minute)
        textName: "eosRotationMinuteText"
        rotation: Kit.minuteAngle(face.minute, face.second)
    }
    // the seconds: a line with round ends, a tail, a disc at the middle with a black hole
    Item {
        id: secondHand
        objectName: "eosRotationSecondHand"
        readonly property var s: face.geo.second
        readonly property color color: face.colors.second
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        visible: face.awake
        rotation: Kit.secondAngle(face.second, 0)
        Rectangle {
            x: -width / 2
            y: -(secondHand.s.to * face.k + width / 2)
            width: secondHand.s.width * face.k
            height: (secondHand.s.to - secondHand.s.from) * face.k + width
            radius: width / 2
            color: secondHand.color
            antialiasing: true
        }
        Rectangle {
            x: -width / 2
            y: 0
            width: secondHand.s.tailWidth * face.k
            height: secondHand.s.tail * face.k
            radius: width / 2
            color: secondHand.color
            antialiasing: true
        }
        Rectangle {
            x: -width / 2
            y: -height / 2
            width: 2 * secondHand.s.disc * face.k
            height: width
            radius: width / 2
            color: secondHand.color
            antialiasing: true
        }
        Rectangle {
            x: -width / 2
            y: -height / 2
            width: 2 * secondHand.s.hole * face.k
            height: width
            radius: width / 2
            color: "#000000"
            antialiasing: true
        }
    }
}
