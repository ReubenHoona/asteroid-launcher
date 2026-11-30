/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R11 C-19: Developer options > Debug layouts in the launcher's own scene (qml/compositor/DebugLayoutOverlay.qml,
// over the compositor's root as stock's SysUI views draw their bounds too): nothing made while it is off; on, the
// bounds of the scene's visible items in red with stock's blue corners (qml-asteroid DebugLayout), a watch face
// (debugLayoutLeaf, FaceLayer's face loaders) as one item, the overlay itself and its holders not drawn, no touch
// taken. Needs the controls of qml-asteroid r11-ui (DebugLayout). MODE=st.
import QtQuick
import QtTest

Item {
    id: top
    width: 384
    height: 384

    Rectangle { anchors.fill: parent; color: "black" }

    Item {
        id: scene
        anchors.fill: parent
        Rectangle {
            id: face
            anchors.fill: parent
            color: "#101010"
            property bool debugLayoutLeaf: true
            Rectangle { x: 150; y: 100; width: 84; height: 40; color: "#202020" }
        }
        Rectangle { id: chip; x: 60; y: 250; width: 264; height: 60; color: "#303030" }
        Item { x: 10; y: 10; width: 30; height: 30; visible: false }
        Loader { id: ld; anchors.fill: parent; source: Qt.resolvedUrl("st/qml/compositor/DebugLayoutOverlay.qml") }
    }

    function isRed(p) { return p.r > 0.9 && p.g < 0.1 && p.b < 0.1 }
    function isBlue(p) { return Math.abs(p.r - 63 / 255) < 0.05 && Math.abs(p.g - 127 / 255) < 0.05 && p.b > 0.95 }

    TestCase {
        name: "DebugLayoutOverlay"
        when: windowShown
        property var o: null

        function init() {
            tryCompare(ld, "status", Loader.Ready, 20000)
            o = ld.item
            o.sceneRoot = scene
            o.on = false
        }

        function test_01_off_nothing() {
            compare(o.objectName, "debugLayout")
            compare(o.layout, null, "nothing made while Debug layouts is off")
            compare(o.enabled, false, "the overlay takes no touch")
        }

        function test_02_on_the_scene() {
            o.on = true
            tryVerify(function () { return o.layout !== null && o.layout.count > 0 }, 5000)
            var got = JSON.stringify(o.layout.rects)
            var has = function (r) { return got.indexOf(JSON.stringify(r)) >= 0 }
            verify(has([60, 250, 264, 60]), "a chip of the scene: " + got)
            verify(has([0, 0, 384, 384]), "the face, as one item")
            verify(!has([150, 100, 84, 40]), "not what is inside the face: " + got)
            verify(!has([10, 10, 30, 30]), "not an invisible item")
            // the face, the chip; not the overlay, its Loader, nor the Loader that holds it
            compare(o.layout.count, 2, got)
            wait(100)
            var img = grabImage(top)
            verify(isRed(img.pixel(192, 250)), "the chip's top edge in red: " + img.pixel(192, 250))
            verify(isRed(img.pixel(192, 309)), "its bottom edge: " + img.pixel(192, 309))
            verify(isBlue(img.pixel(61, 251)), "its corner in stock's blue: " + img.pixel(61, 251))
            verify(!isRed(img.pixel(192, 280)) && !isBlue(img.pixel(192, 280)), "nothing inside")
            // a moved item: drawn again where it is
            chip.y = 200
            tryVerify(function () { return JSON.stringify(o.layout.rects).indexOf("[60,200,264,60]") >= 0 }, 3000)
            chip.y = 250
            o.on = false
            tryCompare(o, "layout", null, 3000)
        }
    }
}
