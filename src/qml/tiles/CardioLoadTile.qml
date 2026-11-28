/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import Nemo.Configuration
import org.asteroid.controls
import org.asteroid.launcher
import org.asteroid.sensorlogd
import "tilecontent.js" as TC

/*
 * Cardio Load, the load half of the Fitbit Readiness and Load tile (R6 E-09; TileReadinessAndLoadService, its label
 * 0x7f140c27 "Cardio Load"). Stock builds it from CardioLoadWithWeeklyTargetState (zxh.java, the zxa branch:
 * CardioLoadWeeklyTileData; the Readiness branch zxc needs Readiness, which this watch does not compute):
 * - the title 0x7f14017f "Weekly cardio";
 * - calibrated: one stat card (StatTileCardUiModel): "N%" (0x7f140dd8, tul.bc: the week's load over the weekly
 *   target, rounded) over "N of M" (0x7f140dda: the week's load of the target, floor), and the goal arc
 *   (GoalTileArcUiModel, uhz.i: the cardio load icon in a filled circle; a check when the load equals the target,
 *   "Nx" (0x7f140dc0, load / target, whole) above it); without a target both lines "- -" (0x7f140dd5) and the icon
 *   alone; under the card the bottom label "+N Today" (0x7f140db2: today's load);
 * - not calibrated: a text card "Calibrating" (0x7f140c32) over "See target load in N days" (plurals 0x7f120006),
 *   no arc, no bottom label;
 * - a tap on the card opens Today's cardio load details (TodayTargetScreen.DETAILS): the Health app's cardio load page.
 * The week is asteroid-sensorlogd's (HealthMetricsLoader.cardioLoad(today): `week`, the seven days up to today, and
 * today's `load`; tpe.java sums the week's days the same way, floor). Stock's weekly target is the account's (the
 * cloud's); sensorlogd keeps a daily target (R5 E-09: 0.8-1.3 x the 28-day mean), so the weekly target here is seven
 * times the top of the day's target (a guess, the same top the Focus Metrics card measures a day against), and
 * "calibrated" is sensorlogd's hasTarget (7 days with a load; daysLeft the days still needed).
 * The data are read only while the tile is on screen and again when health.db changes; previews read nothing.
 * Stock enables the tile behind a flag (android:enabled false); here it is in the add list, not a default tile.
 * The hub-drawn (offloaded) variant waits for K-03.
 */
TileBase {
    id: tile
    objectName: "cardioLoadTile"
    //% "Weekly cardio"
    title: qsTrId("id-tile-weekly-cardio") + localeManager.changesObserver
    backgroundTap: false
    //% "+%1 Today"
    bottomLabel: week.calibrated ? qsTrId("id-tile-cardio-today").replace("%1", String(week.today)) + localeManager.changesObserver : ""

    // ---- the data: read only while the tile is on screen ----
    property var cardio: ({})
    property var metrics: null
    onLiveChanged: {
        if (live) {
            Qt.callLater(reload)
        } else {
            // nothing stays: no loader while the tile is off screen
            if (metrics) {
                metrics.destroy()
                metrics = null
            }
            cardio = ({})
        }
    }
    Component.onCompleted: Qt.callLater(reload)
    function reload() {
        if (!live || preview)
            return
        if (!metrics)
            metrics = metricsComponent.createObject(tile, { "objectName": "cardioLoadLoader" })
        cardio = metrics.cardioLoad(new Date(tile.clock()))
    }
    Component {
        id: metricsComponent
        HealthMetricsLoader {
            onDataChanged: tile.reload()
        }
    }
    // the Health app on its cardio load page (stock: Today at DETAILS of cardio load)
    ConfigurationValue {
        id: openRequest
        key: "/org/asteroidos/health/ui/open"
        defaultValue: ""
    }
    function openDetails() {
        openRequest.value = "cardioload@" + Date.now()
        desktop.launchByName("asteroid-health", tile)
    }

    readonly property var week: TC.weeklyCardio(cardio)
    readonly property string valueText: {
        if (!week.calibrated)
            //% "Calibrating"
            return qsTrId("id-tile-cardio-calibrating") + localeManager.changesObserver
        if (!week.known)
            return "- -"
        return qsTrId("id-tile-percent").replace("%1", String(week.percent)) + localeManager.changesObserver
    }
    readonly property string subtitleText: {
        if (!week.calibrated)
            //% "See target load in %n day(s)"
            return qsTrId("id-tile-cardio-target-in", week.daysLeft) + localeManager.changesObserver
        if (!week.known)
            return "- -"
        //% "%1 of %2"
        return qsTrId("id-tile-cardio-of").replace("%1", Number(week.load).toLocaleString(Qt.locale(), "f", 0))
                                         .replace("%2", Number(week.target).toLocaleString(Qt.locale(), "f", 0))
                                         + localeManager.changesObserver
    }

    TileCard {
        id: card
        objectName: "cardioCard"
        width: tile.body.width
        height: Theme.dp(62)
        anchors.verticalCenter: parent.verticalCenter
        containerColor: TC.CARD
        contentColor: Theme.color.onSurface
        preview: tile.preview
        accessibleName: tile.title + ", " + tile.valueText + ", " + tile.subtitleText
        onClicked: tile.openDetails()

        Column {
            x: Theme.dp(16)
            width: (ring.visible ? ring.x - Theme.dp(4) : parent.width - Theme.dp(16)) - x
            anchors.verticalCenter: parent.verticalCenter
            spacing: Theme.dp(2)
            Label {
                id: valueLabel
                objectName: "cardioValue"
                width: parent.width
                text: tile.valueText
                font.pixelSize: tile.week.calibrated ? Theme.dp(24) : Theme.dp(18)
                font.weight: Font.Medium
                font.features: Theme.tabularNumerals
                color: "#EBF1FF"
                maximumLineCount: 1
                elide: Text.ElideRight
            }
            Label {
                id: subtitleLabel
                objectName: "cardioSubtitle"
                width: parent.width
                text: tile.subtitleText
                font.pixelSize: Theme.dp(12)
                font.features: Theme.tabularNumerals
                color: TC.LAST_DAY
                maximumLineCount: tile.week.calibrated ? 1 : 2
                wrapMode: Text.Wrap
                elide: Text.ElideRight
            }
        }

        // the goal arc (calibrated only), as the Main goal tile draws stock's GoalTileArc
        CircularProgressIndicator {
            id: ring
            objectName: "cardioRing"
            visible: tile.week.calibrated
            width: Theme.dp(48)
            height: width
            anchors.right: parent.right
            anchors.rightMargin: Theme.dp(8)
            anchors.verticalCenter: parent.verticalCenter
            displayOn: tile.awake
            strokeWidth: Theme.dp(5)
            color: tile.week.met ? TC.GREEN : TC.GOAL_RING
            trackColor: !tile.week.known ? "transparent"
                        : tile.week.ratio > 1 ? Qt.rgba(0.659, 0.78, 0.98, 0.6) : Qt.rgba(1, 1, 1, 0.14)
            progress: tile.week.known ? tile.week.ratio : 0

            Rectangle {
                id: disc
                anchors.centerIn: parent
                width: Theme.dp(28)
                height: width
                radius: width / 2
                color: tile.week.met ? TC.GREEN : TC.GOAL_RING
                Icon {
                    objectName: "cardioIcon"
                    anchors.centerIn: parent
                    name: "ms-monitor_heart"
                    color: "#1B2A3F"
                    width: Theme.dp(18)
                    height: width
                }
            }
            // equal: a check; over: "Nx" (stock: load / target, whole)
            Rectangle {
                id: badge
                objectName: "cardioBadge"
                visible: tile.week.known && tile.week.kind !== "left"
                width: Math.max(Theme.dp(14), badgeText.implicitWidth + Theme.dp(6))
                height: Theme.dp(14)
                radius: height / 2
                color: Theme.color.background
                x: parent.width / 2 - width / 2
                y: parent.height - height - Theme.dp(1)
                Icon {
                    objectName: "cardioCheck"
                    visible: tile.week.kind === "met"
                    anchors.centerIn: parent
                    name: "ms-check"
                    color: TC.GREEN
                    width: Theme.dp(10)
                    height: width
                }
                Label {
                    id: badgeText
                    objectName: "cardioTimes"
                    visible: tile.week.kind === "over"
                    anchors.centerIn: parent
                    // stock's one "%1$dx" (0x7f140dc0) of the Sleep tile and this one
                    text: qsTrId("id-tile-sleep-times").replace("%1", String(tile.week.times)) + localeManager.changesObserver
                    font.pixelSize: Theme.dp(10)
                    font.weight: Font.Medium
                    color: TC.GREEN
                }
            }
        }
    }
}
