// Copyright (C) 2026 eos
// SPDX-License-Identifier: BSD-3-Clause
//
// R6 E-09: the Cardio Load tile (src/qml/tiles/CardioLoadTile.qml; stock TileReadinessAndLoadService, zxh.java's
// CardioLoadWeeklyTileData branch, tpe.java's week, tul.bc / tul.bd), on the repo mocks: asteroid-sensorlogd's
// HealthMetricsLoader reads SensorlogdFixture's invented days, dconf is Backend.conf. Shots in /tmp/r6ui2-shots.
// MODE=tiles (the tree as its qrc lays it out as module LauncherQml, the repo mocks).
import QtQuick
import QtTest
import org.asteroid.controls
import org.nemomobile.lipstick
import org.asteroid.sensorlogd
import LauncherTest
import LauncherQml
import "LauncherQml/tiles/tilecontent.js" as TC

Item {
    id: testRoot
    width: 384; height: 384

    QtObject { id: localeManager; property string changesObserver: ""; property int localeRevision: 0 }
    QtObject {
        id: desktop
        property var launched: []
        function openTilesEditor(addList) {}
        function launchByName(name, origin) { launched = launched.concat([name]) }
    }
    QtObject {
        id: awakeCompositor
        property bool homeActive: true
        property bool displayAmbient: false
        property bool displayDimmed: false
    }
    Rectangle { anchors.fill: parent; color: "black" }

    // Wednesday 25 November 2026, 15:00 local
    readonly property real fixedNow: new Date(2026, 10, 25, 15, 0, 0).getTime()
    function today() { return SensorlogdFixture.dayKey(new Date(fixedNow)) }

    Component { id: cardioComp; CardioLoadTile { width: 384; height: 384 } }
    property var tile: null

    TestCase {
        name: "CardioLoad"
        when: windowShown

        function initTestCase() { Lipstick.compositor = awakeCompositor }
        function init() {
            Backend.reset()
            SensorlogdFixture.reset()
            desktop.launched = []
        }
        function cleanup() {
            if (testRoot.tile)
                testRoot.tile.destroy()
            testRoot.tile = null
            wait(0)
        }
        function find(item, name) {
            if (!item)
                return null
            if (item.objectName === name)
                return item
            for (var i = 0; i < item.children.length; i++) {
                var r = find(item.children[i], name)
                if (r)
                    return r
            }
            return null
        }
        function make() {
            var now = testRoot.fixedNow
            testRoot.tile = cardioComp.createObject(testRoot, { clock: function () { return now } })
            wait(50)
            return testRoot.tile
        }
        function shot(name) {
            // the ring's progress animation (a spring, under a second) first
            wait(1200)
            testRoot.tile.grabToImage(function (r) { r.saveToFile("/tmp/r6ui2-shots/" + name + ".png") })
            wait(80)
        }
        // the week's loads, the oldest first (the last one is today's); high = the top of the day's target
        function week(loads, high) {
            var w = []
            for (var i = 0; i < loads.length; i++)
                w.push({ date: new Date(testRoot.fixedNow - (loads.length - 1 - i) * 86400000), load: loads[i] })
            return w
        }
        function cardio(loads, high, daysLeft) {
            var c = {}
            c[today()] = { load: loads[loads.length - 1], hasTarget: high > 0, low: Math.round(high * 0.6), high: high,
                           daysLeft: daysLeft === undefined ? 0 : daysLeft, state: "in", week: week(loads, high) }
            SensorlogdFixture.cardio = c
        }
        function readFile(url) {
            var x = new XMLHttpRequest()
            x.open("GET", url, false)
            x.send()
            return x.responseText
        }

        // ---- the rules (stock zxh.java / tpe.java with sensorlogd's day target)
        function test_01_rules() {
            var w = TC.weeklyCardio({ load: 45, hasTarget: true, high: 52, week: week([30, -1, 45, 60, 20, 50, 45]) })
            compare(w.calibrated, true)
            compare(w.known, true)
            compare(w.today, 45)
            compare(w.load, 250, "the days with a load")
            compare(w.target, 364, "seven times the top of the day's target")
            compare(w.percent, 69, "round(100 x 250 / 364)")
            fuzzyCompare(w.ratio, 250 / 364, 1e-9)
            compare(w.kind, "left")
            compare(w.times, 0)
            var m = TC.weeklyCardio({ load: 64, hasTarget: true, high: 52, week: week([50, 50, 50, 50, 50, 50, 64]) })
            compare(m.load, 364)
            compare(m.kind, "met")
            compare(m.met, true)
            compare(m.percent, 100)
            var o = TC.weeklyCardio({ load: 300, hasTarget: true, high: 52, week: week([100, 100, 100, 100, 100, 0, 300]) })
            compare(o.load, 800)
            compare(o.kind, "over")
            compare(o.times, 2, "whole 800 / 364")
            compare(o.percent, 220)
            compare(o.ratio, 2, "the ring's second lap at most")
            var c = TC.weeklyCardio({ load: 12, hasTarget: false, high: 0, daysLeft: 3, week: week([12]) })
            compare(c.calibrated, false)
            compare(c.known, false)
            compare(c.daysLeft, 3)
            compare(TC.weeklyCardio({ hasTarget: false, daysLeft: 0 }).daysLeft, 1, "never 0 days")
            compare(TC.weeklyCardio(null).calibrated, false)
            // calibrated without a target: both lines "- -"
            var n = TC.weeklyCardio({ load: 5, hasTarget: true, high: 0, week: [] })
            compare(n.calibrated, true)
            compare(n.known, false)
            compare(n.load, 5, "no week: today's load")
        }

        // ---- the card, calibrated
        function test_02_week_card() {
            cardio([30, -1, 45, 60, 20, 50, 45], 52)
            var t = make()
            tryVerify(function () { return SensorlogdFixture.reads > 0 })
            compare(t.title, "Weekly cardio")
            compare(find(t, "cardioValue").text, "69%")
            compare(find(t, "cardioSubtitle").text, "250 of 364")
            compare(t.bottomLabel, qsTrId("id-tile-cardio-today").arg("45"))
            compare(t.bottomValue, "")
            compare(t.chipText, "", "no edge button")
            verify(find(t, "cardioRing").visible)
            fuzzyCompare(find(t, "cardioRing").progress, 250 / 364, 1e-6)
            compare(find(t, "cardioBadge").visible, false)
            compare(find(t, "cardioIcon").name, "ms-monitor_heart")
            // the card inside the body, under the title
            var card = find(t, "cardioCard")
            var p = card.mapToItem(t, 0, 0)
            verify(p.x >= 0 && p.x + card.width <= 384)
            verify(p.y > t.titleItem.y + t.titleItem.height)
            verify(p.y + card.height < t.bottomText.y, "above the bottom label")
            shot("e09-cardio-load")
            // health.db changes: read again
            cardio([30, -1, 45, 60, 20, 50, 70], 52)
            SensorlogdFixture.changed()
            tryCompare(find(t, "cardioSubtitle"), "text", "275 of 364")
            compare(t.bottomLabel, qsTrId("id-tile-cardio-today").arg("70"))
        }

        function test_03_met_and_over() {
            cardio([50, 50, 50, 50, 50, 50, 64], 52)
            var t = make()
            tryCompare(find(t, "cardioValue"), "text", "100%")
            verify(find(t, "cardioBadge").visible)
            verify(find(t, "cardioCheck").visible)
            compare(find(t, "cardioTimes").visible, false)
            cleanup()
            cardio([100, 100, 100, 100, 100, 0, 300], 52)
            t = make()
            tryCompare(find(t, "cardioValue"), "text", "220%")
            compare(find(t, "cardioSubtitle").text, "800 of 364")
            verify(find(t, "cardioTimes").visible)
            compare(find(t, "cardioTimes").text, "2x")
            compare(find(t, "cardioCheck").visible, false)
            shot("e09-cardio-load-over")
        }

        // ---- not calibrated: stock's text card, no arc, no bottom label
        function test_04_calibrating() {
            cardio([0, 12], 0, 3)
            var t = make()
            tryVerify(function () { return SensorlogdFixture.reads > 0 })
            compare(find(t, "cardioValue").text, "Calibrating")
            compare(find(t, "cardioSubtitle").text, "See target load in 3 days")
            compare(find(t, "cardioRing").visible, false)
            compare(t.bottomLabel, "")
            shot("e09-cardio-load-calibrating")
            cardio([12], 0, 1)
            SensorlogdFixture.changed()
            tryCompare(find(t, "cardioSubtitle"), "text", "See target load in 1 day")
            // no data at all (the double's default: no target, 7 days left)
            SensorlogdFixture.cardio = ({})
            SensorlogdFixture.changed()
            tryCompare(find(t, "cardioSubtitle"), "text", "See target load in 7 days")
        }

        function test_05_tap_opens_cardio_details() {
            cardio([30, 45], 52)
            var t = make()
            mouseClick(find(t, "cardioCard"))
            compare(desktop.launched, ["asteroid-health"])
            verify(String(Backend.confGet("/org/asteroidos/health/ui/open")).indexOf("cardioload@") === 0)
            // a tap on the black around it does nothing (no catch-all click)
            desktop.launched = []
            mouseClick(t, 192, 30)
            compare(desktop.launched, [])
        }

        function test_06_reads_only_on_screen() {
            var t = make()
            tryVerify(function () { return SensorlogdFixture.alive > 0 })
            t.visible = false
            tryCompare(SensorlogdFixture, "alive", 0)
            var r = SensorlogdFixture.reads
            SensorlogdFixture.changed()
            wait(50)
            compare(SensorlogdFixture.reads, r, "nothing read off screen")
            t.visible = true
            tryVerify(function () { return SensorlogdFixture.reads > r })
            cleanup()
            // a preview reads nothing
            var now = testRoot.fixedNow
            testRoot.tile = cardioComp.createObject(testRoot, { preview: true, clock: function () { return now } })
            wait(50)
            compare(SensorlogdFixture.alive, 0)
        }

        // ---- the registry: in the add list, not a default tile
        function test_07_registry() {
            var src = readFile(Qt.resolvedUrl("LauncherQml/home/TilesRing.qml"))
            verify(src.indexOf('"cardioload": { app: "asteroid-health", file: "tiles/CardioLoadTile.qml"') >= 0)
            var m = src.match(/defaultValue: (\["steps"[^\]]*\])/)
            verify(m !== null)
            verify(m[1].indexOf('"cardioload"') < 0, "not a default tile")
            verify(src.indexOf('"cardioload": { app: "asteroid-health", file: "tiles/CardioLoadTile.qml", name: qsTrId("id-tile-label-cardio-load"), icon: "ms-monitor_heart" }') >= 0,
                   "offered (no offered: false)")
        }
    }
}
