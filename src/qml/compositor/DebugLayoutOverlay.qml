/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import Nemo.Configuration
import org.asteroid.controls

/* R11 C-19: Developer options > Debug layouts (/org/asteroidos/developer/debug-layout) in the system UI. Stock's
 * debug.layout is read by the views of every process, SysUI's too, so the launcher's own scene (the face host, the
 * tiles, the notifications, quick settings, its pages and overlays) shows its items' bounds as the applications do
 * (qml-asteroid's Application): DebugLayout (qml-asteroid debuglayout.h) draws every visible item's bounds in red
 * and its corners in stock's blue, after the frames that are drawn anyway and only when something moved. An
 * application's window is the application's: it draws its own items (here its wrapper is one rectangle); the
 * watch face is one item (debugLayoutLeaf on FaceLayer's face loaders: stock draws a face as one surface). Over
 * the scene but under the input overlays (Pointer location and the rest, the screen reader's focus). Nothing is
 * made while the switch is off. */
Item {
    id: overlay
    objectName: "debugLayout"
    anchors.fill: parent
    // it takes no touch
    enabled: false

    /*! the scene whose items are drawn (the compositor's root) */
    property Item sceneRoot: parent
    ConfigurationValue { id: setting; key: "/org/asteroidos/developer/debug-layout"; defaultValue: false }
    /*! Debug layouts is on (the key; a test sets it) */
    property bool on: setting.value === true || setting.value === "true"
    /*! the DebugLayout, null while it is off */
    readonly property Item layout: loader.item

    Loader {
        id: loader
        anchors.fill: parent
        active: overlay.on
        sourceComponent: DebugLayout {
            target: overlay.sceneRoot
            lineLength: Theme.dp(8)
            lineWidth: Math.max(1, Theme.dp(1))
        }
    }
}
