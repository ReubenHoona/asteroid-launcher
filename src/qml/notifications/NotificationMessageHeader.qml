/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import org.asteroid.controls

/*
 * R8 B-04: the open card's header of a conversation, as stock CP3A's Message header (SysUI kql, made in
 * koi.java:560-650, drawn by grw.java ak():6611-6870). It takes the place of the app's icon, name and time
 * (the time section headers above the messages have the times): the people's pictures and the app's icon,
 * centred in the card's width. All sizes in dp (Theme.dp):
 *  - none (only the user's own messages): the app's icon alone (ai(): a 32 dp circle);
 *  - one: the person's picture in a 64 dp bound, cut as stock's pill (aj(): kjy with
 *    full_view_message_header_avatar_pill_radius / _bound_size = 28 / 64, turned -45 degrees:
 *    NotificationPicture.pill), then the app's icon, -2 dp apart (a Row spacedBy(-2), centred vertically);
 *  - two: a 42 dp picture, -6 dp, then a column (3 dp apart) of a 28 dp picture over the app's icon, the
 *    icon 14 dp from the column's start;
 *  - three: a 36 dp picture (15 dp above, 13 below), a column of a 28 dp picture (2 dp at each side, 4 below)
 *    over the app's icon, a 36 dp picture (15 above, 13 below);
 *  - four: a column (-1 dp, centred) of a row (4 dp apart) of the second and the third 28 dp pictures over a
 *    row (3 dp apart, centred vertically) of the first 36 dp picture, the app's icon and the fourth 36 dp one.
 * The pictures are round (ah(): CircleShape) but the one person's.
 *
 * Whose pictures (koi.java:560-650 and grw.aX): the conversation's senders other than the user, each once, in
 * message order (kxr.I); one in a one to one conversation, at most four in a group (kxr.N: a group, or two
 * senders). The first picture of a one to one conversation is its person's (image kind 1), the first of a
 * group the conversation's own (kind 2, the group's icon), the others the senders' (kind 3). Ours:
 * asteroid-btsyncd's x-asteroid-conversation-avatar (Gadgetbridge's <ha>: the group's icon, else the
 * notification's large icon) and the messages' a (<av>, the sender's picture, 96 px): a one to one
 * conversation shows its person's a, else the conversation's picture; a group the conversation's picture,
 * else its first sender's a, then the other senders' a. A person without a picture has stock's fallback (a
 * person on a plain shape: fallback_person_avatar; its colours are not traced: surfaceContainerHigh and
 * onSurfaceVariant). The files are asked for as the messages' pictures are (NotificationPicture), only while
 * the card is open; nothing of it shows in ambient (NotificationPicture hides its picture there).
 */
Item {
    id: mh
    objectName: "messageHeader"

    property QtObject notification
    // NotificationConversation's messages ({ s, t, me, a, ... }, oldest first) and whether it is a group
    property var messages: []
    property bool group: false
    // the app's icon disc: its accent and its glyph (NotificationText.accentOf / iconOf)
    property color accent: Theme.color.primary
    property string iconName: ""

    readonly property string conversationAvatar: {
        var h = notification && notification.hints ? notification.hints["x-asteroid-conversation-avatar"] : undefined
        return h ? String(h) : ""
    }
    // the header's pictures, in stock's order: a file each, "" for a person without one
    readonly property var avatars: pictures(messages, group, conversationAvatar)
    readonly property int count: avatars.length

    readonly property real iconSize: Theme.dp(32)

    // the senders other than the user, each once (by name), in message order, with the first picture each sent
    function senders(list) {
        var out = []
        var seen = {}
        for (var i = 0; i < (list ? list.length : 0); i++) {
            var m = list[i]
            if (!m || m.me || !m.s)
                continue
            if (seen[m.s] === undefined) {
                seen[m.s] = out.length
                out.push({ s: m.s, a: m.a || "" })
            } else if (!out[seen[m.s]].a && m.a) {
                out[seen[m.s]].a = m.a
            }
        }
        return out
    }
    function pictures(list, isGroup, own) {
        var people = senders(list)
        var n = Math.min(people.length, isGroup ? 4 : 1)
        var out = []
        for (var i = 0; i < n; i++)
            out.push(people[i].a)
        if (n > 0)
            out[0] = isGroup ? (own || people[0].a) : (people[0].a || own)
        return out
    }

    // the card gives the width; the height is the layout's
    implicitWidth: layout.item ? layout.item.width : 0
    implicitHeight: layout.item ? layout.item.height : 0

    // a picture of the header: round, or stock's pill (the one person's), with the fallback person
    component Avatar: Item {
        id: av
        property string path: ""
        property real size: Theme.dp(28)
        property bool pill: false
        readonly property alias picture: avPicture
        // the picture shows (else the fallback)
        readonly property bool loaded: avPicture.pictureState === 1
        readonly property alias fallback: avFallback
        // the pill's stadium (as NotificationPicture.pill), for the fallback
        readonly property real pillThickness: 2 * 0.4375 * size
        readonly property real pillLength: (size - pillThickness) * Math.SQRT2 + pillThickness
        objectName: "headerAvatar"
        width: size
        height: size

        // stock's fallback_person_avatar: a person on the picture's shape
        Item {
            id: avFallback
            objectName: "headerAvatarFallback"
            anchors.fill: parent
            visible: !av.loaded && (av.path === "" || avPicture.failed)
            Rectangle {
                objectName: "headerAvatarShape"
                anchors.centerIn: parent
                width: av.pill ? av.pillLength : parent.width
                height: av.pill ? av.pillThickness : parent.height
                radius: height / 2
                rotation: av.pill ? -45 : 0
                color: Theme.color.surfaceContainerHigh
            }
            Icon {
                anchors.centerIn: parent
                width: Math.round(av.size * 0.6)
                height: width
                name: "ios-contact"
                color: Theme.color.onSurfaceVariant
            }
        }
        NotificationPicture {
            id: avPicture
            width: av.size
            maxHeight: av.size
            radius: av.size / 2
            pill: av.pill
            picturePath: av.path
            pictureSize: "1x1"
            showError: false
        }
    }

    // the app's icon: a 32 dp circle in the app's accent, its glyph 3/4 of it
    component AppIcon: Rectangle {
        objectName: "headerAppIcon"
        width: mh.iconSize
        height: width
        radius: width / 2
        color: mh.accent
        Icon {
            anchors.centerIn: parent
            width: Math.round(mh.iconSize * 0.75)
            height: width
            name: mh.iconName
            color: Theme.color.onPrimary
        }
    }

    Loader {
        id: layout
        anchors.horizontalCenter: parent.horizontalCenter
        sourceComponent: mh.count === 0 ? noneLayout : mh.count === 1 ? oneLayout : mh.count === 2 ? twoLayout
                         : mh.count === 3 ? threeLayout : fourLayout
    }

    Component {
        id: noneLayout
        AppIcon {}
    }
    Component {
        id: oneLayout
        Row {
            spacing: Theme.dp(-2)
            Avatar { size: Theme.dp(64); pill: true; path: mh.avatars[0] }
            AppIcon { anchors.verticalCenter: parent.verticalCenter }
        }
    }
    Component {
        id: twoLayout
        Row {
            spacing: Theme.dp(-6)
            Avatar { size: Theme.dp(42); path: mh.avatars[0]; anchors.verticalCenter: parent.verticalCenter }
            Column {
                spacing: Theme.dp(3)
                Avatar { size: Theme.dp(28); path: mh.avatars[1] }
                AppIcon { x: Theme.dp(14) }
            }
        }
    }
    Component {
        id: threeLayout
        Row {
            Item {
                width: Theme.dp(36)
                height: Theme.dp(15) + Theme.dp(36) + Theme.dp(13)
                Avatar { y: Theme.dp(15); size: Theme.dp(36); path: mh.avatars[0] }
            }
            Column {
                Item {
                    width: Theme.dp(2) + Theme.dp(28) + Theme.dp(2)
                    height: Theme.dp(28) + Theme.dp(4)
                    Avatar { x: Theme.dp(2); size: Theme.dp(28); path: mh.avatars[1] }
                }
                AppIcon {}
            }
            Item {
                width: Theme.dp(36)
                height: Theme.dp(15) + Theme.dp(36) + Theme.dp(13)
                Avatar { y: Theme.dp(15); size: Theme.dp(36); path: mh.avatars[2] }
            }
        }
    }
    Component {
        id: fourLayout
        Column {
            spacing: Theme.dp(-1)
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.dp(4)
                Avatar { size: Theme.dp(28); path: mh.avatars[1] }
                Avatar { size: Theme.dp(28); path: mh.avatars[2] }
            }
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: Theme.dp(3)
                Avatar { size: Theme.dp(36); path: mh.avatars[0]; anchors.verticalCenter: parent.verticalCenter }
                AppIcon { anchors.verticalCenter: parent.verticalCenter }
                Avatar { size: Theme.dp(36); path: mh.avatars[3]; anchors.verticalCenter: parent.verticalCenter }
            }
        }
    }
}
