/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import Nemo.Configuration
import org.asteroid.controls

/* R7 C-19: Developer options > Pointer location, Show taps and Show rotary input (Settings' rows behind
 * developer/<key>-supported; their keys pointer-location, show-taps, show-rotary-input), drawn over everything as
 * stock's system overlays are. The touches and the crown come from InputDebugObserver (inputdebug.h, the context
 * property inputDebugObserver), which is installed only while one of the three is on; with all three off nothing
 * here is made or run.
 *
 * - Pointer location (stock PointerLocationView): a header of seven boxes (white at 50 % behind black text, 10 dp;
 *   in two rows here, as seven columns of that text do not fit the watch's width):
 *   "P: <down> / <most down>", "X:"/"Y:" (the pointer's position; "dX:"/"dY:" from where it went down while it is
 *   down), "Xv:"/"Yv:" (px/ms), "Prs:" and "Size:" (the touch's diameter over the screen's width); for each
 *   pointer its trace (rgb(0, 96, 255)) and, while down, the crosshair through it (rgb(0, 0, 192), the whole
 *   screen) and its touch (white). A trace stays until the next gesture starts. Stock draws the header at the top
 *   edge, which the round screen cuts away; here it is 15 % down (the round inset), so it can be read.
 * - Show taps (the input manager's touch spots): a white disc at 50 %, 32 dp, under each finger while it is down.
 * - Show rotary input (FocusEventDebugView: RotaryInputValueView, RotaryInputGraphView): the scroll of the last
 *   crown event in px (AXIS_SCROLL 0.0117 a count x the scaled vertical scroll factor 64 dp, "+%.1f"), bold 16 sp,
 *   at the bottom centre, magenta on #80741B47 with a magenta 1 dp edge and 4 dp corners, #420F28 on magenta (alpha
 *   200) for 250 ms after each event; the graph over the middle half of the screen: the scroll position of the
 *   last 5 s of events (time from the newest one) against frame lines at the centre and one screen height above
 *   and below (#BF741B47, 2 sp, their values in magenta 10 sp), points 4 sp and lines 1 sp in magenta (no line
 *   over a pause of more than a second); the frame follows the position. */
Item {
    id: dbg
    objectName: "inputDebug"
    anchors.fill: parent
    // it takes no touch
    enabled: false

    ConfigurationValue { id: pointerSetting; key: "/org/asteroidos/developer/pointer-location"; defaultValue: false }
    ConfigurationValue { id: tapsSetting; key: "/org/asteroidos/developer/show-taps"; defaultValue: false }
    ConfigurationValue { id: rotarySetting; key: "/org/asteroidos/developer/show-rotary-input"; defaultValue: false }
    function _on(v) { return v === true || v === "true" }
    property bool pointerLocation: _on(pointerSetting.value)
    property bool showTaps: _on(tapsSetting.value)
    property bool showRotary: _on(rotarySetting.value)
    readonly property bool active: pointerLocation || showTaps || showRotary
    visible: active

    // the observer of the launcher (main.cpp); null in a test, which calls touch() and rotary() itself
    property QtObject observer: typeof inputDebugObserver !== "undefined" ? inputDebugObserver : null
    Binding { target: dbg.observer; property: "touches"; value: dbg.pointerLocation || dbg.showTaps; when: dbg.observer !== null }
    Binding { target: dbg.observer; property: "rotary"; value: dbg.showRotary; when: dbg.observer !== null }
    Connections {
        target: dbg.observer
        enabled: dbg.active
        ignoreUnknownSignals: true
        function onTouch(points, timeMs) { dbg.touch(points, timeMs) }
        function onRotaryInput(value, timeMs) { dbg.rotary(value, timeMs) }
    }

    /* ---- the touches ----------------------------------------------------------------------------------- */

    // id -> { x, y, downX, downY, down, trace: [[x, y], ...], vx, vy, t, pressure, size }
    property var pointers: ({})
    property int downCount: 0
    property int maxDown: 0
    // the pointer the header shows (the last one that moved)
    property int activeId: -1
    readonly property int traceLimit: 400

    function _local(p) {
        var q = dbg.mapFromItem(null, p.x, p.y)
        return { x: q.x, y: q.y }
    }
    function touch(points, timeMs) {
        if (!(pointerLocation || showTaps))
            return
        // a new object each time, so that the header's binding sees the change
        var ps = {}
        for (var c in pointers)
            ps[c] = pointers[c]
        var anyDown = false
        for (var id in ps)
            if (ps[id].down)
                anyDown = true
        for (var i = 0; i < points.length; i++) {
            var pt = points[i]
            var at = _local(pt)
            var p = ps[pt.id]
            if (pt.state === "down") {
                // a new gesture: the traces of the last one go (PointerLocationView)
                if (!anyDown) {
                    ps = {}
                    maxDown = 0
                    anyDown = true
                }
                p = { x: at.x, y: at.y, downX: at.x, downY: at.y, down: true, trace: [[at.x, at.y]], vx: 0, vy: 0,
                      t: timeMs, pressure: pt.pressure, size: pt.size }
            } else if (p) {
                var dt = timeMs - p.t
                if (dt > 0) {
                    p.vx = (at.x - p.x) / dt
                    p.vy = (at.y - p.y) / dt
                }
                p.x = at.x
                p.y = at.y
                p.t = timeMs
                p.pressure = pt.pressure
                p.size = pt.size
                p.trace.push([at.x, at.y])
                if (p.trace.length > traceLimit)
                    p.trace.shift()
                if (pt.state === "up" || pt.state === "cancel")
                    p.down = false
            } else {
                continue
            }
            ps[pt.id] = p
            activeId = pt.id
        }
        var n = 0
        for (var k in ps)
            if (ps[k].down)
                n++
        downCount = n
        maxDown = Math.max(maxDown, n)
        pointers = ps
        if (pointerLocation)
            pathCanvas.requestPaint()
    }

    function _f(v, d) { return Number(v).toFixed(d) }
    readonly property var headerTexts: {
        var p = pointers[activeId]
        var t = ["P: " + downCount + " / " + maxDown]
        if (!p)
            return t.concat(["X: ", "Y: ", "Xv: ", "Yv: ", "Prs: ", "Size: "])
        if (p.down)
            t.push("dX: " + _f(p.x - p.downX, 1), "dY: " + _f(p.y - p.downY, 1))
        else
            t.push("X: " + _f(p.x, 1), "Y: " + _f(p.y, 1))
        t.push("Xv: " + _f(p.vx, 3), "Yv: " + _f(p.vy, 3), "Prs: " + _f(p.pressure, 2),
               "Size: " + _f(width > 0 ? p.size / width : 0, 2))
        return t
    }

    Canvas {
        id: pathCanvas
        objectName: "pointerPaths"
        anchors.fill: parent
        visible: dbg.pointerLocation
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            for (var id in dbg.pointers) {
                var p = dbg.pointers[id]
                var tr = p.trace
                ctx.lineWidth = 1
                ctx.strokeStyle = "rgb(0, 96, 255)"
                ctx.beginPath()
                for (var i = 0; i < tr.length; i++) {
                    if (i === 0)
                        ctx.moveTo(tr[i][0], tr[i][1])
                    else
                        ctx.lineTo(tr[i][0], tr[i][1])
                }
                ctx.stroke()
                if (!p.down)
                    continue
                // the crosshair through the pointer, the whole screen (1 px lines on the pixel centres)
                var cx = Math.round(p.x) + 0.5, cy = Math.round(p.y) + 0.5
                ctx.strokeStyle = "rgb(0, 0, 192)"
                ctx.beginPath()
                ctx.moveTo(0, cy); ctx.lineTo(width, cy)
                ctx.moveTo(cx, 0); ctx.lineTo(cx, height)
                ctx.stroke()
                // the touch
                var r = Math.max(Theme.dp(2), p.size / 2)
                ctx.strokeStyle = "rgb(255, 255, 255)"
                ctx.beginPath()
                ctx.ellipse(p.x - r, p.y - r, 2 * r, 2 * r)
                ctx.stroke()
            }
        }
    }

    Flow {
        id: header
        objectName: "pointerHeader"
        visible: dbg.pointerLocation
        y: Math.round(dbg.height * 0.15)
        width: dbg.width
        Repeater {
            model: dbg.headerTexts
            Rectangle {
                // two rows (4 and 3 boxes): stock's seven columns of 10 dp text do not fit 384 px
                width: index < 4 ? header.width / 4 : header.width / 3
                height: headerText.implicitHeight + 2
                color: Qt.rgba(1, 1, 1, 0.5)
                Text {
                    id: headerText
                    anchors.fill: parent
                    anchors.leftMargin: 1
                    text: modelData
                    color: "#000000"
                    font.pixelSize: Theme.dp(10)
                    elide: Text.ElideRight
                }
            }
        }
    }

    // Show taps: the spots under the fingers
    Repeater {
        model: {
            var r = []
            if (!dbg.showTaps)
                return r
            for (var id in dbg.pointers)
                if (dbg.pointers[id].down)
                    r.push({ x: dbg.pointers[id].x, y: dbg.pointers[id].y })
            return r
        }
        Rectangle {
            objectName: "tapSpot"
            width: Theme.dp(32)
            height: width
            radius: width / 2
            x: modelData.x - width / 2
            y: modelData.y - height / 2
            color: Qt.rgba(1, 1, 1, 0.5)
            border.width: Theme.dp(1)
            border.color: Qt.rgba(1, 1, 1, 0.8)
        }
    }

    /* ---- the crown -------------------------------------------------------------------------------------- */

    // stock: AXIS_SCROLL a crown count (pixart_pat9126.idc device.scalingFactor) and the scaled vertical scroll
    // factor (config_verticalScrollFactor 64 dp)
    readonly property real axisPerCount: 0.0117
    readonly property real scrollFactor: Theme.dp(64)
    property real rotaryValue: 0
    property bool rotaryActive: false
    // [{pos, t}], the newest last; at most 400 (stock's cyclic buffer)
    property var graph: []
    property real frameCenter: 0
    readonly property real frameDistance: height

    function rotaryText(v) { return (v < 0 ? "-" : "+") + Math.abs(v).toFixed(1) }
    function rotary(counts, timeMs) {
        if (!showRotary)
            return
        var v = counts * axisPerCount * scrollFactor
        rotaryValue = v
        rotaryActive = true
        activeTimer.restart()
        var g = graph.slice()
        var pos = (g.length > 0 ? g[g.length - 1].pos : 0) + v
        g.push({ pos: pos, t: timeMs })
        if (g.length > 400)
            g.shift()
        graph = g
        // the frame follows the position
        var over = Math.abs(pos - frameCenter) - frameDistance
        if (over > 0)
            frameCenter += (pos - frameCenter < 0 ? -1 : 1) * over
        graphCanvas.requestPaint()
    }
    Timer {
        id: activeTimer
        interval: 250
        onTriggered: dbg.rotaryActive = false
    }

    Canvas {
        id: graphCanvas
        objectName: "rotaryGraph"
        visible: dbg.showRotary
        width: dbg.width
        height: Math.round(dbg.height * 0.5)
        anchors.centerIn: parent
        onPaint: {
            var ctx = getContext("2d")
            ctx.reset()
            var ts = Theme.sp(10), w = width
            var bottom = height - ts
            var mid = Math.round((ts + bottom) / 2)
            ctx.strokeStyle = "#BF741B47"
            ctx.lineWidth = Theme.sp(2)
            ctx.beginPath()
            ctx.moveTo(0, ts); ctx.lineTo(w, ts)
            ctx.moveTo(0, mid); ctx.lineTo(w, mid)
            ctx.moveTo(0, bottom); ctx.lineTo(w, bottom)
            ctx.stroke()
            ctx.fillStyle = "#FF00FF"
            ctx.font = ts + "px sans-serif"
            var gap = Theme.sp(2)
            ctx.fillText((dbg.frameCenter + dbg.frameDistance).toFixed(1), 0, ts - gap)
            ctx.fillText(dbg.frameCenter.toFixed(1), 0, mid - gap)
            ctx.fillText((dbg.frameCenter - dbg.frameDistance).toFixed(1), 0, bottom - gap)
            var g = dbg.graph
            if (g.length === 0)
                return
            var newest = g[g.length - 1].t
            var px = 0, py = 0, pAge = 0
            ctx.lineWidth = Theme.sp(1)
            ctx.strokeStyle = "#FF00FF"
            var dot = Theme.sp(4)
            for (var i = g.length - 1, n = 0; i >= 0; i--, n++) {
                var age = newest - g[i].t
                if (age > 5000)
                    break
                var x = (5000 - age) / 5000 * w
                var y = mid - (g[i].pos - dbg.frameCenter) / dbg.frameDistance * (mid - ts)
                ctx.fillRect(x - dot / 2, y - dot / 2, dot, dot)
                if (n > 0 && age - pAge <= 1000) {
                    ctx.beginPath()
                    ctx.moveTo(px, py); ctx.lineTo(x, y)
                    ctx.stroke()
                }
                px = x; py = y; pAge = age
            }
        }
    }

    Rectangle {
        id: rotaryLabel
        objectName: "rotaryValue"
        visible: dbg.showRotary
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: rotaryText.implicitWidth + 2 * Theme.dp(4)
        height: rotaryText.implicitHeight
        radius: Theme.dp(4)
        color: dbg.rotaryActive ? Qt.rgba(1, 0, 1, 200 / 255) : "#80741B47"
        border.width: Theme.dp(1)
        border.color: dbg.rotaryActive ? Qt.rgba(1, 0, 1, 200 / 255) : "#FF00FF"
        Text {
            id: rotaryText
            anchors.centerIn: parent
            text: dbg.rotaryText(dbg.rotaryValue)
            color: dbg.rotaryActive ? "#420F28" : "#FF00FF"
            font.pixelSize: Theme.sp(16)
            font.bold: true
        }
    }
}
