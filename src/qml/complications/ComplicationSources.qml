/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import Nemo.Configuration
import Nemo.DBus
import Nemo.Mce
import org.asteroid.launcher
// the shared condition map of the Weather app (condition key of an OpenWeatherMap id, weather-calendar-07)
import "file:///usr/share/asteroid-weather/icons.js" as WeatherIcons
import "../desktop.js" as Desktop
import "complications.js" as C
import "../home/ambient.js" as Ambient

/*
 * The watch face complications, as Wear OS's: a face names its slots (an
 * Item with objectName "eosComplication", its slotId, shape and default
 * data source; see ComplicationView.qml) and the launcher draws the data
 * source chosen for each slot in it, the same on every face. The choice
 * is per face and slot, in dconf
 * /org/asteroidos/watchface/complications/<face file name> as a list of
 * "slotId=source" strings (missing: the face's default; "empty": nothing).
 * A source is one of `all`, or "kind:parameter" for the three that need a
 * choice (`parameterised`): "worldclock:<zone>" (a time zone id of the tz
 * database: summer time included, A-13; a UTC offset such as "+0530" kept
 * from before still reads as a fixed offset), "countdown:2026-12-25" and
 * "app:asteroid-music" (a desktop file); the face editor asks for the
 * parameter.
 *
 * Power, as the tiles: the sources read and follow their data only while
 * "active" (the face, or the face editor, on the awake screen) and only
 * the sources a slot shows; nothing here has a timer. While inactive every
 * value stays as it was, so nothing on the face changes with the screen
 * off. In always-on only the date shows (ComplicationView): the sensor
 * hub's layout keeps the always-on picture until the next midnight, and
 * the date is the one complication that does not change before then.
 * The values that move with the clock (a countdown, the stopwatch, "in 45
 * min") are worked out from `now`, which the home screen ticks while the
 * face is awake; the rules are in complications.js.
 */
Item {
    id: sources
    visible: false

    property bool active: false
    // from the home screen: always-on, nightstand, 12 h
    property bool ambient: false
    // the sensor hub draws the always-on face (the AP sleeps through it): data
    // that changes in between is drawn '--' there (ambient-aod-11, ambient.js)
    property bool hubDrawn: false
    property bool nightstand: false
    property bool use12h: false
    // the wall clock of the faces (the date, the next event's end)
    property date now: new Date()
    // the unread notifications (the notification indicator's count) and the
    // launcher's apps (the app shortcut's name and icon)
    property int unread: 0
    property var apps: null
    // the World clock's time zones (src/worldzones.h, the context property worldZones; a test sets its own)
    property var zones: typeof worldZones !== "undefined" ? worldZones : null
    // a tap on a World clock slot (stock: the zone chooser of that complication, ACTION_CHOOSE_TIMEZONE)
    signal worldClockChooserRequested(string faceName, string slotId, string current)

    // the data sources, in the order of the face editor's list
    readonly property var all: ["empty", "date", "daymonth", "datemonth", "weekday", "timedate", "steps", "heartrate", "distance",
                                "calories", "floors", "azm", "exercisedays", "cardioload",
                                "battery", "phonebattery", "notifications", "health", "exercise", "weather", "uv", "precipitation",
                                "aqi", "sun", "moon", "nextevent", "alarm", "timer", "stopwatch", "media", "assistant", "map", "mapsearch"]
    // the sources that need a choice first (the face editor's second page)
    readonly property var parameterised: ["worldclock", "countdown", "app", "contact"]
    function kindOf(id) { return C.split(id).kind }
    function isSource(id) {
        var p = C.split(id)
        return all.indexOf(p.kind) >= 0 && p.param === "" || parameterised.indexOf(p.kind) >= 0 && p.param !== ""
    }
    function name(id) {
        var p = C.split(id)
        switch (p.kind) {
        //% "Empty"
        case "empty": return qsTrId("id-comp-empty")
        //% "Day and date"
        case "date": return qsTrId("id-comp-date")
        //% "Date"
        case "daymonth": return qsTrId("id-comp-day-month")
        //% "Date and month"
        case "datemonth": return qsTrId("id-comp-date-month")
        //% "Day of the week"
        case "weekday": return qsTrId("id-comp-weekday")
        //% "Time and date"
        case "timedate": return qsTrId("id-comp-time-date")
        //% "Steps"
        case "steps": return qsTrId("id-tile-steps")
        //% "Heart rate"
        case "heartrate": return qsTrId("id-tile-heart-rate")
        //% "Distance"
        case "distance": return qsTrId("id-comp-distance")
        //% "Calories"
        case "calories": return qsTrId("id-comp-calories")
        //% "Floors"
        case "floors": return qsTrId("id-comp-floors")
        //% "Active Zone Minutes"
        case "azm": return qsTrId("id-comp-azm")
        //% "Exercise days"
        case "exercisedays": return qsTrId("id-comp-exercise-days")
        //% "Cardio load"
        case "cardioload": return qsTrId("id-comp-cardio-load")
        //% "Battery"
        case "battery": return qsTrId("id-comp-battery")
        //% "Phone battery"
        case "phonebattery": return qsTrId("id-comp-phone-battery")
        //% "Notifications"
        case "notifications": return qsTrId("id-comp-notifications")
        //% "Health"
        case "health": return qsTrId("id-comp-health")
        //% "Exercise"
        case "exercise": return qsTrId("id-comp-exercise")
        //% "Weather"
        case "weather": return qsTrId("id-tile-weather")
        //% "UV Index"
        case "uv": return qsTrId("id-comp-uv")
        //% "Precipitation"
        case "precipitation": return qsTrId("id-comp-precipitation")
        //% "Air quality index"
        case "aqi": return qsTrId("id-comp-aqi")
        //% "Sunrise and sunset"
        case "sun": return qsTrId("id-comp-sun")
        //% "Moon phase"
        case "moon": return qsTrId("id-comp-moon")
        //% "Next event"
        case "nextevent": return qsTrId("id-comp-next-event")
        //% "Alarm"
        case "alarm": return qsTrId("id-tile-alarm")
        //% "Timer"
        case "timer": return qsTrId("id-tile-timer")
        //% "Stopwatch"
        case "stopwatch": return qsTrId("id-comp-stopwatch")
        //% "Media controls"
        case "media": return qsTrId("id-comp-media")
        //% "Assistant"
        case "assistant": return qsTrId("id-comp-assistant")
        //% "World clock"
        case "worldclock": return qsTrId("id-comp-world-clock")
        //% "Countdown to date"
        case "countdown": return qsTrId("id-comp-countdown")
        //% "App shortcut"
        case "app": return qsTrId("id-comp-app-shortcut")
        //% "Show map"
        case "map": return qsTrId("id-comp-show-map")
        //% "Search Maps"
        case "mapsearch": return qsTrId("id-comp-search-maps")
        //% "Favorite contact"
        case "contact": return qsTrId("id-comp-favorite-contact")
        }
        return id
    }

    // the source of a slot in a face's list ("slotId=source"), else its default
    function sourceOf(list, slotId, fallback) {
        var l = list || []
        for (var i = 0; i < l.length; i++) {
            var s = String(l[i])
            var at = s.indexOf("=")
            if (at > 0 && s.slice(0, at) === slotId) {
                var src = s.slice(at + 1)
                return isSource(src) ? src : fallback
            }
        }
        return fallback
    }
    // the list with slotId set to source
    function withSource(list, slotId, source) {
        var out = []
        var l = list || []
        for (var i = 0; i < l.length; i++)
            if (String(l[i]).indexOf(slotId + "=") !== 0)
                out.push(String(l[i]))
        out.push(slotId + "=" + source)
        out.sort()
        return out
    }
    function faceName(url) {
        return String(url).split("/").pop().replace(/\.qml$/, "")
    }
    function configKey(face) {
        return "/org/asteroidos/watchface/complications/" + face
    }

    // the slots of a face: its items named eosComplication, in tree order. A slot that
    // the face's layout does not have now says eosActive false (watchface-catalogue-10:
    // the Layout option): the editor does not list it; `all` keeps it (views are made for every slot)
    function slotsOf(item, out, all) {
        out = out || []
        if (!item)
            return out
        if (item.objectName === "eosComplication" && item.slotId !== undefined && (all === true || item.eosActive !== false))
            out.push(item)
        for (var i = 0; i < item.children.length; i++)
            slotsOf(item.children[i], out, all)
        return out
    }

    // a face loaded: a view in each of its slots
    function attach(face, url) {
        var name = faceName(url)
        var slots = slotsOf(face, [], true)
        for (var i = 0; i < slots.length; i++) {
            var has = false
            for (var c = 0; c < slots[i].children.length; c++)
                if (slots[i].children[c].objectName === "eosComplicationView")
                    has = true
            if (!has)
                viewComponent.createObject(slots[i], { slotItem: slots[i], faceName: name, sources: sources })
        }
        return slots.length
    }
    Component {
        id: viewComponent
        ComplicationView { }
    }

    // which sources the views show: only those read (by kind: "app:x" is "app")
    property var views: []
    property var demand: ({})
    function register(v) {
        if (views.indexOf(v) < 0)
            views.push(v)
        Qt.callLater(refreshDemand)
    }
    function unregister(v) {
        var i = views.indexOf(v)
        if (i >= 0)
            views.splice(i, 1)
        Qt.callLater(refreshDemand)
    }
    function refreshDemand() {
        var d = {}
        for (var i = 0; i < views.length; i++)
            if (views[i] && views[i].source && views[i].source !== "empty"
                    && !(views[i].slotItem && views[i].slotItem.eosActive === false))
                d[kindOf(views[i].source)] = true
        if (JSON.stringify(d) !== JSON.stringify(demand))
            demand = d
    }
    function wants(s) { return active && demand[s] === true }

    // the words of the next event, as the stock calendar complication says them
    function eventWords() {
        return {
            //% "None"
            none: qsTrId("id-comp-none"),
            //% "No events today"
            noEvents: qsTrId("id-comp-no-events-today"),
            //% "Now"
            now: qsTrId("id-comp-now"),
            //% "Today"
            today: qsTrId("id-comp-today"),
            //% "Tomorrow"
            tomorrow: qsTrId("id-comp-tomorrow"),
            //% "in %1 min"
            inMinutes: qsTrId("id-comp-in-minutes")
        }
    }

    // a source's data, as the view draws it. type: short (text), ranged (text and a ring: progress
    // 0..1), icon (an icon alone), weighted (elements: [{weight, color}]), smallimage (image: url).
    // text: a line's text; short: what fits in a round slot; caption: its small line above;
    // lead: the first part of text when a line draws it in the tint (the weekday); title and long: a
    // long slot's two lines; icon (iconTop: above the value, not in the ring's gap); color: the ring's
    // colour when it is not the face's tint; known false: no data (drawn "- -"); ambient: drawn in the
    // always-on screen (only the date)
    function base(o) {
        var d = { type: "short", text: "", short: "", caption: "", lead: "", title: "", long: "", icon: "", iconTop: false,
                  progress: -1, color: "", elements: [], image: "", letter: "", tileColor: "", known: true, ambient: false }
        for (var k in o)
            d[k] = o[k]
        return d
    }
    function dateInfo(kind, at) {
        var d = at !== undefined ? at : sources.now
        var loc = Qt.locale()
        var wd = C.upper(d.toLocaleString(loc, "ddd"))
        var mon = C.upper(d.toLocaleString(loc, "MMM"))
        switch (kind) {
        case "daymonth":
            return base({ text: wd + " " + C.pad2(d.getDate()), lead: wd, short: C.pad2(d.getDate()), caption: wd,
                          title: d.toLocaleString(loc, "dddd"), long: d.toLocaleString(loc, "d MMMM"),
                          icon: "ios-calendar-outline", iconTop: false, ambient: true })
        case "datemonth":
            return base({ text: mon + " " + C.pad2(d.getDate()), lead: mon, short: C.pad2(d.getDate()), caption: mon,
                          title: d.toLocaleString(loc, "MMMM"), long: d.toLocaleString(loc, "d MMMM"),
                          icon: "ios-calendar-outline", ambient: true })
        case "weekday":
            return base({ text: wd, short: wd, title: d.toLocaleString(loc, "dddd"), long: d.toLocaleString(loc, "d MMMM"),
                          icon: "ios-calendar-outline", ambient: true })
        }
        // date: the weekday in the tint, then the month and the day ("THU MAY 24"); a round slot has the
        // calendar icon, the month over the day
        return base({ text: wd + " " + mon + " " + d.getDate(), lead: wd, short: String(d.getDate()), caption: mon,
                      title: d.toLocaleString(loc, "dddd"), long: d.toLocaleString(loc, "d MMMM"),
                      icon: "ios-calendar-outline", iconTop: true, ambient: true })
    }

    // A source's data for the screen on screen: the always-on screen draws every
    // complication (stock: Pixel faces keep them in the AOD) in the face's dimmed
    // look, the ring's track only and no progress; where the sensor hub draws it,
    // what would go stale shows '--' (the developer guidance for ambient)
    function info(id) {
        var d = liveInfo(id)
        if (!sources.ambient)
            return d
        d.ambient = true
        if (Ambient.complicationStale(C.split(id).kind, sources.hubDrawn)) {
            d.text = "--"
            d.short = "--"
            d.caption = ""
            d.lead = ""
            d.long = "--"
            d.type = d.icon !== "" ? "short" : d.type
            d.progress = -1
            d.elements = []
            d.known = false
        }
        // no glyph by '--': an icon that shows a value (a battery level, a filled bell)
        // would say what the text does not (D60-03)
        if (d.text === "--")
            d.icon = ""
        return d
    }
    /* A source's preview data (N61-35): what the face picker's 10:09 picture of a favourite shows in its slots
     * (FacePreviewRenderer; ComplicationView with the face's eosPreviewTime). As the Wear OS 6 emulator's
     * pictures (S15-b, Utility at 10:09 on Thursday 24 May): the date sources on the picture's day, the steps
     * 5,275 and the heart rate 68; every other source as it is now. Nothing is read for it (no demand). */
    function previewInfo(id, at) {
        var p = C.split(id)
        switch (p.kind) {
        case "date":
        case "daymonth":
        case "datemonth":
        case "weekday":
            return dateInfo(p.kind, at)
        case "steps": {
            var goal = steps.goal > 0 ? steps.goal : 10000
            var count = Number(5275).toLocaleString(Qt.locale(), "f", 0)
            return base({ type: "ranged", text: count, short: count, title: qsTrId("id-tile-steps"), icon: "ios-walk",
                          progress: Math.min(1, 5275 / goal) })
        }
        case "heartrate":
            return base({ type: "ranged", text: "68", short: "68", title: qsTrId("id-tile-heart-rate"), icon: "ios-heart",
                          progress: C.clamp01((68 - 40) / 160) })
        }
        return liveInfo(id)
    }
    function liveInfo(id) {
        var p = C.split(id)
        var nodata = "- -"
        switch (p.kind) {
        case "date":
        case "daymonth":
        case "datemonth":
        case "weekday":
            return dateInfo(p.kind)
        case "timedate": {
            var t = C.timeParts(sources.now, sources.use12h)
            return base({ text: C.fmtTime(sources.now, sources.use12h) + " " + sources.now.toLocaleString(Qt.locale(), "ddd d"),
                          short: t.time, caption: t.marker, title: name("timedate"),
                          long: sources.now.toLocaleString(Qt.locale(), "ddd d MMM"), icon: "ios-time-outline" })
        }
        case "worldclock":
            return worldClockInfo(p.param)
        case "countdown": {
            var days = C.daysTo(sources.now, p.param)
            if (days === null)
                return base({ short: nodata, text: nodata, icon: "ios-calendar-outline", title: name("countdown"), known: false })
            //% "%1 d"
            var left = days < 0 ? nodata : qsTrId("id-comp-days-short").replace("%1", String(days))
            return base({ text: left, short: days < 0 ? nodata : String(days), caption: days < 0 ? "" : "d",
                          title: name("countdown"), long: p.param, icon: "ios-calendar-outline", known: days >= 0 })
        }
        case "steps":
            var count = steps.known ? steps.count.toLocaleString(Qt.locale(), "f", 0) : "--"
            return base({ type: steps.known && steps.goal > 0 ? "ranged" : "short", text: count, short: count,
                          //% "Steps"
                          title: qsTrId("id-tile-steps"), icon: "ios-walk",
                          progress: steps.known && steps.goal > 0 ? Math.min(1, steps.count / steps.goal) : -1,
                          known: steps.known })
        case "distance": {
            // steps x stride (the profile's height): the distance towards the distance of the step goal, in miles
            // or kilometres as stock's (vsv.java t()/u(): the account's UnitType, US = miles): the phone's unit system
            var dist = steps.known ? C.distanceText(steps.count, profileHeight.value, sources.imperial) : "--"
            return base({ type: steps.known && steps.goal > 0 ? "ranged" : "short", text: dist, short: dist,
                          caption: steps.known ? (sources.imperial ? "mi" : "km") : "",
                          title: name("distance"), icon: "ios-navigate",
                          progress: steps.known && steps.goal > 0 ? Math.min(1, steps.count / steps.goal) : -1,
                          known: steps.known })
        }
        case "calories":
        case "floors":
        case "azm":
            return fitInfo(p.kind)
        case "exercisedays":
            return exerciseDaysInfo()
        case "cardioload":
            return cardioLoadInfo()
        case "exercise":
            return base({ type: "icon", icon: "ios-run", title: name("exercise"), text: name("exercise") })
        case "heartrate":
            // stock's ranged heart rate (the range is not in readable code: 40-200 bpm)
            var bpm = heart.known ? String(heart.bpm) : "--"
            return base({ type: heart.known ? "ranged" : "short", text: bpm, short: bpm, title: qsTrId("id-tile-heart-rate"),
                          icon: "ios-heart", progress: heart.known ? C.clamp01((heart.bpm - 40) / 160) : -1, known: heart.known })
        case "battery": {
            // stock: the number alone ('82'), 'Battery: 82' for a long slot, a battery icon in four steps
            var known = battery.percent >= 0
            var pc = known ? String(battery.percent) : "--"
            return base({ type: known ? "ranged" : "short", text: pc, short: pc,
                          title: name("battery") + ": " + pc, long: name("battery") + ": " + pc,
                          // no level glyph without a level (D60-03)
                          icon: known ? C.batteryIcon(battery.percent, battery.charging) : "",
                          progress: known ? battery.percent / 100 : -1, known: known })
        }
        case "phonebattery":
            var lv = phone.known ? phone.level + "%" : "--"
            return base({ type: phone.known ? "ranged" : "short", text: lv, short: lv, title: name("phonebattery"),
                          icon: "ios-phone-portrait", progress: phone.known ? phone.level / 100 : -1, known: phone.known })
        case "notifications": {
            var n = sources.unread
            return base({ type: n > 0 ? "short" : "icon", text: String(n), short: String(n), title: name("notifications"),
                          long: String(n), icon: n > 0 ? "ios-notifications" : "ios-notifications-outline" })
        }
        case "health":
            return base({ type: "icon", icon: "ios-heart", title: name("health"), text: name("health") })
        case "weather":
            return weatherInfo()
        case "uv": {
            if (!(wx.uv >= 0))
                return base({ short: nodata, text: nodata, title: name("uv"), icon: "ios-sunny", known: false })
            var u = String(Math.round(wx.uv))
            return base({ type: "ranged", text: "UV " + u, short: "UV " + u, title: "UV", long: uvWord(wx.uv),
                          icon: "ios-sunny", progress: C.clamp01(wx.uv / 11) })
        }
        case "precipitation": {
            if (!(wx.pop >= 0))
                return base({ short: nodata, text: nodata, title: name("precipitation"), icon: "ios-umbrella", known: false })
            return base({ type: "ranged", text: Math.round(wx.pop) + "%", short: Math.round(wx.pop) + "%",
                          title: name("precipitation"), long: precipWord(wx.pop), icon: "ios-umbrella",
                          progress: C.clamp01(wx.pop / 100) })
        }
        case "aqi": {
            if (!(wx.aqi >= 0))
                return base({ short: nodata, text: nodata, title: name("aqi"), icon: "ios-leaf", known: false })
            return base({ type: "ranged", text: String(Math.round(wx.aqi)), short: String(Math.round(wx.aqi)),
                          title: name("aqi"), long: aqiWord(wx.aqi), icon: "ios-leaf", progress: C.clamp01(wx.aqi / 500) })
        }
        case "sun": {
            var s = sunNext()
            if (s === null)
                return base({ short: nodata, text: nodata, title: name("sun"), icon: "ios-sunny-outline", known: false })
            var at = new Date(s.at)
            var sp = C.timeParts(at, sources.use12h)
            var rem = s.at - sources.now.getTime()
            //% "Sunrise"
            var label = s.rise ? qsTrId("id-comp-sunrise")
                                 //% "Sunset"
                               : qsTrId("id-comp-sunset")
            // within the hour the countdown ('45m', 'Now') replaces the time, as the weather complication
            return base({ text: label + ": " + C.fmtTime(at, sources.use12h), short: rem <= 3600000 ? C.leftShort(rem) : sp.time,
                          caption: rem <= 3600000 ? "" : sp.marker, title: label, long: C.fmtTime(at, sources.use12h),
                          icon: s.rise ? "ios-sunny" : "ios-partly-sunny" })
        }
        case "moon": {
            var m = C.moonPhase(sources.now)
            var pct = Math.round(m.illumination * 100)
            return base({ text: pct + "%", short: pct + "%", title: name("moon"), long: moonWord(m.phase), icon: "ios-moon" })
        }
        case "nextevent": {
            var e = C.eventText(sources.now, agenda.ev, sources.use12h, eventWords())
            return base({ text: agenda.ev ? e.short + " " + e.long : e.short, short: e.short, title: e.title, long: e.long,
                          icon: "ios-calendar-outline", known: agenda.ev !== null })
        }
        case "alarm": {
            var ca = clockLoader.item
            var at2 = ca ? ca.nextAlarmMs : 0
            if (!at2)
                return base({ type: "icon", icon: "ios-alarm", title: name("alarm"), text: name("alarm"), known: false })
            var ad = new Date(at2)
            var ap = C.timeParts(ad, sources.use12h)
            return base({ text: C.fmtTime(ad, sources.use12h), short: ap.time, caption: ap.marker, title: name("alarm"),
                          long: C.fmtTime(ad, sources.use12h), icon: "ios-alarm" })
        }
        case "timer": {
            var ct = clockLoader.item
            var rest = ct && ct.countdownEnd > 0 ? ct.countdownEnd - sources.now.getTime() : 0
            if (rest <= 0)
                return base({ type: "icon", icon: "ios-timer", title: name("timer"), text: name("timer"), known: false })
            return base({ text: C.clockText(rest), short: C.clockText(rest), title: name("timer"), long: C.clockText(rest), icon: "ios-timer" })
        }
        case "stopwatch": {
            var ms = stopwatchMs()
            if (ms <= 0)
                return base({ type: "icon", icon: "ios-stopwatch", title: name("stopwatch"), text: name("stopwatch"), known: false })
            return base({ text: C.clockText(ms), short: C.clockText(ms), title: name("stopwatch"), long: C.clockText(ms), icon: "ios-stopwatch" })
        }
        case "media": {
            var md = mediaLoader.item
            //% "Nothing playing"
            var idle = qsTrId("id-comp-nothing-playing")
            var has = md && md.present
            return base({ type: "icon", icon: "ios-musical-notes", text: has ? md.title : idle, short: "",
                          title: has ? md.artist : name("media"), long: has ? md.title : idle, known: has })
        }
        case "assistant":
            return base({ type: "icon", icon: "ios-mic", title: name("assistant"), text: name("assistant"), long: name("assistant") })
        case "app": {
            var ap2 = appItem(p.param)
            return base({ type: "icon", icon: ap2 && ap2.iconId ? ap2.iconId : "ios-apps", title: ap2 && ap2.title ? ap2.title : name("app"),
                          text: ap2 && ap2.title ? ap2.title : name("app"), long: ap2 && ap2.title ? ap2.title : name("app"),
                          known: ap2 !== null })
        }
        case "map": {
            // stock Maps' "Show map" (MapsLocationComplicationDataSourceService): an icon, the map at the watch's place
            var mp = appItem("asteroid-map")
            return base({ type: "icon", icon: mp && mp.iconId ? mp.iconId : "ios-map", title: name("map"), text: name("map"),
                          long: name("map") })
        }
        case "mapsearch":
            // stock Maps' "Search Maps" (MapsSearchComplicationDataSourceService, ICON): the search glyph
            // (search_icon), "Search Maps" (search_complication_title)
            return base({ type: "icon", icon: "ios-search", title: name("mapsearch"), text: name("mapsearch"),
                          long: name("mapsearch") })
        case "contact":
            return contactInfo(p.param)
        }
        return base({ known: false })
    }

    /* Favorite contact (A-16), as Google Contacts' ContactsComplicationProviderService: SMALL_IMAGE (PHOTO) of the
     * chosen contact, the photo when the Contacts module has it cached, else the letter on its colour (the Contacts
     * app's monogram); the content description is the name. The slot keeps the contact as
     * "contact:<JSON { k: key, n: name }>" (the Contact tile's way, tile-contact): the face needs no list to draw it. */
    function contactOf(param) {
        try {
            var o = JSON.parse(decodeURIComponent(String(param)))
            return o && o.k ? { key: String(o.k), name: String(o.n || "") } : null
        } catch (e) {
            return null
        }
    }
    function contactParam(key, contactName) {
        return encodeURIComponent(JSON.stringify({ k: String(key), n: String(contactName || "") }))
    }
    function contactInfo(param) {
        var c = contactOf(param)
        if (!c)
            return base({ type: "icon", icon: "ios-contact", title: name("contact"), text: name("contact"), known: false })
        var cs = contactLoader.item
        var photo = cs ? cs.photoOf(c.key, cs.photoRevision) : ""
        var letter = cs ? cs.letterOf(c.name) : ""
        if (photo === "" && letter === "")
            return base({ type: "icon", icon: "ios-contact", title: c.name, text: c.name, long: c.name })
        return base({ type: "smallimage", image: photo, letter: letter, tileColor: cs ? cs.colorOf(c.name) : "",
                      title: c.name, text: c.name, long: c.name, icon: "ios-contact" })
    }

    /* Today's energy burned, floors and Active Zone Minutes (M4 WO-10), as the Fitbit offloadable Calories, Floors and
     * AZM complications (OffloadableCaloriesComplicationDataSourceService, ...Floors..., ...AZM...: the number, a ring
     * towards the day's goal, stock's default goals; their icons): the Health app's numbers (sensorlogd's day
     * summary, HealthSource.qml); '- -' until read */
    function fitInfo(kind) {
        var nodata = "- -"
        var h = healthLoader.item
        var v = h ? h.valueOf(kind) : -1
        var icon = kind === "calories" ? "eos-health-energy" : kind === "floors" ? "eos-health-floors" : "eos-health-azm"
        if (!(v >= 0))
            return base({ short: nodata, text: nodata, title: name(kind), icon: icon, known: false })
        var t = Number(v).toLocaleString(Qt.locale(), "f", 0)
        return base({ type: "ranged", text: t, short: t, title: name(kind), long: t, icon: icon,
                      progress: Math.min(1, v / C.FIT_GOALS[kind]) })
    }
    /* Today's cardio load (R5 E-09), as the Fitbit Cardio load complication (CardioLoadComplicationDataSourceService,
     * the offloadable one too: "%d cardio load" 0x7f140148): the number, a ring towards the top of the day's target
     * once there is one (sensorlogd's HealthMetricsLoader.cardioLoad, HealthSource.qml); '- -' until read */
    function cardioLoadInfo() {
        var nodata = "- -"
        var h = healthLoader.item
        var v = h ? h.cardio : -1
        if (!(v >= 0))
            return base({ short: nodata, text: nodata, title: name("cardioload"), icon: "ms-monitor_heart", known: false })
        var t = Number(v).toLocaleString(Qt.locale(), "f", 0)
        var high = h.cardioHigh
        return base({ type: high > 0 ? "ranged" : "short", text: t, short: t, title: name("cardioload"), long: t,
                      icon: "ms-monitor_heart", progress: high > 0 ? Math.min(1, v / high) : -1 })
    }
    /* The days of this week with a workout (M4 WO-10), as the Fitbit Exercise days complication (WEIGHTED_ELEMENTS:
     * an element a day of the goal, the days done in the tint, the count in the middle; '%1$d of %2$d days') */
    function exerciseDaysInfo() {
        var nodata = "- -"
        var h = healthLoader.item
        var done = h ? h.exerciseDays : -1
        var goal = C.FIT_GOALS.exercisedays
        if (!(done >= 0))
            return base({ short: nodata, text: nodata, title: name("exercisedays"), icon: "eos-exercise", known: false })
        //% "%1 of %2 days"
        var of = qsTrId("id-comp-days-of").arg(done).arg(goal)
        return base({ type: "weighted", text: String(done), short: String(done), title: name("exercisedays"), long: of,
                      icon: "eos-exercise", elements: C.exerciseDayElements(done, goal) })
    }

    /* World clock (A-13), as stock's WorldClockProviderService (SHORT_TEXT): the text is the zone's time
     * now (its offset at this moment: summer time included), "10:10AM" in 12 h when it fits, "10:10" in
     * 24 h; the title (our caption) the zone's short code; the content description "World clock London"
     * (our long slot: the city over the time). A UTC offset kept from before reads as a fixed offset. */
    function worldClockInfo(param) {
        var nodata = "- -"
        var off = null, code = "", city = ""
        var z = sources.zones
        if (z && z.isZone(param)) {
            var m = z.offsetMinutes(param, sources.now.getTime())
            if (m > -100000) {
                off = m
                code = z.code(param)
                city = z.city(param)
            }
        } else {
            off = C.offsetMinutes(param)
            if (off !== null)
                code = C.offsetCode(off)
        }
        if (off === null)
            return base({ short: nodata, text: nodata, icon: "ms-language", title: name("worldclock"), known: false })
        var wc = C.inOffset(sources.now, off)
        var loc = Qt.locale()
        var t = C.worldClockText(wc, sources.use12h, loc.amText, loc.pmText)
        return base({ text: t + " " + code, short: t, caption: code, title: city !== "" ? city : name("worldclock"),
                      long: t, icon: "ms-language" })
    }

    // where a tap on a slot goes, as the stock complications open their app
    function open(id, fromItem) {
        var p = C.split(id)
        switch (p.kind) {
        case "worldclock":
            // stock: no world clock app here, so the zone chooser of this complication (ACTION_CHOOSE_TIMEZONE)
            worldClockChooserRequested(fromItem && fromItem.faceName !== undefined ? String(fromItem.faceName) : "",
                                       fromItem && fromItem.slotItem ? String(fromItem.slotItem.slotId) : "", p.param)
            break
        // the Health app on the metric's page (stock: Today at its DETAILS route, as the steps one)
        case "calories":
            openRequest.value = "energy@" + Date.now()
            desktop.launchByName("asteroid-health", fromItem)
            break
        case "floors":
            openRequest.value = "floors@" + Date.now()
            desktop.launchByName("asteroid-health", fromItem)
            break
        case "azm":
            openRequest.value = "azm@" + Date.now()
            desktop.launchByName("asteroid-health", fromItem)
            break
        case "exercisedays":
            // stock: TodayRoute.Details("EXERCISE") (xnz.java), the Health app's Exercise days page
            openRequest.value = "exercise@" + Date.now()
            desktop.launchByName("asteroid-health", fromItem)
            break
        case "cardioload":
            // stock: the Cardio load details (fitbit://cl_l2), the Health app's Cardio load page
            openRequest.value = "cardioload@" + Date.now()
            desktop.launchByName("asteroid-health", fromItem)
            break
        case "steps":
            // Today at DETAILS for its own metric, as the heart rate one
            openRequest.value = "steps@" + Date.now()
            desktop.launchByName("asteroid-health", fromItem)
            break
        case "distance":
            openRequest.value = "steps@" + Date.now()
            desktop.launchByName("asteroid-health", fromItem)
            break
        case "exercise":
            desktop.launchByName("asteroid-exercise", fromItem)
            break
        case "heartrate":
            openRequest.value = "heartrate@" + Date.now()
            desktop.launchByName("asteroid-health", fromItem)
            break
        case "health":
            desktop.launchByName("asteroid-health", fromItem)
            break
        case "weather":
        case "uv":
        case "precipitation":
        case "aqi":
        case "sun":
            desktop.launchByName("asteroid-weather", fromItem)
            break
        case "date":
        case "daymonth":
        case "datemonth":
        case "weekday":
        case "timedate":
        case "countdown":
            desktop.launchByName("asteroid-calendar", fromItem)
            break
        case "nextevent":
            // the calendar on that event (it reads the request as the health app's)
            if (agenda.ev)
                calendarRequest.value = "event:" + agenda.ev.start.getTime() + "@" + Date.now()
            desktop.launchByName("asteroid-calendar", fromItem)
            break
        case "battery":
            // Settings > Battery > Battery Saver: the request is "<route>@<ms>" (CR-16), the route as Settings
            // names it; the launcher starts Settings itself, so MainScreen leaves this value alone
            var saverRequest = "battery_saver@" + Date.now()
            Desktop.ownSettingsRequest = saverRequest
            settingsRequest.value = saverRequest
            desktop.launchByName("asteroid-settings", fromItem)
            break
        case "phonebattery":
            desktop.launchByName("asteroid-settings", fromItem)
            break
        case "notifications":
            if (desktop.openNotificationStream)
                desktop.openNotificationStream()
            break
        case "alarm":
            desktop.launchByName("asteroid-alarmclock", fromItem)
            break
        case "timer":
            desktop.launchByName("asteroid-timer", fromItem)
            break
        case "stopwatch":
            desktop.launchByName("asteroid-stopwatch", fromItem)
            break
        case "media":
            desktop.launchByName("asteroid-music", fromItem)
            break
        case "assistant":
            if (Desktop.compositorRoot && Desktop.compositorRoot.openAssistant)
                Desktop.compositorRoot.openAssistant("")
            break
        case "app":
            desktop.launchByName(p.param, fromItem)
            break
        case "map":
            // stock: the map at the watch's place (Maps' dispatch, user-action 12): the Map app's start page
            desktop.launchByName("asteroid-map", fromItem)
            break
        case "mapsearch":
            // stock: Maps' dispatch (user-action 11, tap_action 2) opens its home scrolled to the search
            // (SCROLL_POSITION_CATEGORY_SEARCH, que.java:158, uon.java:61-66); the Map app's open request
            // "search" (its contract CR-36: /map/open "<what>@<ms>") opens its search over its home
            mapRequest.value = "search@" + Date.now()
            desktop.launchByName("asteroid-map", fromItem)
            break
        case "contact": {
            // stock: the contact (ContactComplicationTapActivity): the Contacts app on it, as the Contact tile does
            var ct = contactOf(p.param)
            if (ct)
                contactsRequest.value = "contact:" + ct.key + "@" + Date.now()
            desktop.launchByName("asteroid-contacts", fromItem)
            break
        }
        }
    }
    ConfigurationValue { id: contactsRequest; key: "/org/asteroidos/contacts/ui/open"; defaultValue: "" }
    ConfigurationValue { id: mapRequest; key: "/map/open"; defaultValue: "" }
    // the Favorite contact's photo cache and the editor's list (only while a slot shows a contact or the editor lists them)
    property bool contactsListed: false
    Loader {
        id: contactLoader
        active: sources.demand.contact === true || sources.contactsListed
        source: "ContactSource.qml"
    }
    readonly property var contactSource: contactLoader.item
    ConfigurationValue { id: openRequest; key: "/org/asteroidos/health/ui/open"; defaultValue: "" }
    ConfigurationValue { id: calendarRequest; key: "/org/asteroidos/calendar/ui/open"; defaultValue: "" }
    ConfigurationValue { id: settingsRequest; key: "/org/asteroidos/settings/ui/open"; defaultValue: "" }

    // ---- the sources ------------------------------------------------------

    // steps so far today (asteroid-sensorlogd's log), against the daily goal
    // no log for today yet (the morning before the first steps) is 0 steps, as the Steps tile and
    // stock's step complication show it, not 'no data'
    QtObject {
        id: steps
        readonly property bool known: true
        readonly property int count: stepsLog.hasData ? stepsLog.lastValue : 0
        readonly property int goal: stepsGoal.value
    }
    HealthLog { id: stepsLog; sensor: "stepCounter"; buckets: 1; active: sources.wants("steps") || sources.wants("distance") }
    ConfigurationValue { id: profileHeight; key: "/org/asteroidos/health/profile/height-cm"; defaultValue: 0 }
    // miles or kilometres: the phone's unit system (asteroid-btsyncd, R5 E-35), else the locale's (Exercise, Health)
    ConfigurationValue {
        id: units
        key: "/org/asteroidos/settings/imperial-units"
        defaultValue: Qt.locale().measurementSystem !== Locale.MetricSystem
    }
    readonly property bool imperial: units.value === true || units.value === "true"
    ConfigurationValue { id: stepsGoal; key: "/org/asteroidos/ux/steps-goal"; defaultValue: 10000 }

    // today's energy, floors and Active Zone Minutes and this week's Exercise days (sensorlogd's QML plugin),
    // made while a slot shows one of them (M4 WO-10)
    Loader {
        id: healthLoader
        active: sources.demand.calories === true || sources.demand.floors === true || sources.demand.azm === true
                || sources.demand.exercisedays === true || sources.demand.cardioload === true
        source: "HealthSource.qml"
    }
    Binding { target: healthLoader.item; property: "wantsCardio"; value: sources.demand.cardioload === true; when: healthLoader.item !== null }
    Binding { target: healthLoader.item; property: "now"; value: sources.now; when: healthLoader.item !== null }
    Binding {
        target: healthLoader.item; property: "wantsDay"; when: healthLoader.item !== null
        value: sources.demand.calories === true || sources.demand.floors === true || sources.demand.azm === true
    }
    Binding { target: healthLoader.item; property: "wantsWeek"; value: sources.demand.exercisedays === true; when: healthLoader.item !== null }
    Binding { target: healthLoader.item; property: "active"; value: sources.active; when: healthLoader.item !== null }

    // the latest heart rate logged today
    QtObject {
        id: heart
        readonly property bool known: heartLog.hasData
        readonly property int bpm: heartLog.lastValue
    }
    HealthLog { id: heartLog; sensor: "heartrateMonitor"; buckets: 1; active: sources.wants("heartrate") }

    // the watch's battery (mce), taken while a slot shows it, with the screen off and in
    // always-on too: the always-on face shows the number (stock Pixel faces keep their
    // complications there; D60-03). mce sends the level, nothing is polled.
    QtObject {
        id: battery
        property int percent: -1
        property bool charging: false
        readonly property bool on: sources.demand.battery === true
        function take() {
            percent = mceLevel.percent
            charging = mceState.value === MceBatteryState.Charging
        }
        onOnChanged: if (on) take()
    }
    MceBatteryLevel { id: mceLevel; onPercentChanged: if (battery.on) battery.take() }
    // (its value's change signal is stateChanged)
    MceBatteryState { id: mceState; onStateChanged: if (battery.on) battery.take() }

    // the phone's battery, as asteroid-btsyncd last heard it (the quick
    // settings' phone toggle shows the same)
    QtObject {
        id: phone
        property bool connected: false
        property int level: -1
        readonly property bool known: connected && level >= 0
        // while a slot shows it, as the watch's battery (the bus signals keep it); asked
        // again at each screen on, as before
        readonly property bool on: sources.demand.phonebattery === true
        onOnChanged: if (on) ask()
        function ask() {
            phoneDBus.typedCall("Connected", [], function (c) { phone.connected = c }, function () { phone.connected = false })
            phoneDBus.typedCall("BatteryLevel", [], function (l) { phone.level = l }, function () { phone.level = -1 })
        }
    }
    onActiveChanged: if (active && phone.on) phone.ask()
    /* What the always-on face shows that the sensor hub cannot keep current
     * (D60-03): the battery values while a slot shows them, whole percent. A
     * new one rebuilds the hub's layout (AmbientController.hubLayoutInputs) at
     * the next AP wakeup, so between wakeups the number may lag by a percent
     * or two, never '--'. */
    readonly property string hubValues: (battery.on ? battery.percent + (battery.charging ? "+" : "") : "")
                                        + "/" + (phone.on ? (phone.known ? phone.level : -1) : "")
    DBusInterface {
        id: phoneDBus
        bus: DBus.SessionBus
        service: "org.asteroidos.btsyncd"
        path: "/org/asteroidos/btsyncd/phone"
        iface: "org.asteroidos.btsyncd.Phone"
        signalsEnabled: phone.on
        function rcConnectedChanged(connected: bool) {
            if (phone.on)
                phone.connected = connected
        }
        function rcBatteryChanged(level: int, charging: bool) {
            if (phone.on)
                phone.level = level
        }
    }

    // the weather the phone sent (asteroid-btsyncd / eos-weather in dconf
    // /org/asteroidos/weather): the extended forecast when there is one (the
    // current temperature, today's low and high, UV, chance of rain, air
    // quality, the sun times), else the five days of the old characteristics
    // (today's high stands for the temperature)
    QtObject {
        id: wx
        property bool known: false
        property real cur: 0
        property real lo: 0
        property real hi: 0
        property int code: 0
        property real uv: -1
        property real pop: -1
        property real aqi: -1
        property string city: ""
        property var today: null
        property var tomorrow: null
        readonly property bool on: sources.wants("weather") || sources.wants("uv") || sources.wants("precipitation")
                                   || sources.wants("aqi") || sources.wants("sun")
        onOnChanged: if (on) take()
        function take() {
            var ext = C.parseExtended(extended.value)
            var now = new Date(sources.now.getTime())
            var d0 = ext ? C.dayOf(ext, now) : null
            today = d0
            tomorrow = ext ? C.dayOf(ext, C.startOfDay(now, 1)) : null
            city = cityName.value
            uv = -1; pop = -1; aqi = -1
            if (ext && ext.now && ext.now.c !== undefined) {
                known = true
                cur = ext.now.c
                code = ext.now.code || 0
                lo = d0 && d0.lo !== undefined ? d0.lo : cur
                hi = d0 && d0.hi !== undefined ? d0.hi : cur
                uv = ext.now.uv !== undefined ? ext.now.uv : (d0 && d0.uv !== undefined ? d0.uv : -1)
                pop = ext.now.pop !== undefined ? ext.now.pop : (d0 && d0.pop !== undefined ? d0.pop : -1)
                aqi = ext.aqi && ext.aqi.index !== undefined ? ext.aqi.index : -1
                return
            }
            // the phone sends five days from the day of its last update
            var s0 = new Date(day0Stamp.value * 1000)
            s0.setHours(0, 0, 0, 0)
            var t0 = new Date(sources.now.getTime())
            t0.setHours(0, 0, 0, 0)
            var offset = Math.round((t0 - s0) / 86400000)
            var day = offset >= 0 && offset < 5 ? weatherDays.itemAt(offset) : null
            known = day0Stamp.value > 0 && day !== null
            if (!known)
                return
            hi = day.high - 273
            lo = day.low - 273
            cur = hi
            code = day.owm
        }
    }
    Repeater {
        id: weatherDays
        model: 5
        delegate: Item {
            readonly property int high: highValue.value
            readonly property int low: lowValue.value
            readonly property int owm: idValue.value
            ConfigurationValue { id: highValue; key: "/org/asteroidos/weather/day" + index + "/max-temp"; defaultValue: 273; onValueChanged: if (wx.on) wx.take() }
            ConfigurationValue { id: lowValue; key: "/org/asteroidos/weather/day" + index + "/min-temp"; defaultValue: 273; onValueChanged: if (wx.on) wx.take() }
            ConfigurationValue { id: idValue; key: "/org/asteroidos/weather/day" + index + "/id"; defaultValue: 0; onValueChanged: if (wx.on) wx.take() }
        }
    }
    ConfigurationValue { id: day0Stamp; key: "/org/asteroidos/weather/timestamp-day0"; defaultValue: 0; onValueChanged: if (wx.on) wx.take() }
    ConfigurationValue { id: extended; key: "/org/asteroidos/weather/extended"; defaultValue: ""; onValueChanged: if (wx.on) wx.take() }
    ConfigurationValue { id: fahrenheit; key: "/org/asteroidos/settings/use-fahrenheit"; defaultValue: false }
    ConfigurationValue { id: cityName; key: "/org/asteroidos/weather/city-name"; defaultValue: "" }
    // the phone's position (asteroid-btsyncd), for the sun when the forecast has no sun times; 999: unknown
    ConfigurationValue { id: latitude; key: "/org/asteroidos/weather/phone-location/latitude"; defaultValue: 999 }
    ConfigurationValue { id: longitude; key: "/org/asteroidos/weather/phone-location/longitude"; defaultValue: 999 }

    function weatherInfo() {
        var nodata = "- -"
        if (!wx.known)
            return base({ short: nodata, text: nodata, title: wx.city, icon: "ios-cloud-outline", known: false })
        // stock: the current temperature, the ring its place between today's low and high in the
        // ramp colours, 'N° Condition' for a long slot
        var tp = C.degrees(wx.cur, fahrenheit.value)
        var progress = wx.hi > wx.lo ? C.clamp01((wx.cur - wx.lo) / (wx.hi - wx.lo)) : -1
        var word = conditionWord(wx.code)
        return base({ type: progress >= 0 ? "ranged" : "short", text: tp, short: tp, title: wx.city,
                      long: word !== "" ? tp + " " + word : tp, icon: C.weatherIconName(WeatherIcons.keyForOwm(wx.code)),
                      progress: progress, color: progress >= 0 ? C.ramp(progress) : "" })
    }
    function conditionWord(code) {
        switch (C.conditionKey(code)) {
        //% "Thunderstorm"
        case "thunderstorm": return qsTrId("id-comp-wx-thunderstorm")
        //% "Drizzle"
        case "drizzle": return qsTrId("id-comp-wx-drizzle")
        //% "Rain"
        case "rain": return qsTrId("id-comp-wx-rain")
        //% "Snow"
        case "snow": return qsTrId("id-comp-wx-snow")
        //% "Fog"
        case "fog": return qsTrId("id-comp-wx-fog")
        //% "Clear"
        case "clear": return qsTrId("id-comp-wx-clear")
        //% "Partly cloudy"
        case "partlycloudy": return qsTrId("id-comp-wx-partly-cloudy")
        //% "Cloudy"
        case "cloudy": return qsTrId("id-comp-wx-cloudy")
        }
        return ""
    }
    function uvWord(uv) {
        switch (C.uvLabel(uv)) {
        //% "Low"
        case "low": return qsTrId("id-comp-low")
        //% "Mod."
        case "moderate": return qsTrId("id-comp-mod")
        //% "High"
        case "high": return qsTrId("id-comp-high")
        }
        //% "Extreme"
        return qsTrId("id-comp-extreme")
    }
    function precipWord(pop) {
        switch (C.precipLabel(pop)) {
        //% "None"
        case "none": return qsTrId("id-comp-none")
        //% "Slight"
        case "slight": return qsTrId("id-comp-slight")
        //% "Chance"
        case "chance": return qsTrId("id-comp-chance")
        //% "Likely"
        case "likely": return qsTrId("id-comp-likely")
        }
        //% "Rain"
        return qsTrId("id-comp-wx-rain")
    }
    function aqiWord(index) {
        switch (C.aqiLabel(index)) {
        //% "Good"
        case "good": return qsTrId("id-comp-aqi-good")
        //% "Mod."
        case "moderate": return qsTrId("id-comp-mod")
        //% "Unhealthy"
        case "unhealthy": return qsTrId("id-comp-aqi-unhealthy")
        //% "V. Unhealthy"
        case "veryunhealthy": return qsTrId("id-comp-aqi-very-unhealthy")
        }
        //% "Hazardous"
        return qsTrId("id-comp-aqi-hazardous")
    }
    function moonWord(phase) {
        switch (phase) {
        //% "New moon"
        case 0: return qsTrId("id-comp-moon-new")
        //% "Waxing crescent"
        case 1: return qsTrId("id-comp-moon-waxing-crescent")
        //% "First quarter"
        case 2: return qsTrId("id-comp-moon-first-quarter")
        //% "Waxing gibbous"
        case 3: return qsTrId("id-comp-moon-waxing-gibbous")
        //% "Full moon"
        case 4: return qsTrId("id-comp-moon-full")
        //% "Waning gibbous"
        case 5: return qsTrId("id-comp-moon-waning-gibbous")
        //% "Last quarter"
        case 6: return qsTrId("id-comp-moon-last-quarter")
        }
        //% "Waning crescent"
        return qsTrId("id-comp-moon-waning-crescent")
    }
    // the next sunrise or sunset, from the forecast's times, else the formula at the phone's position
    function sunNext() {
        var lat = Math.abs(latitude.value) <= 90 ? latitude.value : null
        var lon = Math.abs(longitude.value) <= 180 ? longitude.value : null
        return C.nextSun(sources.now, lat, lon, wx.today, wx.tomorrow)
    }

    // the next event of the next 24 hours (the phone's calendar, which
    // asteroid-btsyncd keeps in the calendar database), as the agenda tile
    QtObject {
        id: agenda
        // the occurrence: { start, end, title, allDay }, null when there is none
        property var ev: null
        property var endsAt: null
        readonly property bool on: sources.wants("nextevent")
        onOnChanged: if (on) take()
        function take() {
            var m = agendaLoader.item
            var now = sources.now
            var list = []
            for (var i = 0; m && i < m.count; i++) {
                var o = m.occurrence(i)
                if (o)
                    list.push(o)
            }
            ev = C.pickNext(now, list)
            endsAt = ev ? ev.end : null
        }
    }
    // the agenda is kept while a slot shows the next event (a query at every
    // screen on would be slower); read only while active
    Loader {
        id: agendaLoader
        active: sources.demand.nextevent === true
        source: "AgendaSource.qml"
        onLoaded: {
            item.now = sources.now
            if (agenda.on)
                agenda.take()
        }
    }
    Binding { target: agendaLoader.item; property: "now"; value: sources.now; when: agendaLoader.item !== null }
    Connections {
        target: agendaLoader.item
        function onUpdated() { if (agenda.on) agenda.take() }
    }

    // the next alarm and the running countdown (timed's alarms, as the alarm
    // and timer tiles read them), kept while a slot shows one of them
    Loader {
        id: clockLoader
        active: sources.demand.alarm === true || sources.demand.timer === true
        source: "ClockSource.qml"
        onLoaded: {
            item.now = sources.now
            if (sources.active)
                item.refresh()
        }
    }
    Binding { target: clockLoader.item; property: "active"; value: sources.active; when: clockLoader.item !== null }
    Binding { target: clockLoader.item; property: "now"; value: sources.now; when: clockLoader.item !== null }

    // what plays (the phone's player or the watch's)
    Loader {
        id: mediaLoader
        active: sources.demand.media === true
        source: "MediaSource.qml"
    }
    Binding { target: mediaLoader.item; property: "active"; value: sources.active; when: mediaLoader.item !== null }

    // the stopwatch app's state in dconf (it writes these: since boot is not needed, the wall clock is
    // enough for a face): the time the running lap started (ms, 0 stopped) and what ran before it (ms)
    ConfigurationValue { id: swStarted; key: "/org/asteroidos/stopwatch/started-at"; defaultValue: 0 }
    ConfigurationValue { id: swElapsed; key: "/org/asteroidos/stopwatch/elapsed"; defaultValue: 0 }
    function stopwatchMs() {
        return Number(swElapsed.value) + (Number(swStarted.value) > 0 ? Math.max(0, sources.now.getTime() - Number(swStarted.value)) : 0)
    }

    // an app of the launcher by its desktop file name (without .desktop), or null
    function appItem(name) {
        var m = sources.apps
        for (var i = 0; m && i < m.itemCount; i++) {
            var it = m.get(i)
            if (it && it.object)
                it = it.object
            if (it && it.filePath && it.filePath.split("/").pop() === name + ".desktop")
                return it
        }
        return null
    }

    // an event that ended, a new day: looked at once a minute, when the face
    // draws its minute anyway (the wall clock may tick every second)
    readonly property real minute: Math.floor(now.getTime() / 60000)
    onMinuteChanged: {
        if (agenda.on)
            agenda.take()
        if (wx.on)
            wx.take()
        if (clockLoader.item && sources.active)
            clockLoader.item.refresh()
    }
}
