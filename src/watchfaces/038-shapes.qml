// Copyright (C) 2026 eos-mainline contributors
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import QtQuick.Shapes
import "../eoskit"
import "../eoskit/facekit.js" as Kit

/*
 * Shapes: the layout of Wear OS's Shapes face (watch_face_shapes.xml, ShapesWatchFaceService), our own drawing (A-10)
 * (preview_shapes.png):
 *  - twelve coloured shapes at the hours, each in its own colour of the colourway: dots, capsules, rounded squares,
 *    triangles and pentagons where stock's Lottie rests (Kit.SHAPES.marks); at 6 a plain ring, where stock draws a mark
 *    of its maker;
 *  - Analog's hour bar in the colourway's hour colour, a white minute hand, a thin second hand with a dot at the middle
 *    in its second colour;
 *  - one bulb low in the middle: Health;
 *  - Color: its own seven colourways, default Default; Layout Hours (default), Cardinal (12, 3, 6, 9 alone).
 * Stock's shapes move (each one when the second hand passes it, all of them at the minute): ours rest, so the awake face
 * redraws once a second for the second hand alone.
 * Always-on: the AP draws it once a minute (no hub drawing of hands yet, A-05), as the other analog faces (eosHubDrawn
 * false): the shapes stay, the hour bar is its outline (Analog's gma.j), the minute hand stays, all dimmed by the kit's
 * always-on look; no second hand.
 */
EosFace {
    id: face

    eosHubDrawn: false
    readonly property bool eosUsesSeconds: true

    eosOptions: [
        Kit.colorOption("shapes-default", Kit.SHAPES_COLORS),
        Kit.listOption("layout", Kit.SHAPES_LAYOUTS, Kit.SHAPES_LAYOUT_NAMES, "hours")
    ]
    readonly property var geo: Kit.SHAPES
    readonly property var hands: Kit.ANALOG.hands
    readonly property string colorway: opt("color")
    readonly property var hours: Kit.shapesHours(opt("layout"))
    readonly property bool awake: blend < 0.5
    readonly property real cx: width / 2
    readonly property real cy: height / 2
    function lit(c) { return awake ? c : Kit.ambientColor(c) }

    // ---- the shapes ----
    Repeater {
        model: face.geo.marks
        delegate: Item {
            id: mark
            objectName: "eosShapesMark"
            readonly property int n: modelData.n
            readonly property string kind: modelData.kind
            readonly property color color: face.lit(Kit.shapesColor(face.colorway, modelData.n))
            // the shape's middle (px of this item, which covers the face)
            readonly property real cx: (modelData.kind === "capsule" ? (modelData.from[0] + modelData.to[0]) / 2 : modelData.c[0]) * face.k
            readonly property real cy: (modelData.kind === "capsule" ? (modelData.from[1] + modelData.to[1]) / 2 : modelData.c[1]) * face.k
            width: face.width
            height: face.height
            visible: face.hours.indexOf(modelData.n) >= 0

            // a dot or a ring
            Rectangle {
                visible: mark.kind === "dot" || mark.kind === "ring"
                readonly property real r: mark.kind === "ring" ? modelData.r + modelData.width / 2 : (modelData.r || 0)
                x: mark.cx - r * face.k
                y: mark.cy - r * face.k
                width: 2 * r * face.k
                height: width
                radius: width / 2
                color: mark.kind === "ring" ? "transparent" : mark.color
                border.width: mark.kind === "ring" ? modelData.width * face.k : 0
                border.color: mark.color
                antialiasing: true
            }
            // a capsule: the line with round ends
            Rectangle {
                visible: mark.kind === "capsule"
                readonly property real len: mark.kind === "capsule"
                                            ? Math.hypot(modelData.to[0] - modelData.from[0], modelData.to[1] - modelData.from[1]) : 0
                x: mark.cx - width / 2
                y: mark.cy - height / 2
                width: (modelData.width || 0) * face.k
                height: (len + (modelData.width || 0)) * face.k
                radius: width / 2
                rotation: mark.kind === "capsule"
                          ? Math.atan2(modelData.to[0] - modelData.from[0], modelData.from[1] - modelData.to[1]) * 180 / Math.PI : 0
                color: mark.color
                antialiasing: true
            }
            // a rounded square
            Rectangle {
                visible: mark.kind === "square"
                x: mark.cx - width / 2
                y: mark.cy - height / 2
                width: (modelData.side || 0) * face.k
                height: width
                radius: (modelData.radius || 0) * face.k
                rotation: modelData.turn || 0
                color: mark.color
                antialiasing: true
            }
            // a triangle or a pentagon: its outline
            Shape {
                visible: mark.kind === "path"
                width: Kit.BASE
                height: Kit.BASE
                scale: face.k
                transformOrigin: Item.TopLeft
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeWidth: -1
                    fillColor: mark.color
                    PathSvg { path: modelData.d || "" }
                }
            }
        }
    }

    // ---- the slot ----
    EosSlot {
        owner: face; slotId: "center"; shape: "bulb"; defaultSource: "health"; spec: face.geo.bulb
    }

    // ---- the hands ----
    // the hour: Analog's bar (gma.j); always-on its outline, black at 40 % inside
    Item {
        id: hourHand
        objectName: "eosShapesHourHand"
        readonly property real length: face.hands.hour
        readonly property real w: face.hands.hourWidth
        readonly property real outline: face.awake ? 0 : face.hands.hourOutline
        readonly property color color: face.lit(Kit.shapesColor(face.colorway, "hour"))
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        rotation: Kit.hourAngle(face.hour24, face.minute)
        Rectangle {
            x: -width / 2
            y: -(hourHand.length * face.k + width / 2)
            width: hourHand.w * face.k
            height: hourHand.length * face.k + width
            radius: width / 2
            color: hourHand.outline > 0 ? Qt.rgba(0, 0, 0, face.hands.hourInside) : hourHand.color
            border.width: hourHand.outline * face.k
            border.color: hourHand.color
            antialiasing: true
        }
    }
    // the minute (glx 4): 7 px with round ends, from 4 px behind the middle to 174 px
    Item {
        objectName: "eosShapesMinuteHand"
        readonly property var m: face.geo.minute
        x: face.cx
        y: face.cy
        width: 0
        height: 0
        rotation: Kit.minuteAngle(face.minute, face.second)
        Rectangle {
            x: -width / 2
            y: -(parent.m.to * face.k + width / 2)
            width: parent.m.width * face.k
            height: (parent.m.to - parent.m.from) * face.k + width
            radius: width / 2
            color: face.lit(Kit.shapesColor(face.colorway, "minute"))
            antialiasing: true
        }
    }
    // the seconds (glx 13): a 2 px line with round ends to 176 px, an 8 px dot at the middle
    Item {
        id: secondHand
        objectName: "eosShapesSecondHand"
        readonly property var s: face.geo.second
        readonly property color color: Kit.shapesColor(face.colorway, "second")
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
            y: -height / 2
            width: secondHand.s.dot * face.k
            height: width
            radius: width / 2
            color: secondHand.color
            antialiasing: true
        }
    }
}
