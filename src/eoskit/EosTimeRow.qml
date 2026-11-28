/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import "facekit.js" as Kit

/*
 * The time on one line, "h:mm" or "HH:mm", centred in a box of facekit.js
 * (stock's StandardTimeElement: no AM/PM). The digits' middle is the box's
 * middle. Hours, colon and minutes are three EosNumbers in a Row; a one-digit
 * hour moves the group, as stock centres the text, and the hub's layout is
 * rebuilt at the digit count change (huboffload.h). Only the hours and the
 * minutes carry the hub's names (`hub` false: none, for a face whose layout
 * shows no time the hub could draw). A face whose always-on look is its awake
 * one gives the same weight twice (liveWeight, ambientWeight).
 */
Item {
    id: row

    property Item owner
    property var box: ({ x: 0, y: 0, w: 384, h: 100 })
    property real size: 112             // px of the 384 px design
    property bool bold: owner ? owner.boldTime : false
    property color color: owner ? owner.accent : "white"
    property color ambientColor: owner ? owner.accentAmbient : "#b3b3b3"
    property int liveWeight: Kit.weight(bold, false)
    property int ambientWeight: Kit.weight(bold, true)
    property bool hub: true

    readonly property real px: size * (owner ? owner.k : 1)
    x: box.x * (owner ? owner.k : 1)
    y: box.y * (owner ? owner.k : 1)
    width: box.w * (owner ? owner.k : 1)
    height: box.h * (owner ? owner.k : 1)

    readonly property Item hourItem: hours
    readonly property Item minuteItem: minutes

    // the three in a group centred in the box, joined by anchors (not a Row: a Row places its children at the next
    // polish, and the sensor hub's probe of a one-digit hour (huboffload.cpp probe) must see the colon and the
    // minutes move with the hour's width at once)
    Item {
        id: group
        anchors.horizontalCenter: parent.horizontalCenter
        y: Kit.digitTop(row.height / 2, row.px)
        width: hours.width + colon.width + minutes.width
        height: hours.height
        EosNumber {
            id: hours
            text: row.owner ? row.owner.hourStr : "10"
            hubName: row.hub ? "eosHubHour" : ""
            pixelSize: row.px
            bold: row.bold
            liveWeight: row.liveWeight
            ambientWeight: row.ambientWeight
            color: row.color
            ambientColor: row.ambientColor
            blend: row.owner ? row.owner.blend : 0
        }
        EosNumber {
            id: colon
            anchors.left: hours.right
            text: ":"
            pixelSize: row.px
            bold: row.bold
            liveWeight: row.liveWeight
            ambientWeight: row.ambientWeight
            color: row.color
            ambientColor: row.ambientColor
            blend: row.owner ? row.owner.blend : 0
        }
        EosNumber {
            id: minutes
            anchors.left: colon.right
            text: row.owner ? row.owner.minuteStr : "08"
            hubName: row.hub ? "eosHubMinute" : ""
            pixelSize: row.px
            bold: row.bold
            liveWeight: row.liveWeight
            ambientWeight: row.ambientWeight
            color: row.color
            ambientColor: row.ambientColor
            blend: row.owner ? row.owner.blend : 0
        }
    }
}
