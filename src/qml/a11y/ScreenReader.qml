/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import Nemo.Configuration
import Nemo.DBus
import org.asteroid.controls
import org.asteroid.utils
import "a11y.js" as A11y

/*
 * The screen reader (AUDIT-72 C-08; stock TalkBack for Wear, TalkbackFragment and TalkBack's
 * values-watch). On with Settings > Accessibility > Screen reader (dconf
 * /org/asteroidos/a11y/screen-reader) or the Button shortcut (a triple press of the side button,
 * KeyRouter, with /org/asteroidos/a11y/screen-reader-button-shortcut), when the image can speak
 * (asteroid-assistant's speech helper: Speak).
 *
 * How it works, as Android's accessibility does it:
 *  - the touches: ScreenReaderInput (C++, `screenReaderInput`) takes every touch of the launcher's
 *    window while the reader runs and gives the gestures: one finger right / left = next / previous,
 *    a double tap = activate, a double tap held = long press, right then up / down = volume up /
 *    down, a single tap or a finger resting and moving = explore by touch (the node under it),
 *    two fingers double tap held = media (no handler yet); two fingers dragging reach the screen as
 *    one finger (scroll, the swipe back from the left edge, the panels);
 *  - the crown: it scrolls what is on screen as before (RotaryInput); while the focus is on a node
 *    outside anything that scrolls it moves the focus instead (TalkBack MotionEventController);
 *  - the nodes: ScreenReaderAgent (org.asteroid.controls) reads Accessible.* of the items where they
 *    are: the launcher's own screens (the face, tiles, the app list, quick settings, notifications,
 *    the overlays) through the agent of ScreenReaderTree.qml, an application's through the agent its
 *    Application runs while the reader is on (org.asteroidos.a11y.agent.p<pid> on the session bus).
 *    What the launcher draws over an application (a heads-up, a call, the power menu) comes first; an
 *    application is read when nothing of the launcher is over it (the agent's windowShown);
 *  - what is said: TalkBack's description, state, name, type (pref_node_desc_order_default
 *    state_name_role_pos, the role and state words of TalkBack's strings), through
 *    asteroid-assistant's Speak (the speaker at the Text-to-speech output rate); a new one cuts the
 *    one before. "Screen reader on" / "off" as TalkBack's "TalkBack on" / "TalkBack off", and the
 *    title of a window that comes to the front;
 *  - the focus outline: the agent that has the node draws it (the application its own; the
 *    launcher's here), TalkBack's #bf39b500, 4 dp.
 * While it runs, Always-on screen is off and comes back as it was (TalkBack is on: stock turns it
 * off), and the SOS countdown is longer (KeyRouter).
 *
 * Battery: off, nothing runs: no filter, no agent, no bus call. On, nothing polls: everything
 * follows a gesture.
 */
Item {
    id: sr
    objectName: "screenReader"
    anchors.fill: parent
    // the reader's own outline is not read
    property bool eosA11yHidden: true

    // the speech helper of asteroid-assistant (Speak), as Settings' Text-to-speech output finds it
    readonly property string ttsHelper: "/usr/libexec/asteroid-assistant/asteroid-assistant-tts"
    property bool available: FileInfo.exists(ttsHelper)
    // say(text) and stop(): asteroid-assistant over the bus; a test puts its own
    property QtObject speaker: assistantSpeaker
    // the compositor's scene: its root and the layer of the applications (compositor.qml)
    property Item sceneRoot: null
    property Item windowLayer: null
    // AppLifecycle (the window in front)
    property QtObject lifecycle: null
    // the touch and crown filter (main.cpp), none in tests
    property QtObject input: typeof screenReaderInput !== "undefined" ? screenReaderInput : null
    // the launcher's agent: ScreenReaderTree.qml's; a test puts its own
    property QtObject localAgent: null
    readonly property QtObject local: localAgent ? localAgent : (treeLoader.item ? treeLoader.item.agent : null)
    // the application's agent: call(method, args, done(answer)); the bus by default, a test puts its own
    property var appCall: busCall

    ConfigurationValue {
        id: onSetting
        key: "/org/asteroidos/a11y/screen-reader"
        defaultValue: false
    }
    ConfigurationValue {
        id: shortcutSetting
        key: "/org/asteroidos/a11y/screen-reader-button-shortcut"
        defaultValue: false
    }
    // Settings > Display > Always-on screen: put back when the reader goes off
    ConfigurationValue {
        id: aodSetting
        key: "/org/asteroidos/settings/always-on-display"
        defaultValue: true
    }

    readonly property bool running: available && (onSetting.value === true || onSetting.value === "true")
    readonly property bool shortcutEnabled: available && (shortcutSetting.value === true || shortcutSetting.value === "true")
    readonly property bool touchExploring: running
    property bool thick: false

    // who has the focus: "launcher", "app" or ""
    property string owner: ""
    // the node in focus, as its agent described it
    property var focused: null
    // what was said last (the tests)
    property string lastSpoken: ""
    // the always-on screen was on when the reader came up
    property var savedAod: undefined

    // the application in front and its process
    readonly property Item frontWindow: lifecycle && lifecycle.topmostWindow ? lifecycle.topmostWindow : null
    readonly property real frontPid: frontWindow && frontWindow.window ? frontWindow.window.processId : 0

    signal volumeStep(int direction)
    signal mediaRequested()

    // TalkBack's words (values/strings.xml: value_*, heading_template, talkback_on, talkback_disabled)
    readonly property var words: ({
        //% "Button"
        button: qsTrId("id-sr-role-button"),
        //% "Switch"
        switch: qsTrId("id-sr-role-switch"),
        //% "Check box"
        checkbox: qsTrId("id-sr-role-checkbox"),
        //% "Radio button"
        radio: qsTrId("id-sr-role-radio"),
        //% "Slider"
        slider: qsTrId("id-sr-role-slider"),
        //% "Heading"
        heading: qsTrId("id-sr-role-heading"),
        //% "Image"
        image: qsTrId("id-sr-role-image"),
        //% "Edit box"
        editbox: qsTrId("id-sr-role-editbox"),
        //% "Link"
        link: qsTrId("id-sr-role-link"),
        //% "Tab"
        tab: qsTrId("id-sr-role-tab"),
        //% "Progress bar"
        progress: qsTrId("id-sr-role-progress"),
        //% "Drop down list"
        dropdown: qsTrId("id-sr-role-dropdown"),
        //% "on"
        on: qsTrId("id-sr-state-on"),
        //% "off"
        off: qsTrId("id-sr-state-off"),
        //% "checked"
        checked: qsTrId("id-sr-state-checked"),
        //% "not checked"
        notChecked: qsTrId("id-sr-state-not-checked"),
        //% "selected"
        selected: qsTrId("id-sr-state-selected"),
        //% "disabled"
        disabled: qsTrId("id-sr-state-disabled"),
        //% "Unlabelled"
        unlabelled: qsTrId("id-sr-unlabelled"),
        //% "%1 percent"
        percent: qsTrId("id-sr-percent")
    })

    function toggle() {
        if (!available)
            return
        onSetting.value = !running
    }

    function say(text) {
        if (!running || text === "")
            return
        lastSpoken = text
        if (speaker !== null)
            speaker.say(text)
    }

    function describe(n) { return A11y.describe(n, words) }

    function parse(answer) {
        if (answer === null || answer === undefined || answer === "")
            return null
        if (typeof answer === "string") {
            try { return JSON.parse(answer) } catch (e) { return null }
        }
        return answer
    }
    function isNode(n) { return n !== null && n !== undefined && n.name !== undefined }

    // a node came into focus: said, and the other agent lets its focus go
    function focusFrom(who, n) {
        if (owner !== who) {
            if (owner === "launcher" && local)
                local.clear()
            else if (owner === "app")
                appCall("Clear", [], function () {})
        }
        owner = who
        focused = n
        say(describe(n))
    }

    function busCall(method, args, done) {
        if (!running || frontPid <= 0) {
            done(null)
            return
        }
        var typed = []
        for (var i = 0; i < args.length; i++)
            typed.push({ "type": method === "Scroll" ? "i" : "d", "value": args[i] })
        appBus.typedCall(method, typed, function (r) { done(r) }, function () { done(null) })
    }
    property QtObject appBus: DBusInterface {
        bus: DBus.SessionBus
        service: sr.frontPid > 0 ? "org.asteroidos.a11y.agent.p" + Math.round(sr.frontPid) : ""
        path: "/org/asteroidos/a11y/agent"
        iface: "org.asteroidos.a11y.Agent"
    }
    property QtObject assistantSpeaker: QtObject {
        property QtObject bus: DBusInterface {
            bus: DBus.SessionBus
            service: "org.asteroidos.assistant"
            path: "/org/asteroidos/assistant"
            iface: "org.asteroidos.assistant"
        }
        function say(text) { bus.typedCall("Speak", [{ "type": "s", "value": text }], function () {}, function () {}) }
        function stop() { bus.typedCall("StopSpeaking", [], function () {}, function () {}) }
    }

    // the application is what shows (nothing of the launcher is over it)
    function appInFront() { return frontPid > 0 && local !== null && local.windowShown === true }

    /* next / previous: the launcher's nodes when it has any on screen, else the application's */
    function move(which) {
        if (!running)
            return
        var n = local ? local[which]() : null
        if (isNode(n) && !(n.edge && owner === "app")) {
            if (!(n.edge && owner === "launcher" && focused && focused.name === n.name))
                focusFrom("launcher", n)
            return
        }
        if (!appInFront())
            return
        appCall(which === "next" ? "Next" : "Previous", [], function (r) {
            var a = parse(r)
            // the end: the focus stays and nothing is said again (TalkBack plays an earcon there)
            if (isNode(a) && !(a.edge && owner === "app"))
                focusFrom("app", a)
        })
    }
    function next() { move("next") }
    function previous() { move("previous") }

    /* explore by touch: the node under the finger; nothing new while it stays on the one in focus */
    function explore(x, y) {
        if (!running)
            return
        if (owner === "launcher" && focused && x >= focused.x && x < focused.x + focused.width
                && y >= focused.y && y < focused.y + focused.height)
            return
        var n = local ? local.at(x, y) : null
        if (isNode(n)) {
            if (owner !== "launcher" || !focused || focused.name !== n.name || focused.x !== n.x || focused.y !== n.y)
                focusFrom("launcher", n)
            return
        }
        if (!appInFront())
            return
        // the application's own pixels: the window item turns and scales with the scene
        var p = frontWindow.mapFromItem(null, x, y)
        if (owner === "app" && focused && p.x >= focused.x && p.x < focused.x + focused.width
                && p.y >= focused.y && p.y < focused.y + focused.height)
            return
        appCall("At", [p.x, p.y], function (r) {
            var a = parse(r)
            if (isNode(a))
                focusFrom("app", a)
        })
    }

    function activate() {
        if (!running)
            return
        if (owner === "launcher" && local)
            local.activate()
        else if (owner === "app")
            appCall("Activate", [], function () {})
    }

    function longPress() {
        if (!running)
            return
        if (owner === "launcher" && local)
            local.longPress()
        else if (owner === "app")
            appCall("LongPress", [], function () {})
    }

    function clearFocus() {
        if (owner === "launcher" && local)
            local.clear()
        else if (owner === "app")
            appCall("Clear", [], function () {})
        owner = ""
        focused = null
    }

    /* the Wear gestures (A11y.swipeAction, tapAction) */
    function swipe(fingers, dir, second) {
        switch (A11y.swipeAction(fingers, dir, second || "")) {
        case "next": next(); break
        case "previous": previous(); break
        case "volumeUp": changeVolume(1); break
        case "volumeDown": changeVolume(-1); break
        default: break
        }
    }

    function tapGesture(fingers, taps, held) {
        switch (A11y.tapAction(fingers, taps, held === true)) {
        case "activate": activate(); break
        case "longPress": longPress(); break
        case "media": mediaRequested(); break
        default: break
        }
    }

    // TalkBack's volume gestures: a step of the volume lipstick shows (VolumePopup)
    property QtObject volume: typeof volumeControl !== "undefined" ? volumeControl : null
    function changeVolume(dir) {
        volumeStep(dir)
        if (volume && volume.maximumVolume > 0)
            volume.volume = Math.max(0, Math.min(volume.maximumVolume, volume.volume + dir))
    }

    // the input
    Binding {
        target: sr.input
        property: "enabled"
        value: sr.running
        when: sr.input !== null
    }
    Binding {
        target: sr.input
        property: "density"
        value: Theme.dp(1)
        when: sr.input !== null
    }
    Binding {
        target: sr.input
        property: "flipped"
        value: sr.sceneRoot ? sr.sceneRoot.rotation === 180 : false
        when: sr.input !== null
    }
    // the crown moves the focus while it is on a node outside anything that scrolls
    readonly property bool crownToFocus: running && focused !== null && focused.scrollable !== true
    Binding {
        target: sr.input
        property: "crownToFocus"
        value: sr.crownToFocus
        when: sr.input !== null
    }
    Connections {
        target: sr.input
        ignoreUnknownSignals: true
        function onSwipe(fingers, first, second) { sr.swipe(fingers, first, second) }
        function onTap(fingers, taps, held, x, y) { sr.tapGesture(fingers, taps, held) }
        function onExplore(x, y) { sr.explore(x, y) }
        function onCrownStep(direction) { if (direction > 0) sr.next(); else sr.previous() }
    }

    // the launcher's own nodes (a Loader: an image without the agent type still loads the compositor)
    Loader {
        id: treeLoader
        active: sr.running && sr.sceneRoot !== null && sr.localAgent === null
        source: "ScreenReaderTree.qml"
        onLoaded: {
            item.agent.root = sr.sceneRoot
            item.agent.windowLayer = sr.windowLayer
        }
    }

    // a window comes to the front: the focus starts again there, and its title is said (TalkBack's window title)
    onFrontWindowChanged: {
        if (!running)
            return
        clearFocus()
        if (frontWindow && frontWindow.window && frontWindow.window.title)
            say(frontWindow.window.title)
    }

    // on: the always-on screen goes off (TalkBack is on), and comes back as it was
    onRunningChanged: {
        if (running) {
            savedAod = aodSetting.value
            aodSetting.value = false
            //% "Screen reader on"
            say(qsTrId("id-sr-on"))
        } else {
            clearFocus()
            //% "Screen reader off"
            var off = qsTrId("id-sr-off")
            lastSpoken = off
            if (speaker !== null && available)
                speaker.say(off)
            if (savedAod !== undefined) {
                aodSetting.value = savedAod
                savedAod = undefined
            }
        }
    }

    // the focus outline of the launcher's own nodes: #bf39b500, 4 dp (6 dp thick)
    Rectangle {
        id: ring
        objectName: "screenReaderRing"
        readonly property rect r: sr.local && sr.local.hasFocus ? sr.local.focusRect : Qt.rect(0, 0, 0, 0)
        visible: sr.running && sr.owner === "launcher" && r.width > 0
        x: r.x
        y: r.y
        width: r.width
        height: r.height
        color: "transparent"
        radius: Theme.dp(8)
        border.width: Theme.dp(sr.thick ? A11y.FOCUS_THICK_DP : A11y.FOCUS_WIDTH_DP)
        border.color: A11y.FOCUS_COLOR
    }
}
