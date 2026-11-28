/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R8 C-08: the screen reader (qml/a11y/ScreenReader.qml): on and off (the key, the speech helper, "Screen reader
// on" / "off", the always-on screen put back), what is said for a node (TalkBack's state, name, type; a11y.js
// describe), the gestures (next, previous, activate, long press, explore, volume) on the launcher's own nodes and
// on the application in front over the bus (org.asteroidos.a11y.agent.p<pid>, JSON answers), the focus moving
// between the two, the window title, the crown moving the focus only outside scrolling views, and the input
// filter's switches. The launcher's agent, the window in front and the input filter are doubles; the bus and the
// speech are the DBusInterface double of tests/qml/mocks (nothing is spoken). MODE=st.
import QtQuick
import QtTest
import LauncherTest

Item {
    id: top
    width: 384
    height: 384

    QtObject { id: localeManager; property string changesObserver: "" }

    readonly property string kSr: "/org/asteroidos/a11y/screen-reader"
    readonly property string kShortcut: "/org/asteroidos/a11y/screen-reader-button-shortcut"
    readonly property string kAod: "/org/asteroidos/settings/always-on-display"

    // the launcher's agent: a list of nodes, a focus that does not wrap
    QtObject {
        id: localMock
        property var list: []
        property int index: -1
        property bool windowShown: false
        readonly property bool hasFocus: index >= 0
        readonly property rect focusRect: index >= 0 && index < list.length
                                          ? Qt.rect(list[index].x, list[index].y, list[index].width, list[index].height)
                                          : Qt.rect(0, 0, 0, 0)
        property int activations: 0
        property int longPresses: 0
        property int clears: 0
        function node(i, edge) {
            var n = JSON.parse(JSON.stringify(list[i]))
            n.edge = edge
            n.index = i
            n.count = list.length
            return n
        }
        function next() {
            if (list.length === 0) { index = -1; return ({}) }
            if (index + 1 >= list.length) return node(index, true)
            index++
            return node(index, false)
        }
        function previous() {
            if (list.length === 0) { index = -1; return ({}) }
            if (index <= 0) { index = Math.max(0, index); return node(index, true) }
            index--
            return node(index, false)
        }
        function at(x, y) {
            for (var i = 0; i < list.length; i++) {
                var n = list[i]
                if (x >= n.x && x < n.x + n.width && y >= n.y && y < n.y + n.height) {
                    index = i
                    return node(i, false)
                }
            }
            return ({})
        }
        function activate() { activations++; return index >= 0 }
        function longPress() { longPresses++; return index >= 0 }
        function clear() { clears++; index = -1 }
    }
    // the input filter
    QtObject {
        id: inputMock
        property bool enabled: false
        property real density: 0
        property bool crownToFocus: false
        property bool flipped: false
        signal swipe(int fingers, string first, string second)
        signal tap(int fingers, int taps, bool held, real x, real y)
        signal explore(real x, real y)
        signal crownStep(int direction)
    }
    // AppLifecycle and the window in front
    Item {
        id: appWindow
        width: 384
        height: 384
        property var window: ({ processId: 4242, title: "Settings" })
    }
    QtObject {
        id: lifecycleMock
        property Item topmostWindow: null
    }
    QtObject {
        id: volumeMock
        property int volume: 5
        property int maximumVolume: 10
    }

    Loader {
        id: ld
        anchors.fill: parent
        source: Qt.resolvedUrl("st/qml/a11y/ScreenReader.qml")
        onLoaded: {
            item.available = true
            item.localAgent = localMock
            item.lifecycle = lifecycleMock
            item.input = inputMock
            item.sceneRoot = top
            item.volume = volumeMock
        }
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
    function agentCalls(method) {
        var out = []
        for (var i = 0; i < Backend.calls.length; i++) {
            var c = Backend.calls[i]
            if (c.method === "org.asteroidos.a11y.Agent." + method)
                out.push({ target: c.target, args: c.args })
        }
        return out
    }
    function launcherNodes() {
        return [
            { name: "Connectivity", role: "button", x: 60, y: 70, width: 264, height: 60, enabled: true, scrollable: true },
            { name: "Wi-Fi", role: "switch", checkable: true, checked: true, x: 60, y: 140, width: 264, height: 60, enabled: true, scrollable: false },
            { name: "Display", role: "heading", x: 60, y: 210, width: 264, height: 40, enabled: true, scrollable: false }
        ]
    }

    TestCase {
        name: "ScreenReader"
        when: windowShown
        property var sr: null

        function init() {
            tryCompare(ld, "status", Loader.Ready, 20000)
            sr = ld.item
            Backend.conf = ({})
            Backend.confSet(kSr, false)
            Backend.calls = []
            Backend.replies = ({})
            Backend.errors = ({})
            localMock.list = launcherNodes()
            localMock.index = -1
            localMock.windowShown = false
            localMock.activations = 0
            localMock.longPresses = 0
            localMock.clears = 0
            lifecycleMock.topmostWindow = null
            sr.available = true
            sr.owner = ""
            sr.focused = null
            Backend.calls = []
        }
        function cleanup() {
            Backend.confSet(kSr, false)
        }
        function on() {
            Backend.confSet(kSr, true)
            tryCompare(sr, "running", true)
            Backend.calls = []
        }

        function test_01_off_nothing_runs() {
            compare(sr.running, false)
            compare(inputMock.enabled, false, "no filter while off")
            sr.swipe(1, "right", "")
            sr.explore(100, 100)
            sr.tapGesture(1, 2, false)
            compare(spoken().length, 0)
            compare(localMock.index, -1)
            compare(localMock.activations, 0)
            compare(agentCalls("Next").length, 0)
        }

        function test_02_on_and_off() {
            Backend.confSet(kAod, true)
            Backend.calls = []
            Backend.confSet(kSr, true)
            compare(sr.running, true)
            compare(inputMock.enabled, true)
            verify(inputMock.density > 0)
            compare(JSON.stringify(spoken()), JSON.stringify([qsTrId("id-sr-on")]))
            compare(Backend.confGet(kAod), false, "TalkBack is on: no always-on screen")
            compare(sr.touchExploring, true)
            Backend.calls = []
            Backend.confSet(kSr, false)
            compare(sr.running, false)
            compare(inputMock.enabled, false)
            compare(JSON.stringify(spoken()), JSON.stringify([qsTrId("id-sr-off")]))
            compare(Backend.confGet(kAod), true, "put back as it was")
            // not available (no speech helper): the key does nothing, nor the shortcut
            sr.available = false
            Backend.confSet(kSr, true)
            compare(sr.running, false)
            Backend.confSet(kShortcut, true)
            compare(sr.shortcutEnabled, false)
            sr.toggle()
            compare(Backend.confGet(kSr), true, "toggle does nothing")
            sr.available = true
            compare(sr.shortcutEnabled, true)
            sr.toggle()
            compare(Backend.confGet(kSr), false)
            Backend.confSet(kShortcut, false)
        }

        function test_03_descriptions() {
            var b = qsTrId("id-sr-role-button")
            compare(sr.describe({ name: "Connectivity", role: "button" }), "Connectivity, " + b)
            compare(sr.describe({ name: "Wi-Fi", role: "switch", checkable: true, checked: true }),
                    qsTrId("id-sr-state-on") + ", Wi-Fi, " + qsTrId("id-sr-role-switch"))
            compare(sr.describe({ name: "Wi-Fi", role: "switch", checkable: true, checked: false }),
                    qsTrId("id-sr-state-off") + ", Wi-Fi, " + qsTrId("id-sr-role-switch"))
            compare(sr.describe({ name: "Bluetooth", role: "button", checkable: true, checked: true }),
                    qsTrId("id-sr-state-on") + ", Bluetooth, " + b, "a toggle button: on / off")
            compare(sr.describe({ name: "Remember", role: "checkbox", checkable: true, checked: false }),
                    qsTrId("id-sr-state-not-checked") + ", Remember, " + qsTrId("id-sr-role-checkbox"))
            compare(sr.describe({ name: "Medium", role: "radio", checkable: true, checked: true }),
                    qsTrId("id-sr-state-checked") + ", Medium, " + qsTrId("id-sr-role-radio"))
            compare(sr.describe({ name: "Display", role: "heading" }), "Display, " + qsTrId("id-sr-role-heading"))
            compare(sr.describe({ name: "", role: "button" }), qsTrId("id-sr-unlabelled") + ", " + b)
            compare(sr.describe({ name: "Plain text", role: "" }), "Plain text")
            compare(sr.describe({ name: "Brightness", role: "slider", percent: 40 }),
                    "Brightness, " + qsTrId("id-sr-percent").arg(40) + ", " + qsTrId("id-sr-role-slider"))
            compare(sr.describe({ name: "Brightness", role: "slider", percent: 40, description: "Level 4" }),
                    "Brightness, Level 4, " + qsTrId("id-sr-role-slider"), "its own value text instead of the percent")
            compare(sr.describe({ name: "Sync", role: "button", enabled: false }),
                    "Sync, " + b + ", " + qsTrId("id-sr-state-disabled"))
            compare(sr.describe({ name: "Settings", role: "button", selected: true }),
                    qsTrId("id-sr-state-selected") + ", Settings, " + b)
            compare(sr.describe({ name: "Mail", description: "2 new", role: "" }), "Mail, 2 new")
            compare(sr.describe({ name: "", description: "Only a description", role: "" }), "Only a description")
        }

        function test_04_launcher_next_previous() {
            on()
            sr.swipe(1, "right", "")
            compare(JSON.stringify(spoken()), JSON.stringify(["Connectivity, " + qsTrId("id-sr-role-button")]))
            compare(sr.owner, "launcher")
            var ring = findChild(sr, "screenReaderRing")
            verify(ring.visible)
            compare(ring.x, 60)
            compare(ring.y, 70)
            compare(ring.width, 264)
            compare(ring.height, 60)
            compare(ring.border.color.toString(), "#bf39b500")
            sr.swipe(1, "right", "")
            sr.swipe(1, "right", "")
            sr.swipe(1, "left", "")
            var s = spoken()
            compare(s.length, 4)
            compare(s[1], qsTrId("id-sr-state-on") + ", Wi-Fi, " + qsTrId("id-sr-role-switch"))
            compare(s[2], "Display, " + qsTrId("id-sr-role-heading"))
            compare(s[3], qsTrId("id-sr-state-on") + ", Wi-Fi, " + qsTrId("id-sr-role-switch"))
            // the end: the focus stays and nothing is said again (no wrap)
            sr.swipe(1, "right", "")
            sr.swipe(1, "right", "")
            compare(spoken().length, 5)
            compare(localMock.index, 2)
            // up and down are the reading controls (not built): nothing
            sr.swipe(1, "up", "")
            sr.swipe(1, "down", "")
            compare(spoken().length, 5)
            compare(agentCalls("Next").length, 0, "the launcher had nodes: no application asked")
        }

        function test_05_activate_and_long_press() {
            on()
            sr.tapGesture(1, 2, false)
            compare(localMock.activations, 0, "nothing in focus: nothing")
            sr.next()
            sr.tapGesture(1, 2, false)
            compare(localMock.activations, 1)
            sr.tapGesture(1, 2, true)
            compare(localMock.longPresses, 1)
            // through the filter's signals
            inputMock.tap(1, 2, false, 100, 100)
            compare(localMock.activations, 2)
            inputMock.swipe(1, "right", "")
            compare(localMock.index, 1)
        }

        function test_06_application() {
            on()
            localMock.list = []
            localMock.windowShown = true
            lifecycleMock.topmostWindow = appWindow
            compare(JSON.stringify(spoken()), JSON.stringify(["Settings"]), "the window title")
            Backend.replies["org.asteroidos.a11y.Agent.Next"] = JSON.stringify({ name: "Connectivity", role: "button", x: 0, y: 80, width: 384, height: 70, scrollable: true, edge: false })
            sr.swipe(1, "right", "")
            var c = agentCalls("Next")
            compare(c.length, 1)
            compare(c[0].target, "org.asteroidos.a11y.agent.p4242")
            compare(sr.owner, "app")
            compare(spoken()[1], "Connectivity, " + qsTrId("id-sr-role-button"))
            compare(findChild(sr, "screenReaderRing").visible, false, "the application draws its own outline")
            // the end of the application's nodes: nothing said again
            Backend.replies["org.asteroidos.a11y.Agent.Next"] = JSON.stringify({ name: "Connectivity", role: "button", x: 0, y: 80, width: 384, height: 70, edge: true })
            sr.swipe(1, "right", "")
            compare(spoken().length, 2)
            sr.tapGesture(1, 2, false)
            compare(agentCalls("Activate").length, 1)
            sr.tapGesture(1, 2, true)
            compare(agentCalls("LongPress").length, 1)
            compare(localMock.activations, 0)
            // explore: in the application's own pixels
            Backend.replies["org.asteroidos.a11y.Agent.At"] = JSON.stringify({ name: "Display", role: "button", x: 0, y: 160, width: 384, height: 70 })
            sr.explore(200, 190)
            c = agentCalls("At")
            compare(c.length, 1)
            compare(JSON.stringify(c[0].args), "[200,190]")
            compare(spoken()[2], "Display, " + qsTrId("id-sr-role-button"))
            // still on it: nothing asked again
            sr.explore(210, 200)
            compare(agentCalls("At").length, 1)
            // no answer (an application without the agent): nothing said
            Backend.errors = ({ "org.asteroidos.a11y.Agent.Previous": "no such name" })
            sr.swipe(1, "left", "")
            compare(spoken().length, 3)
            Backend.errors = ({})
            // a heads-up over the application: the launcher's node first, the application lets its focus go
            localMock.windowShown = false
            localMock.list = [{ name: "Message from Ann", role: "button", x: 40, y: 100, width: 300, height: 120 }]
            sr.swipe(1, "right", "")
            compare(sr.owner, "launcher")
            compare(agentCalls("Clear").length, 1)
            compare(spoken()[3], "Message from Ann, " + qsTrId("id-sr-role-button"))
            // and back
            localMock.list = []
            localMock.windowShown = true
            Backend.replies["org.asteroidos.a11y.Agent.Next"] = JSON.stringify({ name: "Connectivity", role: "button", x: 0, y: 80, width: 384, height: 70 })
            sr.swipe(1, "right", "")
            compare(sr.owner, "app")
            verify(localMock.clears > 0)
            // another window: the focus starts again
            lifecycleMock.topmostWindow = null
            compare(sr.owner, "")
            compare(sr.focused, null)
        }

        function test_07_explore_launcher() {
            on()
            sr.explore(100, 150)
            compare(JSON.stringify(spoken()), JSON.stringify([qsTrId("id-sr-state-on") + ", Wi-Fi, " + qsTrId("id-sr-role-switch")]))
            sr.explore(110, 160)
            compare(spoken().length, 1, "the same node: not said again")
            sr.explore(100, 100)
            compare(spoken().length, 2)
            compare(spoken()[1], "Connectivity, " + qsTrId("id-sr-role-button"))
            sr.explore(5, 5)
            compare(spoken().length, 2, "nothing there, no application: nothing")
            inputMock.explore(100, 220)
            compare(spoken()[2], "Display, " + qsTrId("id-sr-role-heading"))
        }

        function test_08_crown() {
            on()
            compare(inputMock.crownToFocus, false, "nothing in focus: the crown scrolls")
            sr.next()
            compare(sr.focused.scrollable, true)
            compare(inputMock.crownToFocus, false, "in a list: the crown scrolls it")
            sr.next()
            compare(inputMock.crownToFocus, true, "outside anything that scrolls: the crown moves the focus")
            inputMock.crownStep(1)
            compare(localMock.index, 2)
            inputMock.crownStep(-1)
            compare(localMock.index, 1)
            Backend.confSet(kSr, false)
            compare(inputMock.crownToFocus, false)
        }

        function test_09_volume() {
            on()
            volumeMock.volume = 5
            sr.swipe(1, "right", "up")
            compare(volumeMock.volume, 6)
            sr.swipe(1, "right", "down")
            sr.swipe(1, "right", "down")
            compare(volumeMock.volume, 4)
            volumeMock.volume = 10
            sr.swipe(1, "right", "up")
            compare(volumeMock.volume, 10)
            compare(spoken().length, 0)
        }

        function test_10_flipped() {
            on()
            top.rotation = 180
            compare(inputMock.flipped, true)
            top.rotation = 0
            compare(inputMock.flipped, false)
        }
    }
}
