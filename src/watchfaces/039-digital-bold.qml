// Copyright (C) 2026 eos-mainline contributors
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import QtQuick.Shapes
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Digital Bold: the layout of Wear OS's Digital Bold face (watch_face_bolddigital.xml, BoldDigitalWatchFaceService,
 * BoldDigitalTimeElement), our own drawing (A-10) (preview_bolddigital.png):
 *  - the time as four very heavy digits, "hhmm" (12 h with its leading zero) or "HHmm", the hours over the minutes, each
 *    in its own tone of the colourway (b, c, e, d), each with an outline (Just Time: black, 16 px) that cuts into the
 *    digits drawn before it, so they overlap as stock's;
 *  - each digit where stock's font puts it (BoldDigitalTimeElement.a: centred on its advance, the pair's advances / 4
 *    less 0.06 em from the middle; baselines 0.06625 and 0.68375 em below the middle): our Outfit Black at stock's size,
 *    its ink's middle on stock's, widened to stock's ink width (a 1 kept as it is);
 *  - Layout Just Time (default; 172 px centred), Radial (128 px on a circle at the left, r 116 px, filled with the first
 *    tone at 20 %, the outlines in that colour; three bulbs at the right: Weather, Date and month, Heart rate);
 *  - Color: its own six colourways, default Pomelo.
 * Always-on (gla 7): each digit is its outline in its tone (2 units of Just Time, 1.5 of Radial; the black fill drawn over
 * the inner half, and over the strokes of the font's overlapping contours), no circle, dimmed by the kit's always-on look. The digits are shapes, not the hub's glyph rows, so the
 * AP draws the always-on minute (eosHubDrawn false), one AP wake a minute as the analog faces.
 */
EosFace {
    id: face

    eosHubDrawn: false
    seedColor: Kit.boldDigitalSeed(opt("color"))

    eosOptions: [
        Kit.colorOption("bold-pomelo", Kit.BOLD_DIGITAL_COLORS),
        Kit.listOption("layout", Kit.BOLD_DIGITAL_LAYOUTS, Kit.BOLD_DIGITAL_LAYOUT_NAMES, "justtime")
    ]
    readonly property bool radial: opt("layout") === "radial"
    readonly property var geo: radial ? Kit.BOLD_DIGITAL.radial : Kit.BOLD_DIGITAL.justtime
    readonly property var tones: Kit.boldDigitalTones(opt("color"))
    readonly property string digits: Kit.boldDigitalText(hour24, minute, use12)
    readonly property bool awake: blend < 0.5
    function lit(c) { return awake ? c : Kit.ambientColor(c) }
    // the circle's colour and the outlines' (getBackgroundVisibleColor: black, or the first tone at 20 % on Radial)
    readonly property color backColor: radial ? Kit.dim(String(tones[0]), Kit.BOLD_DIGITAL.circleDim) : "#000000"

    // ---- Radial's circle ----
    Rectangle {
        objectName: "eosBoldCircle"
        readonly property real r: face.geo.circle * face.k
        visible: face.radial && face.awake
        x: face.geo.cx * face.k - r
        y: face.geo.cy * face.k - r
        width: 2 * r
        height: width
        radius: r
        color: face.backColor
        antialiasing: true
    }

    // ---- the digits, in stock's order: each one's outline, then its fill ----
    Repeater {
        model: 4
        delegate: Item {
            id: digit
            objectName: "eosBoldDigit"
            readonly property string text: face.digits[index]
            readonly property var place: Kit.boldDigitalPlace(face.digits, index, face.geo)
            readonly property color fill: face.awake ? face.tones[index] : "#000000"
            readonly property color outline: face.awake ? face.backColor : face.lit(face.tones[index])
            readonly property real outlineWidth: face.awake ? face.geo.stroke : face.geo.ambientStroke
            readonly property real size: face.geo.size * face.k
            // the glyph's ink in the path (PathText puts the ink's top at 0, the pen's origin at x 0)
            readonly property rect ink: fillShape.boundingRect
            readonly property real middle: ink.x + ink.width / 2
            readonly property real widen: text === "1" || ink.width <= 0 ? 1 : place.w * face.k / ink.width
            // from the ink's top down to the baseline
            readonly property real inkAscent: -metrics.tightBoundingRect(text).y
            x: place.x * face.k
            y: place.y * face.k
            width: 0
            height: 0

            // the ink box as drawn, in the face's px (the tests)
            function inkBox() {
                var a = fillShape.mapToItem(face, ink.x, ink.y)
                var b = fillShape.mapToItem(face, ink.x + ink.width, ink.y + ink.height)
                return Qt.rect(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(b.x - a.x), Math.abs(b.y - a.y))
            }

            FontMetrics {
                id: metrics
                font.family: Kit.BOLD_DIGITAL.family
                font.weight: Font.Black
                font.pixelSize: digit.size
            }
            Shape {
                x: -digit.middle
                y: -digit.inkAscent
                preferredRendererType: Shape.CurveRenderer
                transform: Scale { origin.x: digit.middle; xScale: digit.widen }
                ShapePath {
                    strokeColor: digit.outline
                    strokeWidth: digit.outlineWidth * face.k
                    fillColor: "transparent"
                    fillRule: ShapePath.WindingFill
                    joinStyle: ShapePath.RoundJoin
                    capStyle: ShapePath.RoundCap
                    PathText {
                        font.family: Kit.BOLD_DIGITAL.family
                        font.weight: Font.Black
                        font.pixelSize: digit.size
                        text: digit.text
                    }
                }
            }
            Shape {
                id: fillShape
                x: -digit.middle
                y: -digit.inkAscent
                preferredRendererType: Shape.CurveRenderer
                transform: Scale { origin.x: digit.middle; xScale: digit.widen }
                ShapePath {
                    strokeWidth: -1
                    fillColor: digit.fill
                    // the font's contours overlap (a 1's flag on its stem): filled as one shape
                    fillRule: ShapePath.WindingFill
                    PathText {
                        font.family: Kit.BOLD_DIGITAL.family
                        font.weight: Font.Black
                        font.pixelSize: digit.size
                        text: digit.text
                    }
                }
            }
        }
    }

    // ---- the slots (Radial) ----
    EosSlot {
        owner: face; slotId: "top"; shape: "bulb"; defaultSource: "weather"
        spec: Kit.BOLD_DIGITAL.top; eosActive: face.radial
    }
    EosSlot {
        owner: face; slotId: "center"; shape: "bulb"; defaultSource: "datemonth"
        spec: Kit.BOLD_DIGITAL.center; eosActive: face.radial
    }
    EosSlot {
        owner: face; slotId: "bottom"; shape: "bulb"; defaultSource: "heartrate"
        spec: Kit.BOLD_DIGITAL.bottom; eosActive: face.radial
    }
}
