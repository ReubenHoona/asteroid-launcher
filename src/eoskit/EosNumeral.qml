// Copyright (C) 2026 eos
// SPDX-License-Identifier: BSD-3-Clause

import QtQuick
import "facekit.js" as Kit

/*
 * A dial numeral of a stock face, drawn digit by digit in Roboto (A-10). This item is 0 x 0 at the
 * numeral's middle: each digit's ink middle goes where stock's font puts it (Kit.digitOffsets with `metrics`, one of
 * Kit.GS_DIGITS: the string centred on its advances), a 1 by its stem (Kit.ONE_STEM: stock's 1 is a plain bar, Roboto's
 * has a flag), the digits' middle height on the item's y; each digit other than 1 widened about its middle to the width
 * of stock's (Kit.digitInk: stock's numerals are wider than Roboto's); `turn` turns the whole numeral about its middle
 * (degrees, clockwise).
 */
Item {
    id: numeral

    property string text: ""
    // the font size, px on this screen
    property real size: 40
    property int weight: Font.Normal
    property color color: "white"
    property var metrics: null
    property real turn: 0

    width: 0
    height: 0
    rotation: turn

    Repeater {
        model: Kit.digitOffsets(numeral.text, numeral.metrics)
        delegate: Text {
            id: digit
            objectName: "eosNumeralDigit"
            readonly property bool one: modelData.d === "1"
            // the middle of this glyph's ink (of a 1: its stem's)
            readonly property real mid: ink.tightBoundingRect.x + ink.tightBoundingRect.width / 2
                                        + (one ? Kit.ONE_STEM * font.pixelSize : 0)
            text: modelData.d
            color: numeral.color
            renderType: Text.NativeRendering
            font.family: Kit.FONT
            font.weight: numeral.weight
            font.pixelSize: Math.max(1, Math.round(numeral.size))
            x: modelData.dx * font.pixelSize - mid
            y: -Kit.DIGIT_CENTER * font.pixelSize
            // stock's ink width of this digit at this size, over Roboto's
            readonly property real wide: !one && ink.tightBoundingRect.width > 0 && Kit.digitInk(numeral.metrics, text) > 0
                                         ? Kit.digitInk(numeral.metrics, text) * font.pixelSize / ink.tightBoundingRect.width : 1
            transform: Scale { origin.x: digit.mid; xScale: digit.wide }
            TextMetrics { id: ink; font: digit.font; text: digit.text }
        }
    }
}
