/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 *
 * A stand-in for lipstick's compositor in tests/tst_windowclose.cpp, for the real LipstickCompositorWindow
 * (lipstick/src/compositor/lipstickcompositorwindow.cpp): the window only tells it that it is gone (its
 * destructor: windowDestroyed, where the real compositor forgets the window and emits windowRemoved to QML,
 * AppLifecycle.onWindowRemoved) and that a touch reached its client. It notes the windows that went.
 */

#ifndef LIPSTICKCOMPOSITOR_H
#define LIPSTICKCOMPOSITOR_H

#include <QList>
#include <QWaylandClient>
#include <QWaylandSurface>
#include "lipstickcompositorwindow.h"

class LipstickCompositor
{
public:
    static LipstickCompositor *instance()
    {
        static LipstickCompositor c;
        return &c;
    }
    void windowDestroyed(LipstickCompositorWindow *window) { removed << window->windowId(); }
    void noteTouchDelivered(LipstickCompositorWindow *) { }

    // the ids of the windows that went (windowRemoved on the watch)
    QList<int> removed;
};

#endif // LIPSTICKCOMPOSITOR_H
