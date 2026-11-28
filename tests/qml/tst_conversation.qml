/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R5 B-04: the open card's conversation (NotificationConversation.qml) with the times and avatars asteroid-btsyncd
// passes (x-asteroid-messages: ts seconds, a the avatar's file): stock's time section headers (hfu.l / kha.b: the
// first message with a time and each one an hour or more after the one before; kls words: Now, %dm ago, the time,
// the weekday and time, the month, day and time) and the sender row's 18 dp round avatar, 4 dp before the name
// (grw.java am()); a run of the others' bubbles is cut where a minute passed (kha.d). Invented senders and texts
// only. The avatar picture is one of the image's face previews (read only through the -L root). MODE=st.
import QtQuick
import QtTest
import org.asteroid.controls
import LauncherTest
import "st/qml"

Item {
    id: top
    width: 384
    height: 520

    Rectangle { anchors.fill: parent; color: "black" }

    readonly property string avatarFile: "/usr/share/asteroid-launcher/watchfaces-preview/182/000-default-digital.png"
    // R8 B-04: more pictures (other previews of the image)
    readonly property string avatar2: "/usr/share/asteroid-launcher/watchfaces-preview/182/002-analog-70s-classic.png"
    readonly property string avatar3: "/usr/share/asteroid-launcher/watchfaces-preview/182/003-alternative-digital-2.png"
    readonly property string avatar4: "/usr/share/asteroid-launcher/watchfaces-preview/182/004-alternative-scifi.png"
    readonly property string groupPicture: "/usr/share/asteroid-launcher/watchfaces-preview/182/005-analog-circle-shades.png"

    QtObject {
        id: card
        property string summary: "Weekend plans"
        property var hints: ({})
    }

    Flickable {
        id: flick
        anchors.fill: parent
        contentHeight: conv.height + 40
        NotificationConversation {
            id: conv
            x: 24
            y: 20
            width: 336
            notification: card
        }
    }

    // R8 B-04: the whole open card's text with stock's Message header (NotificationMessageHeader), shown only by
    // the tests of the header
    QtObject {
        id: card2
        property string summary: "Test A"
        property string appName: "Chat"
        property string icon: "ios-chatbubbles-outline"
        property string appIcon: ""
        property string body: ""
        property var hints: ({})
    }
    Rectangle {
        id: fullBox
        anchors.fill: parent
        color: "black"
        visible: false
        z: 2
        NotificationText {
            id: full
            y: 40
            width: parent.width
            compact: false
            headerInset: Theme.dp(9)
            textInset: Theme.dp(9)
            notification: card2
            timestamp: "5m"
        }
    }

    TestCase {
        name: "Conversation"
        when: windowShown

        // now, in seconds; the messages are placed before it
        property real nowS: 0

        function set(list) {
            card.hints = { "x-asteroid-messages": JSON.stringify(list) }
            wait(60)
        }
        function bubbles() {
            var out = []
            for (var i = 0; i < conv.children.length; i++)
                if (conv.children[i].objectName === "bubble")
                    out.push(conv.children[i])
            return out
        }
        function init() {
            Backend.reset()
            Backend.confSet("/org/asteroidos/settings/use-12h-format", false)
            nowS = Math.floor(Date.now() / 1000)
        }

        function test_01_the_words_of_a_header() {
            var now = nowS * 1000
            compare(conv.sectionText(nowS - 10, now, false), "Now")
            compare(conv.sectionText(nowS - 5 * 60, now, false), "5m ago")
            compare(conv.sectionText(nowS - 59 * 60, now, false), "59m ago")
            var d = new Date((nowS - 3 * 3600) * 1000)
            compare(conv.sectionText(nowS - 3 * 3600, now, false), Qt.formatTime(d, "HH:mm"))
            compare(conv.sectionText(nowS - 3 * 3600, now, true), Qt.formatTime(d, "h:mm AP"))
            var d2 = new Date((nowS - 2 * 86400) * 1000)
            compare(conv.sectionText(nowS - 2 * 86400, now, false), Qt.formatDate(d2, "ddd") + " " + Qt.formatTime(d2, "HH:mm"))
            var d3 = new Date((nowS - 9 * 86400) * 1000)
            compare(conv.sectionText(nowS - 9 * 86400, now, false), Qt.formatDate(d3, "MMM d") + ", " + Qt.formatTime(d3, "HH:mm"))
        }

        function test_02_when_a_header_shows() {
            verify(conv.sectionShown(null, { ts: 100 }), "the first with a time")
            verify(!conv.sectionShown(null, { ts: 0 }), "no time, no header")
            verify(!conv.sectionShown({ ts: 100 }, { ts: 100 + 3599 }), "within the hour")
            verify(conv.sectionShown({ ts: 100 }, { ts: 100 + 3600 }), "an hour later")
            verify(conv.sectionShown({ ts: 0 }, { ts: 5000 }), "the one before had no time")
            // a run is cut where a minute passed
            verify(conv.sameRun({ me: false, s: "Alex", ts: 100 }, { me: false, s: "Alex", ts: 159 }))
            verify(!conv.sameRun({ me: false, s: "Alex", ts: 100 }, { me: false, s: "Alex", ts: 160 }))
            verify(conv.sameRun({ me: false, s: "Alex", ts: 0 }, { me: false, s: "Alex", ts: 500 }), "no time: as before")
            verify(!conv.sameRun({ me: true, s: "", ts: 100 }, { me: true, s: "", ts: 400 }))
        }

        function test_03_a_group_with_times_and_avatars() {
            set([{ s: "Alex", t: "Are we still on for Saturday?", ts: nowS - 2 * 3600, a: top.avatarFile },
                 { s: "Alex", t: "I can bring the map", ts: nowS - 2 * 3600 + 20, a: top.avatarFile },
                 { s: "Sam", t: "Yes, ten o'clock", ts: nowS - 2 * 3600 + 90 },
                 { s: "Me", t: "See you there", me: true, ts: nowS - 3 * 60 }])
            var b = bubbles()
            compare(b.length, 4)
            // headers: before the first, and before the last (more than an hour later)
            verify(b[0].sectioned)
            verify(!b[1].sectioned)
            verify(!b[2].sectioned)
            verify(b[3].sectioned)
            compare(b[3].section.text, "3m ago")
            compare(b[0].section.text, Qt.formatTime(new Date((nowS - 2 * 3600) * 1000), "HH:mm"))
            compare(b[0].section.horizontalAlignment, Text.AlignHCenter)
            // the sender rows: Alex with the avatar, Sam without (none sent); the run of Alex's two goes on
            verify(b[0].named)
            verify(b[0].hasAvatar)
            verify(b[1].joinedAbove)
            verify(!b[1].named)
            verify(b[2].named)
            verify(!b[2].hasAvatar)
            compare(b[0].avatar.width, Theme.dp(18))
            compare(b[0].avatar.radius, Theme.dp(9))
            tryVerify(function () { return b[0].avatar.pictureState === 1 }, 5000, "the avatar loaded")
            var nameX = b[0].sender.mapToItem(b[0], 0, 0).x
            var avX = b[0].avatar.mapToItem(b[0], 0, 0).x
            compare(nameX - avX, Theme.dp(18) + Theme.dp(4))
            // the header gaps: 2 dp above the first header, 8 dp above a later one
            compare(b[0].topGap, Theme.dp(2))
            compare(b[3].topGap, Theme.dp(8))
            // the avatars are no message pictures (the big picture of the card is not suppressed by them)
            compare(conv.picturePaths.length, 0)
            wait(200)
            grabImage(top).save("/tmp/r5ui-shots/b04-conversation.png")
        }

        function test_04_without_times_or_avatars_as_before() {
            set([{ s: "Alex", t: "hello" }, { s: "Alex", t: "again" }, { s: "Sam", t: "hi" }])
            var b = bubbles()
            compare(b.length, 3)
            for (var i = 0; i < 3; i++) {
                verify(!b[i].sectioned)
                verify(!b[i].hasAvatar)
            }
            verify(b[1].joinedAbove)
            compare(b[0].topGap, 0)
        }

        // ---- R8 B-04: stock's Message header in the open card (NotificationMessageHeader) ----

        function named(item, name, out) {
            out = out || []
            if (!item)
                return out
            if (item.objectName === name)
                out.push(item)
            for (var i = 0; i < item.children.length; i++)
                named(item.children[i], name, out)
            return out
        }
        // the card's text with these messages (and hints), the header's avatars in layout order
        function openFull(title, list, extra) {
            fullBox.visible = true
            card2.summary = title
            var h = { "x-asteroid-messages": JSON.stringify(list) }
            for (var k in (extra || {}))
                h[k] = extra[k]
            card2.hints = h
            wait(80)
            return named(full, "headerAvatar")
        }
        function header() { return named(full, "messageHeader")[0] }
        function appIcon() { return named(full, "headerAppIcon")[0] }
        function at(item) { return item.mapToItem(full, 0, 0) }
        function cleanup() {
            fullBox.visible = false
            card2.hints = {}
        }

        function test_05_whose_pictures() {
            var h = header()
            var msgs = [{ s: "Test A", a: "" }, { s: "Test Self", me: true, a: "/x/me" }, { s: "Test B", a: "/x/b" },
                        { s: "Test A", a: "/x/a" }, { s: "Test C", a: "" }, { s: "Test D", a: "/x/d" }, { s: "Test E", a: "/x/e" }]
            // the senders but the user, once each, in message order, the first picture each sent
            compare(JSON.stringify(h.senders(msgs).map(function (p) { return p.s + "=" + p.a })),
                    JSON.stringify(["Test A=/x/a", "Test B=/x/b", "Test C=", "Test D=/x/d", "Test E=/x/e"]))
            // a group: the conversation's picture first, then the second to the fourth sender's
            compare(JSON.stringify(h.pictures(msgs, true, "/x/group")), JSON.stringify(["/x/group", "/x/b", "", "/x/d"]))
            compare(JSON.stringify(h.pictures(msgs, true, "")), JSON.stringify(["/x/a", "/x/b", "", "/x/d"]))
            // one to one: the person's picture, else the conversation's
            compare(JSON.stringify(h.pictures([{ s: "Test A", a: "/x/a" }], false, "/x/large")), JSON.stringify(["/x/a"]))
            compare(JSON.stringify(h.pictures([{ s: "Test A", a: "" }], false, "/x/large")), JSON.stringify(["/x/large"]))
            // only the user's own messages: no picture, the app's icon alone
            compare(h.pictures([{ s: "Test Self", me: true, a: "/x/me" }], false, "/x/large").length, 0)
        }

        function test_06_one_person_the_pill_and_the_app_icon() {
            var av = openFull("Test A", [{ s: "Test A", t: "Are we still on?", a: top.avatarFile, ts: nowS - 120 },
                                       { s: "Test Self", t: "Yes", me: true, ts: nowS - 60 }])
            verify(full.messageHeader)
            verify(header().visible)
            // the app's name and the time are not in this header
            compare(named(full, "headerIcon")[0].visible, false)
            compare(av.length, 1)
            compare(av[0].size, Theme.dp(64))
            verify(av[0].pill)
            verify(av[0].picture.pill)
            compare(av[0].path, top.avatarFile)
            tryVerify(function () { return av[0].loaded }, 5000, "the picture loaded")
            verify(!av[0].fallback.visible)
            // the pill: a stadium 56 dp thick (2 x 28), as long as the 64 dp square's diagonal leaves room for
            compare(av[0].picture.pillThickness, Theme.dp(56))
            verify(Math.abs(av[0].picture.pillLength - (Theme.dp(8) * Math.SQRT2 + Theme.dp(56))) < 0.01)
            // the 32 dp app icon 2 dp over the picture's bound, centred on it; the whole centred in the card
            var icon = appIcon()
            compare(icon.width, Theme.dp(32))
            compare(at(icon).x, at(av[0]).x + Theme.dp(64) - Theme.dp(2))
            compare(at(icon).y + icon.height / 2, at(av[0]).y + Theme.dp(32))
            var left = at(av[0]).x, right = at(icon).x + icon.width
            verify(Math.abs((left + right) / 2 - full.width / 2) <= 0.5, "centred: " + left + " " + right)
            compare(header().height, Theme.dp(64))
            // the title stays centred under it
            verify(full.centredTitle)
            wait(150)
            grabImage(top).save("/tmp/r8a-shots/b04-header-one.png")
        }

        function test_07_one_person_without_a_picture() {
            // the conversation's own picture (Gadgetbridge's large icon)
            var av = openFull("Test A", [{ s: "Test A", t: "hello" }], { "x-asteroid-conversation-avatar": top.avatar2 })
            compare(av.length, 1)
            compare(av[0].path, top.avatar2)
            tryVerify(function () { return av[0].loaded }, 5000)
            // none at all: stock's fallback person on the pill's shape
            av = openFull("Test A", [{ s: "Test A", t: "hello" }])
            compare(av.length, 1)
            compare(av[0].path, "")
            verify(av[0].fallback.visible)
            var shape = named(av[0], "headerAvatarShape")[0]
            compare(shape.rotation, -45)
            compare(shape.height, Theme.dp(56))
            wait(100)
            grabImage(top).save("/tmp/r8a-shots/b04-header-fallback.png")
        }

        function test_08_two_people() {
            var av = openFull("Test Group", [{ s: "Test A", t: "Saturday?", a: top.avatarFile },
                                                { s: "Test B", t: "Yes", a: top.avatar3 }],
                              { "x-asteroid-conversation-avatar": top.groupPicture })
            compare(av.length, 2)
            // the group's picture 42 dp, -6 dp, a column (3 dp) of the second sender's 28 dp over the app's icon
            compare(av[0].path, top.groupPicture)
            compare(av[0].size, Theme.dp(42))
            verify(!av[0].pill)
            compare(av[0].picture.radius, Theme.dp(21))
            compare(av[1].path, top.avatar3)
            compare(av[1].size, Theme.dp(28))
            var icon = appIcon()
            compare(at(av[1]).x, at(av[0]).x + Theme.dp(42) - Theme.dp(6))
            compare(at(icon).x, at(av[1]).x + Theme.dp(14))
            compare(at(icon).y, at(av[1]).y + Theme.dp(28) + Theme.dp(3))
            compare(header().height, Theme.dp(28) + Theme.dp(3) + Theme.dp(32))
            // the 42 dp picture centred on the column
            compare(at(av[0]).y + Theme.dp(21), at(av[1]).y + header().height / 2)
            tryVerify(function () { return av[0].loaded && av[1].loaded }, 5000)
            wait(150)
            grabImage(top).save("/tmp/r8a-shots/b04-header-two.png")
        }

        function test_09_three_and_four_people() {
            var av = openFull("Test Group", [{ s: "Test A", t: "a", a: top.avatarFile }, { s: "Test B", t: "b", a: top.avatar3 },
                                                { s: "Test C", t: "c", a: top.avatar4 }])
            compare(av.length, 3)
            // no picture of the group: the first sender's; 36, 28 (2 dp each side, 4 below) over the icon, 36
            compare(av[0].path, top.avatarFile)
            compare([av[0].size, av[1].size, av[2].size].join(","), [Theme.dp(36), Theme.dp(28), Theme.dp(36)].join(","))
            var icon = appIcon()
            compare(at(av[0]).y, at(header()).y + Theme.dp(15))
            compare(at(av[1]).x, at(av[0]).x + Theme.dp(36) + Theme.dp(2))
            compare(at(icon).x, at(av[0]).x + Theme.dp(36))
            compare(at(icon).y, at(av[1]).y + Theme.dp(28) + Theme.dp(4))
            compare(at(av[2]).x, at(icon).x + Theme.dp(32))
            compare(header().height, Theme.dp(64))
            wait(150)
            grabImage(top).save("/tmp/r8a-shots/b04-header-three.png")
            // five senders: four pictures, the conversation's first, a missing one has the fallback
            av = openFull("Test Group", [{ s: "Test A", t: "a", a: top.avatarFile }, { s: "Test B", t: "b", a: top.avatar3 },
                                            { s: "Test C", t: "c" }, { s: "Test D", t: "d", a: top.avatar4 },
                                            { s: "Test E", t: "e", a: top.avatar2 }, { s: "Test Self", t: "f", me: true }],
                          { "x-asteroid-conversation-avatar": top.groupPicture })
            compare(av.length, 4)
            // layout order: the top row (second, third), then the first, the icon, the fourth
            compare(av[0].path, top.avatar3)
            compare(av[1].path, "")
            compare(av[2].path, top.groupPicture)
            compare(av[3].path, top.avatar4)
            compare([av[0].size, av[1].size, av[2].size, av[3].size].join(","),
                    [Theme.dp(28), Theme.dp(28), Theme.dp(36), Theme.dp(36)].join(","))
            verify(av[1].fallback.visible)
            icon = appIcon()
            compare(at(av[1]).x, at(av[0]).x + Theme.dp(28) + Theme.dp(4))
            compare(at(icon).x, at(av[2]).x + Theme.dp(36) + Theme.dp(3))
            compare(at(av[3]).x, at(icon).x + Theme.dp(32) + Theme.dp(3))
            compare(at(av[2]).y, at(av[0]).y + Theme.dp(28) - Theme.dp(1))
            // both rows centred on each other
            verify(Math.abs((at(av[0]).x + at(av[1]).x + Theme.dp(28)) / 2 - (at(av[2]).x + at(av[3]).x + Theme.dp(36)) / 2) <= 0.5)
            compare(header().height, Theme.dp(28) - Theme.dp(1) + Theme.dp(36))
            wait(150)
            grabImage(top).save("/tmp/r8a-shots/b04-header-four.png")
        }

        function test_10_where_the_default_header_stays() {
            // only the user's own messages: the app's icon alone, centred
            var av = openFull("Test A", [{ s: "Test Self", t: "On my way", me: true }])
            compare(av.length, 0)
            var icon = appIcon()
            verify(icon)
            compare(at(icon).x, (full.width - Theme.dp(32)) / 2)
            compare(header().height, Theme.dp(32))
            // no messages: the default header (icon, app name, time), no Message header
            card2.hints = {}
            card2.body = "A plain notification"
            wait(60)
            verify(!full.messageHeader)
            verify(!header().visible)
            compare(header().height, 0)
            verify(named(full, "headerIcon")[0].visible)
            // collapsed: always the default header
            fullBox.visible = true
            card2.hints = { "x-asteroid-messages": JSON.stringify([{ s: "Test A", t: "hi", a: top.avatarFile }]) }
            full.compact = true
            wait(60)
            verify(!full.messageHeader)
            verify(named(full, "headerIcon")[0].visible)
            full.compact = false
            card2.body = ""
        }
    }
}
