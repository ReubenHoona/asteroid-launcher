/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import Nemo.Configuration
import Nemo.DBus
import Nemo.Ngf
import org.asteroid.controls
import org.asteroid.utils
import org.nemomobile.lipstick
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
 *    window while the reader runs and gives the gestures (TalkBack's values-watch defaults, a11y.js
 *    swipeAction): one finger right / left = next / previous, up / down = the reading control's previous
 *    / next, down then up / up then down = the next / previous reading control, down then right = the
 *    screen reader menu, right then up / down = volume up / down, a double tap = activate, a double tap
 *    held = long press, a single tap or a finger resting and moving = explore by touch (the node under
 *    it), two fingers double tap held = media (no handler yet); two fingers dragging reach the screen as
 *    one finger (scroll, the swipe back from the left edge, the panels);
 *  - the crown: it scrolls what is on screen as before (RotaryInput); while the focus is on a node
 *    outside anything that scrolls it moves the focus instead (TalkBack MotionEventController);
 *  - the nodes: ScreenReaderAgent (org.asteroid.controls) reads Accessible.* of the items where they
 *    are: the launcher's own screens (the face and its complications, tiles, the app list, quick
 *    settings, notifications, the overlays, this reader's menu) through the agent of
 *    ScreenReaderTree.qml, an application's through the agent its Application runs while the reader is
 *    on (org.asteroidos.a11y.agent.p<pid> on the session bus). What the launcher draws over an
 *    application (a heads-up, a call, the power menu) comes first; an application is read when nothing
 *    of the launcher is over it (the agent's windowShown);
 *  - what is said: TalkBack's description, state, name, type (pref_node_desc_order_default
 *    state_name_role_pos), then with Speak container info on (off on the watch) the place in a list
 *    ("3 of 12", "In list, 12 items", "Out of list"); when that is said and Speak usage hints is on, the
 *    usage hint ("Double-tap to activate", ...); all through asteroid-assistant's Speak (the speaker at
 *    the Text-to-speech output rate; a new one cuts the one before; the hint waits for SpeechEnded "done"
 *    of the description, so a new focus drops it). "Screen reader on" / "off" as TalkBack's "TalkBack on"
 *    / "TalkBack off", and the title of a window that comes to the front (Speak window names);
 *  - earcons (Sound feedback, on): TalkBack's res/raw sounds as ngfd events (meta-eos64
 *    eos-a11y-events.ini): focus / focus_actionable, chime up / down into and out of a scrolling view,
 *    complete at the end (a gesture with nothing to do), window_state with a window's title, the scroll
 *    tone at the pitch of where the view is when the reader scrolled it;
 *  - notifications: a new one is read as it arrives ("Message, Ann, See you at 6"), but in Do Not
 *    Disturb, Bedtime or Theater mode, while a finger is on the screen, or with the screen off (unless
 *    Speak notifications when screen is off is on); TalkBack's EventFilter and TalkBackService rules;
 *    R12: new speech does not cut it (TalkBack's queue mode 2: what is said meanwhile waits behind it, only
 *    the newest of that kept), a call's ends with the media control's hint ("Double-tap and hold with 2
 *    fingers to answer"), and that gesture answers a ringing call, ends one in progress, else plays or
 *    pauses the media (android's headset hook);
 *  - reading controls (SelectorController, the watch's defaults): Characters, Words, Headings, Speech
 *    rate (Text-to-speech output's rates), Scroll (R12: a page on or back) and Volume; Lines, Paragraphs
 *    and Controls can be added (/org/asteroidos/a11y/screen-reader-controls); on a slider up and down step
 *    it (Adjust slider);
 *  - the menu (TalkBack menu, context_menu.xml with the watch's defaults): R12 Actions (the focused node's
 *    custom actions and, in an edit box being typed in, Move cursor to beginning / end), Read from top and
 *    Screen reader settings;
 *  - lift to type: a finger exploring a keyboard's keys types the one it lifts from (the agent's key: WearKeyboard);
 *  - R12: the scroll tone when two fingers scrolled a view (at its new place, as they lift);
 *  - the focus outline: the agent that has the node draws it (the application its own; the
 *    launcher's here), TalkBack's #bf39b500, 4 dp.
 * While it runs, Always-on screen is off and comes back as it was (TalkBack is on: stock turns it
 * off), and the SOS countdown is longer (KeyRouter).
 *
 * Battery: off, nothing runs: no filter, no agent, no bus call, no notification model, no ngfd client.
 * On, nothing polls: everything follows a gesture, a notification or the speech daemon's signals.
 */
Item {
    id: sr
    objectName: "screenReader"
    anchors.fill: parent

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
    // the display is on (compositor.qml: !displayIsOff)
    property bool displayOn: true
    // the modes engine (main.cpp `modes`: doNotDisturb, quiet = Bedtime or Theater); a test puts its own
    property QtObject modesSource: typeof modes !== "undefined" ? modes : null
    // the home screen (MainScreen: openSettings(page)), for the menu's Screen reader settings
    property QtObject settingsOpener: null
    // R12: the call view (OverlayArbiter's callView: callStateValue 0 none, 1 ringing, 2 in progress; answer(),
    // endCall()), for the media control gesture; a test puts its own
    property QtObject callView: null
    // R12: the media's play / pause when no call is on (an Amber.Mpris controller, made the first time); a test puts its own
    property QtObject mediaPlayer: null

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
    /* TalkBack's own settings (Settings > Accessibility > Screen reader > Screen reader settings; R9): Verbosity
     * (Speak usage hints, Speak container info, Speak element type, Speak window names, Speak notifications when
     * screen is off), Sound and vibration (Sound feedback), the reading controls; the defaults are TalkBack's
     * with the watch's overrides (a11y.js) */
    ConfigurationValue { id: hintsSetting; key: "/org/asteroidos/a11y/screen-reader-hints"; defaultValue: A11y.DEFAULT_HINTS }
    ConfigurationValue { id: positionsSetting; key: "/org/asteroidos/a11y/screen-reader-positions"; defaultValue: A11y.DEFAULT_POSITIONS }
    ConfigurationValue { id: rolesSetting; key: "/org/asteroidos/a11y/screen-reader-roles"; defaultValue: A11y.DEFAULT_ROLES }
    ConfigurationValue { id: titlesSetting; key: "/org/asteroidos/a11y/screen-reader-window-titles"; defaultValue: A11y.DEFAULT_WINDOW_TITLES }
    ConfigurationValue { id: screenOffSetting; key: "/org/asteroidos/a11y/screen-reader-screen-off"; defaultValue: A11y.DEFAULT_SCREEN_OFF }
    ConfigurationValue { id: soundsSetting; key: "/org/asteroidos/a11y/screen-reader-sounds"; defaultValue: A11y.DEFAULT_SOUNDS }
    ConfigurationValue { id: controlsSetting; key: "/org/asteroidos/a11y/screen-reader-controls"; defaultValue: "" }
    // Settings > System > Text-to-speech output > Speech rate (C-07): the Speech rate reading control steps it
    ConfigurationValue { id: ttsSpeed; key: "/org/asteroidos/assistant/tts-speed"; defaultValue: 1.0 }

    function isOn(v, d) { return v === undefined || v === null || v === "" ? d : (v === true || v === "true") }
    readonly property bool running: available && isOn(onSetting.value, false)
    readonly property bool shortcutEnabled: available && isOn(shortcutSetting.value, false)
    readonly property bool touchExploring: running
    readonly property bool hintsOn: isOn(hintsSetting.value, A11y.DEFAULT_HINTS)
    readonly property bool positionsOn: isOn(positionsSetting.value, A11y.DEFAULT_POSITIONS)
    readonly property bool rolesOn: isOn(rolesSetting.value, A11y.DEFAULT_ROLES)
    readonly property bool titlesOn: isOn(titlesSetting.value, A11y.DEFAULT_WINDOW_TITLES)
    readonly property bool screenOffOn: isOn(screenOffSetting.value, A11y.DEFAULT_SCREEN_OFF)
    readonly property bool soundsOn: isOn(soundsSetting.value, A11y.DEFAULT_SOUNDS)
    readonly property var controls: A11y.validControls(controlsSetting.value)
    property bool thick: false

    // who has the focus: "launcher", "app" or ""
    property string owner: ""
    // the node in focus, as its agent described it
    property var focused: null
    // what was said last and the earcon played last (the tests)
    property string lastSpoken: ""
    property string lastEarcon: ""
    // the always-on screen was on when the reader came up
    property var savedAod: undefined
    // the reading control selected ("" before the first choice: the first of the list)
    property string control: ""
    readonly property string currentControl: control !== "" && controls.indexOf(control) >= 0 ? control : controls[0]
    // the unit of the focused node's text said last by a granularity ({ start, end }, null for none)
    property var cursor: null
    // Read from top is going on
    property bool reading: false
    // the menu is open
    property bool menuOpen: false

    // the application in front and its process
    readonly property Item frontWindow: lifecycle && lifecycle.topmostWindow ? lifecycle.topmostWindow : null
    readonly property real frontPid: frontWindow && frontWindow.window ? frontWindow.window.processId : 0

    signal volumeStep(int direction)
    signal mediaRequested()

    // TalkBack's words (values/strings.xml: value_*, heading_template, talkback_on, talkback_disabled, the hint
    // templates, list_index_template, in_list, out_of_list, the notification categories, the reading controls)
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
        percent: qsTrId("id-sr-percent"),
        //% "Double-tap"
        doubleTap: qsTrId("id-sr-double-tap"),
        //% "%1 to activate"
        hintActivate: qsTrId("id-sr-hint-activate"),
        //% "%1 to toggle"
        hintToggle: qsTrId("id-sr-hint-toggle"),
        //% "%1 and hold to long press"
        hintLongPress: qsTrId("id-sr-hint-long-press"),
        //% "%1 to edit text"
        hintEdit: qsTrId("id-sr-hint-edit"),
        //% "%1 to change"
        hintChange: qsTrId("id-sr-hint-change"),
        //% "\"%1\" or \"%2\" to adjust"
        hintAdjust: qsTrId("id-sr-hint-adjust"),
        //% "Swipe up"
        swipeUp: qsTrId("id-sr-swipe-up"),
        //% "Swipe down"
        swipeDown: qsTrId("id-sr-swipe-down"),
        //% "%1 of %2"
        listIndex: qsTrId("id-sr-list-index"),
        //% "In list"
        inList: qsTrId("id-sr-in-list"),
        // the list's size, a plural (TalkBack's template_list_total_count): items(12) "12 items"
        //% "%n items"
        items: function (count) { return qsTrId("id-sr-list-items", count) },
        //% "Out of list"
        outOfList: qsTrId("id-sr-out-of-list"),
        //% "Space"
        space: qsTrId("id-sr-space"),
        //% "New line"
        newLine: qsTrId("id-sr-new-line"),
        categories: {
            //% "Alarm"
            alarm: qsTrId("id-sr-category-alarm"),
            //% "Call"
            call: qsTrId("id-sr-category-call"),
            //% "Email"
            email: qsTrId("id-sr-category-email"),
            //% "Error"
            err: qsTrId("id-sr-category-err"),
            //% "Event"
            event: qsTrId("id-sr-category-event"),
            //% "Message"
            msg: qsTrId("id-sr-category-msg"),
            //% "Progress"
            progress: qsTrId("id-sr-category-progress"),
            //% "Promo"
            promo: qsTrId("id-sr-category-promo"),
            //% "Service"
            service: qsTrId("id-sr-category-service"),
            //% "Social"
            social: qsTrId("id-sr-category-social"),
            //% "System status"
            sys: qsTrId("id-sr-category-sys"),
            //% "Media control"
            transport: qsTrId("id-sr-category-transport")
        },
        controlNames: {
            //% "Characters"
            characters: qsTrId("id-sr-control-characters"),
            //% "Words"
            words: qsTrId("id-sr-control-words"),
            //% "Lines"
            lines: qsTrId("id-sr-control-lines"),
            //% "Paragraphs"
            paragraphs: qsTrId("id-sr-control-paragraphs"),
            //% "Headings"
            headings: qsTrId("id-sr-control-headings"),
            //% "Controls"
            controls: qsTrId("id-sr-control-controls"),
            //% "Speech rate"
            speechRate: qsTrId("id-sr-control-speech-rate"),
            //% "Scroll"
            scroll: qsTrId("id-sr-control-scroll"),
            //% "Volume"
            volume: qsTrId("id-sr-control-volume")
        },
        //% "Speech rate %1%"
        speechRate: qsTrId("id-sr-speech-rate"),
        //% "No next heading"
        noNextHeading: qsTrId("id-sr-no-next-heading"),
        //% "No previous heading"
        noPreviousHeading: qsTrId("id-sr-no-previous-heading"),
        //% "No next control"
        noNextControl: qsTrId("id-sr-no-next-control"),
        //% "No previous control"
        noPreviousControl: qsTrId("id-sr-no-previous-control"),
        //% "Screen reader menu"
        menuTitle: qsTrId("id-sr-menu-title"),
        //% "Read from top"
        readFromTop: qsTrId("id-sr-menu-read-from-top"),
        //% "Screen reader settings"
        settings: qsTrId("id-sr-menu-settings"),
        // R12: TalkBack's custom hints (template_hint_wear_input_focused_adjustable, template_custom_hint_for_actions,
        // template_custom_hint_for_long_clickable_actions, template_hint_menu_type_high_verbosity with
        // title_custom_action and title_pref_shortcut_down_and_right, template_hint_for_call with
        // title_pref_shortcut_2finger_2tap_hold)
        //% "Use 2-finger swipe, or turn crown or bezel to change"
        hintWearAdjust: qsTrId("id-sr-hint-wear-adjust"),
        //% "%1 to %2"
        hintCustom: qsTrId("id-sr-hint-custom"),
        //% "%1 and hold to %2"
        hintCustomLong: qsTrId("id-sr-hint-custom-long"),
        //% "%1 available, use %2 to view"
        hintActions: qsTrId("id-sr-hint-actions"),
        //% "Actions"
        actionsTitle: qsTrId("id-sr-menu-actions"),
        //% "Swipe down then right"
        menuGesture: qsTrId("id-sr-gesture-down-right"),
        //% "%1 to answer"
        hintCall: qsTrId("id-sr-hint-call"),
        //% "Double-tap and hold with 2 fingers"
        mediaGesture: qsTrId("id-sr-gesture-media"),
        // R12: the TalkBack menu's editing actions on Wear (title_edittext_breakout_move_to_beginning, _end)
        //% "Move cursor to beginning"
        moveToStart: qsTrId("id-sr-edit-move-to-start"),
        //% "Move cursor to end"
        moveToEnd: qsTrId("id-sr-edit-move-to-end"),
        // R12: grids and pagers (row_index_template, column_index_template, in_grid, out_of_grid,
        // template_list_row_count, template_list_column_count, in_horizontal_pager, in_vertical_pager,
        // out_of_horizontal_pager, out_of_vertical_pager, template_viewpager_index_count)
        //% "Row %1"
        rowIndex: qsTrId("id-sr-row-index"),
        //% "Column %1"
        columnIndex: qsTrId("id-sr-column-index"),
        //% "In grid"
        inGrid: qsTrId("id-sr-in-grid"),
        //% "Out of grid"
        outOfGrid: qsTrId("id-sr-out-of-grid"),
        //% "%n rows"
        rows: function (count) { return qsTrId("id-sr-grid-rows", count) },
        //% "%n columns"
        columns: function (count) { return qsTrId("id-sr-grid-columns", count) },
        //% "In horizontal pager"
        inHorizontalPager: qsTrId("id-sr-in-horizontal-pager"),
        //% "In vertical pager"
        inVerticalPager: qsTrId("id-sr-in-vertical-pager"),
        //% "Out of horizontal pager"
        outOfHorizontalPager: qsTrId("id-sr-out-of-horizontal-pager"),
        //% "Out of vertical pager"
        outOfVerticalPager: qsTrId("id-sr-out-of-vertical-pager"),
        //% "Page %1 of %2"
        pageOf: qsTrId("id-sr-page-index"),
        // R12: TalkBack's scroll position (template_scroll_from_to_count, template_scroll_from_count)
        //% "Showing items %1 to %2 of %3."
        scrollFromTo: qsTrId("id-sr-scroll-from-to"),
        //% "Showing item %1 of %2."
        scrollFrom: qsTrId("id-sr-scroll-from")
    })

    function toggle() {
        if (!available)
            return
        onSetting.value = !running
    }

    /* ---- speech --------------------------------------------------------------------------------------------- */

    // what follows the speech in progress once it is done (a hint, the next node of Read from top), and whether
    // its audio began (SpeechStarted of session 0 after our Speak: a SpeechEnded before that is another's)
    property var _after: null
    property bool _heard: false
    /* R12: TalkBack's speech queue (SpeechControllerImpl): a speech is interruptible (new speech flushes it, as before:
     * Speak cuts the one before) or, every notification (queue mode 2, isUninterruptibleByNewSpeech), uninterruptible:
     * it is not cut, and new speech waits behind it. New interruptible speech drops the interruptible speech waiting
     * (only the newest is kept) and cuts the one playing when that one is interruptible; uninterruptible speech queues
     * after what waits. holding: the speech playing is uninterruptible */
    property bool holding: false
    property bool _playing: false
    property var _queue: []

    // text said; after(): run when it is done (SpeechEnded "done"), never when another speech replaces it.
    // held: new speech does not cut it (a notification)
    function speak(text, after, held) {
        if (!running || text === "")
            return
        var e = { text: text, after: after || null, held: held === true }
        if (!e.held) {
            _queue = _queue.filter(function (q) { return q.held })
            if (_playing && !holding)
                _playing = false
        }
        if (!_playing && _queue.length === 0) {
            _start(e)
            return
        }
        _queue = _queue.concat([e])
        if (!_playing)
            _next()
        else if (!holdGuard.running)
            holdGuard.restart()
    }
    function say(text) { speak(text, null) }
    function _start(e) {
        lastSpoken = e.text
        _after = e.after
        _heard = false
        holding = e.held
        _playing = true
        // a speech that something waits behind: the guard
        if (e.held || _queue.length > 0)
            holdGuard.restart()
        else
            holdGuard.stop()
        if (speaker !== null)
            speaker.say(e.text)
    }
    function _next() {
        if (_queue.length === 0)
            return
        var e = _queue[0]
        _queue = _queue.slice(1)
        _start(e)
    }
    // the speech daemon never said it was done (no SpeechStarted, a lost signal): what waits is not kept forever
    Timer {
        id: holdGuard
        interval: Math.max(4000, sr.lastSpoken.length * 150)
        onTriggered: {
            sr._playing = false
            sr.holding = false
            sr._after = null
            sr._next()
        }
    }

    function speechStarted(session) {
        if (session === 0)
            _heard = true
    }
    function speechEnded(session, how) {
        if (session !== 0 || !_heard)
            return
        _heard = false
        // a newer speech took its place: what follows is that one's, once it is done
        if (how === "replaced")
            return
        _playing = false
        holding = false
        holdGuard.stop()
        var next = _after
        _after = null
        if (how === "done" && typeof next === "function")
            next()
        if (!_playing)
            _next()
    }

    function describe(n) { return A11y.describe(n, words, rolesOn) }

    /* ---- earcons -------------------------------------------------------------------------------------------- */

    // play(event): the ngfd client while the reader runs with Sound feedback on; a test may put its own
    property QtObject earconPlayer: null
    function earcon(e) {
        if (!running || !soundsOn || e === "")
            return
        lastEarcon = e
        var p = earconPlayer !== null ? earconPlayer : earconLoader.item
        if (p)
            p.play(e)
    }
    Loader {
        id: earconLoader
        active: sr.running && sr.soundsOn && sr.earconPlayer === null
        sourceComponent: Item {
            // two clients: a scroll tone does not cut the focus earcon that comes with it
            NonGraphicalFeedback { id: focusSound }
            NonGraphicalFeedback { id: scrollSound }
            function play(e) {
                var f = e.indexOf(A11y.EARCON_SCROLL) === 0 ? scrollSound : focusSound
                f.stop()
                f.event = e
                f.play()
            }
        }
    }

    /* ---- the focus ------------------------------------------------------------------------------------------ */

    function parse(answer) {
        if (answer === null || answer === undefined || answer === "")
            return null
        if (typeof answer === "string") {
            try { return JSON.parse(answer) } catch (e) { return null }
        }
        return answer
    }
    function isNode(n) { return n !== null && n !== undefined && n.name !== undefined }

    /* a node came into focus: the earcons, what is said, the hint after it; the other agent lets its focus go.
     * after: what follows the description instead of the hint (Read from top) */
    function focusFrom(who, n, after) {
        if (owner !== who) {
            if (owner === "launcher" && local)
                local.clear()
            else if (owner === "app")
                appCall("Clear", [], function () {})
        }
        var prev = focused
        owner = who
        focused = n
        cursor = null
        if (n.scrolled === true && n.scrollPercent >= 0)
            earcon(A11y.scrollEarcon(n.scrollPercent))
        earcon(A11y.focusEarcon(prev, n))
        var parts = [describe(n)]
        if (positionsOn)
            parts = parts.concat(A11y.position(prev, n, words))
        var h = hintsOn && after === undefined ? A11y.hint(n, words) : ""
        speak(parts.filter(function (s) { return s !== "" }).join(", "),
              after !== undefined ? after : (h !== "" ? function () { sr.speak(h, null) } : null))
    }

    // the arguments' D-Bus types per method of org.asteroidos.a11y.Agent
    readonly property var busTypes: ({ "At": "dd", "Scroll": "i", "Adjust": "i", "NextRole": "si", "DoAction": "i",
                                       "Edit": "s", "Page": "i" })

    /* R12: TalkBack's scroll position (ScrollPositionInterpreter, EventTypeViewScrolled's text): "Showing items 5 to 9
     * of 30." (template_scroll_from_to_count; one item: template_scroll_from_count), a pager "Page 2 of 3"
     * (getPagerIndexCount). Said after the reader's Scroll (ACTION_SCROLL_SHORTCUT) and, for a pager, after two fingers
     * moved it (ACTION_MANUAL_SCROLL); not otherwise (pref_verbose_scroll_announcement is off). r: an agent's
     * scrollRange; pagerOnly: only a pager's */
    function scrollText(r, pagerOnly) {
        if (!r || r.count === undefined || r.count <= 0)
            return ""
        if (r.pager === true)
            return r.pageIndex >= 0 && r.pageCount > 0 ? words.pageOf.arg(r.pageIndex + 1).arg(r.pageCount) : ""
        if (pagerOnly)
            return ""
        return r.from === r.to ? words.scrollFrom.arg(r.from + 1).arg(r.count)
                               : words.scrollFromTo.arg(r.from + 1).arg(r.to + 1).arg(r.count)
    }
    // the range of the view of "launcher" or "app", to done(range)
    function rangeOf(who, done) {
        if (who === "launcher" && local && typeof local.scrollRange === "function")
            done(local.scrollRange())
        else if (who === "app" && appInFront())
            appCall("ScrollRange", [], function (r) { done(sr.parse(r)) })
        else
            done(null)
    }
    function busCall(method, args, done) {
        if (!running || frontPid <= 0) {
            done(null)
            return
        }
        var sig = busTypes[method] || ""
        var typed = []
        for (var i = 0; i < args.length; i++)
            typed.push({ "type": sig.charAt(i) || "d", "value": args[i] })
        appBus.typedCall(method, typed, function (r) { done(r) }, function () { done(null) })
    }
    property QtObject appBus: DBusInterface {
        bus: DBus.SessionBus
        service: sr.frontPid > 0 ? "org.asteroidos.a11y.agent.p" + Math.round(sr.frontPid) : ""
        path: "/org/asteroidos/a11y/agent"
        iface: "org.asteroidos.a11y.Agent"
        // R12: the application's focused node changed (Changed, the agent's focusTextChanged)
        signalsEnabled: sr.running && sr.frontPid > 0
        function rcChanged() { sr.focusedTextChanged("app") }
    }
    property QtObject assistantSpeaker: QtObject {
        property QtObject bus: DBusInterface {
            bus: DBus.SessionBus
            service: "org.asteroidos.assistant"
            path: "/org/asteroidos/assistant"
            iface: "org.asteroidos.assistant"
            // SpeechStarted / SpeechEnded (session 0: Speak's) while the reader runs: what follows a speech
            signalsEnabled: sr.running
            function rcSpeechStarted(s) { sr.speechStarted(Number(s)) }
            function rcSpeechEnded(s, how) { sr.speechEnded(Number(s), String(how)) }
        }
        function say(text) { bus.typedCall("Speak", [{ "type": "s", "value": text }], function () {}, function () {}) }
        function stop() { bus.typedCall("StopSpeaking", [], function () {}, function () {}) }
    }

    // the application is what shows (nothing of the launcher is over it)
    function appInFront() { return frontPid > 0 && local !== null && local.windowShown === true }

    /* next / previous: the launcher's nodes when it has any on screen, else the application's. done(moved):
     * Read from top's continuation; without it the focus is said with its hint. At the end nothing is said again
     * and the complete earcon plays (GestureController: a gesture with nothing to do). */
    function move(which, done) {
        if (!running)
            return
        var cont = typeof done === "function"
        var n = local ? local[which]() : null
        if (isNode(n) && !(n.edge && owner === "app")) {
            if (n.edge && owner === "launcher" && focused && focused.name === n.name) {
                edge(cont, done)
                return
            }
            focusFrom("launcher", n, cont ? function () { done(true) } : undefined)
            return
        }
        if (!appInFront()) {
            edge(cont, done)
            return
        }
        appCall(which === "next" ? "Next" : "Previous", [], function (r) {
            var a = parse(r)
            if (isNode(a) && !(a.edge && owner === "app"))
                focusFrom("app", a, cont ? function () { done(true) } : undefined)
            else
                edge(cont, done)
        })
    }
    function edge(cont, done) {
        earcon(A11y.EARCON_COMPLETE)
        if (cont)
            done(false)
    }
    function next() { stopReading(); move("next") }
    function previous() { stopReading(); move("previous") }

    /* explore by touch: the node under the finger; nothing new while it stays on the one in focus */
    function explore(x, y) {
        if (!running)
            return
        stopReading()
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

    // TalkBack's lift to type: the finger lifts from a keyboard's key it was exploring, and the key is typed
    function exploreEnded() {
        if (running && focused && focused.key === true)
            activate()
    }

    function activate() {
        if (!running)
            return
        stopReading()
        if (owner === "launcher" && local)
            local.activate()
        else if (owner === "app")
            appCall("Activate", [], function () {})
    }

    function longPress() {
        if (!running)
            return
        stopReading()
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
        cursor = null
    }

    /* ---- reading controls (SelectorController) ---------------------------------------------------------------- */

    // down then up / up then down: the next / previous control, said by its name
    function selectControl(dir) {
        if (!running)
            return
        stopReading()
        control = A11y.stepControl(controls, currentControl, dir)
        say(words.controlNames[control] || control)
    }

    // down / up: the control's next / previous; on a slider it steps the slider (ADJUSTABLE_WIDGET)
    function controlAction(dir) {
        if (!running)
            return
        stopReading()
        if (focused && focused.adjustable === true && focused.enabled !== false) {
            adjust(dir)
            return
        }
        switch (currentControl) {
        case "characters":
        case "words":
        case "lines":
        case "paragraphs":
            granularityStep(currentControl, dir)
            break
        case "scroll":
            pageStep(dir)
            break
        case "headings":
            roleStep("heading", dir)
            break
        case "controls":
            roleStep("control", dir)
            break
        case "speechRate":
            changeRate(dir)
            break
        case "volume":
            changeVolume(dir)
            break
        }
    }

    // a unit of the focused node's text; at its end the focus moves on (and the next swipe reads the new node's)
    function granularityStep(granularity, dir) {
        if (!focused) {
            move(dir > 0 ? "next" : "previous")
            return
        }
        var text = focused.name || focused.description || ""
        var u = A11y.textStep(text, granularity, cursor, dir)
        if (u === null) {
            move(dir > 0 ? "next" : "previous")
            return
        }
        cursor = u
        say(A11y.unitText(text, u, words))
    }

    // the next heading (or control): the launcher's while it has the focus or nodes, else the application's
    function roleStep(role, dir) {
        var none = role === "heading" ? (dir > 0 ? words.noNextHeading : words.noPreviousHeading)
                                      : (dir > 0 ? words.noNextControl : words.noPreviousControl)
        var n = owner !== "app" && local ? local.nextRole(role, dir) : null
        if (isNode(n)) {
            focusFrom("launcher", n)
            return
        }
        if (owner !== "app" && !appInFront()) {
            earcon(A11y.EARCON_COMPLETE)
            say(none)
            return
        }
        appCall("NextRole", [role, dir], function (r) {
            var a = parse(r)
            if (isNode(a)) {
                focusFrom("app", a)
            } else {
                earcon(A11y.EARCON_COMPLETE)
                say(none)
            }
        })
    }

    /* R12: Scroll (TalkBack SCROLLING_SEQUENTIAL, the next / previous page): the view around the focus a page on or
     * back, the focus on the first node it brought (said with the scroll tone); at the end the complete earcon. The
     * launcher's view while it has the focus or one, else the application's */
    function pageStep(dir) {
        if (owner !== "app" && local && typeof local.page === "function") {
            var n = local.page(dir)
            if (isNode(n) && n.edge !== true) {
                pageFocus("launcher", n)
                return
            }
            if (owner === "launcher" || !appInFront()) {
                earcon(A11y.EARCON_COMPLETE)
                return
            }
        }
        if (!appInFront()) {
            earcon(A11y.EARCON_COMPLETE)
            return
        }
        appCall("Page", [dir], function (r) {
            var a = parse(r)
            if (isNode(a) && a.edge !== true)
                pageFocus("app", a)
            else
                earcon(A11y.EARCON_COMPLETE)
        })
    }
    // the node the page brought, then (when it is said) the view's scroll position
    function pageFocus(who, n) {
        rangeOf(who, function (r) {
            var t = sr.scrollText(r, false)
            sr.focusFrom(who, n, t !== "" ? function () { sr.say(t) } : undefined)
        })
    }

    // R12: two fingers scrolled a view (the input passed them through) and lifted: the scroll tone at its new place
    // (TalkBack plays scroll_tone at the view's place for its TYPE_VIEW_SCROLLED)
    function dragEnded() {
        if (!running)
            return
        var tone = function (p) {
            var v = Number(p)
            if (v >= 0)
                earcon(A11y.scrollEarcon(v))
        }
        if (owner !== "app" && local && typeof local.position === "function") {
            var p = local.position()
            if (p >= 0 || !appInFront()) {
                tone(p)
                if (p >= 0)
                    pagerCheck.start("launcher")
                return
            }
        }
        if (appInFront())
            appCall("Position", [], function (p) {
                tone(p)
                if (Number(p) >= 0)
                    pagerCheck.start("app")
            })
    }
    // a pager two fingers moved: its page once it settled (TalkBack: 500 ms after the scroll event)
    Timer {
        id: pagerCheck
        interval: 500
        property string who: ""
        function start(w) { who = w; restart() }
        onTriggered: {
            if (!sr.running)
                return
            sr.rangeOf(who, function (r) {
                var t = sr.scrollText(r, true)
                if (t !== "")
                    sr.say(t)
            })
        }
    }

    // a slider steps (its own increase / decrease action) and says its value
    function adjust(dir) {
        var said = function (n) {
            sr._adjusting = false
            if (!isNode(n)) {
                earcon(A11y.EARCON_COMPLETE)
                return
            }
            focused = n
            say(valueText(n))
        }
        // its value change is this step's (said here, not again by focusedTextChanged)
        _adjusting = true
        if (owner === "launcher" && local)
            said(local.adjust(dir))
        else if (owner === "app")
            appCall("Adjust", [dir], function (r) { said(parse(r)) })
        else
            _adjusting = false
    }
    function valueText(n) {
        return n.description !== undefined && n.description !== "" ? n.description
            : (n.percent !== undefined && n.percent >= 0 ? words.percent.arg(n.percent) : describe(n))
    }

    /* R12: the focused node's text changed by other means than the reader (a picker turned by the crown or two
     * fingers, a slider stepped by its segments): its value is said again (TalkBack speaks the content change of the
     * node in focus); only for value controls (a picker, a slider), not for the reader's own adjust, not the same text
     * twice. who: the agent that said so ("launcher", "app") */
    property bool _adjusting: false
    function focusedTextChanged(who) {
        if (!running || _adjusting || owner !== who || !focused)
            return
        var role = focused.role || ""
        if (role !== "picker" && role !== "slider")
            return
        // once its name and description both moved on (their bindings change one after the other)
        Qt.callLater(_readChanged, who)
    }
    function _readChanged(who) {
        if (!running || owner !== who || !focused)
            return
        var said = function (n) {
            if (!sr.isNode(n) || sr.owner !== who)
                return
            sr.focused = n
            var t = sr.valueText(n)
            if (t !== sr.lastSpoken)
                sr.say(t)
        }
        if (who === "launcher" && local && typeof local.current === "function")
            said(local.current())
        else if (who === "app")
            appCall("Current", [], function (r) { said(sr.parse(r)) })
    }
    Connections {
        target: sr.local
        ignoreUnknownSignals: true
        function onFocusTextChanged() { sr.focusedTextChanged("launcher") }
    }

    // Speech rate: Text-to-speech output's next or previous rate (C-07), said at the new rate
    function changeRate(dir) {
        var rate = A11y.stepRate(ttsSpeed.value, dir)
        ttsSpeed.value = rate / 100
        say(words.speechRate.arg(rate))
    }

    /* ---- Read from top (FullScreenReadActor) --------------------------------------------------------------- */

    // from the first node, each one said after the one before is done, to the end (complete), or until a gesture
    function readFromTop() {
        if (!running)
            return
        closeMenu()
        clearFocus()
        reading = true
        var n = local ? local.first() : null
        if (isNode(n)) {
            focusFrom("launcher", n, readNext)
            return
        }
        if (!appInFront()) {
            reading = false
            earcon(A11y.EARCON_COMPLETE)
            return
        }
        appCall("First", [], function (r) {
            var a = parse(r)
            if (reading && isNode(a))
                focusFrom("app", a, readNext)
            else
                reading = false
        })
    }
    // the next node, said; once it is done (move's done(true)) the one after it
    function readNext() {
        if (!reading)
            return
        move("next", function (moved) {
            if (!moved)
                sr.reading = false
            else if (sr.reading)
                sr.readNext()
        })
    }
    function stopReading() {
        reading = false
    }

    /* ---- the menu (TalkBack menu: down then right) ------------------------------------------------------------ */

    // R12: the node the menu was opened on and its agent (its Actions), and the Actions list being shown
    property var menuNode: null
    property string menuOwner: ""
    property bool actionsOpen: false
    readonly property var menuItems: actionsOpen ? A11y.actionItems(menuNode, words)
        : (A11y.hasActions(menuNode) ? [{ id: "actions", text: words.actionsTitle }] : []).concat([
              { id: "readFromTop", text: words.readFromTop },
              { id: "settings", text: words.settings }
          ])
    readonly property string menuHeading: actionsOpen ? words.actionsTitle : words.menuTitle
    function openMenu() {
        if (!running)
            return
        stopReading()
        menuNode = focused
        menuOwner = owner
        actionsOpen = false
        clearFocus()
        menuOpen = true
        showMenuPage()
    }
    // the title, then the focus on the first item (said with its hint)
    function showMenuPage() {
        earcon(A11y.EARCON_WINDOW)
        speak(menuHeading, function () {
            if (!sr.menuOpen || !sr.local || typeof sr.local.focusOn !== "function")
                return
            var n = sr.local.focusOn(menuRepeater.itemAt(0))
            if (sr.isNode(n))
                sr.focusFrom("launcher", n)
        })
    }
    function closeMenu() {
        if (!menuOpen)
            return
        menuOpen = false
        actionsOpen = false
        clearFocus()
    }
    function menuAction(id, entry) {
        if (id === "actions") {
            clearFocus()
            actionsOpen = true
            showMenuPage()
            return
        }
        var node = menuNode
        var who = menuOwner
        closeMenu()
        if (id === "readFromTop")
            readFromTop()
        else if (id === "settings" && settingsOpener && typeof settingsOpener.openSettings === "function")
            settingsOpener.openSettings("screen_reader_settings")
        else if ((id === "action" || id === "edit") && entry)
            runAction(node, who, id === "action" ? "DoAction" : "Edit", id === "action" ? entry.index : entry.what)
    }
    /* R12: a custom or editing action of the node the menu was opened on: the focus back on it (where it is), then the
     * action by its agent (TalkBack's CustomActionMenu and EditingAndSelectingMenu; the menu closed first) */
    function runAction(node, who, method, arg) {
        if (!node || node.x === undefined)
            return
        var cx = node.x + node.width / 2, cy = node.y + node.height / 2
        if (who === "launcher" && local) {
            var n = local.at(cx, cy)
            if (!isNode(n))
                return
            owner = "launcher"
            focused = n
            if (method === "DoAction" && typeof local.doAction === "function")
                local.doAction(arg)
            else if (method === "Edit" && typeof local.edit === "function")
                local.edit(arg)
        } else if (who === "app" && appInFront()) {
            appCall("At", [cx, cy], function (r) {
                var a = sr.parse(r)
                if (!sr.isNode(a))
                    return
                sr.owner = "app"
                sr.focused = a
                sr.appCall(method, [arg], function () {})
            })
        }
    }

    /* ---- the gestures ------------------------------------------------------------------------------------------ */

    function swipe(fingers, dir, second) {
        switch (A11y.swipeAction(fingers, dir, second || "")) {
        case "next": next(); break
        case "previous": previous(); break
        case "controlNext": controlAction(1); break
        case "controlPrevious": controlAction(-1); break
        case "nextControl": selectControl(1); break
        case "previousControl": selectControl(-1); break
        case "menu": if (menuOpen) closeMenu(); else openMenu(); break
        case "volumeUp": changeVolume(1); break
        case "volumeDown": changeVolume(-1); break
        default: break
        }
    }

    function tapGesture(fingers, taps, held) {
        switch (A11y.tapAction(fingers, taps, held === true)) {
        case "activate": activate(); break
        case "longPress": longPress(); break
        case "media": mediaControl(); break
        default: break
        }
    }

    /* R12: TalkBack's media control (performGlobalAction GLOBAL_ACTION_KEYCODE_HEADSETHOOK, as telecom handles the
     * headset hook): a ringing call is answered, a call in progress ended, else the media plays or pauses */
    function mediaControl() {
        if (!running)
            return
        stopReading()
        mediaRequested()
        var v = callView
        var state = v && v.callStateValue !== undefined ? v.callStateValue : 0
        if (state === 1 && typeof v.answer === "function") {
            v.answer()
            return
        }
        if (state === 2 && typeof v.endCall === "function") {
            v.endCall()
            return
        }
        if (mediaPlayer === null) {
            try {
                mediaPlayer = Qt.createQmlObject("import Amber.Mpris; MprisController {}", sr, "ScreenReaderMedia")
            } catch (e) {
                console.log("ScreenReader: no media controller:", e)
                return
            }
        }
        if (mediaPlayer && typeof mediaPlayer.playPause === "function")
            mediaPlayer.playPause()
    }

    // TalkBack's volume gestures: a step of the volume lipstick shows (VolumePopup)
    property QtObject volume: typeof volumeControl !== "undefined" ? volumeControl : null
    function changeVolume(dir) {
        volumeStep(dir)
        if (volume && volume.maximumVolume > 0)
            volume.volume = Math.max(0, Math.min(volume.maximumVolume, volume.volume + dir))
    }

    /* ---- notifications read aloud --------------------------------------------------------------------------------- */

    function notificationArrived(n) {
        if (!running)
            return
        var state = {
            dnd: modesSource !== null && modesSource.doNotDisturb === true,
            quiet: modesSource !== null && modesSource.quiet === true,
            touching: input !== null && input.touching === true,
            displayOn: displayOn,
            screenOff: screenOffOn
        }
        if (!A11y.announces(n, state))
            return
        var t = A11y.notificationText(n, words, hintsOn)
        if (t === "")
            return
        stopReading()
        // R12: as TalkBack's (queue mode 2): new speech waits until it is said
        speak(t, null, true)
    }
    // the notification list, only while the reader runs: a notification added after it was filled is new
    Loader {
        id: notifLoader
        active: sr.running
        sourceComponent: Item {
            readonly property QtObject model: notifModel
            NotificationListModel {
                id: notifModel
                onItemAdded: (item) => { if (notifModel.populated) sr.notificationArrived(item) }
            }
        }
    }
    readonly property QtObject notificationModel: notifLoader.item ? notifLoader.item.model : null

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
    // the crown moves the focus while it is on a node outside anything that scrolls; R12: not while it is on a picker
    // column being set (TalkBack: "turn crown or bezel to change": the crown turns it)
    readonly property bool crownToFocus: running && focused !== null && focused.scrollable !== true
                                         && !(focused.role === "picker" && focused.inputFocused === true)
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
        function onExploreEnd() { sr.exploreEnded() }
        // R12: two fingers that scrolled lifted
        function onPassingThroughChanged() { if (sr.input && sr.input.passingThrough === false) sr.dragEnded() }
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
        stopReading()
        closeMenu()
        clearFocus()
        if (titlesOn && frontWindow && frontWindow.window && frontWindow.window.title) {
            earcon(A11y.EARCON_WINDOW)
            say(frontWindow.window.title)
        }
    }

    // on: the always-on screen goes off (TalkBack is on), and comes back as it was
    onRunningChanged: {
        if (running) {
            savedAod = aodSetting.value
            aodSetting.value = false
            //% "Screen reader on"
            say(qsTrId("id-sr-on"))
        } else {
            reading = false
            menuOpen = false
            clearFocus()
            control = ""
            _after = null
            _heard = false
            holdGuard.stop()
            holding = false
            _playing = false
            _queue = []
            menuNode = null
            actionsOpen = false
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

    // the menu: a list over everything (stock's TalkBack menu dialog), read by the launcher's agent; a swipe right
    // (two fingers: one reaches it) closes it, as stock's swipe to dismiss
    Rectangle {
        id: menu
        objectName: "screenReaderMenu"
        anchors.fill: parent
        visible: sr.menuOpen
        color: Theme.color.background
        // it covers the screen: what is under it is not read
        property bool eosA11yOpaque: true
        MouseArea {
            id: menuSwipe
            anchors.fill: parent
            property real startX: 0
            onPressed: (mouse) => startX = mouse.x
            onReleased: (mouse) => { if (mouse.x - startX > width / 4) sr.closeMenu() }
            // not a node: it is the menu's background
            Accessible.ignored: true
        }
        Text {
            id: menuTitle
            anchors.horizontalCenter: parent.horizontalCenter
            y: parent.height * 0.12
            width: parent.width * 0.7
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            color: Theme.color.onBackground
            font.pixelSize: Theme.dp(15)
            text: sr.menuHeading
            Accessible.role: Accessible.Heading
            Accessible.name: text
        }
        Column {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: menuTitle.bottom
            anchors.topMargin: Theme.dp(8)
            spacing: Theme.dp(4)
            Repeater {
                id: menuRepeater
                model: sr.menuItems
                delegate: Rectangle {
                    width: menu.width * 0.78
                    height: Theme.dp(52)
                    radius: height / 2
                    color: Theme.color.surfaceContainer
                    Text {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.dp(16)
                        anchors.rightMargin: Theme.dp(16)
                        verticalAlignment: Text.AlignVCenter
                        elide: Text.ElideRight
                        color: Theme.color.onSurface
                        font.pixelSize: Theme.dp(14)
                        text: modelData.text
                    }
                    Accessible.role: Accessible.Button
                    Accessible.name: modelData.text
                    Accessible.onPressAction: sr.menuAction(modelData.id, modelData)
                    MouseArea {
                        anchors.fill: parent
                        onClicked: sr.menuAction(modelData.id, modelData)
                    }
                }
            }
        }
    }

    // the focus outline of the launcher's own nodes: #bf39b500, 4 dp (6 dp thick); never read itself
    Rectangle {
        id: ring
        objectName: "screenReaderRing"
        property bool eosA11yHidden: true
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
