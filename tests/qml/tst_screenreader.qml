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
// R9: the usage hints after the description (SpeechEnded), container info, the earcons (the Nemo.Ngf double of the
// mocks records them: nothing plays), notifications read as they arrive (the lipstick model double), the reading
// controls, the menu and Read from top, TalkBack's settings; the names of the face's complications.
// R12: the custom hints (click labels, the picker being set, actions), the menu's Actions (custom and editing ones),
// the Scroll and Paragraphs reading controls, the two-finger scroll's tone, grids and pagers in container info,
// notifications new speech does not cut, the call hint and the media control gesture.
import QtQuick
import QtTest
import LauncherTest
import "st/qml/complications/complications.js" as C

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
        // R9
        function first() {
            if (list.length === 0) { index = -1; return ({}) }
            index = 0
            return node(0, false)
        }
        function focusOn(item) { return first() }
        property int adjusts: 0
        function adjust(dir) {
            if (index < 0 || list[index].adjustable !== true) return ({})
            adjusts += dir
            var n = node(index, false)
            n.description = (5 + adjusts) + " of 10"
            // R12: the real agent's value change comes while its adjust runs
            focusTextChanged()
            return n
        }
        // R12: the focused node's text changed
        signal focusTextChanged()
        function current() { return index >= 0 && index < list.length ? node(index, false) : ({}) }
        function nextRole(role, dir) {
            for (var i = index + dir; i >= 0 && i < list.length; i += dir) {
                if (list[i].role === role) {
                    index = i
                    return node(i, false)
                }
            }
            return ({ edge: true })
        }
        // R12
        property var done: []
        function doAction(i) { var l = done.slice(); l.push("action " + i + " on " + (index >= 0 ? list[index].name : "")); done = l; return true }
        function edit(what) { var l = done.slice(); l.push("edit " + what + " on " + (index >= 0 ? list[index].name : "")); done = l; return true }
        property var pages: []
        function page(dir) {
            if (pages.length === 0) return ({ edge: true })
            var n = pages[0]
            pages = pages.slice(1)
            return n
        }
        property int scrollPos: -1
        function position() { return scrollPos }
        property var range: ({})
        function scrollRange() { return range }
    }
    // the input filter
    QtObject {
        id: inputMock
        property bool enabled: false
        property real density: 0
        property bool crownToFocus: false
        property bool flipped: false
        property bool touching: false
        property bool passingThrough: false
        signal swipe(int fingers, string first, string second)
        signal tap(int fingers, int taps, bool held, real x, real y)
        signal explore(real x, real y)
        signal exploreEnd()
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
    // R9: the modes engine and the home screen
    QtObject {
        id: modesMock
        property bool doNotDisturb: false
        property bool quiet: false
    }
    QtObject {
        id: homeMock
        property var opened: []
        function openSettings(page) { var l = opened.slice(); l.push(page); opened = l }
    }
    // R12: the call view (IncomingCall) and the media player
    QtObject {
        id: callMock
        property int callStateValue: 0
        property int answered: 0
        property int ended: 0
        function answer() { answered++ }
        function endCall() { ended++; return true }
    }
    QtObject {
        id: mediaMock
        property int toggles: 0
        function playPause() { toggles++; return true }
    }
    // a lipstick notification
    Component {
        id: notifComp
        QtObject {
            property string summary: ""
            property string body: ""
            property string category: ""
            property var hints: ({})
        }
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
            item.modesSource = modesMock
            item.settingsOpener = homeMock
        }
    }

    readonly property string kHints: "/org/asteroidos/a11y/screen-reader-hints"
    readonly property string kPositions: "/org/asteroidos/a11y/screen-reader-positions"
    readonly property string kRoles: "/org/asteroidos/a11y/screen-reader-roles"
    readonly property string kTitles: "/org/asteroidos/a11y/screen-reader-window-titles"
    readonly property string kScreenOff: "/org/asteroidos/a11y/screen-reader-screen-off"
    readonly property string kSounds: "/org/asteroidos/a11y/screen-reader-sounds"
    readonly property string kControls: "/org/asteroidos/a11y/screen-reader-controls"
    readonly property string kSpeed: "/org/asteroidos/assistant/tts-speed"

    // the speech daemon: the audio of session 0 began, then ended
    function speechDone(how) {
        Backend.emitSignal("org.asteroidos.assistant", "org.asteroidos.assistant", "SpeechStarted", [0])
        Backend.emitSignal("org.asteroidos.assistant", "org.asteroidos.assistant", "SpeechEnded", [0, how || "done"])
    }
    function earcons() {
        var out = []
        for (var i = 0; i < Backend.calls.length; i++)
            if (Backend.calls[i].target === "ngfd")
                out.push(Backend.calls[i].method)
        return out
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
            // R9: TalkBack's defaults on the watch
            Backend.confSet(kHints, true)
            Backend.confSet(kPositions, false)
            Backend.confSet(kRoles, true)
            Backend.confSet(kTitles, true)
            Backend.confSet(kScreenOff, false)
            Backend.confSet(kSounds, true)
            Backend.confSet(kControls, "")
            Backend.confSet(kSpeed, 1.0)
            modesMock.doNotDisturb = false
            modesMock.quiet = false
            inputMock.touching = false
            homeMock.opened = []
            localMock.adjusts = 0
            localMock.done = []
            localMock.pages = []
            localMock.scrollPos = -1
            inputMock.passingThrough = false
            callMock.callStateValue = 0
            callMock.answered = 0
            callMock.ended = 0
            mediaMock.toggles = 0
            sr.callView = callMock
            sr.mediaPlayer = mediaMock
            sr.displayOn = true
            sr.control = ""
            sr.reading = false
            sr.menuOpen = false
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

        // ---- R9 ----------------------------------------------------------------------------------------------

        // usage hints: said once the description is done (SpeechEnded "done" after SpeechStarted), as stock's
        function test_11_hints() {
            var tap = qsTrId("id-sr-double-tap")
            localMock.list = [
                { name: "Connectivity", role: "button", clickable: true, x: 60, y: 70, width: 264, height: 60, enabled: true },
                { name: "Wi-Fi", role: "switch", checkable: true, checked: true, clickable: true, x: 60, y: 140, width: 264, height: 60, enabled: true },
                { name: "Face", role: "", clickable: true, longClickable: true, x: 0, y: 210, width: 384, height: 40, enabled: true },
                { name: "Display", role: "heading", clickable: false, x: 60, y: 260, width: 264, height: 40, enabled: true },
                { name: "Sync", role: "button", clickable: true, x: 60, y: 310, width: 264, height: 40, enabled: false }
            ]
            on()
            sr.next()
            compare(spoken().length, 1)
            speechDone()
            compare(spoken()[1], qsTrId("id-sr-hint-activate").arg(tap))
            sr.next()
            speechDone()
            compare(spoken()[3], qsTrId("id-sr-hint-toggle").arg(tap), "a switch: toggle")
            sr.next()
            speechDone()
            compare(spoken()[5], qsTrId("id-sr-hint-activate").arg(tap) + ", " + qsTrId("id-sr-hint-long-press").arg(tap))
            sr.next()
            speechDone()
            compare(spoken().length, 7, "a heading has no hint")
            sr.next()
            speechDone()
            compare(spoken().length, 8, "nor a disabled button")
            // a description cut by the next one: no hint for it
            Backend.calls = []
            sr.previous()
            sr.previous()
            Backend.emitSignal("org.asteroidos.assistant", "org.asteroidos.assistant", "SpeechEnded", [0, "replaced"])
            compare(spoken().length, 2, "an end before the audio began, or replaced: nothing")
            speechDone("replaced")
            compare(spoken().length, 2)
            speechDone("done")
            compare(spoken()[2], qsTrId("id-sr-hint-activate").arg(tap) + ", " + qsTrId("id-sr-hint-long-press").arg(tap))
            // another session's speech (an answer): not ours
            Backend.calls = []
            sr.previous()
            Backend.emitSignal("org.asteroidos.assistant", "org.asteroidos.assistant", "SpeechStarted", [7])
            Backend.emitSignal("org.asteroidos.assistant", "org.asteroidos.assistant", "SpeechEnded", [7, "done"])
            compare(spoken().length, 1)
            // Speak usage hints off
            Backend.confSet(kHints, false)
            Backend.calls = []
            sr.next()
            speechDone()
            compare(spoken().length, 1)
            // Speak element type off: the type word goes, the state stays
            Backend.confSet(kRoles, false)
            Backend.calls = []
            sr.previous()
            compare(spoken()[0], qsTrId("id-sr-state-on") + ", Wi-Fi")
        }

        // container info: off on the watch (values-watch pref_speak_container_element_positions false); on, a new
        // list item says its place, coming into a list "In list, n items", leaving it "Out of list"
        function test_12_positions() {
            localMock.list = [
                { name: "Title", role: "heading", list: "", listIndex: -1, listCount: -1, x: 60, y: 20, width: 264, height: 40 },
                { name: "Alarm", role: "button", clickable: true, list: "a1", listIndex: 0, listCount: 12, x: 60, y: 70, width: 264, height: 60 },
                { name: "On", role: "switch", checkable: true, checked: true, clickable: true, list: "a1", listIndex: 0, listCount: 12, x: 260, y: 70, width: 60, height: 60 },
                { name: "Timer", role: "button", clickable: true, list: "a1", listIndex: 1, listCount: 12, x: 60, y: 140, width: 264, height: 60 },
                { name: "Done", role: "button", clickable: true, list: "", listIndex: -1, listCount: -1, x: 60, y: 300, width: 264, height: 60 }
            ]
            on()
            sr.next()
            sr.next()
            compare(spoken()[1], "Alarm, " + qsTrId("id-sr-role-button"), "off by default: nothing more")
            Backend.confSet(kPositions, true)
            Backend.calls = []
            sr.clearFocus()
            localMock.index = -1
            sr.next()
            sr.next()
            sr.next()
            sr.next()
            sr.next()
            var s = spoken()
            compare(s[0], "Title, " + qsTrId("id-sr-role-heading"))
            compare(s[1], "Alarm, " + qsTrId("id-sr-role-button") + ", " + qsTrId("id-sr-list-index").arg(1).arg(12)
                    + ", " + qsTrId("id-sr-in-list") + ", " + qsTrId("id-sr-list-items", 12))
            compare(s[2], qsTrId("id-sr-state-on") + ", On, " + qsTrId("id-sr-role-switch"), "the same list item: nothing more")
            compare(s[3], "Timer, " + qsTrId("id-sr-role-button") + ", " + qsTrId("id-sr-list-index").arg(2).arg(12))
            compare(s[4], "Done, " + qsTrId("id-sr-role-button") + ", " + qsTrId("id-sr-out-of-list"))
        }

        // earcons: ngfd events (the Nemo.Ngf double: nothing plays), off with Sound feedback
        function test_13_earcons() {
            localMock.list = [
                { name: "Title", role: "heading", clickable: false, scrollable: false, x: 60, y: 20, width: 264, height: 40 },
                { name: "Alarm", role: "button", clickable: true, scrollable: true, x: 60, y: 70, width: 264, height: 60 },
                { name: "Timer", role: "button", clickable: true, scrollable: true, scrolled: true, scrollPercent: 100, x: 60, y: 140, width: 264, height: 60 },
                { name: "Done", role: "button", clickable: true, scrollable: false, x: 60, y: 300, width: 264, height: 60 }
            ]
            on()
            compare(earcons().length, 0)
            sr.next()
            sr.next()
            sr.next()
            sr.next()
            sr.next()
            compare(JSON.stringify(earcons()), JSON.stringify(["eos_sr_focus", "eos_sr_chime_up", "eos_sr_scroll_4", "eos_sr_focus_actionable",
                                                               "eos_sr_chime_down", "eos_sr_complete"]))
            // a window: its title with window_state
            Backend.calls = []
            localMock.list = []
            lifecycleMock.topmostWindow = appWindow
            compare(JSON.stringify(earcons()), JSON.stringify(["eos_sr_window"]))
            compare(spoken()[0], "Settings")
            // Speak window names off: no title
            lifecycleMock.topmostWindow = null
            Backend.confSet(kTitles, false)
            Backend.calls = []
            lifecycleMock.topmostWindow = appWindow
            compare(spoken().length, 0)
            compare(earcons().length, 0)
            // Sound feedback off: no earcons
            lifecycleMock.topmostWindow = null
            Backend.confSet(kSounds, false)
            localMock.list = launcherNodes()
            localMock.index = -1
            Backend.calls = []
            sr.next()
            compare(spoken().length, 1)
            compare(earcons().length, 0)
            // off: nothing at all
            Backend.confSet(kSounds, true)
            Backend.confSet(kSr, false)
            Backend.calls = []
            sr.next()
            compare(earcons().length, 0)
        }

        function notif(props) {
            var n = createTemporaryObject(notifComp, top, props)
            verify(n)
            return n
        }

        // a new notification is read as it arrives, but in Do Not Disturb, Bedtime or Theater, while a finger is on
        // the screen, with the screen off (unless Speak notifications when screen is off), or a quiet post
        function test_14_notifications() {
            on()
            // R12: a notification does not cut the speech playing ("Screen reader on" here): it is done first
            speechDone()
            tryVerify(function () { return sr.notificationModel !== null })
            var m = sr.notificationModel
            m.add(notif({ summary: "Early", body: "before the list was filled" }))
            compare(spoken().length, 0, "the model is not filled yet: not news")
            m.populated = true
            m.add(notif({ summary: "Ann", body: "See you at 6", hints: { "x-asteroid-category": "msg" } }))
            compare(JSON.stringify(spoken()), JSON.stringify([qsTrId("id-sr-category-msg") + ", Ann, See you at 6"]))
            // R12: each notification is said to its end before the next one (TalkBack's queue mode 2)
            m.add(notif({ summary: "Backup done", body: "", category: "" }))
            compare(spoken().length, 1)
            speechDone()
            compare(spoken()[1], "Backup done")
            speechDone()
            m.add(notif({ summary: "Bob", body: "Hi", category: "im.received" }))
            compare(spoken()[2], qsTrId("id-sr-category-msg") + ", Bob, Hi", "lipstick's category")
            speechDone()
            Backend.calls = []
            modesMock.doNotDisturb = true
            m.add(notif({ summary: "Ann", body: "In Do Not Disturb" }))
            modesMock.doNotDisturb = false
            modesMock.quiet = true
            m.add(notif({ summary: "Ann", body: "In Bedtime" }))
            modesMock.quiet = false
            inputMock.touching = true
            m.add(notif({ summary: "Ann", body: "A finger on the screen" }))
            inputMock.touching = false
            sr.displayOn = false
            m.add(notif({ summary: "Ann", body: "The screen off" }))
            m.add(notif({ summary: "Phone", body: "Sent again", hints: { "x-nemo-feedback-suppressed": true } }))
            m.add(notif({ summary: "", body: "" }))
            compare(spoken().length, 0)
            Backend.confSet(kScreenOff, true)
            m.add(notif({ summary: "Ann", body: "Read with the screen off", hints: { "x-nemo-feedback-suppressed": true, "x-nemo-preview-body": "Read with the screen off" } }))
            compare(spoken()[0], "Ann, Read with the screen off", "Speak notifications when screen is off; a preview is news")
            // off: no model at all
            Backend.confSet(kSr, false)
            tryVerify(function () { return sr.notificationModel === null })
        }

        // reading controls: down then up / up then down choose, down / up act; the watch's defaults
        function test_15_reading_controls() {
            localMock.list = [
                { name: "Wi-Fi on", role: "button", clickable: true, x: 60, y: 70, width: 264, height: 60, enabled: true },
                { name: "Display", role: "heading", x: 60, y: 140, width: 264, height: 40, enabled: true },
                { name: "Brightness", role: "slider", adjustable: true, description: "5 of 10", x: 60, y: 200, width: 264, height: 60, enabled: true },
                { name: "Sound", role: "heading", x: 60, y: 270, width: 264, height: 40, enabled: true }
            ]
            on()
            sr.next()
            Backend.calls = []
            // Characters (the first control): down = next, up = previous
            sr.swipe(1, "down", "")
            sr.swipe(1, "down", "")
            sr.swipe(1, "down", "")
            sr.swipe(1, "up", "")
            compare(JSON.stringify(spoken()), JSON.stringify(["W", "i", "-", "i"]))
            // Words
            Backend.calls = []
            sr.swipe(1, "down", "up")
            compare(spoken()[0], qsTrId("id-sr-control-words"))
            compare(sr.currentControl, "words")
            sr.cursor = null
            sr.swipe(1, "down", "")
            sr.swipe(1, "down", "")
            compare(spoken()[1], "Wi-Fi")
            compare(spoken()[2], "on")
            // the end of the text: the focus moves on
            sr.swipe(1, "down", "")
            compare(localMock.index, 1)
            compare(spoken()[3], "Display, " + qsTrId("id-sr-role-heading"))
            // Headings
            Backend.calls = []
            sr.swipe(1, "down", "up")
            compare(spoken()[0], qsTrId("id-sr-control-headings"))
            sr.swipe(1, "down", "")
            compare(localMock.index, 3)
            compare(spoken()[1], "Sound, " + qsTrId("id-sr-role-heading"))
            sr.swipe(1, "down", "")
            compare(spoken()[2], qsTrId("id-sr-no-next-heading"))
            compare(localMock.index, 3, "the focus stays")
            // Speech rate: Text-to-speech output's rates (C-07)
            Backend.calls = []
            sr.swipe(1, "down", "up")
            compare(spoken()[0], qsTrId("id-sr-control-speech-rate"))
            sr.swipe(1, "down", "")
            compare(Backend.confGet(kSpeed), 1.5)
            compare(spoken()[1], qsTrId("id-sr-speech-rate").arg(150))
            sr.swipe(1, "up", "")
            sr.swipe(1, "up", "")
            compare(Backend.confGet(kSpeed), 0.8)
            // R12: Scroll (on on the watch), then Volume
            sr.swipe(1, "down", "up")
            compare(sr.currentControl, "scroll")
            sr.swipe(1, "down", "up")
            compare(sr.currentControl, "volume")
            volumeMock.volume = 5
            sr.swipe(1, "down", "")
            compare(volumeMock.volume, 6)
            // round: back to Characters; and up then down goes back
            sr.swipe(1, "down", "up")
            compare(sr.currentControl, "characters")
            sr.swipe(1, "up", "down")
            compare(sr.currentControl, "volume")
            // Lines and Controls are not on the watch by default; the list can have them
            Backend.confSet(kControls, "characters,lines,controls")
            compare(JSON.stringify(sr.controls), JSON.stringify(["characters", "lines", "controls"]))
            // on a slider up and down step it, whatever the control (Adjust slider)
            Backend.calls = []
            localMock.index = 1
            sr.next()
            compare(sr.focused.name, "Brightness")
            sr.swipe(1, "down", "")
            compare(localMock.adjusts, 1)
            compare(spoken()[1], "6 of 10")
            sr.swipe(1, "up", "")
            sr.swipe(1, "up", "")
            compare(localMock.adjusts, -1)
        }

        // the menu (down then right): Read from top, Screen reader settings
        function test_16_menu_and_read_from_top() {
            on()
            sr.next()
            Backend.calls = []
            sr.swipe(1, "down", "right")
            compare(sr.menuOpen, true)
            var menu = findChild(sr, "screenReaderMenu")
            verify(menu.visible)
            compare(spoken()[0], qsTrId("id-sr-menu-title"))
            compare(JSON.stringify(sr.menuItems.map(function (i) { return i.text })),
                    JSON.stringify([qsTrId("id-sr-menu-read-from-top"), qsTrId("id-sr-menu-settings")]))
            // up then right is unassigned on the watch
            sr.swipe(1, "down", "right")
            compare(sr.menuOpen, false, "the gesture again closes it")
            sr.openMenu()
            sr.menuAction("settings")
            compare(sr.menuOpen, false)
            compare(JSON.stringify(homeMock.opened), JSON.stringify(["screen_reader_settings"]))
            // Read from top: every node, one after the other, then the end
            Backend.calls = []
            sr.openMenu()
            sr.menuAction("readFromTop")
            compare(sr.reading, true)
            compare(localMock.index, 0)
            speechDone()
            compare(localMock.index, 1)
            speechDone()
            compare(localMock.index, 2)
            speechDone()
            compare(sr.reading, false, "the end")
            var s = spoken()
            compare(s[s.length - 3], "Connectivity, " + qsTrId("id-sr-role-button"))
            compare(s[s.length - 1], "Display, " + qsTrId("id-sr-role-heading"))
            verify(earcons().indexOf("eos_sr_complete") >= 0)
            // a gesture stops it
            sr.readFromTop()
            compare(sr.reading, true)
            sr.explore(5, 5)
            compare(sr.reading, false)
            speechDone()
            compare(localMock.index, 0, "no more")
        }
    }

    // R12
    TestCase {
        name: "ScreenReaderR12"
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
            localMock.done = []
            localMock.pages = []
            localMock.scrollPos = -1
            lifecycleMock.topmostWindow = null
            sr.available = true
            sr.owner = ""
            sr.focused = null
            Backend.confSet(kHints, true)
            Backend.confSet(kPositions, false)
            Backend.confSet(kRoles, true)
            Backend.confSet(kTitles, true)
            Backend.confSet(kScreenOff, false)
            Backend.confSet(kSounds, true)
            Backend.confSet(kControls, "")
            Backend.confSet(kSpeed, 1.0)
            modesMock.doNotDisturb = false
            modesMock.quiet = false
            inputMock.touching = false
            inputMock.passingThrough = false
            callMock.callStateValue = 0
            callMock.answered = 0
            callMock.ended = 0
            mediaMock.toggles = 0
            sr.callView = callMock
            sr.mediaPlayer = mediaMock
            sr.displayOn = true
            sr.control = ""
            sr.reading = false
            sr.menuOpen = false
            Backend.calls = []
        }
        function cleanup() {
            Backend.confSet(kSr, false)
        }
        function on() {
            Backend.confSet(kSr, true)
            tryCompare(sr, "running", true)
            // "Screen reader on" is done (a notification would wait behind it)
            speechDone()
            Backend.calls = []
        }

        // the custom hints: a click label ("Double-tap to Select the value"), the picker being set (the Wear hint
        // first, the crown left to it), a long click label, the Actions of a node that has some
        function test_01_custom_hints() {
            var tap = qsTrId("id-sr-double-tap")
            var actions = qsTrId("id-sr-hint-actions").arg(qsTrId("id-sr-menu-actions")).arg(qsTrId("id-sr-gesture-down-right"))
            localMock.list = [
                { name: "Hour", description: "07", role: "picker", clickable: true, inputFocused: true, clickLabel: "Select the value", x: 60, y: 70, width: 100, height: 120, enabled: true },
                { name: "Minute", description: "30", role: "picker", clickable: true, inputFocused: false, clickLabel: "Adjust the value", x: 200, y: 70, width: 100, height: 120, enabled: true },
                { name: "Ann", role: "", clickable: true, actions: ["Clear"], x: 60, y: 200, width: 264, height: 60, enabled: true },
                { name: "Labelled", role: "", clickable: true, longClickable: true, clickLabel: "Open the message", longClickLabel: "Edit", x: 60, y: 270, width: 264, height: 40, enabled: true },
                { name: "Reply", role: "editbox", clickable: true, editing: true, inputFocused: true, x: 60, y: 320, width: 264, height: 40, enabled: true }
            ]
            on()
            sr.next()
            compare(spoken()[0], "Hour, 07", "the column and its value, no role word")
            compare(sr.crownToFocus, false, "the picker being set keeps the crown")
            speechDone()
            compare(spoken()[1], qsTrId("id-sr-hint-wear-adjust") + ", " + qsTrId("id-sr-hint-custom").arg(tap).arg("Select the value"))
            sr.next()
            compare(sr.crownToFocus, true, "another column: the crown moves the focus")
            speechDone()
            compare(spoken()[3], qsTrId("id-sr-hint-custom").arg(tap).arg("Adjust the value"))
            sr.next()
            speechDone()
            compare(spoken()[5], qsTrId("id-sr-hint-activate").arg(tap) + ", " + actions)
            sr.next()
            speechDone()
            compare(spoken()[7], qsTrId("id-sr-hint-custom").arg(tap).arg("Open the message") + ", "
                    + qsTrId("id-sr-hint-custom-long").arg(tap).arg("Edit"))
            sr.next()
            speechDone()
            compare(spoken()[9], qsTrId("id-sr-hint-edit").arg(tap) + ", " + actions, "an edit box being typed in has editing actions")
        }

        // the menu's Actions: the node's custom actions, then (an edit box being typed in) Move cursor to beginning / end;
        // the menu closes and the node's agent runs it with the focus back on the node
        function test_02_actions_menu() {
            localMock.list = [
                { name: "Ann", role: "", clickable: true, actions: ["Clear", "Mute"], x: 60, y: 70, width: 264, height: 60, enabled: true },
                { name: "Reply", role: "editbox", clickable: true, editing: true, actions: [], x: 60, y: 140, width: 264, height: 60, enabled: true },
                { name: "Display", role: "heading", x: 60, y: 210, width: 264, height: 40, enabled: true }
            ]
            on()
            sr.next()
            sr.swipe(1, "down", "right")
            compare(sr.menuOpen, true)
            compare(JSON.stringify(sr.menuItems.map(function (i) { return i.text })),
                    JSON.stringify([qsTrId("id-sr-menu-actions"), qsTrId("id-sr-menu-read-from-top"), qsTrId("id-sr-menu-settings")]))
            Backend.calls = []
            sr.menuAction("actions", sr.menuItems[0])
            compare(sr.menuOpen, true)
            compare(sr.actionsOpen, true)
            compare(spoken()[0], qsTrId("id-sr-menu-actions"), "the list's title")
            compare(JSON.stringify(sr.menuItems.map(function (i) { return i.text })), JSON.stringify(["Clear", "Mute"]))
            sr.menuAction(sr.menuItems[1].id, sr.menuItems[1])
            compare(sr.menuOpen, false)
            compare(JSON.stringify(localMock.done), JSON.stringify(["action 1 on Ann"]))
            // the edit box
            localMock.index = 0
            sr.next()
            compare(sr.focused.name, "Reply")
            sr.openMenu()
            sr.menuAction("actions", sr.menuItems[0])
            compare(JSON.stringify(sr.menuItems.map(function (i) { return i.text })),
                    JSON.stringify([qsTrId("id-sr-edit-move-to-start"), qsTrId("id-sr-edit-move-to-end")]))
            sr.menuAction(sr.menuItems[1].id, sr.menuItems[1])
            compare(localMock.done[1], "edit end on Reply")
            // a node without actions: no Actions entry
            sr.next()
            sr.openMenu()
            compare(sr.menuItems[0].id, "readFromTop")
            sr.closeMenu()
            // an application's node: its agent, over the bus
            localMock.list = []
            localMock.index = -1
            lifecycleMock.topmostWindow = appWindow
            localMock.windowShown = true
            Backend.replies = ({ "org.asteroidos.a11y.Agent.Next": JSON.stringify({ name: "Bob", role: "", clickable: true, actions: ["Archive"], x: 10, y: 20, width: 100, height: 40, enabled: true, edge: false }),
                                 "org.asteroidos.a11y.Agent.At": JSON.stringify({ name: "Bob", role: "", clickable: true, actions: ["Archive"], x: 10, y: 20, width: 100, height: 40, enabled: true, edge: false }) })
            sr.next()
            compare(sr.owner, "app")
            sr.openMenu()
            sr.menuAction("actions", sr.menuItems[0])
            Backend.calls = []
            sr.menuAction(sr.menuItems[0].id, sr.menuItems[0])
            var at = agentCalls("At")
            compare(at.length, 1)
            compare(at[0].args[0], 60, "the node's middle")
            compare(at[0].args[1], 40)
            var da = agentCalls("DoAction")
            compare(da.length, 1)
            compare(da[0].args[0], 0)
            lifecycleMock.topmostWindow = null
        }

        // Scroll (on by default on the watch, before the volume) and Paragraphs (off by default)
        function test_03_scroll_and_paragraphs() {
            compare(JSON.stringify(sr.controls), JSON.stringify(["characters", "words", "headings", "speechRate", "scroll", "volume"]))
            on()
            sr.next()
            for (var i = 0; i < 4; i++)
                sr.swipe(1, "down", "up")
            compare(sr.currentControl, "scroll")
            compare(spoken()[spoken().length - 1], qsTrId("id-sr-control-scroll"))
            localMock.pages = [{ name: "Item 5", role: "button", clickable: true, scrolled: true, scrollPercent: 50, x: 60, y: 70, width: 264, height: 60, enabled: true }]
            localMock.range = { from: 4, to: 8, count: 30, pager: false }
            Backend.calls = []
            sr.swipe(1, "down", "")
            compare(spoken()[0], "Item 5, " + qsTrId("id-sr-role-button"))
            verify(earcons().indexOf("eos_sr_scroll_2") >= 0, JSON.stringify(earcons()))
            // R12: then TalkBack's scroll position (ACTION_SCROLL_SHORTCUT), in place of the hint
            speechDone()
            compare(spoken()[1], qsTrId("id-sr-scroll-from-to").arg(5).arg(9).arg(30))
            localMock.pages = [{ name: "Face 2", role: "", scrolled: true, scrollPercent: 50, x: 0, y: 0, width: 384, height: 384, enabled: true }]
            localMock.range = { from: 1, to: 1, count: 3, pager: true, pageIndex: 1, pageCount: 3 }
            Backend.calls = []
            sr.swipe(1, "down", "")
            speechDone()
            compare(spoken()[1], qsTrId("id-sr-page-index").arg(2).arg(3), "a pager: its page")
            localMock.range = {}
            Backend.calls = []
            sr.swipe(1, "up", "")
            compare(JSON.stringify(earcons()), JSON.stringify(["eos_sr_complete"]), "nothing further")
            // Paragraphs: what new lines separate, then the next node
            Backend.confSet(kControls, "characters,paragraphs")
            compare(JSON.stringify(sr.controls), JSON.stringify(["characters", "paragraphs"]))
            localMock.list = [
                { name: "First part\nSecond part", role: "", x: 60, y: 70, width: 264, height: 60, enabled: true },
                { name: "Display", role: "heading", x: 60, y: 210, width: 264, height: 40, enabled: true }
            ]
            localMock.index = -1
            sr.next()
            sr.swipe(1, "down", "up")
            compare(sr.currentControl, "paragraphs")
            compare(spoken()[spoken().length - 1], qsTrId("id-sr-control-paragraphs"))
            Backend.calls = []
            sr.swipe(1, "down", "")
            sr.swipe(1, "down", "")
            sr.swipe(1, "down", "")
            compare(JSON.stringify(spoken()), JSON.stringify(["First part", "Second part", "Display, " + qsTrId("id-sr-role-heading")]))
        }

        // two fingers scrolled and lifted: the scroll tone at the view's new place (the launcher's view, else the
        // application's over the bus)
        function test_04_two_finger_scroll_tone() {
            on()
            localMock.scrollPos = 75
            inputMock.passingThrough = true
            compare(earcons().length, 0)
            inputMock.passingThrough = false
            compare(JSON.stringify(earcons()), JSON.stringify(["eos_sr_scroll_3"]))
            wait(700)
            compare(spoken().length, 0, "not a pager: no position said (stock: only with verbose scroll announcements)")
            // R12: two fingers moved a pager: its page 0.5 s later (ACTION_MANUAL_SCROLL of a role 16 view)
            localMock.range = { from: 2, to: 2, count: 4, pager: true, pageIndex: 2, pageCount: 4 }
            inputMock.passingThrough = true
            inputMock.passingThrough = false
            tryVerify(function () { return spoken().length === 1 }, 3000)
            compare(spoken()[0], qsTrId("id-sr-page-index").arg(3).arg(4))
            localMock.range = {}
            Backend.calls = []
            localMock.list = []
            localMock.scrollPos = -1
            localMock.windowShown = true
            lifecycleMock.topmostWindow = appWindow
            Backend.calls = []
            Backend.replies = ({ "org.asteroidos.a11y.Agent.Position": 25 })
            inputMock.passingThrough = true
            inputMock.passingThrough = false
            compare(agentCalls("Position").length, 1)
            compare(JSON.stringify(earcons()), JSON.stringify(["eos_sr_scroll_1"]))
            // no view: nothing
            Backend.calls = []
            Backend.replies = ({ "org.asteroidos.a11y.Agent.Position": -1 })
            inputMock.passingThrough = true
            inputMock.passingThrough = false
            compare(earcons().length, 0)
            lifecycleMock.topmostWindow = null
        }

        // grids and pagers in container info (Speak container info on)
        function test_05_grid_and_pager_positions() {
            Backend.confSet(kPositions, true)
            localMock.list = [
                { name: "App 0", role: "", grid: "g1", gridRow: 0, gridColumn: 0, gridRows: 3, gridColumns: 3, x: 40, y: 40, width: 100, height: 100 },
                { name: "App 1", role: "", grid: "g1", gridRow: 0, gridColumn: 1, gridRows: 3, gridColumns: 3, x: 140, y: 40, width: 100, height: 100 },
                { name: "App 3", role: "", grid: "g1", gridRow: 1, gridColumn: 0, gridRows: 3, gridColumns: 3, x: 40, y: 140, width: 100, height: 100 },
                { name: "Face 1", role: "", pager: "p1", pageIndex: 0, pageCount: 3, x: 0, y: 250, width: 384, height: 40 },
                { name: "Edit", role: "button", pager: "p1", pageIndex: 0, pageCount: 3, x: 0, y: 290, width: 384, height: 20 },
                { name: "Face 2", role: "", pager: "p1", pageIndex: 1, pageCount: 3, x: 0, y: 310, width: 384, height: 20 },
                { name: "Done", role: "button", x: 60, y: 340, width: 264, height: 40 }
            ]
            on()
            for (var i = 0; i < 7; i++)
                sr.next()
            var s = spoken()
            var w = sr.words
            compare(s[0], "App 0, " + w.rowIndex.arg(1) + ", " + w.columnIndex.arg(1) + ", " + w.inGrid + ", " + w.rows(3) + ", " + w.columns(3))
            compare(s[1], "App 1, " + w.columnIndex.arg(2), "the same row: the column only")
            compare(s[2], "App 3, " + w.rowIndex.arg(2) + ", " + w.columnIndex.arg(1))
            compare(s[3], "Face 1, " + w.inHorizontalPager + ", " + w.pageOf.arg(1).arg(3), "from the grid into the pager: the pager only")
            compare(s[4], "Edit, " + qsTrId("id-sr-role-button"), "the same page: nothing more")
            compare(s[5], "Face 2, " + w.pageOf.arg(2).arg(3))
            compare(s[6], "Done, " + qsTrId("id-sr-role-button") + ", " + w.outOfHorizontalPager)
            compare(w.rows(3), qsTrId("id-sr-grid-rows", 3))
        }

        function notif(props) {
            var n = createTemporaryObject(notifComp, top, props)
            verify(n)
            return n
        }

        // notifications: new speech waits behind them (the newest of it), another notification after it; the call's
        // hint; the guard when the speech daemon says nothing
        function test_06_notifications_held_and_call_hint() {
            localMock.list = [
                { name: "Connectivity", role: "button", clickable: true, x: 60, y: 70, width: 264, height: 60, enabled: true },
                { name: "Wi-Fi", role: "switch", checkable: true, checked: true, clickable: true, x: 60, y: 140, width: 264, height: 60, enabled: true }
            ]
            on()
            tryVerify(function () { return sr.notificationModel !== null })
            var m = sr.notificationModel
            m.populated = true
            m.add(notif({ summary: "Ann", body: "See you at 6", hints: { "x-asteroid-category": "msg" } }))
            compare(spoken().length, 1)
            compare(sr.holding, true)
            Backend.emitSignal("org.asteroidos.assistant", "org.asteroidos.assistant", "SpeechStarted", [0])
            sr.next()
            sr.next()
            compare(spoken().length, 1, "the focus waits: new speech does not cut a notification")
            m.add(notif({ summary: "Bob", body: "Hi", hints: { "x-asteroid-category": "msg" } }))
            compare(spoken().length, 1)
            Backend.emitSignal("org.asteroidos.assistant", "org.asteroidos.assistant", "SpeechEnded", [0, "done"])
            compare(spoken()[1], qsTrId("id-sr-state-on") + ", Wi-Fi, " + qsTrId("id-sr-role-switch"), "the newest focus, not the one before")
            compare(sr.holding, false)
            speechDone()
            compare(spoken()[2], qsTrId("id-sr-category-msg") + ", Bob, Hi", "the second notification after the focus that waited")
            compare(sr.holding, true)
            speechDone()
            compare(spoken()[3], qsTrId("id-sr-hint-toggle").arg(qsTrId("id-sr-double-tap")), "the focus's hint after it")
            speechDone()
            // a call: the media control's hint
            Backend.calls = []
            m.add(notif({ summary: "Ann", body: "Incoming call", hints: { "x-asteroid-category": "call" } }))
            compare(spoken()[0], qsTrId("id-sr-category-call") + ", Ann, Incoming call, "
                    + qsTrId("id-sr-hint-call").arg(qsTrId("id-sr-gesture-media")))
            speechDone()
            Backend.confSet(kHints, false)
            Backend.calls = []
            m.add(notif({ summary: "Ann", body: "Incoming call", hints: { "x-asteroid-category": "call" } }))
            compare(spoken()[0], qsTrId("id-sr-category-call") + ", Ann, Incoming call", "usage hints off: no hint")
            // the daemon says nothing: the guard lets the waiting speech go
            Backend.calls = []
            sr.previous()
            compare(spoken().length, 0)
            tryCompare(sr, "holding", false, 15000)
            compare(spoken()[0], "Connectivity, " + qsTrId("id-sr-role-button"))
        }

        // quiet phone notifications (R12: btsyncd's importance): stock reads a new post above IMPORTANCE_MIN
        function test_07_phone_importance() {
            on()
            tryVerify(function () { return sr.notificationModel !== null })
            var m = sr.notificationModel
            m.populated = true
            m.add(notif({ summary: "Shop", body: "Low importance", hints: { "x-nemo-feedback-suppressed": true, "x-asteroid-importance": 2 } }))
            compare(spoken()[0], "Shop, Low importance", "a silent (low) one is read")
            speechDone()
            Backend.calls = []
            m.add(notif({ summary: "Weather", body: "Min importance", hints: { "x-nemo-feedback-suppressed": true, "x-asteroid-importance": 1 } }))
            m.add(notif({ summary: "Ann", body: "Sent again", hints: { "x-nemo-feedback-suppressed": true, "x-asteroid-importance": 4, "x-asteroid-resync": true } }))
            m.add(notif({ summary: "Old phone", body: "No importance", hints: { "x-nemo-feedback-suppressed": true } }))
            compare(spoken().length, 0, "min, a repost after a reconnection, or quiet without the importance: not read")
            modesMock.doNotDisturb = true
            m.add(notif({ summary: "Ann", body: "In DND", hints: { "x-asteroid-importance": 4 } }))
            compare(spoken().length, 0, "Do Not Disturb")
            modesMock.doNotDisturb = false
        }

        // a picker or slider in focus changed by other means (the crown, two fingers, its own segments): its value is
        // said (TalkBack speaks the content change of the focused node); not for other nodes, not twice for the
        // reader's own adjust
        function test_09_value_changes() {
            localMock.list = [
                { name: "Hour", description: "07", role: "picker", clickable: true, inputFocused: true, x: 60, y: 70, width: 100, height: 120, enabled: true },
                { name: "Brightness", role: "slider", adjustable: true, description: "5 of 10", x: 60, y: 200, width: 264, height: 60, enabled: true },
                { name: "Clock", role: "", x: 60, y: 300, width: 100, height: 40, enabled: true }
            ]
            on()
            sr.next()
            Backend.calls = []
            var l = localMock.list
            l[0].description = "08"
            localMock.list = l
            localMock.focusTextChanged()
            tryVerify(function () { return spoken().length === 1 })
            compare(JSON.stringify(spoken()), JSON.stringify(["08"]))
            localMock.focusTextChanged()
            wait(50)
            compare(spoken().length, 1, "the same text: not again")
            sr.next()
            Backend.calls = []
            localMock.adjusts = 0
            sr.swipe(1, "down", "")
            wait(50)
            compare(JSON.stringify(spoken()), JSON.stringify(["6 of 10"]), "the reader's own step: said once")
            sr.next()
            Backend.calls = []
            localMock.focusTextChanged()
            wait(50)
            compare(spoken().length, 0, "not a picker or a slider")
            // an application's picker: its agent's Changed, then Current
            localMock.list = []
            localMock.index = -1
            lifecycleMock.topmostWindow = appWindow
            localMock.windowShown = true
            Backend.replies = ({ "org.asteroidos.a11y.Agent.Next": JSON.stringify({ name: "Minute", description: "30", role: "picker", clickable: true, inputFocused: true, x: 10, y: 20, width: 100, height: 120, enabled: true, edge: false }) })
            sr.next()
            compare(sr.owner, "app")
            Backend.calls = []
            Backend.replies = ({ "org.asteroidos.a11y.Agent.Current": JSON.stringify({ name: "Minute", description: "31", role: "picker", clickable: true, inputFocused: true, x: 10, y: 20, width: 100, height: 120, enabled: true, edge: false }) })
            Backend.emitSignal("org.asteroidos.a11y.agent.p4242", "org.asteroidos.a11y.Agent", "Changed", [])
            tryVerify(function () { return agentCalls("Current").length === 1 })
            compare(JSON.stringify(spoken()), JSON.stringify(["31"]))
            lifecycleMock.topmostWindow = null
        }

        // the media control gesture (two fingers double tap and hold): a ringing call answered, one in progress ended,
        // else the media
        function test_08_media_control() {
            on()
            callMock.callStateValue = 1
            sr.tapGesture(2, 2, true)
            compare(callMock.answered, 1)
            callMock.callStateValue = 2
            sr.tapGesture(2, 2, true)
            compare(callMock.ended, 1)
            callMock.callStateValue = 0
            sr.tapGesture(2, 2, true)
            compare(mediaMock.toggles, 1)
            compare(callMock.answered + callMock.ended, 2)
            Backend.confSet(kSr, false)
            sr.tapGesture(2, 2, true)
            compare(mediaMock.toggles, 1, "off: nothing")
        }
    }

    TestCase {
        name: "LiftToType"
        when: windowShown
        // the finger lifts from a key it explored: typed; from anything else: nothing
        function test_lift_to_type() {
            tryCompare(ld, "status", Loader.Ready, 20000)
            var sr = ld.item
            localMock.list = [
                { name: "q", role: "", key: true, x: 10, y: 10, width: 40, height: 40, enabled: true },
                { name: "Reply", role: "button", clickable: true, x: 60, y: 200, width: 264, height: 60, enabled: true }
            ]
            localMock.index = -1
            localMock.activations = 0
            Backend.confSet(kSr, true)
            tryCompare(sr, "running", true)
            inputMock.explore(30, 30)
            compare(sr.focused.name, "q")
            inputMock.exploreEnd()
            compare(localMock.activations, 1)
            inputMock.explore(100, 220)
            inputMock.exploreEnd()
            compare(localMock.activations, 1, "not a key")
            Backend.confSet(kSr, false)
        }
    }

    // R9: what a complication says (complications.js a11yName: the content description of a ComplicationSlot)
    TestCase {
        name: "ComplicationNames"
        function test_names() {
            compare(C.a11yName({ title: "Steps", text: "4321" }), "Steps, 4321")
            compare(C.a11yName({ title: "Battery: 82", text: "82" }), "Battery: 82", "the value in the title")
            compare(C.a11yName({ title: "Sunday", text: "SUN 29", long: "29 November", ambient: true }), "Sunday, 29 November")
            compare(C.a11yName({ title: "Distance", text: "3.2", caption: "km" }), "Distance, 3.2 km")
            compare(C.a11yName({ title: "Heart rate", text: "--" }), "Heart rate", "no data")
            compare(C.a11yName({ title: "", text: "12:30" }), "12:30")
            compare(C.a11yName(null), "")
        }
    }
}
