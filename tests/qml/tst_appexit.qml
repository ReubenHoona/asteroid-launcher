/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R5 B-05: an application that closes its window itself leaves with the framework task close exit (motion A6:
// rounded_window_exit, scale 1 -> 0.75 about the centre and alpha 1 -> 0 in 250 ms on (0.4, 0, 0.2, 1)), when it
// is the window in front and seen (lifecycle.js exitsWithMotion); then its delayRemove goes false and lipstick
// removes it. The window is a stand-in with LipstickCompositorWindow's delayRemove and closing(). MODE=st.
// R6 B-05: the reason a window's end is not animated (lifecycle.js exitReason) and its journal line
// ("app window end: exit motion | at once (<reason>)", windowEndLine) for the on-watch check.
// R7 B-05: where the exit is drawn (sceneOf, shownInScene: ", drawn yes, layer z 2 over the face z 0"), its frames
// (exitEnded, exitEndLine "app window exit end: ..., drawn in N of M frames, T ms"), no touch while it leaves. The
// drawing over the face in the real compositor scene: r7/sys harness package R7-sys tst_appexit_scene.qml.
import QtQuick
import QtTest
import "st/qml/compositor/lifecycle.js" as Life
import "st/qml/compositor/windowmotion.js" as WM

Item {
    id: top
    width: 384
    height: 384

    Rectangle { anchors.fill: parent; color: "black" }

    Component {
        id: fakeWindow
        Item {
            property bool delayRemove: true
            signal closing()
            Rectangle { anchors.fill: parent; color: "#3060a0" }
        }
    }
    Component {
        id: wrapperComp
        Loader { }
    }

    TestCase {
        name: "AppExit"
        when: windowShown

        function test_01_when_it_moves() {
            verify(Life.exitsWithMotion(true, true, false, false, false))
            verify(!Life.exitsWithMotion(false, true, false, false, false), "not the window in front")
            verify(!Life.exitsWithMotion(true, false, false, false, false), "hidden in the background")
            verify(!Life.exitsWithMotion(true, true, true, false, false), "display off or ambient")
            verify(!Life.exitsWithMotion(true, true, false, true, false), "a system alert")
            verify(!Life.exitsWithMotion(true, true, false, false, true), "a transition already moves it")
            // the numbers are stock's
            compare(WM.EXIT.toScale, 0.75)
            compare(WM.EXIT.durationMs, 250)
            compare(JSON.stringify(WM.EXIT.bezier.slice(0, 4)), "[0.4,0,0.2,1]")
        }

        function test_02_the_exit() {
            var win = createTemporaryObject(fakeWindow, top, { width: 384, height: 384 })
            var ld = createTemporaryObject(wrapperComp, top, { width: 384, height: 384 })
            ld.setSource(Qt.resolvedUrl("st/qml/compositor/WindowWrapperBase.qml"), { window: win })
            tryCompare(ld, "status", Loader.Ready, 10000)
            var w = ld.item
            compare(win.parent, w, "the window sits in its wrapper")
            var spy = createTemporaryObject(spyComp, top, { target: w, signalName: "closedByApp" })
            win.closing()
            compare(spy.count, 1, "lipstick's closing() reaches the wrapper")
            compare(w.exitScale, 1)
            compare(w.opacity, 1)
            w.playExit()
            verify(w.exiting)
            verify(w.exitAnimation.running)
            wait(120)
            verify(w.exitScale < 1 && w.exitScale > 0.75, "on the way: " + w.exitScale)
            verify(w.opacity < 1 && w.opacity > 0, "fading: " + w.opacity)
            compare(win.delayRemove, true, "kept while it moves")
            grabImage(top).save("/tmp/r5ui-shots/b05-exit-mid.png")
            tryCompare(win, "delayRemove", false, 2000)
            compare(w.exitScale, 0.75)
            compare(w.opacity, 0)
        }

        function test_04_end_reasons_and_lines() {
            compare(Life.exitReason(true, true, false, false, false), "", "in front and seen: the exit motion")
            compare(Life.exitReason(false, true, false, false, false), "not in front")
            compare(Life.exitReason(true, false, false, false, false), "hidden")
            compare(Life.exitReason(true, true, true, false, false), "display off")
            compare(Life.exitReason(true, true, false, true, false), "system alert")
            compare(Life.exitReason(true, true, false, false, true), "a transition moves it")
            compare(Life.exitReason(false, false, true, true, true), "system alert", "the first reason")
            // exitsWithMotion is exactly "no reason"
            for (var i = 0; i < 32; i++) {
                var a = [!!(i & 1), !!(i & 2), !!(i & 4), !!(i & 8), !!(i & 16)]
                compare(Life.exitsWithMotion(a[0], a[1], a[2], a[3], a[4]), Life.exitReason(a[0], a[1], a[2], a[3], a[4]) === "", "case " + i)
            }
            compare(Life.windowEndLine("", "asteroid-settings", true), "app window end: exit motion, app asteroid-settings")
            compare(Life.windowEndLine("display off", "asteroid-timer", true), "app window end: at once (display off), app asteroid-timer")
            compare(Life.windowEndLine("", "asteroid-weather", false), "app window end: exit motion, app asteroid-weather, no last frame")
            compare(Life.windowEndLine("removed with no close signal", "", undefined), "app window end: at once (removed with no close signal), app ?")
        }

        function test_03_at_once() {
            var win = createTemporaryObject(fakeWindow, top, { width: 384, height: 384 })
            var ld = createTemporaryObject(wrapperComp, top)
            ld.setSource(Qt.resolvedUrl("st/qml/compositor/WindowWrapperBase.qml"), { window: win })
            tryCompare(ld, "status", Loader.Ready, 10000)
            var w = ld.item
            w.finishExit()
            compare(win.delayRemove, false)
            compare(w.exitScale, 1)
            verify(!w.exitAnimation.running)
        }

        function test_05_exit_frames_and_touch() {
            var win = createTemporaryObject(fakeWindow, top, { width: 384, height: 384 })
            var ld = createTemporaryObject(wrapperComp, top, { width: 384, height: 384 })
            ld.setSource(Qt.resolvedUrl("st/qml/compositor/WindowWrapperBase.qml"), { window: win })
            tryCompare(ld, "status", Loader.Ready, 10000)
            var w = ld.item
            var spy = createTemporaryObject(spyComp, top, { target: w, signalName: "exitEnded" })
            compare(w.enabled, true)
            w.playExit()
            compare(w.enabled, false, "no touch reaches a window that is leaving")
            tryCompare(win, "delayRemove", false, 2000)
            compare(spy.count, 1, "one end per exit")
            var a = spy.signalArguments[0]
            verify(a[0] >= 3, "frames: " + a[0])
            compare(a[1], a[0], "drawn in every frame (nothing hides it here)")
            verify(a[2] >= 240 && a[2] < 2000, "about 250 ms: " + a[2])
            w.finishExit()
            compare(spy.count, 1, "a second finishExit says nothing")
            // a window that goes at once plays no exit: no end line
            var win2 = createTemporaryObject(fakeWindow, top, { width: 384, height: 384 })
            var ld2 = createTemporaryObject(wrapperComp, top)
            ld2.setSource(Qt.resolvedUrl("st/qml/compositor/WindowWrapperBase.qml"), { window: win2 })
            tryCompare(ld2, "status", Loader.Ready, 10000)
            var spy2 = createTemporaryObject(spyComp, top, { target: ld2.item, signalName: "exitEnded" })
            ld2.item.finishExit()
            compare(spy2.count, 0)
            compare(ld2.item.enabled, true)
        }

        function test_06_drawn_where() {
            var outer = createTemporaryObject(boxComp, top)
            var layer = createTemporaryObject(boxComp, outer, { z: 2 })
            var item = createTemporaryObject(boxComp, layer)
            var face = createTemporaryObject(boxComp, outer, { z: 0 })
            verify(Life.shownInScene(item))
            item.opacity = 0
            verify(Life.shownInScene(item), "its own opacity is the exit's fade")
            item.opacity = 1
            layer.visible = false
            verify(!Life.shownInScene(item), "a hidden layer hides it (image 80: the face in front hid the app layer)")
            layer.visible = true
            layer.opacity = 0
            verify(!Life.shownInScene(item), "a transparent layer")
            layer.opacity = 1
            verify(!Life.shownInScene(null))
            compare(JSON.stringify(Life.sceneOf(item, face)), JSON.stringify({ shown: true, z: 2, faceZ: 0 }))
            layer.visible = false
            face.z = 10
            compare(Life.windowEndLine("", "asteroid-settings", true, Life.sceneOf(item, face)),
                    "app window end: exit motion, app asteroid-settings, drawn no, layer z 2 under the face z 10")
            compare(Life.windowEndLine("", "asteroid-settings", true, { shown: true, z: 2, faceZ: 0 }),
                    "app window end: exit motion, app asteroid-settings, drawn yes, layer z 2 over the face z 0")
            compare(Life.windowEndLine("", "asteroid-weather", false, { shown: true, z: 2, faceZ: 2 }),
                    "app window end: exit motion, app asteroid-weather, no last frame, drawn yes, layer z 2 over the face z 2")
            compare(Life.windowEndLine("hidden", "asteroid-timer", true), "app window end: at once (hidden), app asteroid-timer")
            compare(Life.exitEndLine("asteroid-settings", 16, 15, 251.4),
                    "app window exit end: app asteroid-settings, drawn in 15 of 16 frames, 251 ms")
            compare(Life.exitEndLine("", 0, 0, 0), "app window exit end: app ?, drawn in 0 of 0 frames, 0 ms")
        }

        // C-23 (R12): the apps asked back to their start after Back at their root (AppLifecycle.backAtRoot): Settings,
        // whose page opened by a request stock finishes on Back (its next start shows the main list)
        function test_07_reset_on_back() {
            verify(Life.resetsOnBack("asteroid-settings"))
            verify(Life.resetsOnBack("/usr/bin/asteroid-settings"), "by its program")
            verify(Life.resetsOnBack("asteroid-settings.desktop"), "by its desktop file")
            verify(!Life.resetsOnBack("asteroid-weather"))
            verify(!Life.resetsOnBack(""))
        }
    }
    Component { id: boxComp; Item { width: 10; height: 10 } }
    Component { id: spyComp; SignalSpy { } }
}
