/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 *
 * The face catalogue against stock (AUDIT-72 area A, round R5):
 *  - A-19: the 51 colours of all_colorway.xml (the 35 and the 16 two-tone ones of RWF glo.java:191-206),
 *    the colourway roles (gdo.java), Large Scale on Spring with its bulb in the second tone
 *    (preview_accessible.png), Concentric's text colours equal to the roles;
 *  - A-14: the complication chooser lists only the sources whose stock data types the slot takes
 *    (faceeditor.js SOURCE_TYPES, slotTypes, accepts; EditorProviderList.openFor with the slot);
 *  - A-11: the picker names the eos faces with the stock faces' names (RWF strings.xml);
 *  - A-07: the Big Time face (two tones, 122 px digits on the stock preview's ink centres, the same look
 *    always-on, the hub's time items), screenshots into /tmp/r5f-shots;
 *  - A-08: the Analog Arcs face (the layouts' slots, the indices of both styles, the numerals, the hands,
 *    the carousel's name), screenshots;
 *  - A-08 (R6): the Adventure face (the 42 colours and their roles, the five layouts' parts and slots, the
 *    time, the texts, the always-on look on the hub's items, 12/24 h), screenshots;
 *  - A-10 (R6): the Analog face (the hands as the preview, the five styles, the slot, always-on), and the Radial
 *    face (the dial, its hands, the styles, the three bulbs, the outline always-on), and the Pilot Bold face (the
 *    numerals per layout, the date window, the dashes, the slots, always-on), screenshots;
 *  - A-10 (R7): the Pilot face (the numerals of each layout at stock's places, digit by digit with stock's widths,
 *    turned; the date window and its two digits; Dots and Dashes; the hollow hour hand; the slots; always-on),
 *    screenshots;
 *  - A-10 (R7): the Pacific face (the ring of ticks, the triangle, capsules and round markers of each layout, the
 *    numerals in stock's boxes, the window, the slots, the outlines always-on), screenshots;
 *  - A-10 (R7): the Abstract face (the hour bar, the floating minute capsule, the seconds dot, the numerals style, the
 *    empty bulb, always-on), screenshots;
 *  - A-10 (R9): Analog's and Pilot Bold's always-on hour hand as stock's outline; Pilot Bold's numerals and its date
 *    digit by digit to stock's places and widths, the date in two digits, screenshots;
 *  - A-10 (R11): the Dial face (the hollow hour hand, the floating minute capsule, the seconds dot in the light tone,
 *    the four bulbs, the minute numerals turned along the rim, always-on); Abstract's seconds dot in the light tone
 *    (gdo.d(), as Dial's); every new face loads without a QML warning; screenshots;
 *  - A-10 (R11): the Shapes face (its seven colourways, the twelve marks at the Lottie's rest places in their colours,
 *    Cardinal's four, the ring at 6, the hands, the bulb, always-on), screenshots;
 *  - A-10 (R11): the Digital Bold face (its six colourways and four tones, "hhmm" with the leading zero, each digit
 *    where stock's font puts it, the outlines, Radial's circle and bulbs, the outlined always-on digits), screenshots;
 *  - A-10 (R11): the Rotation face (its 41 colours and their hand, text and index colours, the hands, the date and the
 *    weekday on them and which way they read, the indices per layout, the disc at the second hand, Max's bulbs,
 *    always-on), screenshots.
 *  - R12: every face of the eos kit (018-040) draws its own background as stock's (no wallpaper behind it: the home
 *    screen hides it, EosFace.eosOwnBackground) without a full-screen black layer of its own (the screen's black is
 *    its black); the picker's FP.ownBackground names the same faces.
 * qmltestrunner under qemu-aarch64 with the image rootfs (offscreen, software Qt Quick), run in place
 * (the faces of ../../src).
 */

import QtQuick
import QtTest
import "../../src/eoskit/facekit.js" as Kit
import "../../src/eoskit/concentric.js" as C
import "../../src/qml/complications/faceeditor.js" as FE
import "../../src/qml/complications"
import "../../src/qml/misc/facepicker.js" as FP

Item {
    id: top
    width: 384
    height: 384

    // what the launcher gives a face (FaceLayer's context)
    property var wallClock: ({ time: new Date(2026, 10, 24, 10, 9, 30) })
    property var use12H: ({ value: true })
    property bool displayAmbient: false
    // what the editor's rows read (the launcher's locale manager)
    property var localeManager: ({ changesObserver: "" })

    Rectangle { anchors.fill: parent; color: "black" }
    Loader { id: ld; anchors.fill: parent }
    readonly property string shots: "/tmp/r5f-shots/"
    // the digits' ink (A-07)
    FontMetrics { id: bigProbe }
    // the editor's chooser sheet (A-14), with a stand-in for the home screen's sources
    EditorProviderList { id: chooserSheet; sources: fakeSources }

    TestCase {
        id: tc
        name: "FaceCatalogue"
        when: windowShown

        function findAll(item, name, out) {
            out = out || []
            if (!item)
                return out
            if (item.objectName === name)
                out.push(item)
            var d = item.children
            if (d)
                for (var i = 0; i < d.length; i++)
                    findAll(d[i], name, out)
            return out
        }
        function slotOf(f, id) {
            return findAll(f, "eosComplication").filter(function (s) { return s.slotId === id })[0]
        }
        function load(file, style) {
            ld.source = ""
            ld.source = Qt.resolvedUrl("../../src/watchfaces/" + file + ".qml")
            tryCompare(ld, "status", Loader.Ready, 20000)
            if (style)
                ld.item.eosStyle = style
            return ld.item
        }

        // ---- A-19: the long colour list ----
        function test_a19_all_colorway() {
            compare(Kit.ALL_COLORS.length, 51)
            compare(Kit.ALL_COLORS.slice(0, 35), Kit.accentIds())
            // all_colorway.xml: pop01 ... pop16 after the 35; the stock defaults by index
            compare(Kit.ALL_COLORS.slice(35), ["milkshake", "verbena", "salmon", "amber", "cantaloupe", "mustard",
                                               "key-lime", "spring", "avocado", "polar", "arctic", "winter",
                                               "macaron", "sunset", "seafoam", "charcoal"])
            compare(Kit.ALL_COLORS[42], "spring")          // Large Scale, index 42
            compare(Kit.ALL_COLORS[50], "charcoal")        // Abstract, index 50
            compare(Kit.ALL_COLORS[5], "pomelo")           // Big Time, index 5
            compare(Kit.ALL_COLORS[28], "ocean")           // Analog, index 28
            var o = Kit.colorOption("spring", Kit.ALL_COLORS)
            compare(o.values.length, 51)
            compare(o.labels[42], "Spring")
            compare(o.labels[41], "Key Lime")
            compare(o.labels[34], "Bubble Gum")
            compare(Kit.optionValue([o], {}, "color"), "spring")
            compare(Kit.optionValue([o], { color: "charcoal" }, "color"), "charcoal")
            compare(Kit.optionValue([o], { color: "nope" }, "color"), "spring")
            // the 35-colour list is unchanged; a two-tone id is not in it
            var four = Kit.colorOption("cloud")
            compare(four.values.length, 35)
            compare(Kit.optionValue([four], { color: "spring" }, "color"), "cloud")
        }
        function test_a19_roles() {
            // glo.java pop08 Spring: d(id, #C7FF81, #80FDD5): b the first, c (and d, the dark fallback) the second,
            // e (light) falls back to b
            compare(Kit.accentColor("spring"), "#c7ff81")
            compare(Kit.colorRole("spring", "b"), "#c7ff81")
            compare(Kit.colorRole("spring", "c"), "#80fdd5")
            compare(Kit.colorRole("spring", "d"), "#80fdd5")
            compare(Kit.colorRole("spring", "e"), "#c7ff81")
            compare(Kit.colorRole("charcoal", "c"), "#a0a3ab")
            compare(Kit.accentColor("charcoal"), "#616161")
            compare(Kit.colorRole("sunset", "c"), "#ffcaed")
            // the 35 keep their ramps (glo.java A06 Pomelo: b #FFA49F, c #F8908B, d #D6524E, e #FFCBC9)
            compare(Kit.colorRole("pomelo", "b"), "#ffa49f")
            compare(Kit.colorRole("pomelo", "c"), "#f8908b")
            compare(Kit.colorRole("pomelo", "d"), "#d6524e")
            compare(Kit.colorRole("pomelo", "e"), "#ffcbc9")
            compare(Kit.colorRole("nope", "c", "cloud"), "#ffffff")
            compare(Kit.accentColor("nope", "cloud"), "#e4e4e4")
            // every one of the 51 has all four roles as #rrggbb
            for (var i = 0; i < Kit.ALL_COLORS.length; i++)
                for (var r = 0; r < 4; r++)
                    verify(/^#[0-9a-f]{6}$/.test(Kit.colorRole(Kit.ALL_COLORS[i], "bcde"[r])),
                           Kit.ALL_COLORS[i] + " " + "bcde"[r])
            // Concentric's dial colours are the roles' text colours (A13 Jade, A37 Lemongrass included)
            var ids = Kit.accentIds()
            for (i = 0; i < ids.length; i++)
                compare(C.textColor(ids[i]), Kit.colorRole(ids[i], "c"), ids[i])
            compare(C.textColor("jade"), "#b0f1d9")
            compare(C.textColor("lemongrass"), "#e8febb")
        }
        function test_a19_large_scale() {
            var f = load("022-large")
            compare(f.opt("color"), "spring")
            compare(f.eosOptions[0].values.length, 51)
            compare(String(f.accent), "#c7ff81")
            compare(String(f.accent2), "#80fdd5")
            // the time in the first tone, the bulb in the second (preview_accessible.png)
            compare(String(findAll(f, "eosTime")[0].color), "#c7ff81")
            compare(String(findAll(f, "eosTime")[0].hourItem.interactiveItem.color), "#c7ff81")
            compare(String(slotOf(f, "bulb").tint), "#80fdd5")
            // a colour of the 35: the bulb in its text shade
            f.eosStyle = { color: "pomelo" }
            compare(String(f.accent), "#ffa49f")
            compare(String(slotOf(f, "bulb").tint), "#f8908b")
            // an older favourite's Spearmint stays
            f.eosStyle = { color: "spearmint" }
            compare(f.opt("color"), "spearmint")
            ld.source = ""
        }

        // ---- A-14: the chooser lists only the sources a slot can show ----
        // the source ids of ComplicationSources.qml (its `all` and `parameterised` lists), read from the file
        function sourceIds() {
            var x = new XMLHttpRequest()
            x.open("GET", Qt.resolvedUrl("../../src/qml/complications/ComplicationSources.qml"), false)
            x.send()
            var t = x.responseText
            function list(name) {
                var m = new RegExp("readonly property var " + name + ": \\[([^\\]]*)\\]").exec(t)
                return m[1].match(/"[a-z]+"/g).map(function (s) { return s.slice(1, -1) })
            }
            return { all: list("all"), parameterised: list("parameterised") }
        }
        function chosen(types) {
            var ids = sourceIds()
            return FE.chooserOrder(ids.all.concat(ids.parameterised), function (id) { return id }, types)
        }
        function test_a14_every_source_has_types() {
            var ids = sourceIds()
            verify(ids.all.length > 20)
            // A-16 added the favourite contact (a contact of the module's list)
            compare(ids.parameterised, ["worldclock", "countdown", "app", "contact"])
            var every = ids.all.concat(ids.parameterised)
            for (var i = 0; i < every.length; i++)
                if (every[i] !== "empty")
                    verify(FE.SOURCE_TYPES.hasOwnProperty(every[i]), every[i])
            // every shape the faces use has its types
            var shapes = ["bulb", "circle", "text", "long", "arc", "ring"]
            for (i = 0; i < shapes.length; i++)
                verify(FE.slotTypes(shapes[i]) !== null, shapes[i])
            compare(FE.slotTypes("nope"), null)
            compare(FE.slotTypes("text", ["SHORT_TEXT"]), ["SHORT_TEXT"])
        }
        function test_a14_slot_kinds() {
            var all = chosen(null)
            // a bulb takes every source of ours (each has a bulb type: short text, a value, an icon or an image)
            compare(chosen(FE.slotTypes("bulb")), all)
            compare(chosen(FE.slotTypes("circle")), all)
            // Utility's long slot: LONG_TEXT only
            compare(chosen(FE.slotTypes("long")).slice().sort(),
                    ["app", "assistant", "battery", "countdown", "empty", "media", "moon", "nextevent",
                     "phonebattery", "weather"])
            // Track's ring: RANGED_VALUE only
            compare(chosen(FE.slotTypes("ring")).slice().sort(),
                    ["aqi", "azm", "battery", "calories", "distance", "empty", "floors", "heartrate", "phonebattery",
                     "precipitation", "steps", "uv", "weather"])
            // an edge arc: no icon-only or image-only source
            var arc = chosen(FE.slotTypes("arc"))
            for (var k = 0, no = ["app", "assistant", "media"]; k < no.length; k++)
                compare(arc.indexOf(no[k]), -1, "arc " + no[k])
            verify(arc.indexOf("health") > 0 && arc.indexOf("notifications") > 0 && arc.indexOf("exercisedays") > 0)
            // a line: no image-only or long-only source; the icon ones stay
            var line = chosen(FE.slotTypes("text"))
            compare(line.indexOf("app"), -1)
            compare(line.indexOf("media"), -1)
            verify(line.indexOf("assistant") > 0 && line.indexOf("worldclock") > 0)
            // Large Scale's top line: SHORT_TEXT only
            var top = chosen(["SHORT_TEXT"])
            compare(top.indexOf("exercisedays"), -1)
            compare(top.indexOf("app"), -1)
            verify(top.indexOf("date") > 0)
            // Empty first, the rest alphabetical, whatever the filter
            compare(top[0], "empty")
            compare(FE.accepts("app:asteroid-music", FE.slotTypes("bulb")), true)
            compare(FE.accepts("app:asteroid-music", FE.slotTypes("text")), false)
            compare(FE.accepts("worldclock:+0530", FE.slotTypes("long")), false)
            compare(FE.accepts("empty", ["LONG_TEXT"]), true)
        }
        // the chooser sheet of the editor, with a stand-in for the home screen's sources
        QtObject {
            id: fakeSources
            property var all: tc.sourceIds().all
            property var parameterised: tc.sourceIds().parameterised
            function name(id) { return id }
            function info(id) { return { icon: "" } }
        }
        function test_a14_chooser_sheet() {
            var sheet = chooserSheet
            // the long slot of a face: only long-text sources; it opens on the slot's source
            sheet.openFor("nextevent", { shape: "long" })
            verify(sheet.order.indexOf("steps") < 0)
            compare(sheet.order[0], "empty")
            compare(sheet.current, sheet.order.indexOf("nextevent"))
            // a ring slot whose old source is not listed opens on the first row
            sheet.closeNow()
            sheet.openFor("date", { shape: "ring" })
            compare(sheet.order.indexOf("date"), -1)
            compare(sheet.current, 0)
            // a slot that names its own types
            sheet.closeNow()
            sheet.openFor("date", { shape: "text", supportedTypes: ["SHORT_TEXT"] })
            compare(sheet.order.indexOf("exercisedays"), -1)
            verify(sheet.order.indexOf("date") > 0)
            // no slot (an older caller): every source
            sheet.closeNow()
            sheet.openFor("steps")
            compare(sheet.order.length, fakeSources.all.length + fakeSources.parameterised.length)
            sheet.closeNow()
        }
        function test_a14_faces_slots() {
            // every slot of the eos faces resolves to a known type list; Large's top is SHORT_TEXT only
            var faces = ["018-modular", "019-list", "020-stacked", "021-classic", "022-large", "023-bold-numerals",
                         "024-step-ring", "025-words", "027-concentric"]
            for (var i = 0; i < faces.length; i++) {
                var f = load(faces[i])
                var slots = findAll(f, "eosComplication")
                for (var j = 0; j < slots.length; j++)
                    verify(FE.slotTypes(slots[j].shape, slots[j].supportedTypes) !== null, faces[i] + " " + slots[j].slotId)
            }
            f = load("022-large")
            compare(FE.slotTypes(slotOf(f, "top").shape, slotOf(f, "top").supportedTypes), ["SHORT_TEXT"])
            f = load("024-step-ring")
            compare(FE.slotTypes(slotOf(f, "ring").shape, slotOf(f, "ring").supportedTypes), ["RANGED_VALUE"])
            ld.source = ""
        }

        // ---- A-11: the stock names in the picker ----
        function test_a11_names() {
            var sys = "file:///usr/share/asteroid-launcher/watchfaces/"
            var want = { "018-modular": "Utility", "019-list": "Index", "020-stacked": "Everyday", "021-classic": "Classic",
                         "022-large": "Large Scale", "023-bold-numerals": "Analog Bold", "024-step-ring": "Track",
                         "025-words": "Prime", "026-photo": "Photos", "027-concentric": "Concentric" }
            for (var st in want)
                compare(FP.displayName(sys + st + ".qml"), want[st], st)
            // the upstream faces keep their names, a face the table does not know its file name's words
            compare(FP.displayName(sys + "000-default-digital.qml"), "Digital")
            compare(FP.displayName("file:///tmp/faces/090-my-own-face.qml"), "My Own Face")
            // the favourites stay keyed on the file: the fresh carousel still finds the faces by their file names
            var installed = ["018-modular", "021-classic", "027-concentric"].map(function (s) { return sys + s + ".qml" })
            compare(FP.defaults(installed, sys + "027-concentric.qml").map(function (e) { return e.id }),
                    ["027-concentric", "018-modular", "021-classic"])
        }

        // ---- A-07: Big Time ----
        function shoot(name) {
            var got = { ok: false }
            top.grabToImage(function (r) { got.r = r; got.ok = true })
            tryVerify(function () { return got.ok }, 10000)
            verify(got.r.saveToFile(top.shots + name), name)
        }
        function at(h, m, ambient, use12) {
            top.displayAmbient = ambient === true
            top.use12H = { value: use12 !== false }
            top.wallClock = { time: new Date(2026, 10, 24, h, m, 0) }
        }
        function test_a07_big_time() {
            at(10, 9, false)
            var f = load("028-big-time")
            // Color only: the 51, Pomelo; no slot
            compare(f.eosOptions.length, 1)
            compare(f.eosOptions[0].id, "color")
            compare(f.eosOptions[0].values.length, 51)
            compare(f.opt("color"), "pomelo")
            compare(findAll(f, "eosComplication").length, 0)
            var st = findAll(f, "eosTime")[0]
            var hh = st.hourItem, mm = st.minuteItem
            compare(hh.text, "10")
            compare(mm.text, "09")
            // the two tones: the hours in role c, the minutes in role e (preview_bigtime.png: #F8908B, #FFCBC9)
            compare(String(hh.interactiveItem.color), "#f8908b")
            compare(String(mm.interactiveItem.color), "#ffcbc9")
            // Roboto Light at 167 px: 122 px digits (the preview's), the middles on its ink centres
            compare(hh.interactiveItem.font.pixelSize, 167)
            compare(hh.interactiveItem.font.weight, Font.Light)
            compare(mm.interactiveItem.font.weight, Font.Light)
            bigProbe.font = hh.interactiveItem.font
            var ink = bigProbe.tightBoundingRect("10")
            verify(Math.abs(ink.height - 122) <= 2, "digits " + ink.height + " px")
            var mid = function (it) { return it.mapToItem(top, 0, Kit.DIGIT_CENTER * it.font.pixelSize).y }
            verify(Math.abs(mid(hh.interactiveItem) - 121.2) <= 1, "hour middle " + mid(hh.interactiveItem))
            verify(Math.abs(mid(mm.interactiveItem) - 265.2) <= 1, "minute middle " + mid(mm.interactiveItem))
            // centred across the screen
            var cx = function (it) { return it.mapToItem(top, it.width / 2, 0).x }
            verify(Math.abs(cx(hh) - 192) <= 0.5 && Math.abs(cx(mm) - 192) <= 0.5)
            shoot("bigtime-1009-awake.png")
            // two-tone colourways: Sunset (pop14) hours pink, minutes blue
            f.eosStyle = { color: "sunset" }
            compare(String(hh.interactiveItem.color), "#ffcaed")
            compare(String(mm.interactiveItem.color), "#b6daf1")
            shoot("bigtime-1009-sunset.png")
            f.eosStyle = {}
            // always-on: the same look (stock's ambient blocks set nothing), the hub's items carry it
            at(18, 33, true)
            f = load("028-big-time")
            tryCompare(f, "blend", 1, 5000)
            var h2 = findAll(f, "eosHubHour")[0], m2 = findAll(f, "eosHubMinute")[0]
            compare(h2.text, "6")
            compare(m2.text, "33")
            compare(String(h2.color), "#f8908b")
            compare(String(m2.color), "#ffcbc9")
            compare(h2.font.weight, Font.Light)
            compare(h2.renderType, Text.NativeRendering)
            compare(h2.font.family, "Roboto")
            shoot("bigtime-0633-ambient.png")
            // 24 h: two digits
            at(18, 33, false, false)
            f = load("028-big-time")
            compare(findAll(f, "eosTime")[0].hourItem.text, "18")
            ld.source = ""
            at(10, 9, false)
        }

        // ---- A-08: Analog Arcs ----
        function activeSlots(f) {
            return findAll(f, "eosComplication").filter(function (s) { return s.eosActive !== false && s.visible })
                .map(function (s) { return s.slotId }).sort()
        }
        function test_a08_analog_arcs() {
            at(10, 9, false)
            var f = load("029-analog-arcs")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "layout", "styles", "seconds"])
            compare(f.opt("color"), "stream")
            compare(f.opt("layout"), "max4")
            compare(f.opt("styles"), "ring")
            compare(f.opt("seconds"), true)
            compare(f.eosOptions[1].labels, ["Max Four", "Max Two", "Minimal Four", "Minimal Two", "Numerals Four", "Numerals Two"])
            compare(f.eosOptions[2].labels, ["Ring Indices", "Simple Indices"])
            // Max Four: four bulbs at the layout's bounds x 2, four quarter arcs
            compare(activeSlots(f), ["bottom", "left", "northeast", "northwest", "right", "southeast", "southwest", "top"])
            var l = slotOf(f, "left"), t = slotOf(f, "top"), r = slotOf(f, "right"), bo = slotOf(f, "bottom")
            compare([l.x, l.y, l.width], [72, 150, 86])
            compare([t.x, t.y], [150, 72])
            compare([r.x, r.y], [228, 150])
            compare([bo.x, bo.y], [150, 224])
            compare([slotOf(f, "northwest").arcStart, slotOf(f, "northwest").arcSweep], [180, 90])
            compare([slotOf(f, "northeast").arcStart, slotOf(f, "southeast").arcStart, slotOf(f, "southwest").arcStart],
                    [-90, 0, 90])
            // stock's default sources
            compare([l.defaultSource, t.defaultSource, r.defaultSource, bo.defaultSource], ["heartrate", "health", "date", "steps"])
            compare([slotOf(f, "northwest").defaultSource, slotOf(f, "northeast").defaultSource,
                     slotOf(f, "southwest").defaultSource, slotOf(f, "southeast").defaultSource], ["sun", "uv", "calories", "weather"])
            // Ring Indices: two circles, 12 hour indices, 48 minute ticks, in Stream at 85 %
            var circles = findAll(f, "eosArcsCircle")
            compare(circles.length, 2)
            compare(circles[0].width, 2 * 140.8)
            compare(String(circles[0].border.color), Kit.accentColor("stream"))
            compare(findAll(f, "eosArcsHourIndex").filter(function (i) { return i.visible }).length, 12)
            compare(findAll(f, "eosArcsMinuteTick").filter(function (i) { return i.visible }).length, 48)
            compare(findAll(f, "eosNumeral").length, 0)
            // the hands, the seconds in the colour
            verify(findAll(f, "eosHourHand").length === 1 && findAll(f, "eosSecondHand").length === 1)
            shoot("arcs-max4-1009-awake.png")
            // the other layouts
            var want = {
                max2: ["bottom", "left", "lower", "right", "top", "upper"],
                minimal4: ["line", "northeast", "northwest", "southeast", "southwest"],
                minimal2: ["line", "lower", "upper"],
                numerals4: ["northeast", "northwest", "southeast", "southwest"],
                numerals2: ["lower", "upper"]
            }
            for (var lay in want) {
                f.eosStyle = { layout: lay }
                compare(activeSlots(f), want[lay], lay)
            }
            f.eosStyle = { layout: "minimal4" }
            compare([slotOf(f, "line").x, slotOf(f, "line").y, slotOf(f, "line").width, slotOf(f, "line").height], [98, 88, 188, 28])
            compare(slotOf(f, "line").defaultSource, "date")
            f.eosStyle = { layout: "max2" }
            compare([slotOf(f, "upper").arcStart, slotOf(f, "upper").arcSweep, slotOf(f, "lower").arcStart], [180, 180, 0])
            compare([slotOf(f, "upper").defaultSource, slotOf(f, "lower").defaultSource], ["weather", "uv"])
            // Numerals: 12, 3, 6, 9 where numerals.png has them, Simple Indices: the hour indices alone
            f.eosStyle = { layout: "numerals4", styles: "simple" }
            var nums = findAll(f, "eosNumeral")
            compare(nums.map(function (n) { return n.text }), ["12", "3", "6", "9"])
            var mid = nums[1].mapToItem(top, nums[1].width / 2, Kit.DIGIT_CENTER * nums[1].font.pixelSize)
            verify(Math.abs(mid.x - 285.5) <= 0.75 && Math.abs(mid.y - 195) <= 0.75, mid.x + "," + mid.y)
            compare(findAll(f, "eosArcsCircle").length, 0)
            compare(findAll(f, "eosArcsHourIndex").filter(function (i) { return i.visible }).length, 12)
            compare(findAll(f, "eosArcsMinuteTick").filter(function (i) { return i.visible }).length, 0)
            shoot("arcs-numerals4-simple-1009.png")
            // always-on: the indices dim
            at(10, 9, true)
            f = load("029-analog-arcs")
            tryCompare(f, "blend", 1, 5000)
            compare(String(f.indexColor), String(f.accentAmbient))
            shoot("arcs-max4-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            // the picker's name
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/029-analog-arcs.qml"), "Analog Arcs")
        }

        // ---- A-08 (R6): Adventure ----
        function visibleCount(f, name) {
            return findAll(f, name).filter(function (i) { return i.visible }).length
        }
        function middleOf(it) {
            return it.mapToItem(top, it.width / 2, Kit.DIGIT_CENTER * it.font.pixelSize)
        }
        function test_a08_adventure_colours() {
            // adventure_colorway.xml: the seven own (gjb.java), then the 35; default index 1, Submarine
            compare(Kit.ADVENTURE_COLORS.length, 42)
            compare(Kit.ADVENTURE_COLORS.slice(0, 7), ["radar", "submarine", "cyborg", "sealab", "thermal", "voltage",
                                                        "ocean-research"])
            compare(Kit.ADVENTURE_COLORS.slice(7), Kit.accentIds())
            var o = Kit.colorOption("submarine", Kit.ADVENTURE_COLORS)
            compare(o.labels.slice(0, 7), ["Radar", "Submarine", "Cyborg", "Sealab", "Thermal", "Voltage", "Ocean Research"])
            compare(o.values.indexOf("submarine"), 1)
            // Submarine (gjb A02: b #B0B0B0, c #FF7572, d #C7FF81, e #E4E4E4) as preview_adventure.png has it: the time
            // #FF7572, the labels and the ticks #E4E4E4, the boxes #444444 (gjm.g: e x 0.3), the AM/PM box #B6B6B6
            // (e x 0.8), the small ticks #B0B0B0; the second hand d
            compare(Kit.adventureColor("submarine", "time"), "#ff7572")
            compare(Kit.adventureColor("submarine", "label"), "#e4e4e4")
            compare(Kit.adventureColor("submarine", "outline"), "#444444")
            compare(Kit.adventureColor("submarine", "meridian"), "#b6b6b6")
            compare(Kit.adventureColor("submarine", "minor"), "#b0b0b0")
            compare(Kit.adventureColor("submarine", "marker"), "#e4e4e4")
            compare(Kit.adventureColor("submarine", "second"), "#c7ff81")
            compare(Kit.adventureColor("submarine", "slot"), "#e4e4e4")
            compare(Kit.adventureColor("submarine", "slotText"), "#ff7572")
            compare(Kit.accentName("ocean-research"), "Ocean Research")
            compare(Kit.colorRole("radar", "c"), "#76ff46")
            // one of the 35 takes the other roles (gjm.m false): Lime b #E6FF7B, c #E6FF7B, d #B8CC62, e #F1FFB4
            compare(Kit.adventureColor("lime", "time"), "#e6ff7b")
            compare(Kit.adventureColor("lime", "label"), "#b8cc62")
            compare(Kit.adventureColor("lime", "minor"), "#f1ffb4")
            compare(Kit.adventureColor("lime", "outline"), Kit.dim("#b8cc62", 0.3))
            compare(Kit.adventureColor("lime", "meridian"), "#f1ffb4")
            compare(Kit.adventureColor("lime", "hour"), "#e6ff7b")
            compare(Kit.adventureColor("lime", "minute"), "#f1ffb4")
            // the Adventure colourways are not in the other lists
            verify(Kit.ALL_COLORS.indexOf("submarine") < 0)
            compare(Kit.optionValue([Kit.colorOption("cloud")], { color: "submarine" }, "color"), "cloud")
        }
        function test_a08_adventure() {
            at(10, 9, false)
            var f = load("030-adventure")
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "layout"])
            compare(f.eosOptions[0].values.length, 42)
            compare(f.opt("color"), "submarine")
            compare(f.eosOptions[1].labels, ["Analog Minimal", "Analog Max", "Analog Arcs", "Digital", "Digital Arcs"])
            compare(f.opt("layout"), "digital-arcs")
            compare(f.eosHubDrawn, true)
            // Digital Arcs: the two bulbs at the layout's bounds x 2 (SW 42,108 SE 106,108 units, 44 across), four
            // thin arcs (giu(0): r 162, 2 px, text 18 px on the ring), stock's default sources
            compare(activeSlots(f), ["arcNortheast", "arcNorthwest", "arcSoutheast", "arcSouthwest", "southeast", "southwest"])
            var sw = slotOf(f, "southwest"), se = slotOf(f, "southeast")
            compare([sw.x, sw.y, sw.width, sw.height], [84, 216, 88, 88])
            compare([se.x, se.y, se.width], [212, 216, 88])
            compare([sw.defaultSource, se.defaultSource], ["heartrate", "steps"])
            var nw = slotOf(f, "arcNorthwest")
            compare([nw.arcStart, nw.arcSweep, nw.arcRadius, nw.arcStroke, nw.arcTextSize, nw.arcInline], [180, 90, 162, 2, 18, true])
            compare([slotOf(f, "arcNortheast").arcStart, slotOf(f, "arcSoutheast").arcStart, slotOf(f, "arcSouthwest").arcStart],
                    [-90, 0, 90])
            compare([nw.defaultSource, slotOf(f, "arcNortheast").defaultSource, slotOf(f, "arcSouthwest").defaultSource,
                     slotOf(f, "arcSoutheast").defaultSource], ["sun", "uv", "calories", "moon"])
            // the slots' ring in e, the values and icons in c (gja, giy)
            compare(String(sw.tint), "#e4e4e4")
            compare(String(sw.valueColor), "#ff7572")
            compare(String(nw.iconColor), "#ff7572")
            // the time: Roboto Regular 73 px in c, the preview's 53.6 px digits on its middle (y 131.6)
            var t = findAll(f, "eosTime")[0]
            verify(t.visible)
            compare(t.hourItem.text, "10")
            compare(t.minuteItem.text, "09")
            var hi = t.hourItem.interactiveItem
            compare(hi.font.pixelSize, 73)
            compare(hi.font.weight, Font.Normal)
            compare(hi.font.family, "Roboto")
            compare(String(hi.color), "#ff7572")
            bigProbe.font = hi.font
            var ink = bigProbe.tightBoundingRect("10")
            verify(Math.abs(ink.height - 53.6) <= 1.5, "digits " + ink.height + " px")
            verify(Math.abs(middleOf(hi).y - 132) <= 1, "time middle " + middleOf(hi).y)
            // the bezel, the markers (triangle, three dots), the arcs' dots
            compare(findAll(f, "eosAdvCardinalTick").length, 12)
            compare(findAll(f, "eosAdvSmallTick").length, 108)
            verify(findAll(f, "eosAdvTriangle")[0].visible)
            compare(findAll(f, "eosAdvCardinalDot").length, 3)
            compare(findAll(f, "eosAdvArcDot").length, 8)
            compare(visibleCount(f, "eosAdvSecondDot"), 0)
            compare(findAll(f, "eosAdvNumeral").length, 0)
            // the boxes and their texts (24 November 2026 is a Tuesday), the AM/PM box
            verify(findAll(f, "eosAdvDigitalOutlines")[0].visible)
            verify(!findAll(f, "eosAdvAnalogOutlines")[0].visible && !findAll(f, "eosAdvAmbientOutlines")[0].visible)
            var day = findAll(f, "eosAdvDay")[0], date = findAll(f, "eosAdvDate")[0], mode = findAll(f, "eosAdvMode")[0]
            compare(day.text, "TUE")
            compare(date.text, "NOV 24")
            compare(mode.text, "DIGITAL MODE")
            verify(mode.visible)
            verify(Math.abs(middleOf(day).x - 75) <= 0.5 && Math.abs(middleOf(day).y - 193) <= 0.5)
            verify(Math.abs(middleOf(mode).x - 183) <= 0.5 && Math.abs(middleOf(date).x - 299) <= 0.5)
            compare(String(day.color), "#e4e4e4")
            compare(day.font.pixelSize, 17)
            var mer = findAll(f, "eosAdvMeridian")[0]
            compare([mer.x, mer.y, mer.width, mer.height], [176, 60, 32, 24])
            compare(String(mer.color), "#b6b6b6")
            compare(findAll(f, "eosAdvMeridianText")[0].text, "AM")
            verify(findAll(f, "eosAdvMeridianText")[0].visible)
            verify(!findAll(f, "eosAdvHands")[0].visible)
            shoot("adventure-digitalarcs-1009.png")

            // Digital: the second markers (20 dots) instead of the arcs' dots; no arcs
            f.eosStyle = { layout: "digital" }
            compare(activeSlots(f), ["southeast", "southwest"])
            compare(visibleCount(f, "eosAdvSecondDot"), 20)
            compare(findAll(f, "eosAdvArcDot").length, 0)
            shoot("adventure-digital-1009.png")

            // the analog layouts: no time and no hub items (the AP draws them always-on), the hands, the cross
            f.eosStyle = { layout: "analog-minimal" }
            compare(f.eosHubDrawn, false)
            compare(activeSlots(f), [])
            verify(!findAll(f, "eosTime")[0].visible)
            compare(findAll(f, "eosHubHour").length, 0)
            compare(findAll(f, "eosHubMinute").length, 0)
            verify(!mode.visible && !mer.visible)
            verify(findAll(f, "eosAdvAnalogOutlines")[0].visible && findAll(f, "eosAdvHands")[0].visible)
            compare(findAll(f, "eosAdvNumeral").map(function (n) { return n.text }), ["3", "6", "9"])
            compare(findAll(f, "eosAdvMinuteNumeral").map(function (n) { return n.text }),
                    ["5", "10", "20", "25", "35", "40", "50", "55"])
            compare(visibleCount(f, "eosAdvSecondDot"), 12)
            compare(findAll(f, "eosAdvCardinalDot").length, 0)
            // the hands at 10:09:00, the second hand at 0
            compare(findAll(f, "eosAdvHourHand")[0].rotation, 304.5)
            compare(findAll(f, "eosAdvMinuteHand")[0].rotation, 54)
            compare(findAll(f, "eosAdvHourHand")[0].length, 120)
            compare(findAll(f, "eosAdvMinuteHand")[0].length, 148)
            verify(findAll(f, "eosAdvSecondHand")[0].visible)
            shoot("adventure-analogmin-1009.png")
            f.eosStyle = { layout: "analog-max" }
            compare(activeSlots(f), ["northeast", "northwest", "southeast", "southwest"])
            var anw = slotOf(f, "northwest"), ase = slotOf(f, "southeast")
            compare([anw.x, anw.y, anw.width], [88, 82, 88])
            compare([ase.x, ase.y], [208, 216])
            compare([anw.defaultSource, slotOf(f, "northeast").defaultSource], ["health", "weather"])
            f.eosStyle = { layout: "analog-arcs", color: "lime" }
            compare(activeSlots(f), ["arcNortheast", "arcNorthwest", "arcSoutheast", "arcSouthwest",
                                     "northeast", "northwest", "southeast", "southwest"])
            compare(findAll(f, "eosAdvArcDot").length, 8)
            compare(visibleCount(f, "eosAdvSecondDot"), 0)
            compare(findAll(f, "eosAdvMinuteNumeral").length, 0)
            compare(String(findAll(f, "eosAdvHourHand")[0].color), "#e6ff7b")
            shoot("adventure-analogarcs-lime-1009.png")

            // always-on, Digital Arcs: the bezel and the markers go, the boxes are outlines, the mode label goes; the
            // time, the day, the date and the AM/PM box stay as they are; the hub's items carry the time
            at(10, 9, true)
            f = load("030-adventure")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosAdvCardinalTick").length, 0)
            compare(findAll(f, "eosAdvArcDot").length, 0)
            verify(!findAll(f, "eosAdvTriangle")[0].visible)
            verify(findAll(f, "eosAdvAmbientOutlines")[0].visible && !findAll(f, "eosAdvDigitalOutlines")[0].visible)
            verify(!findAll(f, "eosAdvMode")[0].visible && findAll(f, "eosAdvDay")[0].visible)
            verify(findAll(f, "eosAdvMeridian")[0].visible)
            compare(findAll(f, "eosAdvAmbientNumeral").length, 0)
            var h2 = findAll(f, "eosHubHour")[0], m2 = findAll(f, "eosHubMinute")[0]
            compare(h2.text, "10")
            compare(m2.text, "09")
            compare(String(h2.color), "#ff7572")
            compare(h2.font.weight, Font.Normal)
            compare(h2.font.pixelSize, 73)
            compare(h2.renderType, Text.NativeRendering)
            shoot("adventure-digitalarcs-1009-ambient.png")
            // Digital: 60, 15, 30, 45 at the cardinal points (gik 7, 14-16)
            f.eosStyle = { layout: "digital" }
            compare(findAll(f, "eosAdvAmbientNumeral").map(function (n) { return n.text }), ["60", "15", "30", "45"])
            compare(String(findAll(f, "eosAdvAmbientNumeral")[0].color), "#b0b0b0")
            // 24 h: the box stays, no AM/PM text; two digits
            at(18, 33, true, false)
            f = load("030-adventure")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour")[0].text, "18")
            verify(findAll(f, "eosAdvMeridian")[0].visible && !findAll(f, "eosAdvMeridianText")[0].visible)
            shoot("adventure-1833-24h-ambient.png")
            ld.source = ""
            at(10, 9, false)
            // the picker's name
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/030-adventure.qml"), "Adventure")
        }

        // ---- A-10 (R6): Analog ----
        function test_a10_analog() {
            at(10, 9, false)
            var f = load("031-analog")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "styles", "seconds"])
            // the long list, Ocean (all_colorway index 28); Styles None (default) ... Dots I; Seconds on
            compare(f.eosOptions[0].values.length, 51)
            compare(f.opt("color"), "ocean")
            compare(f.eosOptions[1].labels, ["None", "Numerals I", "Numerals II", "Dashes", "Dots I"])
            compare(f.opt("styles"), "none")
            compare(f.opt("seconds"), true)
            // one bulb: Center 74.5,120-117.5,163 units, Heart rate
            compare(activeSlots(f), ["center"])
            var c = slotOf(f, "center")
            compare([c.x, c.y, c.width, c.height], [149, 240, 86, 86])
            compare(c.defaultSource, "heartrate")
            // the hands as preview_analogclassic.png: the hour a 30 px bar to 100 px in the colour (Ocean #A2C2F7),
            // the minute white, 7 px to 166 px, the seconds 2 px to 175 px in the dark tone (Ocean d #2E5FB0)
            var h = findAll(f, "eosAnalogHourHand")[0], m = findAll(f, "eosAnalogMinuteHand")[0]
            var s = findAll(f, "eosAnalogSecondHand")[0]
            compare([h.rotation, h.length, h.w], [304.5, 100, 30])
            compare(String(h.color), "#a2c2f7")
            // awake the hour bar is filled (gly 10 over gly 11): no outline
            compare([h.children[0].border.width, String(h.children[0].color)], [0, "#a2c2f7"])
            compare([m.rotation, m.length, m.w], [54, 166, 7])
            compare(String(m.color), "#ffffff")
            compare(String(f.dark), "#2e5fb0")
            verify(s.visible)
            // None: no marks
            compare(findAll(f, "eosAnalogNumeral").length + findAll(f, "eosAnalogHourTick").length
                    + findAll(f, "eosAnalogDash").length + findAll(f, "eosAnalogDot").length, 0)
            shoot("analog-1009.png")
            // Numerals I: 1 ... 12 on r 166 (24 px), a tick each minute, longer at the hours
            f.eosStyle = { styles: "numerals1" }
            var nums = findAll(f, "eosAnalogNumeral")
            compare(nums.map(function (n) { return n.text }).join(), "1,2,3,4,5,6,7,8,9,10,11,12")
            compare(nums[0].font.pixelSize, 24)
            var three = middleOf(nums[2])
            verify(Math.abs(three.x - 358) <= 0.5 && Math.abs(three.y - 192) <= 0.5, three.x + "," + three.y)
            compare(findAll(f, "eosAnalogHourTick").length, 12)
            compare(findAll(f, "eosAnalogMinuteTick").length, 48)
            shoot("analog-numerals1-1009.png")
            // Numerals II: grey, 31 px on r 170, no ticks
            f.eosStyle = { styles: "numerals2" }
            nums = findAll(f, "eosAnalogNumeral")
            compare(nums.length, 12)
            compare(String(nums[0].color), "#bdc1c6")
            compare(nums[0].font.pixelSize, 31)
            compare(findAll(f, "eosAnalogHourTick").length, 0)
            f.eosStyle = { styles: "dashes" }
            compare(findAll(f, "eosAnalogDash").length, 12)
            f.eosStyle = { styles: "dots" }
            compare(findAll(f, "eosAnalogDot").length, 4)
            // a two-tone colourway (Charcoal, all_colorway index 50): the bar in its first tone, the seconds its second
            f.eosStyle = { color: "charcoal" }
            compare(String(h.color), "#616161")
            compare(String(f.dark), "#a0a3ab")
            // always-on: the AP draws it (no hub items); as stock (gma.j: the fill at opacity 0, gla 17) the hour hand is
            // its outline, as wide as awake: a 3 px outline in the colour (dimmed by the kit), black at 40 % inside; the
            // minute thin and dim, no second hand
            at(10, 9, true)
            f = load("031-analog")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour").length, 0)
            h = findAll(f, "eosAnalogHourHand")[0]
            compare([h.w, h.outline], [30, 3])
            compare(String(h.color), Kit.ambientColor("#a2c2f7"))
            var cap = h.children[0]
            compare([cap.width, cap.height, cap.y, cap.border.width, cap.radius], [30, 130, -115, 3, 15])
            compare(String(cap.border.color), String(Kit.ambientColor("#a2c2f7")))
            compare(String(cap.color), "#66000000")
            compare(findAll(f, "eosAnalogMinuteHand")[0].w, 7 * Kit.HAND_AMBIENT_WIDTH)
            verify(!findAll(f, "eosAnalogSecondHand")[0].visible)
            shoot("analog-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/031-analog.qml"), "Analog")
        }

        // ---- A-10 (R6): Radial ----
        function test_a10_radial() {
            at(10, 9, false)
            var f = load("032-radial")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "styles", "seconds"])
            // the 35, Bubble Gum (four_colorway index 34); Styles None (default), Numerals, Dashes I, Dashes II
            compare(f.eosOptions[0].values.length, 35)
            compare(f.opt("color"), "bubble-gum")
            compare(f.eosOptions[1].labels, ["None", "Numerals", "Dashes I", "Dashes II"])
            compare(f.opt("styles"), "none")
            compare(f.opt("seconds"), true)
            // three bulbs down the right (Top 110,20 Center 132.5,74.5 Bottom 110,129 units): Weather, Date and
            // month, Heart rate
            compare(activeSlots(f), ["bottom", "center", "top"])
            var t = slotOf(f, "top"), c = slotOf(f, "center"), b = slotOf(f, "bottom")
            compare([t.x, t.y, t.width], [220, 40, 86])
            compare([c.x, c.y], [265, 149])
            compare([b.x, b.y], [220, 258])
            compare([t.defaultSource, c.defaultSource, b.defaultSource], ["weather", "datemonth", "heartrate"])
            // the dial (gqn: 58 units at -33 units): centre 126, 192, r 116, the colour at 15 % (alpha 38: the preview's
            // #261E23 over black)
            var dial = findAll(f, "eosRadialDial")[0]
            compare([dial.x, dial.y, dial.width], [10, 76, 232])
            compare(String(dial.color), "#26ffcaed")
            // the hands on the dial's centre: the hour 18 px in the colour, the minute 4 px white, the seconds in the
            // dark tone (Bubble Gum d #EF8FBD)
            var h = findAll(f, "eosRadialHourHand")[0], m = findAll(f, "eosRadialMinuteHand")[0]
            compare([h.x, h.y, h.rotation, h.length, h.w], [126, 192, 304.5, 61.6, 18])
            compare(String(h.color), "#ffcaed")
            compare([m.rotation, m.length, m.w], [54, 100, 4])
            compare(String(f.dark), "#ef8fbd")
            verify(findAll(f, "eosRadialSecondHand")[0].visible)
            compare(findAll(f, "eosRadialNumeral").length + findAll(f, "eosRadialDash").length, 0)
            shoot("radial-1009.png")
            // the styles, in the dial
            f.eosStyle = { styles: "numerals" }
            var nums = findAll(f, "eosRadialNumeral")
            compare(nums.length, 12)
            compare(String(nums[0].color), "#bdc1c6")
            var nine = middleOf(nums[8])
            verify(Math.abs(nine.x - (126 - 97)) <= 0.5 && Math.abs(nine.y - 192) <= 0.5, nine.x + "," + nine.y)
            f.eosStyle = { styles: "dashes1" }
            compare(findAll(f, "eosRadialDash").length, 12)
            compare(findAll(f, "eosRadialTick").length, 0)
            f.eosStyle = { styles: "dashes2" }
            compare(findAll(f, "eosRadialDash").length, 12)
            compare(findAll(f, "eosRadialTick").length, 48)
            shoot("radial-dashes2-1009.png")
            // always-on: the dial an outline (5.7 px), the hands thin and dim, no second hand; no hub items
            at(10, 9, true)
            f = load("032-radial")
            tryCompare(f, "blend", 1, 5000)
            dial = findAll(f, "eosRadialDial")[0]
            compare(String(dial.color), "#00000000")
            compare(dial.border.width, 5.7)
            verify(!findAll(f, "eosRadialSecondHand")[0].visible)
            compare(findAll(f, "eosRadialHourHand")[0].w, 18 * Kit.HAND_AMBIENT_WIDTH)
            compare(findAll(f, "eosHubHour").length, 0)
            shoot("radial-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/032-radial.qml"), "Radial")
        }

        // ---- A-10 (R6): Pilot Bold ----
        function numeralTexts(f) {
            return findAll(f, "eosPilotNumeral").map(function (n) { return n.text })
        }
        function test_a10_pilot_bold() {
            at(10, 9, false)
            var f = load("033-pilot-bold")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "layout", "styles", "seconds"])
            // the 35, Sage (four_colorway index 24); Layout Date (default), Numerals, Info I, Info II; Styles Dashes
            // (default), None; Seconds on
            compare(f.eosOptions[0].values.length, 35)
            compare(f.opt("color"), "sage")
            compare(f.eosOptions[1].labels, ["Date", "Numerals", "Info I", "Info II"])
            compare(f.eosOptions[2].labels, ["Dashes", "None"])
            compare([f.opt("layout"), f.opt("styles"), f.opt("seconds")], ["date", "dashes", true])
            // Date: 12, 6, 9 and the window at 3 (gop.b 145.83,87.5-171.83,105 units), no slot
            compare(numeralTexts(f), ["12", "6", "9"])
            compare(activeSlots(f), [])
            var w = findAll(f, "eosPilotWindow")[0]
            verify(w.visible)
            compare([w.x, w.y, w.width, w.height], [291.66, 175, 52, 35])
            compare(String(w.border.color), "#cce4df")
            // StandardDateElement: the day in two white digits, digit by digit as Pilot's (GS_DIGITS.date)
            var day = findAll(f, "eosPilotDate")[0]
            compare([day.text, day.size, day.weight], ["24", 23, Font.Bold])
            compare(day.metrics, Kit.GS_DIGITS.date)
            compare(String(day.color), "#ffffff")
            near(pointOf(day), 291.66 + 26, 175 + 17.5, 0.01, "day")
            // the numerals on gol's ellipse (60 by 56 units), each one's ink centred there: stock's wide Google Sans
            // (wght 450, wdth 120) digit by digit in Roboto Medium 96 px (EosNumeral, GS_DIGITS.pilotBold; the preview's
            // 70.4 px digits), the 6 at (192, 304), the 12 at (192, 80), in the colour
            var six = numeralAt(f, "eosPilotNumeral", "6")
            compare([six.size, six.weight, six.turn], [96, Font.Medium, 0])
            compare(six.metrics, Kit.GS_DIGITS.pilotBold)
            compare(String(six.color), "#cce4df")
            near(pointOf(six), 192, 304, 0.5, "6")
            near(pointOf(numeralAt(f, "eosPilotNumeral", "9")), 72, 192, 0.5, "9")
            var twelve = numeralAt(f, "eosPilotNumeral", "12")
            near(pointOf(twelve), 192, 80, 0.5, "12")
            var digits6 = findAll(six, "eosNumeralDigit")
            compare(digits6.length, 1)
            bigProbe.font = digits6[0].font
            verify(Math.abs(bigProbe.tightBoundingRect("6").height - 70.4) <= 2, "six " + bigProbe.tightBoundingRect("6").height)
            // the 6 as wide as stock's (0.6164 em), its ink middle on the ellipse
            verify(Math.abs(digits6[0].x + digits6[0].mid) < 0.01, "6 at " + (digits6[0].x + digits6[0].mid))
            verify(Math.abs(bigProbe.tightBoundingRect("6").width * digits6[0].wide - 0.6164 * 96) < 0.5, "6 width")
            // "12" centred on its advances with gol's letter spacing (3 units of 49): the 1 a bar 34.9 px left of the
            // middle, the 2's ink 14.6 px right of it and as wide as stock's (0.5825 em)
            var offs = Kit.digitOffsets("12", Kit.GS_DIGITS.pilotBold)
            verify(Math.abs(offs[0].dx + 0.3631) < 0.001 && Math.abs(offs[1].dx - 0.1526) < 0.001, JSON.stringify(offs))
            var digits = findAll(twelve, "eosNumeralDigit")
            compare(digits.length, 2)
            verify(Math.abs(digits[0].x + digits[0].mid - offs[0].dx * 96) < 0.01, "1 at " + (digits[0].x + digits[0].mid))
            compare(digits[0].wide, 1)
            verify(Math.abs(digits[1].x + digits[1].mid - offs[1].dx * 96) < 0.01, "2 at " + (digits[1].x + digits[1].mid))
            bigProbe.font = digits[1].font
            verify(Math.abs(bigProbe.tightBoundingRect("2").width * digits[1].wide - 0.5825 * 96) < 0.5, "2 width")
            // Dashes: a tick each minute, bars at the hours, shorter ones at the quarters
            compare(findAll(f, "eosPilotTick").length, 48)
            compare(findAll(f, "eosPilotHourBar").length, 8)
            compare(findAll(f, "eosPilotQuarterBar").length, 4)
            // Analog's hands
            var h = findAll(f, "eosPilotHourHand")[0]
            compare([h.rotation, h.length, h.w, h.outline], [304.5, 100, 30, 0])
            compare(String(h.color), "#cce4df")
            compare(String(f.dark), "#9ecec4")
            shoot("pilotbold-1009.png")
            // the day in two digits (StandardDateElement, hvo.z(day, 2)): a 0 before days 1-9
            top.wallClock = { time: new Date(2026, 10, 5, 10, 9, 0) }
            day = findAll(f, "eosPilotDate")[0]
            compare(day.text, "05")
            compare(findAll(day, "eosNumeralDigit").map(function (d) { return d.text }), ["0", "5"])
            shoot("pilotbold-day5-1009.png")
            at(10, 9, false)
            compare(findAll(f, "eosPilotDate")[0].text, "24")
            // the other layouts
            f.eosStyle = { layout: "numerals", styles: "none" }
            compare(numeralTexts(f), ["12", "3", "6", "9"])
            verify(!findAll(f, "eosPilotWindow")[0].visible)
            compare(findAll(f, "eosPilotTick").length, 0)
            f.eosStyle = { layout: "info1" }
            compare(numeralTexts(f), ["12", "3", "9"])
            compare(activeSlots(f), ["center"])
            var c = slotOf(f, "center")
            compare([c.x, c.y, c.width], [152, 246, 86])
            compare(c.defaultSource, "weather")
            f.eosStyle = { layout: "info2" }
            compare(numeralTexts(f), ["12", "6"])
            compare(activeSlots(f), ["left", "right"])
            compare([slotOf(f, "left").x, slotOf(f, "left").y, slotOf(f, "right").x], [48, 154, 252])
            compare([slotOf(f, "left").defaultSource, slotOf(f, "right").defaultSource], ["weather", "datemonth"])
            shoot("pilotbold-info2-1009.png")
            // always-on: the AP draws it; the numerals thin (stock's wght 200, GS_DIGITS.pilotBoldAmbient: Roboto Light)
            // and dim, no window, the bars outlined; the hour hand its outline as Analog's (3 px in the colour, black at
            // 40 % inside, 30 px wide); the minute thin, no second hand
            at(10, 9, true)
            f = load("033-pilot-bold")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour").length, 0)
            var n12 = numeralAt(f, "eosPilotNumeral", "12")
            compare([n12.weight, n12.size], [Font.Light, 96])
            compare(n12.metrics, Kit.GS_DIGITS.pilotBoldAmbient)
            compare(String(n12.color), String(Kit.ambientColor("#cce4df")))
            near(pointOf(n12), 192, 80, 0.5, "12 always-on")
            verify(!findAll(f, "eosPilotWindow")[0].visible)
            h = findAll(f, "eosPilotHourHand")[0]
            compare([h.w, h.outline], [30, 3])
            var cap = h.children[0]
            compare([cap.width, cap.border.width, cap.radius], [30, 3, 15])
            compare(String(cap.border.color), String(Kit.ambientColor("#cce4df")))
            compare(String(cap.color), "#66000000")
            compare(findAll(f, "eosPilotMinuteHand")[0].w, 7 * Kit.HAND_AMBIENT_WIDTH)
            verify(!findAll(f, "eosPilotSecondHand")[0].visible)
            shoot("pilotbold-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/033-pilot-bold.qml"), "Pilot Bold")
        }

        // ---- A-10 (R7): Pilot ----
        function numeralAt(f, name, text) {
            return findAll(f, name).filter(function (n) { return n.text === text })[0]
        }
        // a numeral's middle (EosNumeral is 0 x 0 there) on the screen
        function pointOf(it) {
            return it.mapToItem(top, 0, 0)
        }
        function near(p, x, y, tol, what) {
            verify(Math.abs(p.x - x) <= tol && Math.abs(p.y - y) <= tol, what + ": " + p.x + "," + p.y + " not " + x + "," + y)
        }
        function test_a10_pilot() {
            at(10, 9, false)
            var f = load("034-pilot")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "layout", "styles", "seconds"])
            // the 35, Sage (four_colorway index 24); Layout Date (default), Numerals, Info I, Info II; Styles Dots
            // (default), Dashes; Seconds on
            compare(f.eosOptions[0].values.length, 35)
            compare(f.opt("color"), "sage")
            compare(f.eosOptions[1].labels, ["Date", "Numerals", "Info I", "Info II"])
            compare(f.eosOptions[2].labels, ["Dots", "Dashes"])
            compare([f.opt("layout"), f.opt("styles"), f.opt("seconds")], ["date", "dots", true])
            // Date: every numeral but 3 (the window); 12, 6, 9 large on the ellipse of 63 by 62 units, the others small
            // on the circle of 66 units, turned as PilotTextElement turns them
            compare(numeralTexts(f), ["1", "2", "4", "5", "6", "7", "8", "9", "10", "11", "12"])
            var twelve = numeralAt(f, "eosPilotNumeral", "12")
            near(pointOf(twelve), 192, 68, 0.5, "12")
            compare([twelve.size, twelve.weight, twelve.turn], [65, Font.Normal, 0])
            compare(String(twelve.color), "#cce4df")
            near(pointOf(numeralAt(f, "eosPilotNumeral", "9")), 66, 192, 0.5, "9")
            near(pointOf(numeralAt(f, "eosPilotNumeral", "6")), 192, 316, 0.5, "6")
            var four = numeralAt(f, "eosPilotNumeral", "4")
            near(pointOf(four), 192 + 132 * Math.sin(Math.PI * 2 / 3), 192 + 66, 0.5, "4")
            compare([four.size, four.weight, four.turn], [40, Font.Medium, -60])
            compare([1, 2, 5, 7, 8, 10, 11].map(function (n) { return Kit.pilotTurn(n) }), [30, 60, -30, 30, 60, -60, -30])
            // the digits where stock's font puts them: "12" centred on its advances, the 1 a bar 23 px left of the
            // middle, the 2's ink 8 px right of it and as wide as stock's (0.595 em)
            var offs = Kit.digitOffsets("12", Kit.GS_DIGITS.pilotLarge)
            verify(Math.abs(offs[0].dx + 0.3471) < 0.001 && Math.abs(offs[1].dx - 0.1228) < 0.001, JSON.stringify(offs))
            var digits = findAll(twelve, "eosNumeralDigit")
            compare(digits.length, 2)
            verify(Math.abs(digits[0].x + digits[0].mid - offs[0].dx * 65) < 0.01, "1 at " + (digits[0].x + digits[0].mid))
            compare(digits[0].wide, 1)
            verify(Math.abs(digits[1].x + digits[1].mid - offs[1].dx * 65) < 0.01, "2 at " + (digits[1].x + digits[1].mid))
            bigProbe.font = digits[1].font
            var w2 = bigProbe.tightBoundingRect("2").width * digits[1].wide
            verify(Math.abs(w2 - 0.5947 * 65) < 0.5, "2 is " + w2 + " px wide")
            // the window at 3 (goi.b 145.83,87.5-171.83,105 units): a 3 px outline in the colour on the box's edge, the
            // day in two white digits
            var w = findAll(f, "eosPilotWindow")[0]
            verify(w.visible)
            compare([w.x, w.y, w.width, w.height, w.border.width, w.radius], [290.16, 173.5, 55, 38, 3, 6])
            compare(String(w.border.color), "#cce4df")
            var day = findAll(f, "eosPilotDate")[0]
            compare(day.text, "24")
            compare(String(day.color), "#ffffff")
            // Dots: a tick each minute, bars at the eight hours, dots at the quarters, in the colour
            compare(findAll(f, "eosPilotTick").length, 48)
            compare(findAll(f, "eosPilotHourBar").length, 8)
            compare(findAll(f, "eosPilotDot").length, 4)
            // the hands: the hour a hollow capsule (30 px, a 3 px outline in the colour, black at 40 % inside),
            // Analog's minute, the seconds in the dark tone
            var h = findAll(f, "eosPilotHourHand")[0]
            compare(h.rotation, 304.5)
            var cap = h.children[0]
            compare([cap.width, cap.height, cap.y, cap.border.width, cap.radius], [30, 130, -115, 3, 15])
            compare(String(cap.border.color), "#cce4df")
            compare(String(cap.color), "#66000000")
            compare(findAll(f, "eosPilotMinuteHand")[0].rotation, 54)
            compare(String(f.dark), "#9ecec4")
            verify(findAll(f, "eosPilotSecondHand")[0].visible)
            shoot("pilot-1009.png")
            // the day in two digits
            at(10, 9, false)
            top.wallClock = { time: new Date(2026, 10, 5, 10, 9, 0) }
            compare(findAll(f, "eosPilotDate")[0].text, "05")
            at(10, 9, false)
            // Numerals: all twelve, 12, 3, 6, 9 large; Dashes: a bar at every hour
            f.eosStyle = { layout: "numerals", styles: "dashes" }
            compare(numeralTexts(f).length, 12)
            compare(findAll(f, "eosPilotNumeral").filter(function (n) { return n.size === 65 }).map(function (n) { return n.text }),
                    ["3", "6", "9", "12"])
            verify(!findAll(f, "eosPilotWindow")[0].visible)
            compare(findAll(f, "eosPilotHourBar").length, 12)
            compare(findAll(f, "eosPilotDot").length, 0)
            compare(activeSlots(f), [])
            // Info I: bulbs left and right (31,75 and 119,75 units): Weather, Date and month; 12 and 6 large, 3 and 9
            // small, the small ones on the ellipse of 75 by 74 units
            f.eosStyle = { layout: "info1" }
            compare(activeSlots(f), ["left", "right"])
            compare([slotOf(f, "left").x, slotOf(f, "left").y, slotOf(f, "left").width], [62, 150, 86])
            compare([slotOf(f, "right").x, slotOf(f, "right").y], [238, 150])
            compare([slotOf(f, "left").defaultSource, slotOf(f, "right").defaultSource], ["weather", "datemonth"])
            compare(numeralTexts(f).length, 12)
            compare(numeralAt(f, "eosPilotNumeral", "3").size, 40)
            near(pointOf(numeralAt(f, "eosPilotNumeral", "3")), 342, 192, 0.5, "3")
            near(pointOf(numeralAt(f, "eosPilotNumeral", "12")), 192, 68, 0.5, "12")
            // Info II: four bulbs (also top 75,31 and bottom 75,121 units: Health, Steps), no 12, 3, 6, 9
            f.eosStyle = { layout: "info2" }
            compare(activeSlots(f), ["bottom", "left", "right", "top"])
            compare([slotOf(f, "top").x, slotOf(f, "top").y, slotOf(f, "bottom").x, slotOf(f, "bottom").y], [150, 62, 150, 242])
            compare([slotOf(f, "top").defaultSource, slotOf(f, "bottom").defaultSource], ["health", "steps"])
            compare(numeralTexts(f), ["1", "2", "4", "5", "7", "8", "10", "11"])
            near(pointOf(numeralAt(f, "eosPilotNumeral", "1")), 192 + 75, 192 - 148 * Math.cos(Math.PI / 6), 0.5, "1")
            var slots = findAll(f, "eosComplication")
            for (var i = 0; i < slots.length; i++)
                verify(FE.slotTypes(slots[i].shape, slots[i].supportedTypes) !== null, slots[i].slotId)
            shoot("pilot-info2-1009.png")
            // always-on: the AP draws it; as stock the numerals, the window and the ticks stay (dimmed by the kit),
            // the hour hand the same outline, the minute thin, no second hand
            at(10, 9, true)
            f = load("034-pilot")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour").length, 0)
            compare(numeralTexts(f).length, 11)
            compare(String(numeralAt(f, "eosPilotNumeral", "12").color), String(Kit.ambientColor("#cce4df")))
            verify(findAll(f, "eosPilotWindow")[0].visible)
            compare(findAll(f, "eosPilotTick").length + findAll(f, "eosPilotHourBar").length + findAll(f, "eosPilotDot").length, 60)
            compare(findAll(f, "eosPilotHourHand")[0].children[0].border.width, 3)
            compare(findAll(f, "eosPilotMinuteHand")[0].w, 7 * Kit.HAND_AMBIENT_WIDTH)
            verify(!findAll(f, "eosPilotSecondHand")[0].visible)
            shoot("pilot-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/034-pilot.qml"), "Pilot")
        }

        // ---- A-10 (R7): Pacific ----
        function test_a10_pacific() {
            at(10, 9, false)
            var f = load("035-pacific")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "layout", "seconds"])
            // the 35, Ocean (four_colorway index 28); Layout Markers (default), Date, Numerals I, Numerals II, Info;
            // Seconds on; no Styles
            compare(f.eosOptions[0].values.length, 35)
            compare(f.opt("color"), "ocean")
            compare(f.eosOptions[1].labels, ["Markers", "Date", "Numerals I", "Numerals II", "Info"])
            compare([f.opt("layout"), f.opt("seconds")], ["markers", true])
            // the ring: a 3.3 px tick at the hours (r 173-191) and at half at the minutes (r 182-191), in the colour
            var hourTicks = findAll(f, "eosPacificHourTick"), ticks = findAll(f, "eosPacificTick")
            compare([hourTicks.length, ticks.length], [12, 48])
            var t = ticks[0].children[0]
            compare([t.width, t.height, t.y, t.opacity], [3.3, 9, -191, 0.5])
            compare(String(t.color), "#a2c2f7")
            // Markers: the triangle at 12, capsules at 3, 6, 9 (25.5 px, r 97.7-147.4), the small round markers at the
            // other hours (r 14.1 on r 133.3) at 30 %
            verify(findAll(f, "eosPacificTriangle")[0].visible)
            var bars = findAll(f, "eosPacificBar")
            compare(bars.map(function (b) { return b.rotation }), [90, 270, 180])
            var cap = bars[0].children[0]
            compare([cap.width, cap.radius, cap.y, cap.border.width], [25.5, 12.75, -147.4, 0])
            verify(Math.abs(cap.height - 49.7) < 1e-9, cap.height)
            var marks = findAll(f, "eosPacificMarker")
            compare(marks.length, 8)
            verify(Math.abs(marks[0].width - 28.26) < 1e-9 && Math.abs(marks[0].x + 14.13 - (192 + 133.27 / 2)) < 1e-9, marks[0].x)
            fuzzyCompare(marks[0].color.a, 0.3, 0.002)
            compare(findAll(f, "eosPacificNumeral").length, 0)
            verify(!findAll(f, "eosPacificWindow")[0].visible)
            compare(activeSlots(f), [])
            // the triangle: its corners rounded by 6.8 px; the top edge at y 47.95, the point at y 93.97
            var tri = Kit.pacificTriangle(0)
            compare(tri.r, 6.82)
            verify(Math.abs(tri.pts[0][1] + 144.05) < 1e-9 && Math.abs(tri.pts[1][0] - 17.49) < 0.01, JSON.stringify(tri.pts))
            verify(Math.abs(tri.pts[3][0] - 5.708) < 0.01 && Math.abs(tri.pts[3][1] + 106.756) < 0.01, JSON.stringify(tri.pts))
            // Analog's hands: the hour a 30 px bar in the colour, the minute white, the seconds in the dark tone
            var h = findAll(f, "eosPacificHourHand")[0]
            compare([h.rotation, h.children[0].width, h.children[0].height, h.children[0].border.width], [304.5, 30, 130, 0])
            compare(String(h.children[0].color), "#a2c2f7")
            compare(findAll(f, "eosPacificMinuteHand")[0].rotation, 54)
            compare(String(f.dark), "#2e5fb0")
            verify(findAll(f, "eosPacificSecondHand")[0].visible)
            shoot("pacific-1009.png")
            // Date: the window at 3 (gob.k), the capsule at 9 alone, the triangle and the 6
            f.eosStyle = { layout: "date" }
            var w = findAll(f, "eosPacificWindow")[0]
            verify(w.visible)
            compare([w.x, w.y, w.width, w.height, w.border.width], [290.16, 173.5, 55, 38, 3])
            compare(findAll(f, "eosPacificDate")[0].text, "24")
            compare(findAll(f, "eosPacificBar").map(function (b) { return b.rotation }), [270, 180])
            compare(findAll(f, "eosPacificMarker").length, 8)
            // Numerals I: 12 and 6 as numerals centred in gob.a, gob.b (Roboto Medium 63 px), no triangle or 6 capsule
            f.eosStyle = { layout: "numerals1" }
            verify(!findAll(f, "eosPacificTriangle")[0].visible)
            compare(findAll(f, "eosPacificBar").map(function (b) { return b.rotation }), [90, 270])
            var nums = findAll(f, "eosPacificNumeral")
            compare(nums.map(function (n) { return n.text }), ["12", "6"])
            near(pointOf(nums[0]), 191.84, 48, 0.01, "12")
            near(pointOf(nums[1]), 192.38, 313, 0.01, "6")
            compare([nums[0].size, nums[0].weight], [63, Font.Medium])
            compare(String(nums[0].color), "#a2c2f7")
            // Numerals II: the small numerals (Roboto Bold 51 px) centred in gob.c to gob.j, no round markers
            f.eosStyle = { layout: "numerals2" }
            nums = findAll(f, "eosPacificNumeral")
            compare(nums.map(function (n) { return n.text }), ["1", "2", "4", "5", "7", "8", "10", "11"])
            near(pointOf(nums[6]), 70.84, 119.82, 0.01, "10")
            compare([nums[6].size, nums[6].weight], [51, Font.Bold])
            compare(findAll(f, "eosPacificMarker").length, 0)
            verify(findAll(f, "eosPacificTriangle")[0].visible)
            compare(findAll(f, "eosPacificBar").length, 3)
            // Info: bulbs left and right (24,77 and 126,77 units: Weather, Date and month), the large round markers
            // (r 16.4 on r 153.6), 12 and 6
            f.eosStyle = { layout: "info", color: "pomelo" }
            compare(activeSlots(f), ["left", "right"])
            compare([slotOf(f, "left").x, slotOf(f, "left").y, slotOf(f, "right").x, slotOf(f, "right").y], [48, 154, 252, 154])
            compare([slotOf(f, "left").defaultSource, slotOf(f, "right").defaultSource], ["weather", "datemonth"])
            marks = findAll(f, "eosPacificMarker")
            verify(Math.abs(marks[0].width - 32.82) < 1e-9, marks[0].width)
            compare(findAll(f, "eosPacificBar").length, 0)
            verify(!findAll(f, "eosPacificTriangle")[0].visible)
            compare(findAll(f, "eosPacificNumeral").map(function (n) { return n.text }), ["12", "6"])
            var slots = findAll(f, "eosComplication")
            for (var i = 0; i < slots.length; i++)
                verify(FE.slotTypes(slots[i].shape, slots[i].supportedTypes) !== null, slots[i].slotId)
            shoot("pacific-info-1009.png")
            // always-on: the AP draws it; as stock the triangle and the capsules become outlines (3 px, the inside at
            // 30 %) and the hour hand its outline; the ticks, markers, numerals stay (dimmed); no second hand
            at(10, 9, true)
            f = load("035-pacific")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour").length, 0)
            cap = findAll(f, "eosPacificBar")[0].children[0]
            compare(cap.border.width, 2.98)
            fuzzyCompare(cap.color.a, 0.3, 0.002)
            compare(String(cap.border.color), String(Kit.ambientColor("#a2c2f7")))
            fuzzyCompare(findAll(f, "eosPacificTriangle")[0].t.r, 5.33, 1e-9)
            h = findAll(f, "eosPacificHourHand")[0].children[0]
            compare([h.border.width, String(h.color)], [3, "#00000000"])
            compare(findAll(f, "eosPacificMinuteHand")[0].w, 7 * Kit.HAND_AMBIENT_WIDTH)
            verify(!findAll(f, "eosPacificSecondHand")[0].visible)
            compare(findAll(f, "eosPacificMarker").length, 8)
            shoot("pacific-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/035-pacific.qml"), "Pacific")
        }

        // ---- A-10 (R7): Abstract ----
        function test_a10_abstract() {
            at(10, 9, false)
            top.wallClock = { time: new Date(2026, 10, 24, 10, 9, 36) }
            var f = load("036-abstract")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "styles", "seconds"])
            // the long list (51), Charcoal (index 50); Styles None (default), Numerals; Seconds on
            compare(f.eosOptions[0].values.length, 51)
            compare(f.opt("color"), "charcoal")
            compare(f.eosOptions[1].labels, ["None", "Numerals"])
            compare([f.opt("styles"), f.opt("seconds")], ["none", true])
            // one bulb (Center 74.5,120 units), empty by default (stock gives it no source)
            compare(activeSlots(f), ["center"])
            var c = slotOf(f, "center")
            compare([c.x, c.y, c.width, c.defaultSource], [149, 240, 86, "empty"])
            verify(FE.slotTypes(c.shape, c.supportedTypes) !== null)
            // the hour: Analog's bar in the colour (#616161)
            var h = findAll(f, "eosAbstractHourHand")[0]
            compare([h.rotation, h.children[0].width, h.children[0].height, h.children[0].y], [304.5, 30, 130, -115])
            compare(String(h.children[0].color), "#616161")
            // the minute: a white capsule 12.2 px across from r 118 to 163.1, at the minute's angle
            var m = findAll(f, "eosAbstractMinute")[0]
            fuzzyCompare(m.rotation, 57.6, 1e-9)
            var mc = m.children[0]
            compare([mc.width, mc.radius, mc.y], [12.22, 6.11, -163.14])
            verify(Math.abs(mc.height - 45.14) < 1e-9, mc.height)
            compare(String(mc.color), "#ffffff")
            // the seconds: a 23 px dot on r 176.5 in the second tone (#A0A3AB), no hand and no middle
            var s = findAll(f, "eosAbstractSecond")[0]
            verify(s.visible)
            compare(s.rotation, 216)
            compare([s.children[0].width, s.children[0].y], [23, -188])
            compare(String(s.children[0].color), "#a0a3ab")
            var p = s.children[0].mapToItem(top, 11.5, 11.5)
            verify(Math.abs(p.x - (192 - 176.5 * Math.sin(Math.PI / 5))) < 0.01 && Math.abs(p.y - (192 + 176.5 * Math.cos(Math.PI / 5))) < 0.01,
                   p.x + "," + p.y)
            compare(findAll(f, "eosAbstractNumeral").length, 0)
            shoot("abstract-1009.png")
            // a one-tone colour: the dot in its light tone (glx 15's dot is gly 4, coloured by glz 7 with gdo.d(): the
            // light ramp, else the second tone; Mint e #CCFFED; preview_maniinvolo.png has Pear's light #E5FFC5)
            f.eosStyle = { color: "mint" }
            compare(String(findAll(f, "eosAbstractSecond")[0].children[0].color), "#ccffed")
            // Numerals: 1 ... 12 upright in #BDC1C6 (Roboto Medium 23 px), their ink middles on the bitmap's
            f.eosStyle = { styles: "numerals" }
            var nums = findAll(f, "eosAbstractNumeral")
            compare(nums.length, 12)
            compare([nums[0].font.pixelSize, nums[0].font.weight, String(nums[0].color)], [23, Font.Medium, "#bdc1c6"])
            bigProbe.font = nums[9].font
            var r = bigProbe.tightBoundingRect("10")
            var mid = nums[9].mapToItem(top, r.x + r.width / 2, Kit.DIGIT_CENTER * 23)
            verify(Math.abs(mid.x - 48) < 0.6 && Math.abs(mid.y - 105) < 0.01, "10 at " + mid.x + "," + mid.y)
            shoot("abstract-numerals-1009.png")
            // always-on: the AP draws it; as stock the hour bar its 3 px outline, the minute capsule as wide, the
            // numerals stay (dimmed), no seconds dot
            at(10, 9, true)
            f = load("036-abstract", { styles: "numerals" })
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour").length, 0)
            h = findAll(f, "eosAbstractHourHand")[0].children[0]
            compare([h.border.width, String(h.color)], [3, "#00000000"])
            compare(String(h.border.color), String(Kit.ambientColor("#616161")))
            compare(findAll(f, "eosAbstractMinute")[0].w, 12.22)
            verify(!findAll(f, "eosAbstractSecond")[0].visible)
            compare(findAll(f, "eosAbstractNumeral").length, 12)
            shoot("abstract-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/036-abstract.qml"), "Abstract")
        }

        // ---- A-10 (R11): Dial ----
        // the middle of a numeral's ink (a Text whose ink the face centres on its parent's origin) on the screen
        function inkMiddle(t) {
            bigProbe.font = t.font
            var r = bigProbe.tightBoundingRect(t.text)
            return t.mapToItem(top, r.x + r.width / 2, Kit.DIGIT_CENTER * t.font.pixelSize)
        }
        function test_a10_dial() {
            failOnWarning(/./)
            at(10, 9, false)
            top.wallClock = { time: new Date(2026, 10, 24, 10, 9, 36) }
            var f = load("037-dial")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "styles", "seconds"])
            // the 35, Pear (index 18); Styles None, Numerals I (default), Numerals II, Numerals III; Seconds on
            compare(f.eosOptions[0].values.length, 35)
            compare(f.eosOptions[0].values[18], "pear")
            compare(f.opt("color"), "pear")
            compare(f.eosOptions[1].labels, ["None", "Numerals I", "Numerals II", "Numerals III"])
            compare([f.opt("styles"), f.opt("seconds")], ["numerals1", true])
            // four bulbs (Left 29.84,73.85 Top 74.5,30.18 Right 119.16,73.85 Bottom 74.5,119.5 units, 43 across): Weather,
            // Health, Date and month, Steps
            compare(activeSlots(f), ["bottom", "left", "right", "top"])
            var want = { left: [59.68, 147.7, "weather"], top: [149, 60.36, "health"], right: [238.32, 147.7, "datemonth"],
                         bottom: [149, 239, "steps"] }
            for (var id in want) {
                var s = slotOf(f, id)
                verify(Math.abs(s.x - want[id][0]) < 1e-9 && Math.abs(s.y - want[id][1]) < 1e-9, id + " at " + s.x + "," + s.y)
                compare([s.width, s.height, s.shape, s.defaultSource], [86, 86, "bulb", want[id][2]])
                verify(FE.slotTypes(s.shape, s.supportedTypes) !== null, id)
            }
            // the hour (gma.m = glx 8): a hollow capsule 30 px across from 15 px behind the middle to 115 px, a 3 px
            // outline in the colour (Pear #C7FF81), black at 40 % inside
            var h = findAll(f, "eosDialHourHand")[0]
            compare(h.rotation, 304.5)
            var cap = h.children[0]
            compare([cap.width, cap.height, cap.y, cap.radius, cap.border.width], [30, 130, -115, 15, 3])
            compare(String(cap.border.color), "#c7ff81")
            compare(String(cap.color), "#66000000")
            // the minute (gma.c = glx 11): a white capsule floating near the rim, 12.2 px across from r 118 to 163.1
            var m = findAll(f, "eosDialMinute")[0]
            verify(Math.abs(m.rotation - 57.6) < 1e-9, m.rotation)
            compare([m.children[0].width, m.children[0].radius, m.children[0].y], [12.22, 6.11, -163.14])
            verify(Math.abs(m.children[0].height - 45.14) < 1e-9, m.children[0].height)
            compare(String(m.children[0].color), "#ffffff")
            // the seconds (gma.g = glx 15): a 23 px dot going round on r 176.5 in the light tone (Pear #E5FFC5)
            var sec = findAll(f, "eosDialSecond")[0]
            verify(sec.visible)
            compare(sec.rotation, 216)
            compare([sec.children[0].width, sec.children[0].radius, sec.children[0].y], [23, 11.5, -188])
            compare(String(sec.children[0].color), "#e5ffc5")
            // Numerals I (tickstyle_wrap_i): 00, 05 ... 55, grey (#BDC1C6, untinted), Roboto Medium 23 px, each one's ink
            // middle on r 179 at its minute, turned along the rim: the tops out from 10 to 2 o'clock, in from 4 to 8
            var nums = findAll(f, "eosDialNumeral")
            compare(nums.map(function (n) { return n.text }).join(), "00,05,10,15,20,25,30,35,40,45,50,55")
            compare([nums[0].font.pixelSize, nums[0].font.weight, String(nums[0].color)], [23, Font.Medium, "#bdc1c6"])
            compare(nums.map(function (n) { return n.parent.rotation }), [0, 30, 60, 90, -60, -30, 0, 30, 60, -90, -60, -30])
            for (var i = 0; i < 12; i++)
                near(inkMiddle(nums[i]), 192 + 179 * Math.sin(i * Math.PI / 6), 192 - 179 * Math.cos(i * Math.PI / 6), 0.6,
                     nums[i].text)
            compare([Kit.dialTurn(0), Kit.dialTurn(90), Kit.dialTurn(120), Kit.dialTurn(180), Kit.dialTurn(240),
                     Kit.dialTurn(270), Kit.dialTurn(330)], [0, 90, -60, 0, 60, -90, -30])
            shoot("dial-1009.png")
            // Numerals II (tickstyle_wrap_ii): 00, 10 ... 50 at their minutes
            f.eosStyle = { styles: "numerals2" }
            nums = findAll(f, "eosDialNumeral")
            compare(nums.map(function (n) { return n.text }).join(), "00,10,20,30,40,50")
            near(inkMiddle(nums[2]), 192 + 179 * Math.sin(2 * Math.PI / 3), 192 - 179 * Math.cos(2 * Math.PI / 3), 0.6, "20")
            compare(nums[2].parent.rotation, -60)
            // Numerals III (tickstyle_numerals_iv, Abstract's): 1 ... 12 upright where the bitmap has them
            f.eosStyle = { styles: "numerals3", color: "ocean" }
            nums = findAll(f, "eosDialNumeral")
            compare(nums.map(function (n) { return n.text }).join(), "1,2,3,4,5,6,7,8,9,10,11,12")
            compare(nums.map(function (n) { return n.parent.rotation }).filter(function (r) { return r !== 0 }).length, 0)
            near(inkMiddle(nums[9]), 48, 105, 0.6, "10")
            near(inkMiddle(nums[2]), 367.5, 191, 0.6, "3")
            compare(String(findAll(f, "eosDialNumeral")[0].color), "#bdc1c6")
            // the colour follows: Ocean's outline #A2C2F7 and its light tone #C0D8FF
            compare(String(findAll(f, "eosDialHourHand")[0].children[0].border.color), "#a2c2f7")
            compare(String(findAll(f, "eosDialSecond")[0].children[0].color), "#c0d8ff")
            shoot("dial-numerals3-1009.png")
            f.eosStyle = { styles: "none" }
            compare(findAll(f, "eosDialNumeral").length, 0)
            // always-on: the AP draws it (no hub items); as stock the hollow hour hand stays (its outline, dimmed by the
            // kit), the minute capsule as wide, the numerals stay (dimmed), no seconds dot
            at(10, 9, true)
            f = load("037-dial")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour").length, 0)
            cap = findAll(f, "eosDialHourHand")[0].children[0]
            compare([cap.width, cap.border.width], [30, 3])
            compare(String(cap.border.color), String(Kit.ambientColor("#c7ff81")))
            compare(findAll(f, "eosDialMinute")[0].children[0].width, 12.22)
            compare(String(findAll(f, "eosDialMinute")[0].children[0].color), String(Kit.ambientColor("#ffffff")))
            verify(!findAll(f, "eosDialSecond")[0].visible)
            nums = findAll(f, "eosDialNumeral")
            compare(nums.length, 12)
            compare(String(nums[0].color), String(Kit.ambientColor("#bdc1c6")))
            shoot("dial-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/037-dial.qml"), "Dial")
        }

        // ---- A-10 (R11): Shapes ----
        function marksShown(f) {
            return findAll(f, "eosShapesMark").filter(function (m) { return m.visible }).map(function (m) { return m.n })
        }
        function test_a10_shapes() {
            failOnWarning(/./)
            at(10, 9, false)
            top.wallClock = { time: new Date(2026, 10, 24, 10, 9, 36) }
            var f = load("038-shapes")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "layout"])
            // its own seven colourways (shapes_colorway: Default, Pomelo, Limoncello, Jade, Ocean, Almond, Flamingo),
            // Default; Layout Hours (default), Cardinal
            compare(f.eosOptions[0].labels, ["Default", "Pomelo", "Limoncello", "Jade", "Ocean", "Almond", "Flamingo"])
            compare(f.opt("color"), "shapes-default")
            compare(f.eosOptions[1].labels, ["Hours", "Cardinal"])
            compare(f.opt("layout"), "hours")
            // the kit's accent (the bulb's tint, the theme's seed) is the colourway's primary, its hour colour
            compare(String(f.accent), "#ea4335")
            // one bulb (Center 73.82,119.85 units): Health
            compare(activeSlots(f), ["center"])
            var c = slotOf(f, "center")
            verify(Math.abs(c.x - 147.64) < 1e-9 && Math.abs(c.y - 239.7) < 1e-9, c.x + "," + c.y)
            compare([c.width, c.height, c.shape, c.defaultSource], [86, 86, "bulb", "health"])
            verify(FE.slotTypes(c.shape, c.supportedTypes) !== null)
            // twelve marks, each in its hour's colour (gpo a: color01 ... color12), its middle where the Lottie rests
            compare(marksShown(f), [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12])
            var want = { 1: [276.81, 45.47, "#1e8e3e"], 2: [344.1, 103.9, "#fdd663"], 3: [365.61, 192, "#d93025"],
                         4: [339.34, 277.43, "#8ab4f8"], 5: [277.03, 342, "#9334e6"], 6: [191.63, 359.09, "#ffffff"],
                         7: [107.15, 338.96, "#81c995"], 8: [39.93, 280.07, "#f9ab00"], 9: [20.39, 192, "#f28b82"],
                         10: [43.64, 105.36, "#1a73e8"], 11: [105.6, 41.75, "#c58af9"], 12: [192.04, 19.17, "#c4c4c4"] }
            var marks = findAll(f, "eosShapesMark")
            for (var i = 0; i < marks.length; i++) {
                var w = want[marks[i].n]
                compare(String(marks[i].color), w[2], "colour of " + marks[i].n)
                near(marks[i].mapToItem(top, marks[i].cx, marks[i].cy), w[0], w[1], 0.6, "mark " + marks[i].n)
            }
            // the kinds: dots at 2, 8, 12, capsules at 1 and 7, rounded squares at 3 and 9 (9 turned 45 degrees), the
            // triangles, pentagons as paths; at 6 a plain ring (stock's mark there is its maker's)
            compare(marks.map(function (m) { return m.kind }).join(),
                    "capsule,dot,square,path,path,ring,capsule,dot,square,path,path,dot")
            // the hands: Analog's 30 px hour bar in the hour colour (#EA4335), a 7 px white minute hand with round ends
            // from 4 px behind the middle to 174 px, a 2 px second hand to 176 px and an 8 px dot in the second colour
            var h = findAll(f, "eosShapesHourHand")[0]
            compare([h.rotation, h.length, h.w, h.outline], [304.5, 100, 30, 0])
            compare(String(h.color), "#ea4335")
            var m = findAll(f, "eosShapesMinuteHand")[0]
            verify(Math.abs(m.rotation - 57.6) < 1e-9, m.rotation)
            var mb = m.children[0]
            compare([mb.width, mb.radius, mb.y, mb.height], [7, 3.5, -177.5, 185])
            compare(String(mb.color), "#ffffff")
            var s = findAll(f, "eosShapesSecondHand")[0]
            verify(s.visible)
            compare(s.rotation, 216)
            compare([s.children[0].width, s.children[0].y, s.children[0].height], [2, -177, 179])
            compare([s.children[1].width, s.children[1].radius], [8, 4])
            compare(String(s.children[0].color), "#fad2cf")
            compare(String(s.children[1].color), "#fad2cf")
            shoot("shapes-1009.png")
            // Cardinal: 12, 3, 6 and 9 alone
            f.eosStyle = { layout: "cardinal" }
            compare(marksShown(f), [3, 6, 9, 12])
            // another colourway: Ocean's hour #A2C2F7, second #2E5FB0, the shape at 5 #00BCD6
            f.eosStyle = { color: "ocean" }
            compare(marksShown(f).length, 12)
            compare(String(findAll(f, "eosShapesHourHand")[0].color), "#a2c2f7")
            compare(String(findAll(f, "eosShapesSecondHand")[0].children[0].color), "#2e5fb0")
            compare(String(findAll(f, "eosShapesMark").filter(function (x) { return x.n === 5 })[0].color), "#00bcd6")
            compare(String(f.accent), "#a2c2f7")
            shoot("shapes-ocean-1009.png")
            // always-on: the AP draws it (no hub items); the marks stay (dimmed by the kit), the hour bar its 3 px
            // outline (gma.j as Analog's), the minute dimmed, no second hand
            at(10, 9, true)
            f = load("038-shapes")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour").length, 0)
            compare(marksShown(f).length, 12)
            compare(String(findAll(f, "eosShapesMark")[1].color), String(Kit.ambientColor("#fdd663")))
            h = findAll(f, "eosShapesHourHand")[0]
            compare([h.w, h.outline], [30, 3])
            compare(String(h.color), String(Kit.ambientColor("#ea4335")))
            compare(String(findAll(f, "eosShapesMinuteHand")[0].children[0].color), String(Kit.ambientColor("#ffffff")))
            verify(!findAll(f, "eosShapesSecondHand")[0].visible)
            shoot("shapes-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/038-shapes.qml"), "Shapes")
        }

        // ---- A-10 (R11): Digital Bold ----
        function boldDigits(f) {
            return findAll(f, "eosBoldDigit")
        }
        // where stock draws digit i of "hhmm" (BoldDigitalTimeElement.a: centred on its advance, the pair's advances / 4
        // less 0.06 em from the middle; baselines 0.06625 and 0.68375 em below it), its ink's middle x and its baseline
        function stockPlace(text, i, cx, cy, s) {
            var g = Kit.GS_DIGITS.boldDigital.d
            var d = text[i], p = text[i % 2 === 0 ? i + 1 : i - 1]
            var off = (g[d][0] + g[p][0]) * s / 4 - 0.06 * s
            var adv = cx + (i % 2 === 0 ? -off : off)
            return { x: adv + ((g[d][1] + g[d][2]) / 2 - g[d][0] / 2) * s, y: cy + (i < 2 ? 0.06625 : 0.68375) * s }
        }
        function test_a10_digital_bold() {
            failOnWarning(/./)
            at(10, 9, false)
            var f = load("039-digital-bold")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "layout"])
            // its own six colourways (bolddigital_colorway, glc a-f), Pomelo; Layout Just Time (default), Radial
            compare(f.eosOptions[0].labels, ["Pomelo", "Melon", "Lime", "Spearmint", "Aqua", "Bubble Gum"])
            compare(f.opt("color"), "bold-pomelo")
            compare(f.eosOptions[1].labels, ["Just Time", "Radial"])
            compare(f.opt("layout"), "justtime")
            compare(String(f.accent), "#ffcbc9")
            // the theme's seed (gca.ad, BoldDigitalWatchFaceService.x()): the first tone, Bubble Gum's second
            compare(f.seedColor, "#ffcbc9")
            compare([Kit.boldDigitalSeed("bold-bubble-gum"), Kit.boldDigitalSeed("bold-aqua")], ["#ffd3ab", "#99f3ff"])
            // Just Time: no slot
            compare(activeSlots(f), [])
            // "hhmm": 10:09 is 1, 0 over 0, 9; the four tones (setColorway: j(), g(), e(), k() = b, c, e, d of glc a)
            var ds = boldDigits(f)
            compare(ds.map(function (d) { return d.text }).join(""), "1009")
            compare(ds.map(function (d) { return String(d.fill) }), ["#ffcbc9", "#f99586", "#fdb78f", "#ffcaed"])
            // the black outline (glh JUST_TIME: 8 units) round each digit, drawn before it, over the earlier ones
            compare(ds.map(function (d) { return [String(d.outline), d.outlineWidth] }),
                    [["#000000", 16], ["#000000", 16], ["#000000", 16], ["#000000", 16]])
            // each digit where stock's font puts it (172 px, centred on (192, 192)): its ink's middle and its baseline
            for (var i = 0; i < 4; i++) {
                var p = stockPlace("1009", i, 192, 192, 172)
                verify(Math.abs(ds[i].x - p.x) < 1e-6 && Math.abs(ds[i].y - p.y) < 1e-6, i + ": " + ds[i].x + "," + ds[i].y)
                // the drawn ink's middle is there (Outfit Black, widened to stock's ink width but a 1)
                var b = ds[i].inkBox()
                near(Qt.point(b.x + b.width / 2, 0), p.x, 0, 0.75, "ink of " + i)
                var g = Kit.GS_DIGITS.boldDigital.d[ds[i].text]
                if (ds[i].text !== "1")
                    verify(Math.abs(b.width - (g[2] - g[1]) * 172) < 1.5, "width of " + i + ": " + b.width)
            }
            // the preview's places (preview_bolddigital.png at 384 px): the 0 of the hours 177.6-293.6 x 78.4 down, the 9
            // 188-292 x; stock's 9 hangs 9 px below the baseline (its font's tail), ours stands on it (309.6)
            var b1 = ds[1].inkBox(), b3 = ds[3].inkBox()
            verify(Math.abs(b1.x - 177.6) < 4 && Math.abs(b1.x + b1.width - 293.6) < 4 && Math.abs(b1.y - 78.4) < 4, JSON.stringify(b1))
            verify(Math.abs(b3.x - 188) < 4 && Math.abs(b3.x + b3.width - 292) < 4 && Math.abs(b3.y + b3.height - 309.6) < 2, JSON.stringify(b3))
            shoot("digitalbold-1009.png")
            // 12 h keeps the leading zero ("hh"), 24 h is "HHmm"
            at(9, 5, false)
            compare(boldDigits(f).map(function (d) { return d.text }).join(""), "0905")
            at(18, 33, false, false)
            compare(boldDigits(f).map(function (d) { return d.text }).join(""), "1833")
            at(0, 7, false)
            compare(boldDigits(f).map(function (d) { return d.text }).join(""), "1207")
            at(10, 9, false)
            // Radial: 128 px on the circle (glj.b: centre 126, 192; r 116) filled with the first tone at 20 %, the outline
            // in that colour (12 px); three bulbs (Top 110,20 Center 132.5,74.5 Bottom 110,129 units)
            f.eosStyle = { layout: "radial", color: "bold-aqua" }
            compare(activeSlots(f), ["bottom", "center", "top"])
            var want = { top: [220, 40, "weather"], center: [265, 149, "datemonth"], bottom: [220, 258, "heartrate"] }
            for (var id in want) {
                var s = slotOf(f, id)
                compare([s.x, s.y, s.width, s.shape, s.defaultSource], [want[id][0], want[id][1], 86, "bulb", want[id][2]])
                verify(FE.slotTypes(s.shape, s.supportedTypes) !== null, id)
            }
            var circle = findAll(f, "eosBoldCircle")[0]
            verify(circle.visible)
            compare([circle.x, circle.y, circle.width], [10, 76, 232])
            compare(String(circle.color), Kit.dim("#99f3ff", 0.2))
            ds = boldDigits(f)
            compare(ds.map(function (d) { return String(d.fill) }), ["#99f3ff", "#a2c2f7", "#aeb4ff", "#9dffe8"])
            compare([String(ds[0].outline), ds[0].outlineWidth], [Kit.dim("#99f3ff", 0.2), 12])
            for (i = 0; i < 4; i++) {
                p = stockPlace("1009", i, 126, 192, 128)
                verify(Math.abs(ds[i].x - p.x) < 1e-6 && Math.abs(ds[i].y - p.y) < 1e-6, "radial " + i)
            }
            shoot("digitalbold-radial-1009.png")
            // always-on (gla 7): the digits are their outlines in the tones (2 units of Just Time, 1.5 of Radial) over a
            // black fill, no circle, dimmed by the kit's always-on look; the AP draws it (the digits are shapes, no hub
            // items)
            at(10, 9, true)
            f = load("039-digital-bold")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour").length, 0)
            ds = boldDigits(f)
            compare(ds.map(function (d) { return [String(d.fill), String(d.outline), d.outlineWidth] }),
                    [["#000000", Kit.ambientColor("#ffcbc9"), 4], ["#000000", Kit.ambientColor("#f99586"), 4],
                     ["#000000", Kit.ambientColor("#fdb78f"), 4], ["#000000", Kit.ambientColor("#ffcaed"), 4]])
            verify(!findAll(f, "eosBoldCircle")[0].visible)
            shoot("digitalbold-1009-ambient.png")
            f.eosStyle = { layout: "radial" }
            compare(boldDigits(f)[0].outlineWidth, 3)
            verify(!findAll(f, "eosBoldCircle")[0].visible)
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/039-digital-bold.qml"), "Digital Bold")
        }

        // ---- A-10 (R11): Rotation ----
        // a hand's text: its ends along the hand (px from the middle) and its reading direction (+1 outwards)
        function textSpan(f, name) {
            var t = findAll(f, name)[0]
            var a = t.mapToItem(t.parent, 0, t.height / 2), b = t.mapToItem(t.parent, t.width, t.height / 2)
            return { from: -a.y, to: -b.y, across: a.x }
        }
        function test_a10_rotation() {
            failOnWarning(/./)
            at(10, 9, false)
            top.wallClock = { time: new Date(2026, 10, 26, 10, 9, 36) }
            var f = load("040-rotation")
            compare(f.eosHubDrawn, false)
            compare(f.eosOptions.map(function (o) { return o.id }), ["color", "layout"])
            // rotation_colorway: its own six, then the 35 (41), Skyrise (index 1); Layout Max, Indices (default), Minimal
            compare(f.eosOptions[0].values.length, 41)
            compare(f.eosOptions[0].labels.slice(0, 7), ["Burnt Sage", "Skyrise", "Umber", "Rain Forest", "Neon Sage", "Ember",
                                                         "Graphite"])
            compare(f.opt("color"), "skyrise")
            compare(f.eosOptions[1].labels, ["Max", "Indices", "Minimal"])
            compare(f.opt("layout"), "indices")
            compare(activeSlots(f), [])
            // the theme's seed (gca.ad, RotationWatchFaceService.v(): color-b): Skyrise's d, the text colour of the 35
            compare(f.seedColor, "#90b6ff")
            compare(Kit.rotationColors("cloud").seed, "#ffffff")
            // Skyrise: the hour #D4DDFF with black text, the minute #323AFF with white text, the second #FD7272
            var h = findAll(f, "eosRotationHourHand")[0], m = findAll(f, "eosRotationMinuteHand")[0]
            var s = findAll(f, "eosRotationSecondHand")[0]
            compare([h.rotation, String(h.children[0].color)], [304.5, "#d4ddff"])
            verify(Math.abs(m.rotation - 57.6) < 1e-9, m.rotation)
            compare(String(m.children[0].color), "#323aff")
            compare([s.rotation, String(s.color)], [216, "#fd7272"])
            // the hands' sizes: the hour 38 px from 20 px behind to 130, the minute 22 px from 12 behind to 174
            compare([h.children[0].width, h.children[0].y, h.children[0].height, h.children[0].radius], [38, -130, 150, 19])
            compare([m.children[0].width, m.children[0].y, m.children[0].height, m.children[0].radius], [22, -174, 186, 11])
            // the texts: "MAY 24" on the hour (reading inwards at 10 o'clock, its outer end at 120 px), "THURSDAY" on the
            // minute (reading outwards at :09, its outer end at 155.6 px), centred across the hands
            var ht = findAll(f, "eosRotationHourText")[0], mt = findAll(f, "eosRotationMinuteText")[0]
            compare([ht.text, String(ht.color)], [Kit.rotationDateText(new Date(2026, 10, 26), Qt.locale()), "#000000"])
            // stock's best "MMMd" pattern: the month first in en_US, the day first in en_GB
            compare(Kit.rotationDateText(new Date(2026, 10, 26), Qt.locale("en_US")), "NOV 26")
            compare(Kit.rotationDateText(new Date(2026, 10, 26), Qt.locale("en_GB")), "26 NOV")
            compare([mt.text, String(mt.color)], ["THURSDAY", "#ffffff"])
            compare([ht.font.pixelSize, mt.font.pixelSize, ht.font.weight], [16, 16, Font.Black])
            var hs = textSpan(f, "eosRotationHourText"), ms = textSpan(f, "eosRotationMinuteText")
            verify(Math.abs(hs.from - 120) < 0.01 && hs.to < hs.from && Math.abs(hs.across) < 0.01, JSON.stringify(hs))
            verify(Math.abs(ms.to - 155.6) < 0.01 && ms.to > ms.from && Math.abs(ms.across) < 0.01, JSON.stringify(ms))
            compare([Kit.rotationOutward("minute", 10, 9), Kit.rotationOutward("hour", 10, 9), Kit.rotationOutward("minute", 4, 40),
                     Kit.rotationOutward("hour", 4, 40), Kit.rotationOutward("minute", 4, 35), Kit.rotationOutward("hour", 7, 0)],
                    [true, false, false, true, false, false])
            // the twelve indices at 30 % of #90B6FF, r 140.5-191.5, 7 px; the disc at the second hand (36 s: 7) in #323AFF
            // with a black 7
            var ticks = findAll(f, "eosRotationTick")
            compare(ticks.filter(function (t) { return t.visible }).length, 12)
            compare(String(ticks[0].children[0].color), Kit.dim("#90b6ff", 0.3))
            compare([ticks[0].children[0].width, ticks[0].children[0].y, ticks[0].children[0].height], [7, -191.5, 51])
            var disc = findAll(f, "eosRotationDisc")[0]
            verify(disc.visible)
            compare([disc.rotation, disc.numeral, String(disc.color)], [210, "7", "#323aff"])
            compare(Kit.rotationDiscHour(0), 0)
            compare(Kit.rotationDiscHour(58), 0)
            compare(Kit.rotationDiscHour(2), 0)
            compare(Kit.rotationDiscHour(3), 1)
            shoot("rotation-1009.png")
            // Max: four bulbs (Left 36,74 Top 74,36 Right 112,74 Bottom 74,112 units, 44 across)
            f.eosStyle = { layout: "max" }
            compare(activeSlots(f), ["bottom", "left", "right", "top"])
            var want = { left: [72, 148, "heartrate"], top: [148, 72, "weather"], right: [224, 148, "steps"], bottom: [148, 224, "health"] }
            for (var id in want) {
                var sl = slotOf(f, id)
                compare([sl.x, sl.y, sl.width, sl.shape, sl.defaultSource], [want[id][0], want[id][1], 88, "bulb", want[id][2]])
                verify(FE.slotTypes(sl.shape, sl.supportedTypes) !== null, id)
            }
            compare(findAll(f, "eosRotationTick").filter(function (t) { return t.visible }).length, 12)
            shoot("rotation-max-1009.png")
            // Minimal: no indices, the disc still goes round
            f.eosStyle = { layout: "minimal" }
            compare(findAll(f, "eosRotationTick").filter(function (t) { return t.visible }).length, 0)
            verify(findAll(f, "eosRotationDisc")[0].visible)
            // one of the 35 (Cloud): the hour the colour at 30 % (white text), the minute its light tone (black text), the
            // second its dark tone, the indices and the disc the colour
            f.eosStyle = { color: "cloud" }
            compare(String(findAll(f, "eosRotationHourHand")[0].children[0].color), Kit.dim("#e4e4e4", 0.3))
            compare(String(findAll(f, "eosRotationHourText")[0].color), "#ffffff")
            compare(String(findAll(f, "eosRotationMinuteHand")[0].children[0].color), "#c5c5c5")
            compare(String(findAll(f, "eosRotationMinuteText")[0].color), "#000000")
            compare(String(findAll(f, "eosRotationSecondHand")[0].color), "#b0b0b0")
            compare(String(findAll(f, "eosRotationDisc")[0].color), "#e4e4e4")
            shoot("rotation-cloud-1009.png")
            // 4:40: the minute's text reads inwards, the hour's outwards
            at(4, 40, false)
            f.eosStyle = {}
            ms = textSpan(f, "eosRotationMinuteText")
            hs = textSpan(f, "eosRotationHourText")
            verify(Math.abs(ms.from - 155.6) < 0.01 && ms.to < ms.from, JSON.stringify(ms))
            verify(Math.abs(hs.to - 120) < 0.01 && hs.to > hs.from, JSON.stringify(hs))
            // always-on: the AP draws it; the hands black with a 2 px outline (the hour 40 px wide to 132 px in #D4DDFF, the
            // minute 24 px wide to 176 px in the hour's colour: its own #323AFF is dark), the texts in the outlines'
            // colours, the indices stay, no disc, no second hand; dimmed by the kit
            at(10, 9, true)
            f = load("040-rotation")
            tryCompare(f, "blend", 1, 5000)
            compare(findAll(f, "eosHubHour").length, 0)
            h = findAll(f, "eosRotationHourHand")[0].children[0]
            compare([String(h.color), h.border.width, h.width, h.y], ["#000000", 2, 40, -132])
            compare(String(h.border.color), String(Kit.ambientColor("#d4ddff")))
            m = findAll(f, "eosRotationMinuteHand")[0].children[0]
            compare([String(m.color), m.border.width, m.width, m.y], ["#000000", 2, 24, -176])
            compare(String(m.border.color), String(Kit.ambientColor("#d4ddff")))
            compare(String(findAll(f, "eosRotationHourText")[0].color), String(Kit.ambientColor("#d4ddff")))
            compare(String(findAll(f, "eosRotationMinuteText")[0].color), String(Kit.ambientColor("#d4ddff")))
            compare(findAll(f, "eosRotationTick").filter(function (t) { return t.visible }).length, 12)
            verify(!findAll(f, "eosRotationDisc")[0].visible)
            verify(!findAll(f, "eosRotationSecondHand")[0].visible)
            shoot("rotation-1009-ambient.png")
            ld.source = ""
            at(10, 9, false)
            compare(FP.displayName("file:///usr/share/asteroid-launcher/watchfaces/040-rotation.qml"), "Rotation")
        }

        // ---- R12: the stock faces on their own background ----
        // a visible, opaque, black rectangle as large as the face (a black layer painted over the wallpaper)
        function fullBlack(item, w, h) {
            var found = []
            function walk(i) {
                if (!i || !i.visible)
                    return
                if (i.color !== undefined && i.border !== undefined && i.radius !== undefined && i.width >= w - 1
                        && i.height >= h - 1 && i.opacity > 0.99 && i.color.a > 0.99 && i.color.r < 0.02
                        && i.color.g < 0.02 && i.color.b < 0.02)
                    found.push(i)
                for (var k = 0; k < i.children.length; k++)
                    walk(i.children[k])
            }
            walk(item)
            return found
        }
        function test_r12_own_background() {
            var kit = ["018-modular", "019-list", "020-stacked", "021-classic", "022-large", "023-bold-numerals",
                       "024-step-ring", "025-words", "026-photo", "027-concentric", "028-big-time", "029-analog-arcs",
                       "030-adventure", "031-analog", "032-radial", "033-pilot-bold", "034-pilot", "035-pacific",
                       "036-abstract", "037-dial", "038-shapes", "039-digital-bold", "040-rotation"]
            for (var i = 0; i < kit.length; i++) {
                var f = load(kit[i])
                compare(f.eosOwnBackground, true, kit[i] + " draws its own background (no wallpaper behind it)")
                compare(fullBlack(f, f.width, f.height).length, 0, kit[i] + ": no full-screen black layer of its own")
                compare(FP.ownBackground("file:///usr/share/asteroid-launcher/watchfaces/" + kit[i] + ".qml"), true,
                        kit[i] + " in the picker")
            }
            ld.source = ""
            compare(FP.ownBackground("file:///usr/share/asteroid-launcher/watchfaces/017-contemporary-digital-rings.qml"),
                    false, "the upstream faces keep the wallpaper")
        }
    }
}
