/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import org.asteroid.controls
import "desktop.js" as Desktop
import "system/smartlinks.js" as Links

// The whole of a notification, as Wear OS opens a card: the app's icon,
// name and time, the title, and every line of the text (a conversation's
// messages, one per line, as asteroid-btsyncd writes them; opened, with
// asteroid-btsyncd's x-asteroid-messages, as Wear OS's message bubbles:
// NotificationConversation)
Column {
    id: nt

    property QtObject notification
    property string timestamp: ""
    property bool compact: false
    // Where the content sits in the card when it is open (the card gives the whole
    // width and its insets, NotificationCard headerInset / textInset); a collapsed
    // card keeps one padding for all, the card's (compact: both 0)
    property real headerInset: 0
    property real textInset: 0
    // the header's icon disc: 24 dp (the flat full view's is 45 px)
    property real iconSize: Theme.dp(24)
    // the pictures the conversation's bubbles show
    readonly property var bubblePictures: conversationView.visible ? conversationView.picturePaths : []
    // an open conversation: its title is centred and large (koi.java:104-118)
    readonly property bool centredTitle: !compact && conversationView.messages.length > 0
    // a group (other senders than the title): two title lines, else one
    readonly property bool group: conversationView.showSenders
    // title side padding: 4.6 % of the screen's width for a conversation
    // (VALUES.tsv full_view_conversation_title_padding), else the text inset
    readonly property real titleInset: centredTitle
        ? Math.max(textInset, Math.round(0.046 * (width + 2 * Theme.dp(10)))) : textInset
    // the sub text of the phone's notification (x-asteroid-subtext), only in the open card
    readonly property string subtext: {
        var h = notification && notification.hints ? notification.hints["x-asteroid-subtext"] : undefined
        return h ? String(h) : ""
    }

    spacing: 0

    function iconOf(n) {
        if (!n)
            return ""
        function none(s) { return s === "" || s === null || s === undefined }
        if (!none(n.icon)) return n.icon
        if (!none(n.appIcon)) return n.appIcon
        return "ios-mail-outline"
    }

    // The accent colour of the app's icon circle: the phone's hint when it
    // sends one (x-asteroid-accent-color, "RRGGBB"), else primary (kxr.java:48-230)
    function accentOf(n) {
        var h = n && n.hints ? n.hints["x-asteroid-accent-color"] : undefined
        var c = h ? String(h).replace("#", "") : ""
        return /^[0-9a-fA-F]{6}$/.test(c) ? "#" + c : Theme.color.primary
    }

    // A conversation card shows its newest lines when collapsed (stock shows the
    // newest message); a plain notification shows the start of its text
    readonly property bool conversation: {
        var h = notification && notification.hints ? notification.hints["x-asteroid-messages"] : undefined
        return h !== undefined && h !== null && String(h) !== ""
    }

    // R8 B-04: an open conversation has stock's Message header instead (SysUI kql: the people's pictures
    // and the app's icon, centred; no app name, no time): NotificationMessageHeader
    readonly property bool messageHeader: centredTitle

    // The header (E08-E10, grw.java:7450-7712): a 24 dp circle (iconSize) in the app's
    // accent with a glyph 3/4 of it (18 dp) in onPrimary, 6 dp, the app name (titleSmall,
    // onSurfaceVariant, takes the free width), 6 dp, the time (bodyMedium,
    // onSurfaceVariant, at the end: "Now", "5m", "2h", "1d", no dot)
    Item {
        id: header
        x: nt.headerInset
        width: parent.width - 2 * nt.headerInset
        visible: !nt.messageHeader
        height: visible ? iconCircle.height : 0
        readonly property real gap: Theme.dp(6)

        Rectangle {
            id: iconCircle
            objectName: "headerIcon"
            width: nt.iconSize
            height: width
            radius: width / 2
            color: nt.accentOf(nt.notification)
            Icon {
                anchors.centerIn: parent
                width: Math.round(nt.iconSize * 0.75)
                height: width
                name: nt.iconOf(nt.notification)
                color: Theme.color.onPrimary
            }
        }
        Label {
            id: appLabel
            x: iconCircle.width + header.gap
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, header.width - x - header.gap - timeLabel.width)
            elide: Text.ElideRight
            maximumLineCount: 1
            text: nt.notification ? nt.notification.appName : ""
            role: "titleSmall"
            color: Theme.color.onSurfaceVariant
        }
        Label {
            id: timeLabel
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: nt.timestamp
            role: "bodyMedium"
            color: Theme.color.onSurfaceVariant
        }
    }

    NotificationMessageHeader {
        id: messageHeaderView
        width: parent.width
        visible: nt.messageHeader
        height: visible ? implicitHeight : 0
        notification: nt.messageHeader ? nt.notification : null
        messages: nt.messageHeader ? conversationView.messages : []
        group: conversationView.showSenders
        accent: nt.accentOf(nt.notification)
        iconName: nt.iconOf(nt.notification)
    }

    // 2 dp between the header and the title (grw.java:6163-6190 padding top 2 dp)
    Item {
        width: 1
        height: titleLabel.visible ? Theme.dp(2) : 0
    }

    // The sub text (SubTextData): one line above the title, labelSmall (13 sp), tertiary
    // (the card's subtitle colour); not in a conversation
    Label {
        id: subtextLabel
        x: nt.textInset
        width: parent.width - 2 * nt.textInset
        readonly property bool wanted: !nt.compact && !nt.centredTitle && text.length > 0
        visible: wanted
        height: wanted ? implicitHeight : 0
        text: nt.subtext
        maximumLineCount: 1
        elide: Text.ElideRight
        role: "labelSmall"
        color: Theme.color.tertiary
    }

    // The title. Collapsed: titleMedium (16 sp on an 18 sp line, weight 550), tertiary, two
    // lines (collapsed_card_title_max_lines 2). Open: four lines, start aligned
    // (full_view_title_max_lines); an open conversation: titleLarge (18 sp, weight 500),
    // centred, one line, two in a group (full_view_*_conversation_title_max_lines)
    Label {
        id: titleLabel
        x: nt.titleInset
        width: parent.width - 2 * nt.titleInset
        visible: text.length > 0
        text: nt.notification ? nt.notification.summary : ""
        wrapMode: Text.Wrap
        maximumLineCount: nt.compact ? 2 : nt.centredTitle ? (nt.group ? 2 : 1) : 4
        horizontalAlignment: nt.centredTitle ? Text.AlignHCenter : Text.AlignLeft
        elide: Text.ElideRight
        role: nt.centredTitle ? "titleLarge" : "titleMedium"
        color: Theme.color.tertiary
    }

    NotificationConversation {
        id: conversationView
        x: nt.textInset
        width: parent.width - 2 * nt.textInset
        visible: !nt.compact && messages.length > 0
        notification: nt.compact ? null : nt.notification
    }

    // The body: bodyLarge (16 sp on an 18 sp line, weight 450), onSurfaceVariant,
    // two lines in a card (collapsed_card_body_max_lines 2, grw.java:8011-8040).
    // In the open card phone numbers and street addresses are underlined links in the text's
    // own colour (stock's smart links, system-dialogs-misc-04, -05): a tap opens the menu
    // (Message, Call) or the phone's map (Desktop.smartLinks, system/SmartLinks.qml)
    Label {
        id: bodyLabel
        objectName: "notificationBody"
        x: nt.textInset
        width: parent.width - 2 * nt.textInset
        visible: text.length > 0 && !conversationView.visible
        text: {
            var b = nt.notification ? nt.notification.body : ""
            if (!nt.compact)
                return bodyLabel.linked ? Links.styled(b) : b
            if (!nt.conversation)
                return b
            var lines = b.split("\n")
            return lines.slice(Math.max(0, lines.length - 2)).join("\n")
        }
        wrapMode: Text.Wrap
        maximumLineCount: nt.compact ? 2 : 40
        elide: Text.ElideRight
        role: "bodyLarge"
        color: Theme.color.onSurfaceVariant
        // the escaped text with the links, only when it has one (plain text otherwise)
        readonly property bool linked: !nt.compact && Links.find(nt.notification ? nt.notification.body : "").length > 0
        textFormat: linked ? Text.StyledText : Text.PlainText
        linkColor: color
        onLinkActivated: (link) => {
            var l = Links.parse(link)
            if (l && Desktop.smartLinks)
                Desktop.smartLinks.open(l.kind, l.value)
        }
    }

    // A phone's progress notification (a live update, x-asteroid-progress*): the bar under
    // the body, only in the open card
    NotificationProgress {
        x: nt.textInset
        width: parent.width - 2 * nt.textInset
        active: !nt.compact
        notification: nt.notification
    }
}
