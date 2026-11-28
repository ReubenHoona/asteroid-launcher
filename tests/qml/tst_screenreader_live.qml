/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R8 C-08: the screen reader with the real agent of org.asteroid.controls (ScreenReaderTree.qml loads
// ScreenReaderAgent while the reader runs) over a scene laid out as the compositor's: the launcher's items, the
// application layer, an overlay drawn over it. What is said, the outline, activation by the item's own press
// action or by a tap, explore by touch, and the application read over the bus once nothing of the launcher is
// over its layer. MODE=st with OV= an overlay holding the r8-b controls plugin (harness/mkov8.sh: ov-r8).
import QtQuick
import QtTest
import LauncherTest

Item {
    id: top
    width: 384
    height: 384

    QtObject { id: localeManager; property string changesObserver: "" }
    readonly property string kSr: "/org/asteroidos/a11y/screen-reader"

    Item {
        id: scene
        anchors.fill: parent
        property int presses: 0
        property int clicks: 0
        Rectangle { anchors.fill: parent; color: "black" }
        Rectangle {
            id: tile
            x: 60; y: 60; width: 264; height: 80
            color: "#303030"
            Text { anchors.centerIn: parent; text: "Timer, 5 minutes"; color: "white" }
            Accessible.role: Accessible.Button
            Accessible.name: "Timer"
            Accessible.onPressAction: scene.presses++
        }
        Item {
            id: row
            x: 60; y: 160; width: 264; height: 60
            Text { anchors.centerIn: parent; text: "Wi-Fi"; color: "white" }
            MouseArea { anchors.fill: parent; onClicked: scene.clicks++ }
        }
        Item {
            id: appLayer
            anchors.fill: parent
            visible: false
            Rectangle { anchors.fill: parent; color: "#101010" }
            Text { x: 60; y: 100; text: "The application's own text"; color: "white" }
        }
        Text { id: headsUp; x: 60; y: 250; text: "Message from Ann"; color: "white"; visible: false }
        Loader {
            id: ld
            anchors.fill: parent
            z: 9
            source: Qt.resolvedUrl("st/qml/a11y/ScreenReader.qml")
            onLoaded: {
                item.available = true
                item.sceneRoot = scene
                item.windowLayer = appLayer
                item.lifecycle = lifecycleMock
            }
        }
    }
    Item {
        id: appWindow
        width: 384
        height: 384
        property var window: ({ processId: 777, title: "" })
    }
    QtObject {
        id: lifecycleMock
        property Item topmostWindow: null
    }

    function spoken() {
        var out = []
        for (var i = 0; i < Backend.calls.length; i++) {
            var c = Backend.calls[i]
            if (c.target === "org.asteroidos.assistant" && c.method === "org.asteroidos.assistant.Speak")
                out.push(c.args[0])
        }
        return out
    }

    TestCase {
        name: "ScreenReaderLive"
        when: windowShown
        property var sr: null

        function initTestCase() {
            tryCompare(ld, "status", Loader.Ready, 20000)
            sr = ld.item
            Backend.calls = []
            Backend.confSet(kSr, true)
            tryVerify(function () { return sr.local !== null }, 5000, "the agent loads while the reader runs")
            waitForRendering(scene)
        }

        function init() {
            Backend.calls = []
            appLayer.visible = false
            headsUp.visible = false
            lifecycleMock.topmostWindow = null
            sr.clearFocus()
            Backend.calls = []
        }

        function test_1_nodes_and_outline() {
            sr.swipe(1, "right", "")
            compare(JSON.stringify(spoken()), JSON.stringify(["Timer, " + qsTrId("id-sr-role-button")]))
            var ring = findChild(sr, "screenReaderRing")
            tryCompare(ring, "visible", true)
            compare(ring.x, 60)
            compare(ring.y, 60)
            compare(ring.width, 264)
            compare(ring.height, 80)
            sr.swipe(1, "right", "")
            compare(spoken()[1], "Wi-Fi", "a clickable item says its text")
            tryCompare(ring, "y", 160)
            sr.swipe(1, "right", "")
            compare(spoken().length, 2, "the end")
        }

        function test_2_activate() {
            var p = scene.presses, c = scene.clicks
            sr.next()
            sr.tapGesture(1, 2, false)
            compare(scene.presses, p + 1, "its own press action")
            compare(scene.clicks, c)
            sr.next()
            sr.tapGesture(1, 2, false)
            compare(scene.clicks, c + 1, "a tap at its middle")
        }

        function test_3_explore() {
            sr.explore(100, 190)
            compare(JSON.stringify(spoken()), JSON.stringify(["Wi-Fi"]))
            sr.explore(100, 80)
            compare(spoken()[1], "Timer, " + qsTrId("id-sr-role-button"))
        }

        function test_4_application_layer() {
            appLayer.visible = true
            lifecycleMock.topmostWindow = appWindow
            Backend.calls = []
            Backend.replies["org.asteroidos.a11y.Agent.Next"] = JSON.stringify({ name: "Alarm", role: "button", x: 0, y: 0, width: 10, height: 10 })
            sr.swipe(1, "right", "")
            var asked = Backend.calls.filter(function (c) { return c.method === "org.asteroidos.a11y.Agent.Next" })
            compare(asked.length, 1, "under the application nothing of the launcher is read")
            compare(asked[0].target, "org.asteroidos.a11y.agent.p777")
            compare(spoken()[0], "Alarm, " + qsTrId("id-sr-role-button"))
            compare(sr.owner, "app")
            // something of the launcher over the application comes first
            headsUp.visible = true
            sr.swipe(1, "right", "")
            compare(spoken()[1], "Message from Ann")
            compare(sr.owner, "launcher")
        }

        function test_5_off() {
            Backend.confSet(kSr, false)
            tryVerify(function () { return sr.local === null }, 5000, "no agent while the reader is off")
            Backend.confSet(kSr, true)
            tryVerify(function () { return sr.local !== null }, 5000)
        }
    }
}
