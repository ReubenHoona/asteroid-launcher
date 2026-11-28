/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R7 C-19: Developer options > Pointer location, Show taps and Show rotary input (qml/compositor/InputDebug.qml) and
// the power menu's Bug report row (system.js powerMenuRows, PowerMenu.qml). The overlay gets its touches and crown
// events from the test (the launcher's InputDebugObserver feeds touch() and rotary()). MODE=st.
import QtQuick
import QtTest
import "st/qml/system/system.js" as Sys

Item {
    id: top
    width: 384
    height: 384

    Rectangle { anchors.fill: parent; color: "black" }
    QtObject { id: localeManager; property string changesObserver: "" }

    Loader { id: ld; anchors.fill: parent; source: Qt.resolvedUrl("st/qml/compositor/InputDebug.qml") }
    Loader { id: pm; anchors.fill: parent; active: false; source: Qt.resolvedUrl("st/qml/system/PowerMenu.qml") }

    function pt(id, x, y, state) { return { id: id, x: x, y: y, pressure: 0.5, size: 38.4, state: state } }
    function find(item, pred) {
        if (pred(item)) return item
        for (var i = 0; i < item.children.length; i++) {
            var r = find(item.children[i], pred); if (r) return r }
        return null
    }
    function findAll(item, pred, out) {
        out = out || []
        if (pred(item)) out.push(item)
        for (var i = 0; i < item.children.length; i++) findAll(item.children[i], pred, out)
        return out
    }
    function near(c, r, g, b) { return Math.abs(c.r - r) < 0.12 && Math.abs(c.g - g) < 0.12 && Math.abs(c.b - b) < 0.12 }

    TestCase {
        name: "InputDebug"
        when: windowShown
        property var d: null

        function init() {
            tryCompare(ld, "status", Loader.Ready, 20000)
            d = ld.item
            d.pointerLocation = false
            d.showTaps = false
            d.showRotary = false
            d.pointers = ({})
            d.graph = []
            d.frameCenter = 0
        }

        function test_01_off_nothing() {
            compare(d.active, false)
            compare(d.visible, false)
            compare(d.enabled, false, "the overlay takes no touch")
            compare(d.observer, null, "no observer in a test")
            d.touch([pt(0, 100, 150, "down")], 1000)
            compare(JSON.stringify(d.pointers), "{}", "nothing kept while off")
            d.rotary(1, 1000)
            compare(d.graph.length, 0)
        }

        function test_02_pointer_location() {
            d.pointerLocation = true
            verify(d.visible)
            d.touch([pt(0, 100, 150, "down")], 1000)
            var h = d.headerTexts
            compare(h.length, 7)
            compare(h[0], "P: 1 / 1")
            compare(h[1], "dX: 0.0", "while down: from where it went down")
            compare(h[2], "dY: 0.0")
            d.touch([pt(0, 130, 190, "move")], 1010)
            h = d.headerTexts
            compare(h[1], "dX: 30.0")
            compare(h[2], "dY: 40.0")
            compare(h[3], "Xv: 3.000", "px per ms")
            compare(h[4], "Yv: 4.000")
            compare(h[5], "Prs: 0.50")
            compare(h[6], "Size: 0.10", "the touch over the screen width")
            wait(100)
            var img = grabImage(top)
            verify(near(img.pixel(300, 190), 0, 0, 0.75), "the crosshair across the screen: " + img.pixel(300, 190))
            verify(near(img.pixel(130, 330), 0, 0, 0.75), "and down it: " + img.pixel(130, 330))
            grabImage(top).save("/tmp/r7sys-shots/c19-pointer-location.png")
            d.touch([pt(0, 130, 190, "up")], 1020)
            h = d.headerTexts
            compare(h[0], "P: 0 / 1")
            compare(h[1], "X: 130.0", "up: where it is")
            compare(h[2], "Y: 190.0")
            wait(100)
            img = grabImage(top)
            verify(!near(img.pixel(300, 190), 0, 0, 0.75), "no crosshair once up")
            // the trace stays: its pixels on the line from (100, 150) to (130, 190)
            var hits = 0
            for (var t = 0.2; t < 0.85; t += 0.1) {
                var c = img.pixel(Math.round(100 + 30 * t), Math.round(150 + 40 * t))
                if (c.b > 0.4 && c.r < 0.2) hits++
            }
            verify(hits >= 3, "the trace stays after the gesture: " + hits)
            // a second finger counts, and a new gesture drops the old traces
            d.touch([pt(1, 50, 60, "down")], 2000)
            compare(Object.keys(d.pointers).length, 1, "a new gesture: the last traces go")
            d.touch([pt(1, 50, 60, "still"), pt(2, 250, 260, "down")], 2005)
            compare(d.headerTexts[0], "P: 2 / 2")
            d.touch([pt(1, 50, 60, "up"), pt(2, 250, 260, "still")], 2010)
            compare(d.headerTexts[0], "P: 1 / 2")
            d.touch([pt(2, 250, 260, "cancel")], 2020)
            compare(d.headerTexts[0], "P: 0 / 2")
            var header = find(d, function (i) { return i.objectName === "pointerHeader" })
            verify(header.visible)
            verify(header.y > 40, "below the top the round screen cuts: " + header.y)
        }

        function test_03_show_taps() {
            d.showTaps = true
            verify(d.visible)
            var header = find(d, function (i) { return i.objectName === "pointerHeader" })
            compare(header.visible, false, "Show taps alone: no header")
            d.touch([pt(0, 200, 220, "down")], 3000)
            wait(50)
            var spots = findAll(d, function (i) { return i.objectName === "tapSpot" })
            compare(spots.length, 1)
            compare(spots[0].x + spots[0].width / 2, 200)
            compare(spots[0].y + spots[0].height / 2, 220)
            compare(spots[0].width, 64, "32 dp")
            d.touch([pt(0, 210, 230, "move")], 3010)
            wait(50)
            spots = findAll(d, function (i) { return i.objectName === "tapSpot" })
            compare(spots[0].x + spots[0].width / 2, 210, "follows the finger")
            d.touch([pt(0, 210, 230, "up")], 3020)
            wait(50)
            compare(findAll(d, function (i) { return i.objectName === "tapSpot" }).length, 0, "gone when up")
        }

        function test_04_show_rotary_input() {
            d.showRotary = true
            var label = find(d, function (i) { return i.objectName === "rotaryValue" })
            verify(label.visible)
            compare(label.y + label.height, 384, "at the bottom")
            compare(label.x + label.width / 2, 192, "centred")
            // one crown count: AXIS_SCROLL 0.0117 x 64 dp (128 px) = 1.4976 px
            d.rotary(1, 1000)
            compare(d.rotaryText(d.rotaryValue), "+1.5")
            verify(d.rotaryActive, "active for 250 ms")
            var text = label.children[0]
            compare(String(text.color), "#420f28")
            tryCompare(d, "rotaryActive", false, 1000)
            compare(String(text.color), "#ff00ff", "idle: magenta")
            d.rotary(-3, 1100)
            compare(d.rotaryText(d.rotaryValue), "-4.5")
            compare(d.graph.length, 2)
            verify(Math.abs(d.graph[1].pos - (1.4976 - 4.4928)) < 1e-6, "the position adds up")
            compare(d.frameCenter, 0, "within a screen height of the centre")
            // far past the frame: it follows (one screen height, 384 px)
            for (var i = 0; i < 300; i++)
                d.rotary(1, 1200 + i * 10)
            var pos = d.graph[d.graph.length - 1].pos
            verify(pos > 384)
            verify(Math.abs(d.frameCenter - (pos - 384)) < 1e-6, "the frame follows: " + d.frameCenter)
            compare(d.graph.length, 302)
            for (i = 0; i < 200; i++)
                d.rotary(1, 5000 + i * 10)
            compare(d.graph.length, 400, "at most 400 values (stock)")
            wait(100)
            grabImage(top).save("/tmp/r7sys-shots/c19-rotary.png")
            var img = grabImage(top)
            // the frame's middle line across the middle of the screen
            var g = find(d, function (i) { return i.objectName === "rotaryGraph" })
            compare(g.height, 192, "the middle half")
            compare(g.y, 96)
        }

        function test_05_power_menu_bug_report() {
            compare(JSON.stringify(Sys.powerMenuRows(false).map(function (r) { return r.id })), '["powerOff","restart"]')
            compare(JSON.stringify(Sys.powerMenuRows(true, false).map(function (r) { return r.id })), '["powerOff","restart","touchLock"]')
            compare(JSON.stringify(Sys.powerMenuRows(true, true).map(function (r) { return r.id })), '["powerOff","restart","touchLock","bugReport"]')
            compare(Sys.powerMenuRows(false, true)[2].icon, "ios-bug-outline")
            pm.active = true
            tryCompare(pm, "status", Loader.Ready, 20000)
            var m = pm.item
            compare(m.bugReportAvailable, false, "off by default (the image's database has no key)")
            compare(m.labelOf("bugReport"), "Bug report")
            m.bugReportAvailable = true
            compare(m.rows[m.rows.length - 1].id, "bugReport")
            m.show()
            verify(m.open)
            m.activate("bugReport")
            compare(m.lastRequest, "eos-bugreport-request.service")
            compare(m.open, false, "the menu closes")
            pm.active = false
        }
    }
}
