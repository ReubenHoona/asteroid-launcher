/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

.pragma library

/*
 * The numbers and the rules of the eos watch faces (W3-launcher-faces), as plain
 * functions: the stock slot boxes of the faces that follow Wear OS's Utility, Index,
 * Everyday, Classic, Large Scale, Analog Bold, Track and Prime, the option schema
 * every face declares, the accent colours, the time text rules and the ambient look.
 * The QML faces only place what these functions return; the tests run them without a
 * screen. All boxes are in px of the 384 px screen (stock's 192 unit space x 2); a face
 * scales them with width / 384. Evidence for every number: stock-faces-extract.md of the
 * wear UI audit (res/xml/watch_face_<name>.xml of com.google.android.wearable.watchface.rwf),
 * AUDIT.md section 2.3 to 2.5 and 5.3; "inferred" marks what the previews gave.
 */

var BASE = 384

// ---- the font ------------------------------------------------------------------------
// Roboto: tabular digits (every digit one advance wide), which the sensor hub's glyph
// sprites need (huboffload.h); Outfit's digits are proportional. Stock's Google Sans Clock
// is Google's and is not shipped.
var FONT = "Roboto"
// Roboto of the image (the 2018 files: ascent 1.0478 em, descent 0.271 em): the digits' middle
// sits 0.688 em below the top of the line, and a digit is 0.73 em tall (measured with
// FontMetrics.tightBoundingRect; the same files are on the watch). digitTop() puts the
// digits' middle at a given y.
var DIGIT_CENTER = 0.688
var DIGIT_HEIGHT = 0.73
var DIGIT_ADVANCE = 0.5615      // em, every digit of Roboto, in every weight (FontMetrics.advanceWidth)
function digitTop(cy, size) { return cy - DIGIT_CENTER * size }

// stock weights 350 / 475 (interactive, Bold Time) and 200 / 350 (ambient) on the Roboto
// weights the image has (Thin 100, Light 300, Regular 400, Medium 500)
var WEIGHT = { normal: 300, bold: 500, ambientNormal: 100, ambientBold: 300 }
function weight(bold, ambient) {
    return ambient ? (bold ? WEIGHT.ambientBold : WEIGHT.ambientNormal) : (bold ? WEIGHT.bold : WEIGHT.normal)
}
// interactive to ambient: in one frame, as the Wear OS 6 emulator (motion M13: no frame between
// the awake and the always-on face; CP3A fuv.java:84-95 animated it over 300 ms, the new look
// follows the emulator: A-02); the other way is at once too
var AMBIENT_MS = 0
// the always-on colours are the interactive ones at this brightness (fewer lit pixels)
var AMBIENT_DIM = 0.7
// complications and other furniture in the always-on screen
var AMBIENT_SLOT_ALPHA = 0.6

function hex2(v) {
    var s = Math.max(0, Math.min(255, Math.round(v))).toString(16)
    return s.length < 2 ? "0" + s : s
}
// "#rrggbb" scaled towards black
function dim(color, f) {
    var m = /^#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})$/.exec(String(color))
    if (!m)
        return String(color)
    return "#" + hex2(parseInt(m[1], 16) * f) + hex2(parseInt(m[2], 16) * f) + hex2(parseInt(m[3], 16) * f)
}
function ambientColor(color) { return dim(color, AMBIENT_DIM) }

// ---- the accents ("Color": four_colorway, 35 accents; the numbers are stock-colorways.tsv) ----
var ACCENTS = [
    ["graphite", "Graphite", "#949494"],
    ["cloud", "Cloud", "#e4e4e4"],
    ["almond", "Almond", "#fcf7eb"],
    ["watermelon", "Watermelon", "#ff7b78"],
    ["coral", "Coral", "#f99586"],
    ["pomelo", "Pomelo", "#ffa49f"],
    ["guava", "Guava", "#ffc1bd"],
    ["peach", "Peach", "#fdb78f"],
    ["champagne", "Champagne", "#ffd4b6"],
    ["chai", "Chai", "#d8ab77"],
    ["sand", "Sand", "#c4b575"],
    ["honey", "Honey", "#f8c67c"],
    ["melon", "Melon", "#ffd88a"],
    ["wheat", "Wheat", "#ffe9b9"],
    ["dandelion", "Dandelion", "#fffa86"],
    ["limoncello", "Limoncello", "#fcffb6"],
    ["lemongrass", "Lemongrass", "#ebffc3"],
    ["lime", "Lime", "#e6ff7b"],
    ["pear", "Pear", "#c7ff81"],
    ["spearmint", "Spearmint", "#adf7b9"],
    ["fern", "Fern", "#77d9a4"],
    ["forest", "Forest", "#67887b"],
    ["mint", "Mint", "#abffdf"],
    ["jade", "Jade", "#beecdb"],
    ["sage", "Sage", "#cce4df"],
    ["stream", "Stream", "#b0e4ec"],
    ["aqua", "Aqua", "#99f3ff"],
    ["sky", "Sky", "#b6daf1"],
    ["ocean", "Ocean", "#a2c2f7"],
    ["sapphire", "Sapphire", "#81acf4"],
    ["amethyst", "Amethyst", "#aeb4ff"],
    ["lilac", "Lilac", "#d6c3ff"],
    ["lavender", "Lavender", "#e4b0fd"],
    ["flamingo", "Flamingo", "#fabbff"],
    ["bubble-gum", "Bubble Gum", "#ffcaed"]
]
function accentIds() { return ACCENTS.map(function (a) { return a[0] }) }
function accentNames() { return ACCENTS.map(function (a) { return a[1] }) }

/* The long list ("Color" of all_colorway.xml, A-19): the 35, then 16 two-tone colourways (rwf_color_pop01..16;
 * Abstract, Analog, Large Scale and Big Time use it). RWF glo.java:191-206 makes each with d(id, first, second):
 * the primary ("b") is the first tone, the text colour ("c", and "g") the second; no dark or light ramp. */
var POP_ACCENTS = [
    ["milkshake", "Milkshake", "#fff6e2", "#ffcaed"],
    ["verbena", "Verbena", "#ffcaed", "#e4b0fd"],
    ["salmon", "Salmon", "#fae7d5", "#f99586"],
    ["amber", "Amber", "#ffd88a", "#fdb78f"],
    ["cantaloupe", "Cantaloupe", "#f8efcd", "#ffc8a1"],
    ["mustard", "Mustard", "#c4b575", "#fffa86"],
    ["key-lime", "Key Lime", "#e4e4e4", "#dcf085"],
    ["spring", "Spring", "#c7ff81", "#80fdd5"],
    ["avocado", "Avocado", "#67887b", "#adf7b9"],
    ["polar", "Polar", "#e4e4e4", "#99f3ff"],
    ["arctic", "Arctic", "#a2c2f7", "#99f3ff"],
    ["winter", "Winter", "#aeb4ff", "#b6daf1"],
    ["macaron", "Macaron", "#e4b0fd", "#ffd4b6"],
    ["sunset", "Sunset", "#b6daf1", "#ffcaed"],
    ["seafoam", "Seafoam", "#cce4df", "#f4ffb4"],
    ["charcoal", "Charcoal", "#616161", "#a0a3ab"]
]
// the 51 in stock order (all_colorway.xml: A02 ... A22, then pop01 ... pop16)
var ALL_COLORS = accentIds().concat(POP_ACCENTS.map(function (a) { return a[0] }))
/* The other roles of the 35 (glo.java gdm b, c, d, e; stock-colorways.tsv columns c, d, e): [c text, d dark,
 * e light]. A face asks for a role as stock's colourway class does (gdo.java): "b" the primary, "c" the text
 * colour (the second tone of a two-tone one), "d" the dark ramp (else "c"), "e" the light one (else "b"). */
var COLOR_ROLES = {
    "graphite": ["#9b9b9b", "#616161", "#b0b0b0"],
    "cloud": ["#ffffff", "#b0b0b0", "#c5c5c5"],
    "almond": ["#fff6e2", "#cac5bc", "#fcf7eb"],
    "watermelon": ["#ff7572", "#e24a4a", "#ffa9a7"],
    "coral": ["#f99181", "#eb6552", "#ffbaaf"],
    "pomelo": ["#f8908b", "#d6524e", "#ffcbc9"],
    "guava": ["#ffb2ad", "#d06a66", "#ffdcdb"],
    "peach": ["#ffb891", "#d88455", "#ffdac6"],
    "champagne": ["#ffc79f", "#e78d4e", "#ffe2cc"],
    "chai": ["#d8a161", "#bd7015", "#dbbe9b"],
    "sand": ["#cbbb75", "#9d915e", "#dfd3a0"],
    "honey": ["#fac16e", "#bd7015", "#ffe2a8"],
    "melon": ["#ffd786", "#e2963d", "#ffe5b2"],
    "wheat": ["#ffe9b9", "#d1b475", "#fcf7eb"],
    "dandelion": ["#fffa7a", "#d8bb53", "#fffcb7"],
    "limoncello": ["#fcffb6", "#d7db55", "#feffe2"],
    "lemongrass": ["#e8febb", "#b3e154", "#f9ffe2"],
    "lime": ["#e6ff7b", "#b8cc62", "#f1ffb4"],
    "pear": ["#c7ff81", "#96c75a", "#e5ffc5"],
    "spearmint": ["#9df8ab", "#44b456", "#ceffd6"],
    "fern": ["#73e1a5", "#209857", "#acffd2"],
    "forest": ["#6a9685", "#37785f", "#accfc2"],
    "mint": ["#80fdd5", "#50cd9d", "#ccffed"],
    "jade": ["#b0f1d9", "#859a8f", "#dbfaee"],
    "sage": ["#b2dcd3", "#9ecec4", "#e5fffa"],
    "stream": ["#9fe2ec", "#00bcd6", "#ddfaff"],
    "aqua": ["#99f3ff", "#7abfff", "#c4f8ff"],
    "sky": ["#aedfff", "#8cc5ea", "#dff2ff"],
    "ocean": ["#94bafa", "#2e5fb0", "#c0d8ff"],
    "sapphire": ["#75a5f4", "#0f53c6", "#afcdff"],
    "amethyst": ["#a0a7ff", "#7a52ea", "#caceff"],
    "lilac": ["#d0baff", "#947acc", "#e2d4ff"],
    "lavender": ["#d593fe", "#b952ea", "#e5b9ff"],
    "flamingo": ["#f9b0ff", "#dd56e9", "#fcd1ff"],
    "bubble-gum": ["#ffbae8", "#ef8fbd", "#ffdcf3"]
}
// the entry [id, name, primary(, second)] of an id of either list, or null
function accentEntry(id) {
    for (var i = 0; i < ACCENTS.length; i++)
        if (ACCENTS[i][0] === id)
            return ACCENTS[i]
    for (var j = 0; j < POP_ACCENTS.length; j++)
        if (POP_ACCENTS[j][0] === id)
            return POP_ACCENTS[j]
    for (var k = 0; k < ADVENTURE_OWN.length; k++)
        if (ADVENTURE_OWN[k][0] === id)
            return ADVENTURE_OWN[k]
    for (var s = 0; s < SHAPES_OWN.length; s++)
        if (SHAPES_OWN[s][0] === id)
            return SHAPES_OWN[s]
    for (var b = 0; b < BOLD_DIGITAL_COLORWAYS.length; b++)
        if (BOLD_DIGITAL_COLORWAYS[b][0] === id)
            return BOLD_DIGITAL_COLORWAYS[b]
    for (var r = 0; r < ROTATION_OWN.length; r++)
        if (ROTATION_OWN[r][0] === id)
            return [ROTATION_OWN[r][0], ROTATION_OWN[r][1], ROTATION_OWN[r][6]]
    return null
}
function accentName(id) {
    var a = accentEntry(id)
    return a ? a[1] : id
}
function accentColor(id, fallbackId) {
    var a = accentEntry(id)
    if (a)
        return a[2]
    return fallbackId !== undefined && fallbackId !== id ? accentColor(fallbackId) : "#ffffff"
}
// a role ("b", "c", "d", "e") of a colourway, as gdo.java answers it (see COLOR_ROLES); "l" is gdo.d(): the light ramp,
// else the text colour (the second tone of a two-tone colourway), the colour of glx 15's seconds dot (gly 4, glz 7)
function colorRole(id, role, fallbackId) {
    var a = accentEntry(id)
    if (!a)
        return fallbackId !== undefined && fallbackId !== id ? colorRole(fallbackId, role) : "#ffffff"
    var r = COLOR_ROLES.hasOwnProperty(id) ? COLOR_ROLES[id] : null
    switch (role) {
    case "c":
        return r ? r[0] : a[3]
    case "d":
        return r ? r[1] : a[3]
    case "e":
        return r ? r[2] : a[2]
    case "l":
        return r ? r[2] : a[3]
    }
    return a[2]
}

// ---- the option schema (watchface-catalogue-10) -----------------------------------------
// A face declares `eosOptions`, a list of these; the editor shows a page per entry with
// the stock names ("Color", "Layout", "Styles", "Fonts", "Bold Time", "Seconds") and the
// launcher hands the favourite's values back to the face as `eosStyle` ({id: value}).
function listOption(id, values, labels, def) {
    return { id: id, kind: "list", values: values, labels: labels, def: def }
}
function boolOption(id, def) { return { id: id, kind: "bool", def: def } }
function colorOption(def, ids) {
    // ids: a face with a colour list of its own (Track: SOLORING_COLORS; the long list: ALL_COLORS), in stock
    // order; else the 35
    if (!ids)
        return listOption("color", accentIds(), accentNames(), def)
    return listOption("color", ids, ids.map(accentName), def)
}
// Track (watch_face_soloring.xml, soloring_colorway): five colours, default index 0 = Mint
// (audit/watchface-catalogue/stock-faces-extract.md, soloring)
var SOLORING_COLORS = ["mint", "bubble-gum", "aqua", "pomelo", "lime"]
function findOption(schema, id) {
    var s = schema || []
    for (var i = 0; i < s.length; i++)
        if (s[i].id === id)
            return s[i]
    return null
}
// the value of an option for a style ({id: value}): the stored one when it is valid, else the default
function optionValue(schema, style, id) {
    var o = findOption(schema, id)
    if (!o)
        return undefined
    var v = style ? style[id] : undefined
    if (o.kind === "bool")
        return typeof v === "boolean" ? v : o.def
    return o.values.indexOf(v) >= 0 ? v : o.def
}
// every option of a schema with its value
function resolved(schema, style) {
    var out = {}
    var s = schema || []
    for (var i = 0; i < s.length; i++)
        out[s[i].id] = optionValue(s, style, s[i].id)
    return out
}
// whether the schema has a "seconds" option, and its default (false when it has none)
function secondsDefault(schema) {
    var o = findOption(schema, "seconds")
    return o ? o.def === true : undefined
}

// ---- time text: Pixel digital faces ("h:mm" in 12 h, "HH:mm" in 24 h; no AM/PM, no leading zero in 12 h)
function pad2(n) { return (n < 10 ? "0" : "") + n }
function hourText(h24, use12) {
    if (use12)
        return String(h24 % 12 === 0 ? 12 : h24 % 12)
    return pad2(h24)
}
function minuteText(m) { return pad2(m) }
function timeString(h24, m, use12) { return hourText(h24, use12) + ":" + minuteText(m) }
// the digits the layout has room for: "10:08" is the widest, in em
function timeWidthEm(use12, h24) {
    return (hourText(h24, use12).length + 2) * DIGIT_ADVANCE + 0.25    // colon about 0.25 em
}

// ---- boxes ---------------------------------------------------------------------------
function box(x, y, w, h) { return { x: x, y: y, w: w, h: h } }
function bulbAt(x, y, d) { return { x: x, y: y, w: d || 86, h: d || 86 } }
function lineAt(x, y) { return { x: x, y: y, w: 188, h: 28 } }
function centreOf(b) { return { x: b.x + b.w / 2, y: b.y + b.h / 2 } }

// F1 Modular (Utility, watch_face_numerique.xml; boxes gnk.java:12-16, gmo.java:46-82)
var MODULAR_LAYOUTS = ["modular1", "modular2", "modular3", "minimal"]
var MODULAR_NAMES = ["Modular I", "Modular II", "Modular III", "Minimal"]
function modular(layout) {
    switch (layout) {
    case "modular2":
        return { top: null, long: box(52, 228, 280, 100), time: box(76, 34, 228, 62), size: 72,
                 bulbs: { left: bulbAt(37, 124), center: bulbAt(149, 124), right: bulbAt(261, 124) } }
    case "modular3":
        return { top: lineAt(98, 38), long: box(52, 222, 280, 100), time: box(24, 92, 336, 106.7), size: 112, bulbs: null }
    case "minimal":
        return { top: null, long: null, time: box(0, 120, 384, 118.7), size: 128, bulbs: null }
    }
    return { top: lineAt(98, 38), long: null, time: box(18, 84, 348, 106), size: 112,
             bulbs: { left: bulbAt(36, 216.7), center: bulbAt(149, 216.7), right: bulbAt(262, 216.7) } }
}

// F2 List (Index, watch_face_utilita.xml): hours over minutes at the left, four lines at the right
var LIST_LINES = [100, 152, 204, 256]
function list() {
    var lines = []
    for (var i = 0; i < LIST_LINES.length; i++)
        lines.push({ x: 186.4, y: LIST_LINES[i], w: 188, h: 28 })
    // the digits' boxes are the measured ones (preview_utilita.png); 120 px = their height / cap height
    return { top: lineAt(98, 38), lines: lines, hour: box(44, 101, 155, 85), minute: box(40, 201, 159, 84), size: 120 }
}

// F3 Stacked (Everyday, watch_face_athletica.xml)
var STACKED_LAYOUTS = ["info", "big"]
function stacked(layout) {
    if (layout === "big")
        return { top: null, left: null, right: null, hour: box(46, 54, 292, 140), minute: box(46, 198, 292, 140), size: 172 }
    return { top: lineAt(98, 38), left: bulbAt(18, 150), right: bulbAt(280, 150),
             hour: box(100, 94, 183, 95), minute: box(100, 195, 183, 98), size: 132 }
}

// F4 Classic (watch_face_classica.xml): four bulbs
var CLASSIC_STYLES = ["none", "arabic1", "arabic2", "roman1", "roman2", "dashes", "dots"]
var CLASSIC_STYLE_NAMES = ["None", "Arabic I", "Arabic II", "Roman I", "Roman II", "Dashes", "Dots"]
function classic() {
    return { left: bulbAt(59, 150), top: bulbAt(150, 59), right: bulbAt(241, 150), bottom: bulbAt(150, 241) }
}
var ROMAN = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
// the numerals of a style: [{text, angle}] with angle in degrees from 12 o'clock, clockwise
function numerals(style) {
    var out = []
    var i
    if (style === "arabic1" || style === "roman1") {
        for (i = 0; i < 12; i++)
            out.push({ text: style === "arabic1" ? String(i === 0 ? 12 : i) : ROMAN[i], angle: i * 30 })
    } else if (style === "arabic2" || style === "roman2") {
        var four = style === "arabic2" ? ["12", "3", "6", "9"] : ["XII", "III", "VI", "IX"]
        for (i = 0; i < 4; i++)
            out.push({ text: four[i], angle: i * 90 })
    }
    return out
}
// the ticks of a style: [{angle, length, width, round}]
function ticks(style) {
    var out = []
    var i
    if (style === "dashes") {
        for (i = 0; i < 60; i++)
            out.push({ angle: i * 6, length: i % 5 === 0 ? 18 : 9, width: i % 5 === 0 ? 4 : 2, round: false })
    } else if (style === "dots") {
        for (i = 0; i < 12; i++)
            out.push({ angle: i * 30, length: 12, width: 12, round: true })
    }
    return out
}
// the numerals ring: the 12 spans y 10 to 37 in the preview, so its middle is 23.5 px from the rim
var NUMERAL_SIZE = 38              // px; cap height 27
var NUMERAL_RADIUS = 168.5

// hands: angles in degrees from 12 o'clock, clockwise
function hourAngle(h24, m) { return (h24 % 12) * 30 + m * 0.5 }
function minuteAngle(m, s) { return m * 6 + (s || 0) * 0.1 }
function secondAngle(s, ms) { return s * 6 + (ms || 0) * 0.006 }
// hand shapes in px: length from the pivot, width, tail behind it
var HANDS = {
    hour: { length: 100, width: 10, tail: 14 },
    minute: { length: 152, width: 8, tail: 14 },
    second: { length: 168, width: 3, tail: 30 }
}
// in the always-on screen the hands are drawn with this fraction of their width
var HAND_AMBIENT_WIDTH = 0.6

// F5 Large Scale (Accessible, watch_face_accessible.xml): glyphs about 31-352 x 84-180 (preview)
var LARGE_LAYOUTS = ["circular", "linear", "stacked", "justtime"]
var LARGE_NAMES = ["Circular", "Linear", "Stacked Time", "Just Time"]
function large(layout) {
    switch (layout) {
    case "linear":
        return { bulb: null, top: box(69.5, 58, 246.5, 44), stacked: false, size: 132, hour: box(0, 138, 384, 96), minute: null }
    case "stacked":
        return { bulb: bulbAt(206.1, 108, 148), top: null, stacked: true, size: 132, hour: box(36, 78, 148, 94), minute: box(36, 206, 148, 94) }
    case "justtime":
        return { bulb: null, top: null, stacked: false, size: 140, hour: box(0, 144, 384, 96), minute: null }
    }
    return { bulb: bulbAt(118.1, 198, 148), top: null, stacked: false, size: 132, hour: box(0, 84, 384, 96), minute: null }
}

// F6 Bold numerals (Analog Bold, watch_face_analogbold.xml)
var BOLD_LAYOUTS = ["numerals", "date", "info1", "info2", "info4"]
var BOLD_LAYOUT_NAMES = ["Numerals", "Date", "Info I", "Info II", "Info IV"]
var BOLD_STYLES = ["nodashes", "dashesdots", "dashes"]
var BOLD_STYLE_NAMES = ["No Dashes", "Dashes & Dots", "Dashes"]
var BOLD_FONTS = ["standard", "rounded"]
var BOLD_FONT_NAMES = ["Standard", "Rounded"]
var BOLD_NUMERAL_SIZE = 150
// the three numerals' centres
var BOLD_NUMERALS = [{ text: "12", cx: 192, cy: 100 }, { text: "9", cx: 62, cy: 192 }, { text: "6", cx: 192, cy: 284 }]
// the date window at 3 o'clock (the preview: about 258-346 x 170-214)
var DATE_WINDOW = box(258, 170, 88, 44)
function bold(layout) {
    switch (layout) {
    case "info1":
        return { window: null, bulbs: [{ id: "bottom", x: 142, y: 241, w: 100, h: 100 }], arcs: [] }
    case "info2":
        return { window: null, bulbs: [{ id: "left", x: 32, y: 142, w: 100, h: 100 }, { id: "right", x: 252, y: 142, w: 100, h: 100 }], arcs: [] }
    case "info4":
        return { window: null, bulbs: [],
                 arcs: [{ id: "topright", start: -90, sweep: 90 }, { id: "bottomright", start: 0, sweep: 90 },
                        { id: "bottomleft", start: 90, sweep: 90 }, { id: "topleft", start: 180, sweep: 90 }] }
    case "numerals":
        return { window: null, bulbs: [], arcs: [] }
    }
    return { window: DATE_WINDOW, bulbs: [], arcs: [] }
}
// the ticks of the Analog Bold styles: dashes every 5 minutes (and dots between) or every minute
function boldTicks(style) {
    var out = []
    var i
    if (style === "dashes") {
        for (i = 0; i < 60; i++)
            out.push({ angle: i * 6, length: i % 5 === 0 ? 16 : 8, width: i % 5 === 0 ? 4 : 2, round: false })
    } else if (style === "dashesdots") {
        for (i = 0; i < 60; i++)
            out.push({ angle: i * 6, length: i % 5 === 0 ? 16 : 4, width: i % 5 === 0 ? 4 : 4, round: i % 5 !== 0 })
    }
    return out
}

// F7 Step ring (Track, watch_face_soloring.xml): a ring round the rim, stacked time inside
var RING = { radius: 172, stroke: 32, start: -90, sweep: 360 }
var RING_LAYOUTS = ["stacked", "linear"]
function ring(layout) {
    if (layout === "linear")
        return { slot: box(98, 96, 188, 28), stacked: false, size: 112, hour: box(0, 146, 384, 106), minute: null }
    return { slot: box(98, 70.4, 188, 28), stacked: true, size: 112,
             hour: box(96, 100, 192, 82), minute: box(96, 190, 192, 82) }
}

// F8 Words (Prime, watch_face_wordclock.xml): three lines of 64 px words, a top line slot
var WORDS = { size: 64, top: box(100, 32, 188, 28), lines: [box(0, 100, 384, 46), box(0, 171, 384, 47), box(0, 242, 384, 48)],
              left: 48, right: 48 }
var ONES = ["Zero", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve",
            "Thirteen", "Fourteen", "Fifteen", "Sixteen", "Seventeen", "Eighteen", "Nineteen"]
var TENS = ["", "", "Twenty", "Thirty", "Forty", "Fifty"]
function numberWord(n) {
    if (n < 20)
        return ONES[n]
    return TENS[Math.floor(n / 10)] + (n % 10 ? "-" + ONES[n % 10].toLowerCase() : "")
}
/* The time as three lines: the hour, then the minutes' tens (or "Oh" under ten, the whole
 * number from ten to nineteen), then the minutes' units: 10:09 is Ten / Oh / Nine. On the
 * hour the second line says "O'clock". */
function words(h24, m, use12) {
    var h = use12 ? (h24 % 12 === 0 ? 12 : h24 % 12) : h24
    var l1 = numberWord(h)
    var l2, l3
    if (m === 0) {
        l2 = "O'clock"; l3 = ""
    } else if (m < 10) {
        l2 = "Oh"; l3 = ONES[m]
    } else if (m < 20) {
        l2 = ONES[m]; l3 = ""
    } else {
        l2 = TENS[Math.floor(m / 10)]; l3 = m % 10 ? ONES[m % 10] : ""
    }
    return [l1, l2, l3]
}

// F9 Photo (the Photos face): a picture behind the time, one line slot
var PHOTO_LAYOUTS = ["stacked", "linear"]
function photo(layout) {
    if (layout === "linear")
        return { slot: box(98, 240, 188, 24), stacked: false, size: 120, hour: box(0, 100, 384, 106), minute: null }
    return { slot: box(98, 306, 188, 36), stacked: true, size: 112, hour: box(96, 44, 192, 82), minute: box(96, 134, 192, 82) }
}
// the shade over the picture so the time stays readable, and its alpha in the always-on screen (the time alone)
var PHOTO_SHADE = 0.35

/* Big Time (A-07; watch_face_bigtime.xml, BigTimeWatchFaceService, RWF glb.java and gkz.java cases 0-5): the hours
 * over the minutes, each 80 units (160 px) of Clepsydra centred in its box (glb.a 15,10-177,90 and glb.b
 * 15,82-177,162 units); no slot, no option but Color. The stock preview (preview_bigtime.png, at 384 px): digits
 * 122 px tall with an 8 px stroke, ink centres at y 121.2 (hours) and 265.2 (minutes). Ours: Roboto Light (a 10 px
 * stem at this size; Thin is 5 px) at 167 px, which gives the 122 px digits, centred on the preview's ink centres. */
var BIG_TIME = { size: 167, hour: box(30, 41.2, 324, 160), minute: box(30, 185.2, 324, 160) }

/* Analog Arcs (A-08; watch_face_analog_arc.xml, AnalogArcWatchFaceService, RWF gjj/gjr/gjs): analog, a ring of
 * indices, round bulbs inside it and arcs on the rim. Color Stream; Layout Max Four (default), Max Two, Minimal
 * Four, Minimal Two, Numerals Four, Numerals Two; Styles Ring Indices (default), Simple Indices; Seconds on.
 * The slots are the layouts' bounds x 2 (stock-faces-extract.md, analog_arc): the bulbs (Max) left 36,75 top
 * 75,36 right 114,75 bottom 75,112 units, 43 units across; the line (Minimal) 49,44-143,58; the arcs on the rim, a
 * quarter each (Four) or a half each (Two). */
var ARCS_LAYOUTS = ["max4", "max2", "minimal4", "minimal2", "numerals4", "numerals2"]
var ARCS_LAYOUT_NAMES = ["Max Four", "Max Two", "Minimal Four", "Minimal Two", "Numerals Four", "Numerals Two"]
var ARCS_STYLES = ["ring", "simple"]
var ARCS_STYLE_NAMES = ["Ring Indices", "Simple Indices"]
function analogArcs(layout) {
    var l = ARCS_LAYOUTS.indexOf(layout) >= 0 ? layout : "max4"
    var max = l === "max4" || l === "max2"
    return {
        bulbs: max ? { left: bulbAt(72, 150), top: bulbAt(150, 72), right: bulbAt(228, 150), bottom: bulbAt(150, 224) } : null,
        line: l === "minimal4" || l === "minimal2" ? box(98, 88, 188, 28) : null,
        four: l === "max4" || l === "minimal4" || l === "numerals4",
        numerals: l === "numerals4" || l === "numerals2"
    }
}
// the indices, as ring_indices.png and simple_indices.png draw them at 384 px (white, tinted by the colour): the
// ring of two 2 px circles with the minute ticks between them and the hour indices across it, at 85 %; the
// simple one, the 12 hour indices alone, at 100 %. Radii in px from the middle
var ARCS_RING = { inner: 139.8, outer: 155.2, stroke: 2, minute: [143.6, 149.9], minuteWidth: 2,
                  hour: [129, 156], hourWidth: 3, alpha: 0.85 }
var ARCS_SIMPLE = { hour: [129, 149], hourWidth: 3.5, alpha: 1 }
// the numerals of the Numerals layouts (numerals.png): 12, 3, 6 and 9, digits 74 px tall with a 6 px stroke
// (Roboto Light 101 px), centred where the picture has them
var ARCS_NUMERALS = { size: 101, at: [{ text: "12", cx: 189, cy: 107.5 }, { text: "3", cx: 285.5, cy: 195 },
                                      { text: "6", cx: 188.5, cy: 273.5 }, { text: "9", cx: 97.5, cy: 195 }] }

/* Adventure (A-08; watch_face_adventure.xml, AdventureWatchFaceService; RWF gjb, gjf, gik, gis, gji, gjm, giu, la, fua;
 * preview_adventure.png): a tool watch. A graduated bezel, an inner circle with a box for the day and one for the
 * date, digital ("DIGITAL MODE" in a box between them, the time above, an AM/PM box) or analog (a cross through the
 * middle, hollow needle hands), round bulbs and thin arcs on the rim. Layout: Analog Minimal, Analog Max, Analog Arcs,
 * Digital, Digital Arcs (default); Color: its own seven colourways, then the 35 (adventure_colorway.xml, 42, default
 * Submarine); no Seconds option (the analog layouts always have the second hand).
 * Every number is measured at 384 px from the stock bitmaps the elements draw (drawable-xhdpi cardinal_ticks,
 * small_ticks, cardinal_markers_digital and _analog, second_markers_digital and _analog, arc_style_markers,
 * inner_outlines_digital, _analog and _aod, meridian, adventure_*_hand), or is a bound of gjm, gis or fua (units x 2). */
var ADVENTURE_LAYOUTS = ["analog-minimal", "analog-max", "analog-arcs", "digital", "digital-arcs"]
var ADVENTURE_LAYOUT_NAMES = ["Analog Minimal", "Analog Max", "Analog Arcs", "Digital", "Digital Arcs"]
// its own colourways (gjb.java: e(id, b, c, d, e)), in stock order before the 35
var ADVENTURE_OWN = [
    ["radar", "Radar", "#8f9953", "#76ff46", "#e4e4e4", "#edffaa"],
    ["submarine", "Submarine", "#b0b0b0", "#ff7572", "#c7ff81", "#e4e4e4"],
    ["cyborg", "Cyborg", "#ffcaed", "#99f3ff", "#e4e4e4", "#d593fe"],
    ["sealab", "Sealab", "#5397c2", "#dcf085", "#e4e4e4", "#aedfff"],
    ["thermal", "Thermal", "#eb6552", "#fffa86", "#ffbaaf", "#f99586"],
    ["voltage", "Voltage", "#209857", "#c7ff81", "#e4e4e4", "#73e1a5"],
    ["ocean-research", "Ocean Research", "#dbfaee", "#ff8a00", "#e4e4e4", "#b0f1d9"]
]
ADVENTURE_OWN.forEach(function (a) { COLOR_ROLES[a[0]] = [a[3], a[4], a[5]] })
var ADVENTURE_COLORS = ADVENTURE_OWN.map(function (a) { return a[0] }).concat(accentIds())
function adventureOwn(id) {
    for (var i = 0; i < ADVENTURE_OWN.length; i++)
        if (ADVENTURE_OWN[i][0] === id)
            return true
    return false
}
/* The colour of an Adventure element. gjm.m: an own colourway takes other roles than one of the 35 (gdo: f() b,
 * g() c, d() e (else c), k() d (else c)):
 *  time (gjg 5) c : b;  label (gjm.h: day, date, mode; gjh 8: the cardinal ticks) e : d;
 *  minor (gjm.i, gjm.f: small ticks, second markers, the always-on numerals) b : e;  marker (gjm.k) e : c;
 *  outline (gjm.g: inner outlines, arc markers) 0.3 x (e : d);  meridian (gjg 1) 0.8 x e : e;
 *  hour (gip 16) e : b;  minute (gip 6) b : e;  second (gip 14, 19: k()) d;  ring (gip 17: g()) c;
 *  slot (gja: the ring and its track) e : d;  slotText (gja Z, the value and the icon; giy: the arc's text) c : e. */
function adventureColor(id, element) {
    var own = adventureOwn(id)
    var b = colorRole(id, "b", "submarine"), c = colorRole(id, "c", "submarine")
    var d = colorRole(id, "d", "submarine"), e = colorRole(id, "e", "submarine")
    switch (element) {
    case "time": return own ? c : b
    case "label": return own ? e : d
    case "minor": return own ? b : e
    case "marker": return own ? e : c
    case "outline": return dim(own ? e : d, 0.3)
    case "meridian": return own ? dim(e, 0.8) : e
    case "hour": return own ? e : b
    case "minute": return own ? b : e
    case "second": return d
    case "ring": return c
    case "slot": return own ? e : d
    case "slotText": return own ? c : e
    }
    return e
}
// what a layout shows (gji 0, 1; la 19, 20; gjm.j: the elements each enables) and its slots (the layouts' bounds x 2)
function adventure(layout) {
    var l = ADVENTURE_LAYOUTS.indexOf(layout) >= 0 ? layout : "digital-arcs"
    var digital = l === "digital" || l === "digital-arcs"
    var arcs = l === "analog-arcs" || l === "digital-arcs"
    var bulbs = null
    if (digital)
        bulbs = { southwest: box(84, 216, 88, 88), southeast: box(212, 216, 88, 88) }
    else if (l !== "analog-minimal")
        bulbs = { northwest: box(88, 82, 88, 88), northeast: box(208, 82, 88, 88),
                  southwest: box(88, 216, 88, 88), southeast: box(208, 216, 88, 88) }
    // the arc markers with the arcs; else the second markers and, always-on, the minute numerals at the cardinals
    return { digital: digital, arcs: arcs, seconds: !arcs, bulbs: bulbs }
}
var ADVENTURE = {
    // the bezel: 12 ticks at the hours (r 177-189) and small ones between, every 3 degrees (r 181.5-189), 2 px
    cardinal: [177, 189], small: [181.5, 189], tickWidth: 2,
    // the markers' dots, 12 px: the cardinal and the arc markers on r 164, the second markers on r 165
    dot: 12, dotRadius: 164, secondRadius: 165,
    // the triangle at 12 (both kinds of cardinal markers), 18 x 11 px pointing in
    triangle: box(183, 24, 18, 11),
    // arc_style_markers: the ends of the arcs
    arcDots: [[164, 30], [220, 30], [356, 166], [356, 216], [220, 354], [164, 354], [28, 216], [28, 166]],
    // the inner circle
    circle: { r: 149, stroke: 2 },
    // inner_outlines_digital: the day, mode and date boxes, the joins between them, the stem down to the circle
    digital: { day: box(50, 180, 50, 24), mode: box(114, 178, 138, 28), date: box(264, 180, 70, 24),
               joins: [box(100, 191, 14, 2), box(252, 191, 12, 2)], stem: box(191, 209, 2, 124),
               radius: 4, modeRadius: 6 },
    // inner_outlines_aod (every layout, always-on): the day and date boxes as 2 px outlines, a line across, the stem
    ambient: { line: box(100, 191, 164, 2), stem: box(191, 197, 2, 136) },
    // inner_outlines_analog: wider boxes, a cross through the middle
    analog: { day: box(46, 176, 58, 32), date: box(260, 176, 78, 32), across: box(104, 191, 156, 2),
              down: box(191, 49, 2, 284), radius: 7 },
    // the texts (gjm.g, f, h: 8 units of Google Sans Mono, caps 12 px): Roboto 17 px has the same caps; their middles
    text: 17, textY: 193, dayX: 75, modeX: 183, dateX: 299,
    // the digital time (gjm.a 49,45-143,87 units: 36 units of Google Sans Mono, centred; the preview's digits are
    // 53.6 px tall with a 6.4 px stem): Roboto Regular 73 px, the same height
    time: { box: box(98, 90, 188, 84), size: 73 },
    // the AM/PM box (meridian.png) and its black text (gjm.i 91,30-101,42 units)
    meridian: box(176, 60, 32, 24), meridianRadius: 4,
    // always-on, at the cardinal markers (gik 7, 14-16; gjm.b-e): 60, 15, 30, 45, 16 px
    ambientNumerals: [{ text: "60", cx: 192, cy: 24 }, { text: "15", cx: 356, cy: 187 },
                      { text: "30", cx: 192, cy: 350 }, { text: "45", cx: 26, cy: 186 }],
    // cardinal_markers_analog: 3, 6, 9 (16 px tall digits: Roboto 22 px); second_markers_analog: the minute numerals
    // 5 ... 55 between the dots (11 px tall: Roboto 15 px) along the circle, upright in the lower half
    numerals: [{ text: "3", cx: 356, cy: 191 }, { text: "6", cx: 192, cy: 355 }, { text: "9", cx: 28, cy: 190.5 }],
    numeralSize: 22, minuteNumeralSize: 15, minuteNumeralRadius: 162,
    // the hands (adventure_*_hand.png in gis 12 and fua's bounds: hollow needles, base 16 px at the middle, a 2 px
    // outline): the hour to r 120, the minute to r 148; the seconds (gis 11, 3, 4): a 2 px line to r 158 with a
    // 10 px tail and a 20 px ring (2 px) at r 138.5, a 4 px dot; the middle (gis 5, 6): a 20 px ring (2 px), a black
    // 16 px cover
    hands: { hour: 120, minute: 148, base: 16, outline: 2, second: 158, tail: 10, secondWidth: 2,
             secondRingAt: 138.5, secondRing: 10, secondDot: 4, ring: 10, ringStroke: 2, cover: 8 },
    // bulbs 88 px; the arcs thin (giu(0)): radius 162, 2 px, text and icon 18 px on the ring itself
    arc: { radius: 162, stroke: 2, text: 18 }
}

/* Analog (A-10; watch_face_analogclassic.xml, AnalogClassicWatchFaceService; RWF gjj 15, glx, gma, glq h-k;
 * preview_analogclassic.png): a minimal analog face. A thick bar in the colour for the hour, a white minute hand, a
 * thin second hand in the colour's dark tone over a dot of it, one bulb low in the middle. Color: the long list,
 * default Ocean (all_colorway index 28); Styles None (default), Numerals I, Numerals II, Dashes, Dots I (the bitmaps
 * tickstyle_numerals_i, _numerals_ii, _dashes_i, _dots_i, drawn untinted: white, Numerals II grey); Seconds on.
 * The hands are measured on the preview at 384 px (the hour a 30 px bar with round ends from the middle to 100 px,
 * the minute 7 px to 166 px, the seconds 2 px to 175 px over a 7 px dot), the styles on their bitmaps.
 * The hour hand (gma.j = glx 5, the hand of Analog, Pilot Bold and Pacific): "hour-hand-fill" (gly 10, 13.5 units, in
 * the colour) over "hour-hand-outline" (gly 11, 15 units, a 1.5-unit stroke in the colour) and "hour-hand-black"
 * (glx 17, black at 40 %); always-on the fill is at opacity 0 (gla 17), so the hand is its outline, 3 px in the colour
 * with the inside black at 40 % (hourOutline, hourInside), the same width as awake. */
var ANALOG_STYLES = ["none", "numerals1", "numerals2", "dashes", "dots"]
var ANALOG_STYLE_NAMES = ["None", "Numerals I", "Numerals II", "Dashes", "Dots I"]
var ANALOG = {
    // the centre slot (Center 74.5,120-117.5,163 units)
    bulb: box(149, 240, 86, 86),
    hands: { hour: 100, hourWidth: 30, hourOutline: 3, hourInside: 0.4, minute: 166, minuteWidth: 7, second: 175,
             secondWidth: 2, dot: 7 },
    // Numerals I: 1 ... 12 upright on r 166 (17.5 px digits: Roboto 24 px), a tick every minute (r 181-188, 1 px)
    // and a longer one at the hours (r 177.5-187.5, 2 px), white at 87 %
    numerals1: { size: 24, radius: 166, alpha: 0.87, hour: [177.5, 187.5], hourWidth: 2, minute: [181, 188], minuteWidth: 1 },
    // Numerals II: 1 ... 12 on r 170, 22.6 px digits (Roboto 31 px), #BDC1C6
    numerals2: { size: 31, radius: 170, color: "#bdc1c6" },
    // Dashes: 12 white dashes, r 174-187, 2 px; Dots I: 4 white dots at the quarters, 6 px on r 185
    dashes: { r: [174, 187], width: 2 },
    dots: { r: 185, d: 6 }
}

/* Radial (A-10; watch_face_timeintime.xml, TimeInTimeWatchFaceService; RWF gpk 20, gqn, glq a and x-z;
 * preview_timeintime.png): a small filled dial at the left with its own hands, three bulbs down the right. Color: the
 * 35, default Bubble Gum (index 34); Styles None (default), Numerals, Dashes I, Dashes II (tickstyle_timeintime_*,
 * untinted); Seconds on.
 * gqn: the dial ("clock-bound", "circular-frame-fill") is a circle of 58 units at -33 units from the middle: centre
 * (126, 192), r 116 px, filled with the colour at 15 % (alpha 38/255 over black: the preview's #261E23 for Bubble
 * Gum); always-on it is an outline of 2.85 units (5.7 px) instead ("circularborder-frame-stroke-ambient"). The hands
 * (gqn 6, 7, 13, 14, 16; the
 * preview): the hour a capsule 9 units wide (18 px) from -4.59 units, 40 long (to 70.8 px), in the colour; the minute
 * 2 units (4 px), round, to 53 units (the preview's tip at 102 px), white; the seconds 2 px to 105 px over an 8 px dot,
 * in the colour's dark tone. */
var RADIAL_STYLES = ["none", "numerals", "dashes1", "dashes2"]
var RADIAL_STYLE_NAMES = ["None", "Numerals", "Dashes I", "Dashes II"]
var RADIAL = {
    dial: { cx: 126, cy: 192, r: 116, fill: 0.15, ring: 5.7 },
    // the slots (Top 110,20 Center 132.5,74.5 Bottom 110,129 units, 43 across)
    top: bulbAt(220, 40), center: bulbAt(265, 149), bottom: bulbAt(220, 258),
    hands: { hour: 61.6, hourWidth: 18, minute: 100, minuteWidth: 4, second: 105, secondWidth: 2, dot: 8 },
    // in the dial (centre 126, 192): Numerals 1 ... 12 on r 97 (16 px digits: Roboto 22 px, #BDC1C6); Dashes I 12
    // white dashes r 100.5-108.5, 2 px; Dashes II those and a 1 px tick each minute, r 105.5-108.5
    numerals: { size: 22, radius: 97, color: "#bdc1c6" },
    dashes: { r: [100.5, 108.5], width: 2, minute: [105.5, 108.5], minuteWidth: 1 }
}

/* Pilot Bold (A-10; watch_face_pilotbold.xml, PilotBoldWatchFaceService; RWF goa 8-10, goo, gol, gop, gon, glq u;
 * preview_pilotbold.png): bold numerals at the quarters, a date window at 3, a ring of dashes; Analog's hands (the same
 * gma hands). Color: the 35, default Sage (index 24); Styles Dashes (default), None; Layout Date (default), Numerals,
 * Info I (a bulb at the bottom), Info II (bulbs left and right); Seconds on. */
var PILOT_BOLD_LAYOUTS = ["date", "numerals", "info1", "info2"]
var PILOT_BOLD_LAYOUT_NAMES = ["Date", "Numerals", "Info I", "Info II"]
var PILOT_BOLD_STYLES = ["dashes", "none"]
var PILOT_BOLD_STYLE_NAMES = ["Dashes", "None"]
function pilotBold(layout) {
    var l = PILOT_BOLD_LAYOUTS.indexOf(layout) >= 0 ? layout : "date"
    // the numerals PilotBoldTextElement leaves out for the layout (gok a, Date: 3; c, Info I: 6; d, Info II: 3, 9)
    var skip = l === "date" ? [3] : l === "info1" ? [6] : l === "info2" ? [3, 9] : []
    var bulbs = null
    if (l === "info1")
        bulbs = { center: bulbAt(152, 246) }
    else if (l === "info2")
        bulbs = { left: bulbAt(48, 154), right: bulbAt(252, 154) }
    return {
        numerals: [12, 3, 6, 9].filter(function (n) { return skip.indexOf(n) < 0 }),
        window: l === "date" ? box(291.66, 175, 52, 35) : null,
        bulbs: bulbs
    }
}
var PILOT_BOLD = {
    // PilotBoldTextElement (gol: 49 units of text centred on an ellipse of 60 by 56 units round the middle, 3 units of
    // letter spacing; goa 10: gwvariablebeta_vf at wght 450, wdth 120, ROUN 50 (gni 7), always-on wght 200 (gni 8)):
    // 12 at (192, 80), 3 at (312, 192), 6 at (192, 304), 9 at (72, 192), each one's ink centred there; stock's digits
    // are 69.8 px tall (0.712 em of 98 px; the preview's 70.4 px) with an 11 px stem: Roboto Medium 96 px, always-on
    // Light, digit by digit to stock's places and widths (EosNumeral, GS_DIGITS.pilotBold, pilotBoldAmbient)
    numerals: { size: 96, rx: 120, ry: 112 },
    // the date (gop.b 145.83,87.5-171.83,105 units, StandardDateElement as Pilot's: the day in two digits, hvo.z(day,
    // 2)): a 2.5 px outline in the colour with 6 px corners, the day in white (16.8 px digits: Roboto Bold 23 px,
    // GS_DIGITS.date)
    window: { stroke: 2.5, radius: 6, size: 23 },
    // Dashes (tickstyle_cardinal_iv, tinted with the colour): a 1 px tick each minute (r 173-189.5, 89 %), a 5.6 px bar
    // at the eight hours between the quarters (r 150.5-190), a shorter one at the quarters (r 170-190)
    dashes: { minute: [173, 189.5], minuteWidth: 1, minuteAlpha: 0.89, hour: [150.5, 190], quarter: [170, 190],
              hourWidth: 5.6 }
}

/* Stock's dial numerals digit by digit (A-10). Stock draws them in instances of a wide Google Sans
 * (gwvariablebeta, RWF assets; Google's, not shipped), centred on their advances (Paint.Align.CENTER) with letter
 * spacing (Android adds half of it before and half after each glyph). The eos faces draw each digit in Roboto with its
 * ink's middle where stock's is (digitOffsets), a 1 by its stem (stock's 1 is a plain bar, Roboto's has a flag: the
 * stem's middle is ONE_STEM em right of the ink's), the others widened to stock's ink width (digitInk; Roboto's digits
 * are narrower). The metrics (em: advance, ink left, ink right) are read from the stock instances with fontTools, for
 * the layout only; one digit alone is centred on its ink (stock's single digits differ from that by 0.005 em at most);
 * their digits are 0.712 em tall, Roboto's 0.73 (DIGIT_HEIGHT), so a face sizes Roboto to the same digit height. */
var ONE_STEM = 0.087
var GS_DIGITS = {
    // Pilot's large numerals (goj f: gwvariablebeta_vf at wght 350, wdth 125, ROUN 100; letter spacing 0.01)
    pilotLarge: { ls: 0.01, d: {
        "0": [0.7705, 0.0374, 0.7330], "1": [0.2385, 0.0744, 0.1640], "2": [0.6840, 0.0432, 0.6379],
        "3": [0.6745, 0.0312, 0.6348], "4": [0.7075, 0.0174, 0.6942], "5": [0.6735, 0.0474, 0.6363],
        "6": [0.6980, 0.0374, 0.6704], "7": [0.5923, 0.0136, 0.5786], "8": [0.7115, 0.0394, 0.6722],
        "9": [0.6980, 0.0276, 0.6606] } },
    // Pilot's small numerals (goj g: wght 600, wdth 110, ROUN 100; letter spacing 0.01)
    pilotSmall: { ls: 0.01, d: {
        "0": [0.7117, 0.0375, 0.6743], "1": [0.2590, 0.0623, 0.1967], "2": [0.6232, 0.0336, 0.5866],
        "3": [0.6212, 0.0351, 0.5846], "4": [0.6560, 0.0134, 0.6459], "5": [0.6202, 0.0456, 0.5890],
        "6": [0.6478, 0.0377, 0.6208], "7": [0.5435, 0.0110, 0.5325], "8": [0.6570, 0.0351, 0.6219],
        "9": [0.6478, 0.0267, 0.6100] } },
    // the date of Pilot and Pacific (StandardDateElement: ..._spac_0.025_wght_600_wdth_125_ROUN_0, the spacing in the
    // advances, none added)
    date: { ls: 0, d: {
        "0": [0.8075, 0.0470, 0.7605], "1": [0.2955, 0.0790, 0.2165], "2": [0.7147, 0.0505, 0.6603],
        "3": [0.7075, 0.0310, 0.6562], "4": [0.7405, 0.0270, 0.7177], "5": [0.7010, 0.0457, 0.6552],
        "6": [0.7280, 0.0470, 0.6900], "7": [0.6232, 0.0240, 0.5990], "8": [0.7445, 0.0490, 0.6957],
        "9": [0.7280, 0.0380, 0.6810] } },
    // Pacific's medium numerals 12 and 6 (..._spac_0.015625_wght_450_wdth_120_ROUN_100)
    pacificMedium: { ls: 0, d: {
        "0": [0.7670, 0.0452, 0.7218], "1": [0.2632, 0.0775, 0.1857], "2": [0.6793, 0.0475, 0.6290],
        "3": [0.6730, 0.0416, 0.6262], "4": [0.7063, 0.0238, 0.6865], "5": [0.6717, 0.0551, 0.6288],
        "6": [0.6970, 0.0452, 0.6617], "7": [0.5917, 0.0203, 0.5713], "8": [0.7090, 0.0457, 0.6635],
        "9": [0.6970, 0.0352, 0.6518] } },
    // Pacific's small numerals (..._spac_0.015625_wght_600_wdth_125_ROUN_100)
    pacificSmall: { ls: 0, d: {
        "0": [0.7980, 0.0423, 0.7558], "1": [0.2860, 0.0742, 0.2117], "2": [0.7045, 0.0470, 0.6552],
        "3": [0.6980, 0.0483, 0.6515], "4": [0.7310, 0.0222, 0.7130], "5": [0.6915, 0.0568, 0.6505],
        "6": [0.7185, 0.0423, 0.6853], "7": [0.6138, 0.0192, 0.5942], "8": [0.7350, 0.0442, 0.6910],
        "9": [0.7185, 0.0333, 0.6763] } },
    // Pilot Bold's numerals (goa 10, gni 7: gwvariablebeta_vf at wght 450, wdth 120, ROUN 50; gol: letter spacing
    // 3 units of 49)
    pilotBold: { ls: 3 / 49, d: {
        "0": [0.7515, 0.0374, 0.7140], "1": [0.2477, 0.0697, 0.1780], "2": [0.6650, 0.0394, 0.6219],
        "3": [0.6575, 0.0243, 0.6185], "4": [0.6907, 0.0160, 0.6787], "5": [0.6562, 0.0393, 0.6210],
        "6": [0.6815, 0.0375, 0.6539], "7": [0.5763, 0.0126, 0.5636], "8": [0.6935, 0.0379, 0.6557],
        "9": [0.6815, 0.0276, 0.6441] } },
    // Digital Bold's digits (BoldDigitalTimeElement: google_sans_flex.ttf of RWF's assets, its default instance, no
    // letter spacing; Paint.Align.CENTER)
    boldDigital: { ls: 0, d: {
        "0": [0.7230, 0.0210, 0.7020], "1": [0.5300, -0.0130, 0.4580], "2": [0.5840, -0.0155, 0.5995],
        "3": [0.6015, -0.0200, 0.5920], "4": [0.6265, -0.0123, 0.6530], "5": [0.5885, -0.0210, 0.5930],
        "6": [0.6275, 0.0125, 0.6205], "7": [0.5390, -0.0190, 0.5600], "8": [0.6240, 0.0110, 0.6080],
        "9": [0.6275, 0.0125, 0.6205] } },
    // always-on (gni 8: wght 200, the same width and roundness and spacing)
    pilotBoldAmbient: { ls: 3 / 49, d: {
        "0": [0.7355, 0.0460, 0.6894], "1": [0.2125, 0.0862, 0.1262], "2": [0.6530, 0.0522, 0.5953],
        "3": [0.6412, 0.0338, 0.5955], "4": [0.6725, 0.0308, 0.6458], "5": [0.6438, 0.0479, 0.5971],
        "6": [0.6785, 0.0551, 0.6357], "7": [0.5537, 0.0252, 0.5285], "8": [0.6795, 0.0458, 0.6338],
        "9": [0.6785, 0.0426, 0.6233] } }
}
// the width of a digit's ink in a stock instance (em), or 0
function digitInk(metrics, d) {
    var m = metrics && metrics.d ? metrics.d[d] : null
    return m ? m[2] - m[1] : 0
}
// the digits of `text` and each one's ink middle from the middle of the string (em), as stock lays them out
function digitOffsets(text, metrics) {
    var s = String(text)
    if (s.length < 2 || !metrics)
        return s.split("").map(function (c) { return { d: c, dx: 0 } })
    var total = 0
    var i
    for (i = 0; i < s.length; i++)
        total += metrics.d[s[i]][0] + metrics.ls
    var out = []
    var pos = 0
    for (i = 0; i < s.length; i++) {
        var m = metrics.d[s[i]]
        out.push({ d: s[i], dx: pos + metrics.ls / 2 + (m[1] + m[2]) / 2 - total / 2 })
        pos += m[0] + metrics.ls
    }
    return out
}

/* Pilot (A-10; watch_face_pilot.xml, PilotWatchFaceService; RWF goa 5-7, gnz 6-17, PilotTextElement with gof, goj,
 * gog and goe, goi the boxes, glx 8, 16 and 17 the hollow hour hand, glq v and w the styles; preview_pilot.png): the
 * twelve numerals on two ellipses (the layout's set large and wide upright, the others small and turned along the dial),
 * a date window at 3, a ring of ticks in the colour (Dots or Dashes), a hollow hour hand in the colour, Analog's white
 * minute hand and the second hand in the colour's dark tone. Color: the 35, default Sage (index 24); Styles Dots
 * (default), Dashes; Layout Date (default), Numerals, Info I (bulbs left and right), Info II (four bulbs); Seconds on. */
var PILOT_LAYOUTS = ["date", "numerals", "info1", "info2"]
var PILOT_LAYOUT_NAMES = ["Date", "Numerals", "Info I", "Info II"]
var PILOT_STYLES = ["dots", "dashes"]
var PILOT_STYLE_NAMES = ["Dots", "Dashes"]
function pilot(layout) {
    var l = PILOT_LAYOUTS.indexOf(layout) >= 0 ? layout : "date"
    // gog.b: the numerals drawn large (12 is 0 there); PilotTextElement leaves out 3 in Date (the window) and 12, 3, 6, 9
    // in Info II (the bulbs); Info I draws 3 and 9 small. The small ones sit further out in the Info layouts (goj c, d)
    var large = l === "date" ? [12, 6, 9] : l === "numerals" ? [12, 3, 6, 9] : l === "info1" ? [12, 6] : []
    var skip = l === "date" ? [3] : l === "info2" ? [12, 3, 6, 9] : []
    var numerals = []
    for (var n = 1; n <= 12; n++)
        if (skip.indexOf(n) < 0)
            numerals.push({ n: n, large: large.indexOf(n) >= 0 })
    // the bulbs (the layouts' bounds x 2): Info I left 31,75 and right 119,75 units; Info II also top 75,31 and bottom
    // 75,121 units
    var bulbs = null
    if (l === "info1")
        bulbs = { left: bulbAt(62, 150), right: bulbAt(238, 150) }
    else if (l === "info2")
        bulbs = { left: bulbAt(62, 150), right: bulbAt(238, 150), top: bulbAt(150, 62), bottom: bulbAt(150, 242) }
    return {
        numerals: numerals,
        far: l === "info1" || l === "info2",
        window: l === "date" ? box(291.66, 175, 52, 35) : null,
        bulbs: bulbs
    }
}
// PilotTextElement: 1 and 2 turn along the radius, 4, 5, 7 and 8 have their tops to the middle, 10 and 11 along the
// radius again; 12, 3, 6 and 9 stay upright (degrees, clockwise)
function pilotTurn(n) {
    if (n === 1 || n === 2)
        return n * 30
    if (n === 4 || n === 5 || n === 7 || n === 8)
        return (n - 6) * 30
    if (n === 10 || n === 11)
        return n * 30 - 360
    return 0
}
var PILOT = {
    // the large numerals (goj f: 33 units of a wide Google Sans, wght 350, wdth 240 (the axis stops at 125), centred on
    // an ellipse of 63 by 62 units): the preview's digits are 47 px tall with 6 px stems, "2" 39 px wide. Roboto Regular
    // 65 px (46.8 px digits, 6 px stems), digit by digit to stock's places and widths (EosNumeral, GS_DIGITS.pilotLarge)
    large: { size: 65, rx: 126, ry: 124 },
    // the small ones (goj g: 20 units, wght 600, wdth 110, on a circle of 66 units; Info: an ellipse of 75 by 74 units):
    // 28.5 px digits with 5 px stems; Roboto Medium 40 px (28.8 px digits, GS_DIGITS.pilotSmall)
    small: { size: 40, rx: 132, ry: 132, farRx: 150, farRy: 148 },
    // the date (goi.b 145.83,87.5-171.83,105 units, StandardDateElement): a 3 px outline in the colour on the box's edge
    // (the preview: outer corners 6 px), the day in two white digits 17 px tall (12 units, wght 600, wdth 125): Roboto
    // Bold 24 px (GS_DIGITS.date)
    window: { stroke: 3, radius: 6, size: 24 },
    // the hour hand (glx 16, 17): a capsule 30 px wide from 15 px behind the middle to 115 px, a 3 px outline in the
    // colour, the inside black at 40 % (the preview)
    hour: { length: 100, width: 30, stroke: 3, inside: 0.4 },
    // Dots (tickstyle_dots, tinted with the colour, measured): a 2 px tick each minute (r 180.5-188.2), a 4 px bar with
    // round ends at the eight hours between the quarters (r 172.7-188.5), a 14 px dot at the quarters (on r 181.3)
    dots: { minute: [180.5, 188.2], minuteWidth: 2, hour: [172.7, 188.5], hourWidth: 4, dot: 14, dotRadius: 181.3 },
    // Dashes (tickstyle_dashes): the same ticks, a 4 px bar at every hour (r 168.7-188.4)
    dashes: { minute: [180.5, 188.2], minuteWidth: 2, hour: [168.7, 188.4], hourWidth: 4 }
}

/* Pacific (A-10; watch_face_pacific.xml, PacificWatchFaceService; RWF gmq 13-20, goa 0-4, gns, gnv to gny (the
 * elements each layout enables and their states), gob the boxes; pacific_indices.png and the vector drawables
 * pacific_indices_*.xml, measured; preview_pacific.png): a diver's analog face. A ring of ticks in the colour (the
 * minutes at half), the hour indices in the colour (a rounded triangle at 12, capsules at 3, 6, 9, round markers at the
 * other hours at 30 %), Analog's hands. Color: the 35, default Ocean (index 28); Layout Markers (default), Date,
 * Numerals I (12 and 6 as numerals), Numerals II (small numerals where the markers were), Info (bulbs left and right,
 * larger markers, 12 and 6 numerals); Seconds on; no Styles. */
var PACIFIC_LAYOUTS = ["markers", "date", "numerals1", "numerals2", "info"]
var PACIFIC_LAYOUT_NAMES = ["Markers", "Date", "Numerals I", "Numerals II", "Info"]
function pacific(layout) {
    var l = PACIFIC_LAYOUTS.indexOf(layout) >= 0 ? layout : "markers"
    // what each layout enables (gnv 12, gnx 12, gny 12, gnw 5, gnv 6): the triangle and the bar at 6 (rect-tb), the
    // bars at 3 and 9 (rect-lr; Date: 9 alone, rect-left), the small or the large round markers, the numerals 12 and 6
    // (text-medium), the small numerals (text-small), the date (date-digits)
    var tb = l === "markers" || l === "date" || l === "numerals2"
    var bars = []
    if (l === "markers" || l === "numerals1" || l === "numerals2")
        bars = [3, 9]
    else if (l === "date")
        bars = [9]
    if (tb)
        bars = bars.concat([6])
    return {
        triangle: tb,
        bars: bars,
        markers: l === "info" ? "large" : l === "numerals2" ? "" : "small",
        medium: l === "numerals1" || l === "info",
        small: l === "numerals2",
        window: l === "date" ? box(291.66, 175, 52, 35) : null,
        // Info: Left 24,77 and Right 126,77 units (Weather, Date and month)
        bulbs: l === "info" ? { left: bulbAt(48, 154), right: bulbAt(252, 154) } : null
    }
}
// the round markers' hours
var PACIFIC_MARKER_HOURS = [1, 2, 4, 5, 7, 8, 10, 11]
var PACIFIC = {
    // pacific_indices.png (tinted with the colour): a 3.3 px tick at the hours (r 173-191) and, at half alpha, at the
    // minutes (r 182-191)
    ticks: { hour: [173, 191], minute: [182, 191], width: 3.3, minuteAlpha: 0.5 },
    // the vector indices (193 units drawn on the 192-unit face: 1.99 px a unit), about the art's middle: the capsules
    // 12.8 units across from 49.1 to 74.1 units out (25.5 px, r 97.7-147.4); the triangle at 12, its corners rounded
    // by 3.43 units: the top edge 72.4 units above the middle, 30.1 units wide, the point 49.3 units above it
    bar: { inner: 97.7, outer: 147.4, width: 25.5 },
    triangle: { top: 144.05, tip: 98.03, half: 30.1, radius: 6.82 },
    // the round markers at 30 % (fillAlpha 0.3): small, r 14.1 px on r 133.3 (Markers, Date, Numerals I); large,
    // r 16.4 px on r 153.6 (Info)
    markers: { small: { r: 14.13, at: 133.27 }, large: { r: 16.41, at: 153.6 }, alpha: 0.3 },
    // always-on (the *_ambient drawables): the triangle and the capsules as a 1.5-unit outline (3 px) with the inside at
    // 30 %, their outer edge where the shapes' was
    outline: { stroke: 2.98, alpha: 0.3 },
    // Numerals I and Info: 12 and 6 (text-medium, 32 units of wght 450, wdth 120, centred in gob.a and gob.b: 45.6 px
    // digits, 7 px stems): Roboto Medium 63 px
    medium: { size: 63, at: { "12": [191.84, 48.0], "6": [192.38, 313.0] } },
    // Numerals II: the others (text-small, 26 units of wght 600, wdth 125, centred in gob.c to gob.j: 37 px digits,
    // 7 px stems): Roboto Bold 51 px
    small: { size: 51, at: { "1": [273.84, 61.82], "2": [324.34, 119.82], "4": [323.34, 263.82], "5": [273.84, 319.82],
                             "7": [113.84, 319.82], "8": [59.84, 263.82], "10": [70.84, 119.82], "11": [113.84, 61.82] } },
    // Date: Pilot's window (gob.k = goi.b; StandardDateElement)
    window: { stroke: 3, radius: 6, size: 24 },
    // always-on the hour hand is its outline (gly 11: 1.5 units; the fill at opacity 0, gla 17)
    hourOutline: 3
}
// the rounded triangle at 12, `inset` px inside its edge: the path's points about the face's middle (px) and its
// corners' radius. Corners A (top left), B (top right), C (the point); each corner is an arc of the radius between the
// points where it meets the edges (Shape: start at a, line to b, arc to c, line to d, arc to e, line to f, arc to a)
function pacificTriangle(inset) {
    var g = PACIFIC.triangle
    var A = [-g.half, -g.top], B = [g.half, -g.top], C = [0, -g.tip]
    // the incentre and inradius: an inset triangle is this one scaled about it
    var a = Math.hypot(C[0] - B[0], C[1] - B[1]), b = Math.hypot(A[0] - C[0], A[1] - C[1]), c = B[0] - A[0]
    var I = [(a * A[0] + b * B[0] + c * C[0]) / (a + b + c), (a * A[1] + b * B[1] + c * C[1]) / (a + b + c)]
    var rho = I[1] - A[1]
    var d = inset || 0
    var s = (rho - d) / rho
    function sc(p) { return [I[0] + (p[0] - I[0]) * s, I[1] + (p[1] - I[1]) * s] }
    A = sc(A); B = sc(B); C = sc(C)
    var r = Math.max(0.1, g.radius - d)
    function unit(p, q) { var l = Math.hypot(q[0] - p[0], q[1] - p[1]); return [(q[0] - p[0]) / l, (q[1] - p[1]) / l] }
    function along(p, u, t) { return [p[0] + u[0] * t, p[1] + u[1] * t] }
    // half the interior angles (at the point, at the top corners) and the arcs' tangent points' distances from the corners
    var hc = Math.atan2(B[0] - C[0], C[1] - B[1])
    var ht = (Math.PI / 2 - hc) / 2
    var dc = r / Math.tan(hc), dt = r / Math.tan(ht)
    var uAB = unit(A, B), uBC = unit(B, C), uCA = unit(C, A)
    return {
        r: r,
        pts: [along(A, uAB, dt), along(B, uAB, -dt), along(B, uBC, dt), along(C, uBC, -dc), along(C, uCA, dc), along(A, uCA, -dt)]
    }
}

/* Abstract (A-10; watch_face_abstract.xml, AbstractWatchFaceService; RWF gik 0-2, the hands gma c, d, g and j (glx 5,
 * 11, 12, 15, 20), fua 16-17 (the styles: glq a, l); preview_abstract.png): the time as three shapes. Analog's bar in
 * the colour for the hour, a short white capsule floating near the rim for the minute, a dot going round near the rim in
 * the colour's dark tone for the seconds; no hands' middle. Color: the long list of 51, default Charcoal (index 50);
 * Styles None (default), Numerals (tickstyle_numerals_iv, untinted); one bulb (Center, empty by default); Seconds on. */
var ABSTRACT_STYLES = ["none", "numerals"]
var ABSTRACT_STYLE_NAMES = ["None", "Numerals"]
var ABSTRACT = {
    // the slot (Center 74.5,120-117.5,163 units), no source by default (stock: no primary or secondary)
    bulb: box(149, 240, 86, 86),
    // the minute (glx 11, 20: 6.11 units across, from 59 to 81.57 units out, round ends; the preview: 12.2 px, r 118-163)
    minute: { from: 118, to: 163.14, width: 12.22 },
    // the seconds (glx 15: at 88.25 units; the preview: a 23 px dot on r 176.4)
    second: { at: 176.5, d: 23 },
    // Numerals (tickstyle_numerals_iv, measured): 1 ... 12 upright in #BDC1C6, 16.5 px digits (Roboto Medium 23 px), the
    // middles of their ink (1 first)
    numerals: { size: 23, color: "#bdc1c6",
                at: [[279.5, 40], [343.5, 104.5], [367.5, 191], [343.5, 281], [279.5, 341.5], [192.5, 369.5],
                     [105.5, 341.5], [41, 281], [17, 190.5], [48, 105], [106, 40], [193, 16.5]] }
}

/* Dial (A-10; watch_face_maniinvolo.xml, ManiInVoloWatchFaceService; RWF gmq 4: the hands gma d, m, g and c (glx 12, 8,
 * 15, 11), the slots gmf 7-10, the styles gmf 6 (glq a, m, n, o); preview_maniinvolo.png): "hands in flight". Pilot's
 * hollow hour hand (glx 8: glx 16, 17) in the colour, Abstract's white minute capsule floating near the rim (glx 11) and
 * its seconds dot going round the rim (glx 15) in the colour's light tone (gly 4, glz 7: gdo.d(), role "l"); four bulbs at
 * Classic's places; the minutes' numbers round the rim. Color: the 35, default Pear (index 18); Styles None, Numerals I
 * (default; 00, 05 ... 55: tickstyle_wrap_i), Numerals II (00, 10 ... 50: tickstyle_wrap_ii), Numerals III (1 ... 12:
 * tickstyle_numerals_iv, Abstract's), drawn untinted; Seconds on. */
var DIAL_STYLES = ["none", "numerals1", "numerals2", "numerals3"]
var DIAL_STYLE_NAMES = ["None", "Numerals I", "Numerals II", "Numerals III"]
var DIAL = {
    // the slots (Left 29.84,73.85 Top 74.5,30.18 Right 119.16,73.85 Bottom 74.5,119.5 units, 43 across): Weather, Health,
    // Date and month, Steps
    left: bulbAt(59.68, 147.7), top: bulbAt(149, 60.36), right: bulbAt(238.32, 147.7), bottom: bulbAt(149, 239),
    // tickstyle_wrap_i and _ii (measured): the minutes' numbers in #BDC1C6, 17 px digits with 3.5 px stems (Roboto Medium
    // 23 px, as tickstyle_numerals_iv's), each one's ink middle on r 179 at its minute, turned along the rim (dialTurn)
    wrap: { size: 23, radius: 179, color: "#bdc1c6", step1: 5, step2: 10 }
}
// the turn of a rim numeral at `deg` (clockwise from 12) as tickstyle_wrap_i draws them: from 10 to 2 o'clock (and at 3
// and 9) its top out, from 4 to 8 o'clock its top to the middle
function dialTurn(deg) {
    var a = ((deg % 360) + 360) % 360
    if (a <= 90)
        return a
    if (a < 270)
        return a - 180
    return a - 360
}

/* Shapes (A-10; watch_face_shapes.xml, ShapesWatchFaceService; RWF gpk 5: the hands gma j, a and e (glx 5, 4, 13), the
 * marks gph 7 (the Lottie "googleshapes", coloured per hour by gpj 7, the layouts by gca.bb), the slot gpt 0, the colours
 * gpo/gpp; preview_shapes.png): twelve coloured shapes at the hours, Analog's hour bar, a white minute hand, a thin second
 * hand, one bulb low in the middle. Color: its own seven colourways (Default, then Pomelo, Limoncello, Jade, Ocean, Almond,
 * Flamingo), default Default; Layout Hours (default; every shape), Cardinal (12, 3, 6 and 9: gca.bb(2) hides the
 * others); no Styles, no Seconds option. */
var SHAPES_LAYOUTS = ["hours", "cardinal"]
var SHAPES_LAYOUT_NAMES = ["Hours", "Cardinal"]
// the colourways (gpo a-g, ShapesColorwayConfig): [id, name, hour (= the primary), minute, second, [01 ... 12]]
var SHAPES_COLORWAYS = [
    ["shapes-default", "Default", "#ea4335", "#ffffff", "#fad2cf",
     ["#1e8e3e", "#fdd663", "#d93025", "#8ab4f8", "#9334e6", "#ffffff", "#81c995", "#f9ab00", "#f28b82", "#1a73e8",
      "#c58af9", "#c4c4c4"]],
    ["pomelo", "Pomelo", "#ffa49f", "#ffffff", "#d6524e",
     ["#ffd3d1", "#ffd4b6", "#ffa79a", "#ffcaed", "#ffa9a7", "#ffa49f", "#fff1f1", "#fdb78f", "#ffcbc9", "#ffa79a",
      "#ff7b78", "#ffa49f"]],
    ["limoncello", "Limoncello", "#fcffb6", "#ffffff", "#d7db55",
     ["#f2f593", "#cbbb75", "#fffa7a", "#f2f593", "#dcf085", "#fcffb6", "#fdffc5", "#dfd3a0", "#fffcb7", "#c8cc42",
      "#f1ffb4", "#fcffb6"]],
    ["jade", "Jade", "#beecdb", "#ffffff", "#859a8f",
     ["#accfc2", "#abffdf", "#e5fffa", "#b0f1d9", "#b0f1d9", "#beecdb", "#759a8c", "#abffdf", "#cce4df", "#859a8f",
      "#cce4df", "#beecdb"]],
    ["ocean", "Ocean", "#a2c2f7", "#ffffff", "#2e5fb0",
     ["#8ef1ff", "#6ea2fa", "#aedfff", "#b6daf1", "#00bcd6", "#a2c2f7", "#c4f8ff", "#0f53c6", "#dff2ff", "#8cc5ea",
      "#b0e4ec", "#a2c2f7"]],
    ["almond", "Almond", "#fcf7eb", "#ffffff", "#cac5bc",
     ["#c4b575", "#dbbe9b", "#ffe9b9", "#ffbe5e", "#ffe5b2", "#fcf7eb", "#dfd3a0", "#d8a161", "#fcf7eb", "#ffe2a8",
      "#ffd786", "#fcf7eb"]],
    ["flamingo", "Flamingo", "#fabbff", "#ffffff", "#dd56e9",
     ["#d593fe", "#e2d4ff", "#b952ea", "#a0a7ff", "#d0baff", "#fabbff", "#e5b9ff", "#947acc", "#e5b9ff", "#7a52ea",
      "#d6c3ff", "#fabbff"]]
]
var SHAPES_COLORS = SHAPES_COLORWAYS.map(function (c) { return c[0] })
// the one colourway not in the 35 (its name and primary for the picker and the kit's accent); its other roles as
// ShapesWatchFaceService.u() makes the colourway a gdo: c the minute colour, d the second's, e the hour's
var SHAPES_OWN = [["shapes-default", "Default", "#ea4335"]]
COLOR_ROLES["shapes-default"] = ["#ffffff", "#fad2cf", "#ea4335"]
function shapesColorway(id) {
    for (var i = 0; i < SHAPES_COLORWAYS.length; i++)
        if (SHAPES_COLORWAYS[i][0] === id)
            return SHAPES_COLORWAYS[i]
    return SHAPES_COLORWAYS[0]
}
// the colour of a part ("hour", "minute", "second", or 1 ... 12: the shape at that hour) of a colourway
function shapesColor(id, part) {
    var c = shapesColorway(id)
    if (part === "hour")
        return c[2]
    if (part === "minute")
        return c[3]
    if (part === "second")
        return c[4]
    return c[5][part - 1]
}
/* The marks: lottiedata_googleshapes.json at rest (every shape's own animation and the minute's pop over; frame 2000),
 * each layer's transforms applied and drawn on the 384 px face (576 px of the composition = 384 px), measured, not
 * copied. Kinds: a dot (a circle), a capsule (a line with round ends), a square (rounded corners: the Lottie's Round
 * Corners of 2 units), a path (the shape's own outline, an SVG path in px). At 6 stock draws a mark of its maker (a ring
 * with a gap and a bar); ours is the ring alone, a plain shape. */
var SHAPES = {
    marks: [
        { n: 1, kind: "capsule", from: [280.98, 38.44], to: [272.64, 52.50], width: 11.72 },
        { n: 2, kind: "dot", c: [344.10, 103.90], r: 7.92 },
        { n: 3, kind: "square", c: [365.61, 192], side: 19.69, radius: 4.38, turn: 0 },
        { n: 4, kind: "path", c: [339.34, 277.43],
          d: "M 330.88 285.55 C 328.40 285.55 326.85 282.87 328.09 280.73 L 336.54 266.03 C 337.78 263.88 340.88 263.88 342.12 266.03 L 350.59 280.71 C 351.83 282.86 350.28 285.54 347.81 285.54 Z" },
        { n: 5, kind: "path", c: [277.03, 342.00],
          d: "M 276.09 352.98 L 267.99 348.31 C 266.65 347.55 265.97 346.00 266.29 344.51 L 268.24 335.36 C 268.55 333.85 269.80 332.73 271.33 332.57 L 280.64 331.59 C 282.17 331.43 283.63 332.27 284.25 333.67 L 288.06 342.22 C 288.68 343.62 288.33 345.26 287.19 346.29 L 280.23 352.55 C 279.09 353.57 277.43 353.75 276.09 352.98 Z" },
        { n: 6, kind: "ring", c: [191.63, 359.09], r: 8.69, width: 4.29 },
        { n: 7, kind: "capsule", from: [102.98, 345.99], to: [111.32, 331.93], width: 11.72 },
        { n: 8, kind: "dot", c: [39.93, 280.07], r: 7.64 },
        { n: 9, kind: "square", c: [20.39, 192], side: 19.43, radius: 4.32, turn: 45 },
        { n: 10, kind: "path", c: [43.64, 105.36],
          d: "M 55.13 102.53 C 57.30 103.78 57.30 106.90 55.14 108.15 L 40.33 116.73 C 38.17 117.99 35.46 116.42 35.46 113.92 L 35.46 96.81 C 35.46 94.31 38.16 92.75 40.33 94.00 Z" },
        { n: 11, kind: "path", c: [105.60, 41.75],
          d: "M 95.75 36.31 L 103.48 30.69 C 104.74 29.76 106.46 29.76 107.73 30.69 L 115.45 36.31 C 116.73 37.22 117.26 38.85 116.77 40.35 L 113.82 49.44 C 113.33 50.94 111.94 51.95 110.38 51.95 L 100.82 51.95 C 99.26 51.95 97.87 50.94 97.38 49.44 L 94.43 40.35 C 93.95 38.87 94.47 37.23 95.75 36.31 Z" },
        { n: 12, kind: "dot", c: [192.04, 19.17], r: 10.69 }
    ],
    // the slot (Center 73.82,119.85-116.82,162.85 units): Health
    bulb: box(147.64, 239.7, 86, 86),
    // the hands: the hour Analog's bar (glx 5, Kit.ANALOG.hands); the minute glx 4 (gly 7: 3.5 units wide with round ends,
    // from 2 units behind the middle to 87 units); the seconds glx 13 (gly 3: a 1-unit line with round ends from 0.5 unit
    // behind to 88 units; gly 8: a dot of 2 units' radius at the middle)
    minute: { from: -4, to: 174, width: 7 },
    second: { from: -1, to: 176, width: 2, dot: 8 }
}
// the hours a layout shows (gca.bb: Cardinal hides 1, 2, 4, 5, 7, 8, 10, 11)
function shapesHours(layout) {
    return layout === "cardinal" ? [3, 6, 9, 12] : [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12]
}

/* Digital Bold (A-10; watch_face_bolddigital.xml, BoldDigitalWatchFaceService, BoldDigitalTimeElement; RWF gkz 7-9 (the
 * time element, its states gla 3, 5, 7 and the slots gky 5, 13, 14), glj (the bounds; the layouts gla 4, 6), glh (each
 * layout's sizes), glc (the colourways), gky 7-12; preview_bolddigital.png): the time as four very heavy digits, the hours
 * over the minutes, each in its own tone, overlapping, each drawn with an outline that cuts into the ones drawn before.
 * Color: its own six colourways (bolddigital_colorway, glc a-f: Pomelo, Melon, Lime, Spearmint, Aqua, Bubble Gum),
 * default Pomelo; Layout Just Time (default), Radial (smaller digits on a tinted circle at the left, three bulbs at the
 * right: Weather, Date and month, Heart rate at Radial's places). */
var BOLD_DIGITAL_LAYOUTS = ["justtime", "radial"]
var BOLD_DIGITAL_LAYOUT_NAMES = ["Just Time", "Radial"]
// glc a-f: [id, name, b, c, d, e] (gdm: the primary b, the text c, the dark d, the light e)
var BOLD_DIGITAL_COLORWAYS = [
    ["bold-pomelo", "Pomelo", "#ffcbc9", "#f99586", "#ffcaed", "#fdb78f"],
    ["bold-melon", "Melon", "#ffeece", "#ffb94f", "#ffd786", "#fdb78f"],
    ["bold-lime", "Lime", "#f1ffb7", "#b0b692", "#d8ec81", "#d0d9aa"],
    ["bold-spearmint", "Spearmint", "#b5d093", "#d3ff9b", "#699d87", "#adf7b9"],
    ["bold-aqua", "Aqua", "#99f3ff", "#a2c2f7", "#9dffe8", "#aeb4ff"],
    ["bold-bubble-gum", "Bubble Gum", "#c2f8ff", "#ffd3ab", "#ffb999", "#ffe7ab"]
]
BOLD_DIGITAL_COLORWAYS.forEach(function (a) { COLOR_ROLES[a[0]] = [a[3], a[4], a[5]] })
var BOLD_DIGITAL_COLORS = BOLD_DIGITAL_COLORWAYS.map(function (a) { return a[0] })
// the colour the theme is seeded with (gca.ad with BoldDigitalWatchFaceService.x(): color-a, the first tone; Bubble
// Gum's color-b, gdo.e: its second)
function boldDigitalSeed(id) {
    return id === "bold-bubble-gum" ? colorRole(id, "c", "bold-pomelo") : colorRole(id, "b", "bold-pomelo")
}
// the four digits' tones (BoldDigitalTimeElement.setColorway: j(), g(), e(), k() = b, c, e, d)
function boldDigitalTones(id) {
    return [colorRole(id, "b", "bold-pomelo"), colorRole(id, "c", "bold-pomelo"), colorRole(id, "e", "bold-pomelo"),
            colorRole(id, "d", "bold-pomelo")]
}
var BOLD_DIGITAL = {
    // glh JUST_TIME: 86 units, no circle, strokes 2 (always-on) and 8 units; the bounds glj.a 18.5,18.5-173.5,173.5 units
    justtime: { cx: 192, cy: 192, size: 172, circle: 0, stroke: 16, ambientStroke: 4 },
    // glh RADIAL: 64 units, the circle (the bounds' width / 2), strokes 1.5 and 6 units; the bounds glj.b 5,38-121,154
    radial: { cx: 126, cy: 192, size: 128, circle: 116, stroke: 12, ambientStroke: 3 },
    // the baselines of the two rows below the middle (em), the space between a pair (em), the circle's tint of the first
    // tone (getBackgroundVisibleColor)
    rows: [0.06625, 0.68375], gap: -0.12, circleDim: 0.2,
    // the slots (Radial: Top 110,20 Center 132.5,74.5 Bottom 110,129 units, 43 across)
    top: bulbAt(220, 40), center: bulbAt(265, 149), bottom: bulbAt(220, 258),
    // ours: Outfit Black (the heavy geometric digits the image has: stock's font is Google's), at stock's size: its digits
    // are as tall (0.736 em; stock 0.739)
    family: "Outfit"
}
// the four digits: "hhmm" in 12 h (with the leading zero), "HHmm" in 24 h (BoldDigitalTimeElement i, j)
function boldDigitalText(h24, m, use12) {
    var h = use12 ? (h24 % 12 === 0 ? 12 : h24 % 12) : h24
    return pad2(h) + pad2(m)
}
// where stock draws digit i (0 ... 3) of `text` for a layout's geometry: its ink's middle (x) and its baseline (y)
function boldDigitalPlace(text, i, geo) {
    var g = GS_DIGITS.boldDigital.d
    var s = geo.size
    var d = String(text)[i], p = String(text)[i % 2 === 0 ? i + 1 : i - 1]
    var off = (g[d][0] + g[p][0]) * s / 4 + BOLD_DIGITAL.gap * s / 2
    var adv = geo.cx + (i % 2 === 0 ? -off : off)
    return { x: adv + ((g[d][1] + g[d][2]) / 2 - g[d][0] / 2) * s, y: geo.cy + BOLD_DIGITAL.rows[i < 2 ? 0 : 1] * s,
             w: (g[d][2] - g[d][1]) * s }
}

/* Rotation (A-10; watch_face_rotation.xml, RotationWatchFaceService; RWF goa 15-18 (the elements, the slots, the styles,
 * the colourways), gpf (the hands: 2 the hour, 3 the minute, 4 the seconds; 18 and 1 the texts on them; 0 the indices
 * bitmap, 7 the indices Lottie; 5, 10, 15 the layouts), gpc, gon 18-20, gpe, gpg, gox (their states), gpb/goz/gpa (the
 * colourways), HandTextAnimationElement (the texts), gca.bf; preview_rotation.png): wide hands with the date on the hour
 * hand and the weekday on the minute hand, a thin second hand, twelve faint indices and, where the second hand is, a disc
 * with the hour's numeral. Color: its own six colourways (Burnt Sage, Skyrise, Umber, Rain Forest, Neon Sage, Ember) then
 * the 35 (41, default Skyrise); Layout Max (four bulbs), Indices (default), Minimal (no indices). */
var ROTATION_LAYOUTS = ["max", "indices", "minimal"]
var ROTATION_LAYOUT_NAMES = ["Max", "Indices", "Minimal"]
// gpb a-f (goz c, d, e, f, g): [id, name, c, d, e, f, g]
var ROTATION_OWN = [
    ["burnt-sage", "Burnt Sage", "#6a7a74", "#ff8888", "#c8ffde", "#e2ff74", "#6a7a74"],
    ["skyrise", "Skyrise", "#d4ddff", "#90b6ff", "#323aff", "#fd7272", "#323aff"],
    ["umber", "Umber", "#5a554a", "#fff2d9", "#d0be9c", "#eeff86", "#d0be9c"],
    ["rain-forest", "Rain Forest", "#c0e0e2", "#67d6e5", "#77ffb6", "#ff6752", "#c0e0e2"],
    ["neon-sage", "Neon Sage", "#fff6a1", "#52ffcb", "#8ae9ec", "#ff5ad1", "#52ffcb"],
    ["ember", "Ember", "#ffbaaf", "#eb6552", "#fffa86", "#ff4651", "#eb6552"]
]
var ROTATION_COLORS = ROTATION_OWN.map(function (a) { return a[0] }).concat(accentIds())
// gca.be: a dark colour (its channels sum to less than 1.5)
function isDark(color) {
    var m = /^#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})$/.exec(String(color))
    return m ? (parseInt(m[1], 16) + parseInt(m[2], 16) + parseInt(m[3], 16)) / 255 < 1.5 : false
}
/* The colours of a Rotation colourway (gpa: an own colourway's goz c, d, e, f, g, or a colour of the 35 with its dark and
 * light tones): the hour hand f() (own c; the 35: the colour at 30 %), the minute hand h() (own e; the 35: the light tone),
 * the second hand k() (own f; the 35: the dark tone), the indices g() at 30 % (own d; the 35: the colour; gca.bf), the disc
 * d() (own e; the 35: the colour). The texts (gpg 4, 10): black on a light hand, white on a dark one; always-on (gox 2,
 * gpg 8) a hand is black with a 2 px outline, its text in the outline's colour: the hand's own colour, or the other
 * hand's when its own is dark. */
function rotationColors(id) {
    var own = null
    for (var i = 0; i < ROTATION_OWN.length; i++)
        if (ROTATION_OWN[i][0] === id)
            own = ROTATION_OWN[i]
    var c = own ? { hour: own[2], minute: own[4], second: own[5], ticks: own[3], disc: own[4] }
                : { hour: dim(accentColor(id, "skyrise"), 0.3), minute: colorRole(id, "e", "skyrise"),
                    second: colorRole(id, "d", "skyrise"), ticks: accentColor(id, "skyrise"), disc: accentColor(id, "skyrise") }
    c.hourText = isDark(c.hour) ? "#ffffff" : "#000000"
    c.minuteText = isDark(c.minute) ? "#ffffff" : "#000000"
    c.hourOutline = isDark(c.hour) ? c.minute : c.hour
    c.minuteOutline = isDark(c.minute) ? c.hour : c.minute
    c.ticksShown = dim(c.ticks, ROTATION.ticks.alpha)
    // the theme's seed (gca.ad with RotationWatchFaceService.v(): color-b, gdo.e: own d; the 35: the text colour c)
    c.seed = own ? own[3] : colorRole(id, "c", "skyrise")
    return c
}
ROTATION_OWN.forEach(function (a) { COLOR_ROLES[a[0]] = [a[2], a[5], a[4]] })
var ROTATION = {
    // the slots (Max: Left 36,74 Top 74,36 Right 112,74 Bottom 74,112 units, 44 across): Heart rate, Weather, Steps, Health
    left: box(72, 148, 88, 88), top: box(148, 72, 88, 88), right: box(224, 148, 88, 88), bottom: box(148, 224, 88, 88),
    // the hour (gpf 14: 19 units wide, from 10 units behind the middle, 75 long, round ends); always-on black (gpf 16) in a
    // 1-unit outline 20 units wide and 76 long (gpf 17)
    hour: { from: -20, to: 130, width: 38, outlineTo: 132, outlineWidth: 40, stroke: 2 },
    // the minute (gpc 18: 11 units wide, from 6 behind, 93 long); always-on black in an outline 12 wide and 94 long
    minute: { from: -12, to: 174, width: 22, outlineTo: 176, outlineWidth: 24, stroke: 2 },
    // the seconds (gon: a 2-unit line with round ends from 4 units behind to 83, a tail 8 units wide from 22 behind, a disc
    // of 8 units' radius at the middle; gpc 1: a black circle of 3 units' radius with a 1-unit outline)
    second: { from: -8, to: 166, width: 4, tail: 44, tailWidth: 16, disc: 16, hole: 7 },
    // the texts (HandTextAnimationElement: 16 units of a wide, very bold face drawn into a bitmap twice the hand's size,
    // so 8 units on the hand; centred across it; the end towards the tip where the preview has it): "MMMd" on the hour,
    // "EEEE" on the minute, upper case. Each reads outwards in its window (the minute from :05 to :35, the hour from 1 to
    // 7 o'clock: rotation 270) and inwards otherwise, so it is never upside down
    // (Roboto Black 1.2 times wider with 1 px between the letters: THURSDAY 103 px long as the preview's)
    text: { size: 16, stretch: 1.2, spacing: 1, hourEnd: 120, minuteEnd: 155.6, hourWindow: [1, 7], minuteWindow: [5, 35] },
    // the indices (indices.png and the Lottie's rectangles: 12, r 140.5-191.5, 7 px, round ends) at 30 %
    ticks: { from: 140.5, to: 191.5, width: 7, alpha: 0.3 },
    // the disc of the Lottie at the hour the second hand points at (preview: 60.8 px on r 158.8, a black italic numeral
    // 38 px tall: Roboto Black Italic 54 px)
    disc: { r: 30.4, at: 158.8, numeral: 54 }
}
// the hour hand's text (stock's best "MMMd" pattern, upper case): the month's short name and the day, in the order of the
// locale's short date
function rotationDateText(date, locale) {
    var f = String(locale.dateFormat(1))
    var mon = locale.monthName(date.getMonth(), 1)
    var dayFirst = f.indexOf("d") >= 0 && f.indexOf("d") < f.indexOf("M")
    return (dayFirst ? date.getDate() + " " + mon : mon + " " + date.getDate()).toUpperCase()
}
// the hours whose index the second hand is at (the disc's), 0 ... 11 (0 is 12)
function rotationDiscHour(second) { return Math.round(second / 5) % 12 }
// whether a hand's text reads outwards (towards the tip) at a time: the minute's from :05 to :35, the hour's from 1 to 7
function rotationOutward(hand, h24, m) {
    if (hand === "minute")
        return m >= ROTATION.text.minuteWindow[0] && m < ROTATION.text.minuteWindow[1]
    var h = h24 % 12
    return h >= ROTATION.text.hourWindow[0] && h < ROTATION.text.hourWindow[1]
}

// the face a Loader fails on (watchface-catalogue-27, SysUI Simple: iqp.java:75-97,131-155)
var SIMPLE = { size: 100, digitOffset: 13.1, colonDot: 4, colonOffset: 16.7, ambientText: "#808080" }

// ---- slots: the launcher's ComplicationView shapes ------------------------------------
// the sources the faces default to: Day and date is "date", Next event is "nextevent", ...
var SLOT_DEFAULTS = {
    modular: { top: "date", left: "steps", center: "health", right: "heartrate", bottom: "nextevent" },
    list: { top: "date", one: "nextevent", two: "steps", three: "weather", four: "heartrate" },
    stacked: { top: "date", left: "heartrate", right: "weather" },
    classic: { left: "weather", top: "health", right: "datemonth", bottom: "steps" },
    large: { bulb: "heartrate", top: "date" },
    bold: { bottom: "weather", left: "weather", right: "datemonth", topright: "date", bottomright: "weather", bottomleft: "steps", topleft: "heartrate" },
    ring: { ring: "steps" },
    words: { top: "empty" },
    photo: { line: "weather" },
    // Analog Arcs (stock-faces-extract.md, analog_arc): Day and date is "date", Sunrise and sunset "sun"
    arcs: { left: "heartrate", top: "health", right: "date", bottom: "steps", line: "date",
            northwest: "sun", northeast: "uv", southwest: "calories", southeast: "weather", upper: "weather", lower: "uv" },
    // Adventure (stock-faces-extract.md, adventure): the bulbs Health, Weather, Heart rate, Steps; the arcs Sunrise and
    // sunset, UV, Calories, Moon phase
    adventure: { northwest: "health", northeast: "weather", southwest: "heartrate", southeast: "steps",
                 arcNorthwest: "sun", arcNortheast: "uv", arcSouthwest: "calories", arcSoutheast: "moon" }
}
