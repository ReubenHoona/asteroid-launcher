/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R8 C-08: the screen reader with the real agent of org.asteroid.controls (ScreenReaderTree.qml loads
// ScreenReaderAgent while the reader runs) over a scene laid out as the compositor's: the launcher's items, the
// application layer, an overlay drawn over it. What is said, the outline, activation by the item's own press
// action or by a tap, explore by touch, and the application read over the bus once nothing of the launcher is
// over its layer. MODE=st with OV= an overlay holding the r8-b controls plugin (harness/mkov8.sh: ov-r8).
// R12: the real controls' hints and actions: a SwipeToReveal card's Clear run from the menu's Actions, a Picker
// column being set (its hints, the crown left to it). OV= an overlay with the r12-a11y controls.
import QtQuick
import QtTest
import LauncherTest
import org.asteroid.controls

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
        // R9: a watch face with two complications (FaceLayer's node, ComplicationView's nodes)
        Item {
            id: face
            anchors.fill: parent
            visible: false
            Rectangle { anchors.fill: parent; color: "black" }
            property bool eosA11yOpaque: true
            property bool eosA11yLongPress: true
            Accessible.role: Accessible.Pane
            Accessible.name: "10:09, Sunday 29 November"
            Text { anchors.centerIn: parent; text: "10:09"; color: "white" }
            Item {
                x: 40; y: 152; width: 80; height: 80
                Accessible.role: Accessible.Button
                Accessible.name: "Steps, 4321"
                Accessible.onPressAction: scene.presses++
                MouseArea { anchors.fill: parent }
            }
            Item {
                x: 152; y: 40; width: 80; height: 80
                Accessible.role: Accessible.Button
                Accessible.name: "Sunday, 29 November"
                Accessible.onPressAction: scene.presses++
                MouseArea { anchors.fill: parent }
            }
        }
        // R12: a card in the real SwipeToReveal and a real Picker, over the rest
        Item {
            id: swipeArea
            anchors.fill: parent
            visible: false
            property int cleared: 0
            property bool eosA11yOpaque: true
            Rectangle { anchors.fill: parent; color: "black" }
            SwipeToReveal {
                x: 20; y: 120; width: 344; height: 100
                hasSecondaryAction: false
                onPrimaryAction: swipeArea.cleared++
                Rectangle {
                    width: 344; height: 100
                    color: "#303030"
                    Text { anchors.centerIn: parent; text: "Ann: See you at 6"; color: "white" }
                    MouseArea { anchors.fill: parent }
                }
            }
            Picker {
                id: livePicker
                x: 142; y: 240; width: 100; height: 120
                count: 60
                selectedOption: 7
            }
        }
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
                item.settingsOpener = homeMock
            }
        }
    }
    QtObject {
        id: homeMock
        property var opened: []
        function openSettings(page) { var l = opened.slice(); l.push(page); opened = l }
    }
    function speechDone() {
        Backend.emitSignal("org.asteroidos.assistant", "org.asteroidos.assistant", "SpeechStarted", [0])
        Backend.emitSignal("org.asteroidos.assistant", "org.asteroidos.assistant", "SpeechEnded", [0, "done"])
    }
    function earcons() {
        var out = []
        for (var i = 0; i < Backend.calls.length; i++)
            if (Backend.calls[i].target === "ngfd")
                out.push(Backend.calls[i].method)
        return out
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
            face.visible = false
            swipeArea.visible = false
            livePicker.focused = true
            sr.closeMenu()
            homeMock.opened = []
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

        // R9: the real agent's hint fields: the usage hint after the description, the earcon of an actionable node
        function test_6_hint_and_earcon() {
            sr.swipe(1, "right", "")
            compare(spoken()[0], "Timer, " + qsTrId("id-sr-role-button"))
            compare(JSON.stringify(earcons()), JSON.stringify(["eos_sr_focus_actionable"]))
            speechDone()
            compare(spoken()[1], qsTrId("id-sr-hint-activate").arg(qsTrId("id-sr-double-tap")))
            sr.swipe(1, "right", "")
            sr.swipe(1, "right", "")
            compare(earcons()[earcons().length - 1], "eos_sr_complete", "the end")
        }

        // R9: the face is one node, then each complication (the face's long press in its hint)
        function test_7_face_and_complications() {
            face.visible = true
            waitForRendering(scene)
            sr.swipe(1, "right", "")
            sr.swipe(1, "right", "")
            sr.swipe(1, "right", "")
            compare(JSON.stringify(spoken()), JSON.stringify(["10:09, Sunday 29 November", "Sunday, 29 November, " + qsTrId("id-sr-role-button"),
                                                              "Steps, 4321, " + qsTrId("id-sr-role-button")]))
            var p = scene.presses
            sr.tapGesture(1, 2, false)
            compare(scene.presses, p + 1, "a complication's own action")
            Backend.calls = []
            sr.swipe(1, "left", "")
            sr.swipe(1, "left", "")
            compare(spoken()[1], "10:09, Sunday 29 November")
            speechDone()
            compare(spoken()[2], qsTrId("id-sr-hint-long-press").arg(qsTrId("id-sr-double-tap")), "the face: long press")
        }

        // R9: the menu, read by the real agent over everything; its items activate
        function test_8_menu() {
            sr.swipe(1, "down", "right")
            compare(sr.menuOpen, true)
            waitForRendering(scene)
            compare(spoken()[0], qsTrId("id-sr-menu-title"))
            speechDone()
            compare(spoken()[1], qsTrId("id-sr-menu-read-from-top") + ", " + qsTrId("id-sr-role-button"), "the first item")
            var ring = findChild(sr, "screenReaderRing")
            tryCompare(ring, "visible", true)
            sr.swipe(1, "right", "")
            compare(spoken()[2], qsTrId("id-sr-menu-settings") + ", " + qsTrId("id-sr-role-button"))
            sr.swipe(1, "left", "")
            sr.swipe(1, "left", "")
            compare(spoken()[spoken().length - 1], qsTrId("id-sr-menu-title") + ", " + qsTrId("id-sr-role-heading"),
                    "the title, and nothing of what is under the menu")
            sr.swipe(1, "right", "")
            sr.swipe(1, "right", "")
            sr.tapGesture(1, 2, false)
            compare(sr.menuOpen, false)
            compare(JSON.stringify(homeMock.opened), JSON.stringify(["screen_reader_settings"]))
        }

        // R12: the card offers its Clear: the hint says the Actions are there, the menu lists them, Clear runs
        function test_9_actions_menu() {
            swipeArea.visible = true
            waitForRendering(scene)
            sr.swipe(1, "right", "")
            compare(spoken()[0], "Ann: See you at 6")
            speechDone()
            var tap = qsTrId("id-sr-double-tap")
            var actions = qsTrId("id-sr-hint-actions").arg(qsTrId("id-sr-menu-actions")).arg(qsTrId("id-sr-gesture-down-right"))
            verify(spoken()[1].indexOf(actions) > 0, spoken()[1])
            sr.swipe(1, "down", "right")
            compare(sr.menuOpen, true)
            compare(sr.menuItems[0].id, "actions")
            waitForRendering(scene)
            speechDone()
            compare(spoken()[spoken().length - 1], qsTrId("id-sr-menu-actions") + ", " + qsTrId("id-sr-role-button"))
            sr.tapGesture(1, 2, false)
            compare(sr.actionsOpen, true)
            waitForRendering(scene)
            speechDone()
            compare(spoken()[spoken().length - 1], qsTrId("id-ctl-swipe-clear") + ", " + qsTrId("id-sr-role-button"))
            sr.tapGesture(1, 2, false)
            compare(sr.menuOpen, false)
            compare(swipeArea.cleared, 1, "the card's own Clear, by the agent")
        }

        // R12: a picker column: its value, the Wear hint and its click label while it is being set; the crown turns it
        function test_10_picker() {
            swipeArea.visible = true
            waitForRendering(scene)
            sr.explore(192, 300)
            compare(spoken()[0], "07")
            compare(sr.focused.role, "picker")
            compare(sr.crownToFocus, false, "the crown turns the picker being set")
            speechDone()
            var tap = qsTrId("id-sr-double-tap")
            compare(spoken()[1], qsTrId("id-sr-hint-wear-adjust") + ", " + qsTrId("id-sr-hint-custom").arg(tap).arg(qsTrId("id-ctl-picker-hint-select")))
            // the crown turns it: its new value is said (once, though its name and description both changed)
            Backend.calls = []
            livePicker.selectedOption = 8
            tryVerify(function () { return spoken().length > 0 })
            wait(50)
            compare(JSON.stringify(spoken()), JSON.stringify(["08"]))
            livePicker.selectedOption = 7
            livePicker.focused = false
            sr.clearFocus()
            Backend.calls = []
            sr.explore(192, 300)
            compare(sr.crownToFocus, true)
            speechDone()
            compare(spoken()[1], qsTrId("id-sr-hint-custom").arg(tap).arg(qsTrId("id-ctl-picker-hint-adjust")))
        }

        function test_5_off() {
            Backend.confSet(kSr, false)
            tryVerify(function () { return sr.local === null }, 5000, "no agent while the reader is off")
            Backend.confSet(kSr, true)
            tryVerify(function () { return sr.local !== null }, 5000)
        }
    }
}
