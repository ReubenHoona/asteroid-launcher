/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */
.pragma library

/* The accessibility features of the launcher (W3-launcher-a11y-security) as
 * pure functions and constants, so that every number of the audit is a test
 * assertion (tst_a11y.qml). Stock CP3A:
 *   -15 magnification     Settings prefs_magnification.xml,
 *                         MagnificationSettingsFragment, VALUES.tsv android
 *                         config_screen_magnification_multi_tap_adjustment 25,
 *                         accessibility_magnification_indicator_width 4dp
 *   -16 colour correction prefs_color_correction.xml, ColorCorrectionFragment;
 *                         the daltonizer's matrices are android's own
 *                         (SurfaceFlinger Daltonizer; Fidaner et al.'s LMS
 *                         simulation and error shift), not in the decompile
 *   -21 vibration watch   VibrationWatchUtils (decompiled), prefs_accessibility_vibration_watch.xml
 *   -18 screen reader     TalkbackFragment, TalkBack values-watch/strings.xml,
 *                         VALUES.tsv accessibility_focus_highlight_color
 *   -22 power button      AccessibilityFragment (incall_power_button_behavior)
 */

/* ---- dconf keys (the Settings pages of W3-settings write them) ----------- */

var KEY_MAGNIFICATION = "/org/asteroidos/a11y/magnification"
var KEY_MAGNIFICATION_SCALE = "/org/asteroidos/a11y/magnification-scale"
var KEY_MAGNIFICATION_EDGE = "/org/asteroidos/a11y/magnification-edge-haptic"
var KEY_COLOR_CORRECTION = "/org/asteroidos/a11y/color-correction"
var KEY_COLOR_CORRECTION_MODE = "/org/asteroidos/a11y/color-correction-mode"
var KEY_VIBRATION_WATCH = "/org/asteroidos/a11y/vibration-watch"
var KEY_VIBRATION_WATCH_TYPE = "/org/asteroidos/a11y/vibration-watch-type"
var KEY_VIBRATION_WATCH_SPEED = "/org/asteroidos/a11y/vibration-watch-speed"
var KEY_POWER_ENDS_CALL = "/org/asteroidos/a11y/power-button-ends-call"

/* ---- magnification (gap -15) ---------------------------------------------- */

// 'Magnification size' slider: 1.5, 1.7, 2.0, 2.2, 2.5, 2.7, 3.0 x, default 2.0 x (200 %)
var SCALES = [1.5, 1.7, 2.0, 2.2, 2.5, 2.7, 3.0]
var DEFAULT_SCALE = 2.0
// the border while magnified: accessibility_magnification_indicator_width 4 dp
var BORDER_DP = 4
// its colour: magnification_border_color (values/colors.xml:397, VALUES.tsv:9377), the stock
// accessibility_fullscreen_magnification_border_background drawable; width magnifier_border_width_fullscreen 4dp (VALUES.tsv:10559)
var BORDER_COLOR = "#f29900"

/* The nearest step of the slider to a stored value. */
function validScale(v) {
    var n = Number(v)
    if (!(n > 0))
        return DEFAULT_SCALE
    var best = SCALES[0]
    for (var i = 1; i < SCALES.length; i++)
        if (Math.abs(SCALES[i] - n) < Math.abs(best - n))
            best = SCALES[i]
    return best
}

/* The view of a magnified screen: a point p of the scene shows at p * s + t (per axis). Zooming in
 * at the point f (where the third tap landed) keeps f where it is: t = f * (1 - s). The screen is
 * always covered: t stays in [size * (1 - s), 0]. */
function zoomAt(f, s, size) {
    return clampPan(f * (1 - s), s, size)
}

function clampPan(t, s, size) {
    return Math.max(size * (1 - s), Math.min(0, t))
}

/* A finger drag of d px moves the content with it: the new offset and whether it ran into an edge
 * (the 'Vibrate on edge' haptic comes when it reaches one, not while it stays there). */
function pan(t, d, s, size) {
    var n = clampPan(t + d, s, size)
    var lo = size * (1 - s)
    var atBound = n >= 0 || n <= lo
    var wasBound = t >= 0 || t <= lo
    return { t: n, hit: atBound && !wasBound }
}

/* ---- colour correction (gap -16) ------------------------------------------- */

var MODES = ["deuteranomaly", "protanomaly", "tritanomaly", "grayscale"]
var DEFAULT_MODE = "deuteranomaly"

function validMode(m) { return MODES.indexOf(m) >= 0 ? m : DEFAULT_MODE }

// Rec. 709 luma in every row, as Android's grayscale matrix and Bedtime's (modescore.cpp filterMatrix)
var GRAYSCALE = [0.2126, 0.7152, 0.0722, 0.2126, 0.7152, 0.0722, 0.2126, 0.7152, 0.0722]
var IDENTITY = [1, 0, 0, 0, 1, 0, 0, 0, 1]

// RGB to LMS (Hunt-Pointer-Estevez as the Vischeck simulation uses it), row-major
var RGB2LMS = [17.8824, 43.5161, 4.11935, 3.45565, 27.1554, 3.86714, 0.0299566, 0.184309, 1.46709]
// the simulation of each dichromacy in LMS space
var SIM = {
    protanomaly:   [0, 2.02344, -2.52581, 0, 1, 0, 0, 0, 1],
    deuteranomaly: [1, 0, 0, 0.494207, 0, 1.24827, 0, 0, 1],
    tritanomaly:   [1, 0, 0, 0, 1, 0, -0.395913, 0.801109, 0]
}
// the error shifted into the channels that can be seen
var ERR2MOD = {
    protanomaly:   [0, 0, 0, 0.7, 1, 0, 0.7, 0, 1],
    deuteranomaly: [0, 0, 0, 0.7, 1, 0, 0.7, 0, 1],
    tritanomaly:   [1, 0.7, 0, 0, 1, 0, 0, 0.7, 1]
}

function mul(a, b) {
    var r = []
    for (var i = 0; i < 3; i++)
        for (var j = 0; j < 3; j++)
            r.push(a[i * 3] * b[j] + a[i * 3 + 1] * b[3 + j] + a[i * 3 + 2] * b[6 + j])
    return r
}

function inv(m) {
    var a = m[0], b = m[1], c = m[2], d = m[3], e = m[4], f = m[5], g = m[6], h = m[7], i = m[8]
    var A = e * i - f * h, B = -(d * i - f * g), C = d * h - e * g
    var det = a * A + b * B + c * C
    return [A / det, -(b * i - c * h) / det, (b * f - c * e) / det,
            B / det, (a * i - c * g) / det, -(a * f - c * d) / det,
            C / det, -(a * h - b * g) / det, (a * e - b * d) / det]
}

function add(a, b) {
    var r = []
    for (var i = 0; i < 9; i++)
        r.push(a[i] + b[i])
    return r
}

function sub(a, b) {
    var r = []
    for (var i = 0; i < 9; i++)
        r.push(a[i] - b[i])
    return r
}

/* The 3 x 3 colour matrix (row-major, applied to the colour) of a mode. The daltonizer is the
 * correction of Fidaner et al.: S = LMS2RGB * SIM * RGB2LMS is what the dichromat sees, and the
 * correction is I + ERR2MOD * (I - S): the part of the colour that is lost goes to channels
 * that are not. Grayscale is the luma matrix. */
function correctionMatrix(mode) {
    var m = validMode(mode)
    if (m === "grayscale")
        return GRAYSCALE.slice()
    var s = mul(inv(RGB2LMS), mul(SIM[m], RGB2LMS))
    return add(IDENTITY, mul(ERR2MOD[m], sub(IDENTITY, s)))
}

/* One colour matrix after another: first `a` (Bedtime's filter), then `b` (the correction). */
function chain(a, b) { return mul(b, a) }

/* ---- vibration watch (gap -21) ----------------------------------------------- */

// Speed 0 to 4, default 2 (VibrationWatchUtils)
var VW_GAP_MS = [800, 650, 500, 350, 200]
var VW_LONG_MS = [700, 450, 300, 225, 175]
var VW_SHORT_MS = [225, 150, 100, 75, 50]
var VW_DEFAULT_SPEED = 2
// 'Digits' (long = 10, short = 1) and 'Terse' (one short per quarter-hour)
var VW_DIGITS = "digits"
var VW_TERSE = "terse"

function validSpeed(v) {
    var n = Math.round(Number(v))
    return n >= 0 && n <= 4 ? n : VW_DEFAULT_SPEED
}

/* The vibration of a number 0..99 as the list of its pulses: [{ ms, afterMs }] (the vibration, and the
 * pause that follows it; as VibrationWatchUtils.buildConstantAmplitudeEffect: tens as long ones,
 * then ones as short ones, each followed by the gap). */
function pulses(value, speed) {
    var sp = validSpeed(speed)
    var tens = Math.floor(value / 10), ones = value % 10
    var out = []
    for (var i = 0; i < tens; i++)
        out.push({ ms: VW_LONG_MS[sp], afterMs: VW_GAP_MS[sp] })
    for (var j = 0; j < ones; j++)
        out.push({ ms: VW_SHORT_MS[sp], afterMs: VW_GAP_MS[sp] })
    return out
}

/* The same as stock's waveform array: [off, on, off, on, ...] in ms. The first off is 1 ms, the
 * tens and the ones are separated by a 0 ms vibration and another 1 ms off. */
function waveform(value, speed) {
    var sp = validSpeed(speed)
    var tens = Math.floor(value / 10), ones = value % 10
    var w = [1]
    for (var i = 0; i < tens; i++) { w.push(VW_LONG_MS[sp]); w.push(VW_GAP_MS[sp]) }
    w.push(0)
    w.push(1)
    for (var j = 0; j < ones; j++) { w.push(VW_SHORT_MS[sp]); w.push(VW_GAP_MS[sp]) }
    return w
}

/* The hour to tell: 12 hour clock unless the watch shows 24 hours. */
function hourValue(hours, use24h) {
    if (use24h)
        return hours
    var h = hours % 12
    return h === 0 ? 12 : h
}

/* What a two finger tap says. fingersTaps: 1 = the hour, 2 = the minute. type: 'digits' or 'terse'.
 * Returns the pulses. Terse: minutes as one short pulse per quarter-hour (0 to 3). */
function timePulses(taps, hours, minutes, use24h, type, speed) {
    if (taps === 1)
        return pulses(hourValue(hours, use24h), speed)
    if (type === VW_TERSE) {
        var sp = validSpeed(speed)
        var out = []
        for (var q = 0; q < Math.floor(minutes / 15); q++)
            out.push({ ms: VW_SHORT_MS[sp], afterMs: VW_GAP_MS[sp] })
        return out
    }
    return pulses(minutes, speed)
}

/* The ngfd event of a pulse: eos_vw_long_<speed> or eos_vw_short_<speed> (drafts/eos-a11y-events.ini). */
function pulseEvent(ms, speed) {
    var sp = validSpeed(speed)
    return (ms === VW_LONG_MS[sp] ? "eos_vw_long_" : "eos_vw_short_") + sp
}

/* ---- screen reader (gap -18) --------------------------------------------------- */

// the focus ring: #bf39b500 (alpha, red, green, blue as android prints it), 4 dp, thick 6 dp
var FOCUS_COLOR = "#bf39b500"
var FOCUS_WIDTH_DP = 4
var FOCUS_THICK_DP = 6
// speech rates 60 to 400 %, Normal 100
var SPEECH_RATE_MIN = 60
var SPEECH_RATE_MAX = 400
var SPEECH_RATE_NORMAL = 100

/* TalkBack's Wear gestures (values/strings.xml pref_shortcut_*_default with values-watch's overrides): one
 * finger right / left = next / previous; up / down = the reading control's previous / next
 * (selected_setting_previous_action, selected_setting_next_action); down then up / up then down = the next /
 * previous reading control (select_next_setting, select_previous_setting); down then right = the TalkBack menu
 * (talkback_breakout; up then right is unassigned on the watch); right then up / down = volume up / down; every
 * other two-part swipe is unassigned on the watch. Two fingers swiping scroll (on the watch they are not
 * gestures: ScreenReaderInput passes them through as one finger). dir: "right", "left", "up", "down";
 * fingers 1 or 2; second: the direction of the second leg or "". Answers: next, previous, controlPrevious,
 * controlNext, nextControl, previousControl, menu, scrollUp, scrollDown, scrollLeft, scrollRight, volumeUp,
 * volumeDown, none. */
function swipeAction(fingers, dir, second) {
    if (fingers === 1) {
        if (second === "up" && dir === "right")
            return "volumeUp"
        if (second === "down" && dir === "right")
            return "volumeDown"
        if (second === "right" && dir === "down")
            return "menu"
        if (second === "up" && dir === "down")
            return "nextControl"
        if (second === "down" && dir === "up")
            return "previousControl"
        if (second !== "" && second !== undefined)
            return "none"
        switch (dir) {
        case "right": return "next"
        case "left": return "previous"
        case "up": return "controlPrevious"
        case "down": return "controlNext"
        }
        return "none"
    }
    if (fingers === 2) {
        // the content moves with the fingers: swiping up scrolls down the list
        switch (dir) {
        case "up": return "scrollDown"
        case "down": return "scrollUp"
        case "left": return "scrollRight"
        case "right": return "scrollLeft"
        }
    }
    return "none"
}

/* One finger: double tap activates, double tap and hold is a long press; two fingers double tap
 * and hold is the media control. */
function tapAction(fingers, taps, held) {
    if (fingers === 1 && taps === 2)
        return held ? "longPress" : "activate"
    if (fingers === 2 && taps === 2 && held)
        return "media"
    return "none"
}


/* What the screen reader says for a node (ScreenReaderAgent's: name, description, role, checkable,
 * checked, selected, enabled, percent): TalkBack's default order, state, name, type
 * (pref_node_desc_order_default pref_node_desc_order_value_state_name_role_pos), joined with ", ".
 * A switch (and a toggle button) is "on" / "off", a check box or radio button "checked" / "not
 * checked" (value_on, value_off, value_checked, value_not_checked); a node with a type and no name is
 * "Unlabelled"; a slider or progress bar without a description of its value says its percent; a node
 * that cannot be used ends with "disabled" (value_disabled). words: the translated words (ScreenReader.qml).
 * roles false: Speak element type is off (pref_speak_roles, TalkBack's verbosity): the state stays, the
 * type word goes. */
function describe(n, words, roles) {
    if (!n)
        return ""
    var parts = []
    var role = n.role || ""
    if (n.checkable === true) {
        if (role === "switch" || role === "button" || role === "")
            parts.push(n.checked ? words.on : words.off)
        else
            parts.push(n.checked ? words.checked : words.notChecked)
    } else if (n.selected === true) {
        parts.push(words.selected)
    }
    var name = n.name || ""
    var desc = n.description || ""
    if (name === "" && desc !== "") {
        name = desc
        desc = ""
    }
    if (name !== "")
        parts.push(name)
    else if (role !== "")
        parts.push(words.unlabelled)
    if (desc !== "" && desc !== name)
        parts.push(desc)
    if ((role === "slider" || role === "progress") && desc === "" && n.percent !== undefined && n.percent >= 0)
        parts.push(words.percent.arg(n.percent))
    if (roles !== false && role !== "" && words[role] !== undefined)
        parts.push(words[role])
    if (n.enabled === false)
        parts.push(words.disabled)
    return parts.join(", ")
}

/* ---- R9: TalkBack's verbosity (values/bools.xml with values-watch's overrides) ------------------------- */

// Speak usage hints: pref_a11y_hints_default true; Speak container info: pref_speak_container_element_positions
// false on the watch (values-watch/bools.xml); Speak element type and Speak window names true; Speak
// notifications when screen is off: pref_screenoff_default false; Sound feedback: pref_soundback_default true
var DEFAULT_HINTS = true
var DEFAULT_POSITIONS = false
var DEFAULT_ROLES = true
var DEFAULT_WINDOW_TITLES = true
var DEFAULT_SCREEN_OFF = false
var DEFAULT_SOUNDS = true

/* The usage hint of a node (compositor/hint: AccessibilityFocusHint, NodeRoleHint, ClickableHint,
 * LongClickableHint), "" for none or a node that cannot be used: an edit box "Double-tap to edit text"
 * (template_hint_edit_text), a drop-down list "Double-tap to change" (template_hint_spinner), a slider that
 * adjusts the global adjustable hint ""Swipe up" or "Swipe down" to adjust" (template_hint_adjustable_2gesture
 * with the gestures of the reading control's previous and next actions), else the click hint (a checkable node
 * "Double-tap to toggle", template_hint_checkable; a clickable one "Double-tap to activate",
 * template_hint_clickable) and the long click hint ("Double-tap and hold to long press",
 * template_hint_long_clickable), joined with ", " (CompositorUtils.joinCharSequences). */
function hint(n, words) {
    if (!n || n.enabled === false || n.name === undefined)
        return ""
    var tap = words.doubleTap
    var role = n.role || ""
    var longHint = n.longClickable === true ? words.hintLongPress.arg(tap) : ""
    var main = ""
    if (role === "editbox")
        main = words.hintEdit.arg(tap)
    else if (role === "dropdown")
        main = words.hintChange.arg(tap)
    else if (role === "slider" && n.adjustable === true)
        return words.hintAdjust.arg(words.swipeUp).arg(words.swipeDown)
    else if (n.checkable === true && n.clickable === true)
        main = words.hintToggle.arg(tap)
    else if (n.clickable === true)
        main = words.hintActivate.arg(tap)
    return [main, longHint].filter(function (s) { return s !== "" }).join(", ")
}

/* Container info (GlobalVariables getCollectionItemTransitionDescription, getCollectionTransitionDescription;
 * TalkBackFeedbackProvider puts them after the node's description): a node of another list item than the one
 * before says its place, "3 of 12" (list_index_template, only in a list of more than one); coming into a list
 * "In list, 12 items" (in_list, template_list_total_count), leaving one "Out of list" (out_of_list).
 * prev: the node focused before (null at the start). Returns the parts to say, [] for none. */
function position(prev, n, words) {
    var out = []
    if (!n)
        return out
    var list = n.list || ""
    var prevList = prev && prev.list ? prev.list : ""
    if (list !== "" && n.listIndex >= 0 && n.listCount > 1
            && (list !== prevList || !prev || prev.listIndex !== n.listIndex))
        out.push(words.listIndex.arg(n.listIndex + 1).arg(n.listCount))
    if (list !== "" && list !== prevList)
        out.push(words.inList + ", " + (n.listCount === 1 ? words.oneItem : words.items.arg(n.listCount)))
    else if (list === "" && prevList !== "")
        out.push(words.outOfList)
    return out
}

/* ---- R9: earcons (TalkBack res/raw, as ngfd events: meta-eos64 eos-a11y-events.ini) ------------------- */

var EARCON_FOCUS = "eos_sr_focus"                       // focus.ogg: focus on a node that does nothing
var EARCON_FOCUS_ACTIONABLE = "eos_sr_focus_actionable" // focus_actionable.ogg
var EARCON_CHIME_UP = "eos_sr_chime_up"                 // chime_up.ogg: into a scrolling view
var EARCON_CHIME_DOWN = "eos_sr_chime_down"             // chime_down.ogg: out of one
var EARCON_COMPLETE = "eos_sr_complete"                 // complete.ogg: a gesture with nothing to do (the end)
var EARCON_WINDOW = "eos_sr_window"                     // window_state.ogg: a window's title
var EARCON_SCROLL = "eos_sr_scroll_"                    // scroll_tone.ogg at 5 pitches: _0 .. _4

/* The earcon of a focus (TalkBackFeedbackProvider: isLastFocusInScrollableNode != isCurrentFocusInScrollableNode
 * ? chime_up when it went into a scrolling view, chime_down out of one : focus_actionable or focus) */
function focusEarcon(prev, n) {
    var was = prev ? prev.scrollable === true : false
    var now = n ? n.scrollable === true : false
    if (was !== now)
        return now ? EARCON_CHIME_UP : EARCON_CHIME_DOWN
    return n && n.clickable === true ? EARCON_FOCUS_ACTIONABLE : EARCON_FOCUS
}

/* The scroll tone (Mappers: rate and pitch 2^(percent / 50 - 1), 0.5 at the top to 2 at the bottom) as one of
 * five events, eos_sr_scroll_0 (the start) .. eos_sr_scroll_4 (the end) */
function scrollEarcon(percent) {
    var p = Math.max(0, Math.min(100, Number(percent) || 0))
    return EARCON_SCROLL + Math.round(p / 25)
}

/* ---- R9: notifications read aloud (EventTypeNotificationStateChangedFeedbackRule, EventFilter) ---------- */

// Android's notification categories and the word TalkBack says first (getNotificationCategoryStateText)
var CATEGORIES = ["alarm", "call", "email", "err", "event", "msg", "progress", "promo", "service", "social", "sys", "transport"]

/* The category of a notification: the phone's Android category (x-asteroid-category), else the freedesktop
 * category lipstick has (im* = msg, email* = email, x-nemo.call* = call, x-nemo.alarm* = alarm) */
function notificationCategory(n) {
    if (!n)
        return ""
    var h = n.hints ? n.hints["x-asteroid-category"] : undefined
    var c = h !== undefined && h !== null ? String(h) : ""
    if (CATEGORIES.indexOf(c) >= 0)
        return c
    var f = n.category !== undefined && n.category !== null ? String(n.category) : ""
    if (f.indexOf("im") === 0)
        return "msg"
    if (f.indexOf("email") === 0)
        return "email"
    if (f.indexOf("x-nemo.call") === 0)
        return "call"
    if (f.indexOf("x-nemo.alarm") === 0)
        return "alarm"
    return ""
}

function str(v) { return v === undefined || v === null ? "" : String(v) }

/* What TalkBack says for a new notification: its category word, then the title (android.title), then the text
 * (android.text, else the ticker), joined with ", ". Lipstick: summary and body (the preview ones when the
 * notification has no others). words.categories: category -> word. */
function notificationText(n, words) {
    if (!n)
        return ""
    var title = str(n.summary)
    var text = str(n.body)
    var h = n.hints || {}
    if (title === "")
        title = str(h["x-nemo-preview-summary"])
    if (text === "")
        text = str(h["x-nemo-preview-body"])
    var parts = []
    var c = notificationCategory(n)
    if (c !== "" && words.categories && words.categories[c])
        parts.push(words.categories[c])
    if (title !== "")
        parts.push(title)
    if (text !== "" && text !== title)
        parts.push(text)
    // a category word alone says nothing about the notification
    return title === "" && text === "" ? "" : parts.join(", ")
}

/* A new notification is read (EventFilter for TYPE_NOTIFICATION_STATE_CHANGED; android's
 * NotificationManagerService sends it for a new post, not an update, that Do Not Disturb does not suppress;
 * TalkBackService drops it while the screen is off unless Speak notifications when screen is off is on):
 * not in Do Not Disturb (zen mode; Bedtime turns it on), not in Bedtime or Theater (quiet: no banner, the screen
 * stays off), not while a finger is on the screen, the screen on (or the setting on), and with something to
 * say. A post the poster made quiet (x-nemo-feedback-suppressed without a preview: sent again after a
 * reconnection, unimportant on the phone, an update) is not news. */
function announces(n, state) {
    if (!n || !state)
        return false
    if (state.dnd === true || state.quiet === true || state.touching === true)
        return false
    if (state.displayOn !== true && state.screenOff !== true)
        return false
    var h = n.hints || {}
    var suppressed = h["x-nemo-feedback-suppressed"] === true || h["x-nemo-feedback-suppressed"] === "true"
    var preview = str(h["x-nemo-preview-summary"]) !== "" || str(h["x-nemo-preview-body"]) !== ""
    if (suppressed && !preview)
        return false
    return str(n.summary) !== "" || str(n.body) !== "" || preview
}

/* ---- R9: reading controls (SelectorController) ------------------------------------------------------------ */

/* The watch's reading controls in TalkBack's order (SELECTOR_SETTINGS) with their values-watch defaults:
 * Characters, Words, Headings, Speech rate and the volume are on; Lines (pref_selector_granularity_lines false
 * on the watch), Paragraphs, Controls and Links are off; Adjust slider (ADJUSTABLE_WIDGET) is contextual:
 * on a slider the swipes up and down step it, whatever control is selected. */
var CONTROLS = ["characters", "words", "lines", "headings", "controls", "speechRate", "volume"]
var DEFAULT_CONTROLS = ["characters", "words", "headings", "speechRate", "volume"]

function validControls(v) {
    var list = []
    var src = Array.isArray(v) ? v : (typeof v === "string" && v !== "" ? v.split(",") : DEFAULT_CONTROLS)
    for (var i = 0; i < CONTROLS.length; i++)
        if (src.indexOf(CONTROLS[i]) >= 0)
            list.push(CONTROLS[i])
    return list.length > 0 ? list : DEFAULT_CONTROLS.slice()
}

/* The next (dir 1) or previous (-1) control of the list after cur, round (TalkBack's selector wraps) */
function stepControl(list, cur, dir) {
    if (list.length === 0)
        return ""
    var i = list.indexOf(cur)
    if (i < 0)
        return dir > 0 ? list[0] : list[list.length - 1]
    return list[(i + (dir > 0 ? 1 : -1) + list.length) % list.length]
}

/* The units of a text for a granularity: characters (every one), words (runs of letters and digits), lines
 * (the node's texts: the agent joins the texts a node holds with ", "; a text of its own breaks at a new line).
 * [{ start, end }] in order. */
function units(text, granularity) {
    var out = []
    var t = str(text)
    var i
    if (granularity === "characters") {
        for (i = 0; i < t.length; i++)
            out.push({ start: i, end: i + 1 })
    } else if (granularity === "words") {
        var re = /[^\s.,;:!?()"'–—]+/g
        var m
        while ((m = re.exec(t)) !== null)
            out.push({ start: m.index, end: m.index + m[0].length })
    } else if (granularity === "lines") {
        var from = 0
        for (i = 0; i <= t.length; i++) {
            var comma = t[i] === "," && t[i + 1] === " "
            if (i === t.length || t[i] === "\n" || comma) {
                if (t.slice(from, i).trim() !== "")
                    out.push({ start: from, end: i })
                from = i + (comma ? 2 : 1)
                if (comma)
                    i++
            }
        }
    }
    return out
}

/* The next (dir 1) or previous (-1) unit from the cursor (the unit said last: { start, end }, null before the
 * first or after the last, as dir says), null at the end of the text. */
function textStep(text, granularity, cursor, dir) {
    var u = units(text, granularity)
    if (u.length === 0)
        return null
    if (!cursor)
        return dir > 0 ? u[0] : u[u.length - 1]
    if (dir > 0) {
        for (var i = 0; i < u.length; i++)
            if (u[i].start >= cursor.end)
                return u[i]
    } else {
        for (var j = u.length - 1; j >= 0; j--)
            if (u[j].end <= cursor.start)
                return u[j]
    }
    return null
}

/* What a unit says: its text, a space or a new line by name (TalkBack speaks symbols by their names) */
function unitText(text, unit, words) {
    var s = str(text).slice(unit.start, unit.end)
    if (s === " ")
        return words.space
    if (s === "\n")
        return words.newLine
    return s
}

// The speech rates of Settings > Text-to-speech output (C-07: tts_rate_entry_values), percent
var RATES = [60, 80, 100, 150, 200, 250, 300, 350, 400]

/* The rate after a step from the stored factor (tts-speed = rate / 100): the nearest rate, then one up or down,
 * clamped at the ends */
function stepRate(factor, dir) {
    var f = Number(factor)
    if (!(f > 0))
        f = 1
    var best = 0
    for (var i = 1; i < RATES.length; i++)
        if (Math.abs(RATES[i] - f * 100) < Math.abs(RATES[best] - f * 100))
            best = i
    var next = Math.max(0, Math.min(RATES.length - 1, best + (dir > 0 ? 1 : -1)))
    return RATES[next]
}
