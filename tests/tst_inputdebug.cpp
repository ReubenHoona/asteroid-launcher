/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R7 C-19: the input debug observer (src/inputdebug.*) of Pointer location, Show taps and Show rotary input:
// installed only while wanted, the window's touch and wheel events handed on as they are, nothing consumed.
//   ./tst_inputdebug   (offscreen platform)

#include "inputdebug.h"

#include <QGuiApplication>
#include <QPointingDevice>
#include <QTouchEvent>
#include <QWheelEvent>
#include <QWindow>
#include <cstdio>

static int failures = 0;
static int checks = 0;
#define CHECK(cond) do { checks++; if (!(cond)) { fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failures++; } } while (0)

static bool sendTouch(QWindow *w, QEvent::Type type, QEventPoint::State state, int id, QPointF at)
{
    QList<QEventPoint> pts { QEventPoint(id, state, at, at) };
    QTouchEvent e(type, QPointingDevice::primaryPointingDevice(), Qt::NoModifier, pts);
    QCoreApplication::sendEvent(w, &e);
    return e.isAccepted();
}

static void sendWheel(QWindow *w, int dy)
{
    QWheelEvent e(QPointF(192, 192), QPointF(192, 192), QPoint(), QPoint(0, dy), Qt::NoButton, Qt::NoModifier,
                  Qt::NoScrollPhase, false);
    QCoreApplication::sendEvent(w, &e);
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QWindow window;
    window.resize(384, 384);

    InputDebugObserver obs;
    QVariantList lastPoints;
    int touches = 0, rotaries = 0;
    double lastRotary = 0;
    QObject::connect(&obs, &InputDebugObserver::touch, [&](const QVariantList &p, double) { touches++; lastPoints = p; });
    QObject::connect(&obs, &InputDebugObserver::rotaryInput, [&](double v, double) { rotaries++; lastRotary = v; });

    // off: not installed, nothing seen
    CHECK(!obs.installed());
    sendTouch(&window, QEvent::TouchBegin, QEventPoint::Pressed, 1, QPointF(100, 150));
    sendWheel(&window, 12);
    CHECK(touches == 0 && rotaries == 0);

    // the touches only
    obs.setTouches(true);
    CHECK(obs.installed());
    sendTouch(&window, QEvent::TouchBegin, QEventPoint::Pressed, 1, QPointF(100, 150));
    CHECK(touches == 1);
    CHECK(lastPoints.size() == 1);
    if (!lastPoints.isEmpty()) {
        const QVariantMap m = lastPoints.first().toMap();
        CHECK(m.value("id").toInt() == 1);
        CHECK(qFuzzyCompare(m.value("x").toDouble(), 100.0));
        CHECK(qFuzzyCompare(m.value("y").toDouble(), 150.0));
        CHECK(m.value("state").toString() == "down");
    }
    sendTouch(&window, QEvent::TouchUpdate, QEventPoint::Updated, 1, QPointF(110, 160));
    CHECK(touches == 2 && lastPoints.first().toMap().value("state").toString() == "move");
    sendTouch(&window, QEvent::TouchEnd, QEventPoint::Released, 1, QPointF(110, 160));
    CHECK(touches == 3 && lastPoints.first().toMap().value("state").toString() == "up");
    sendTouch(&window, QEvent::TouchCancel, QEventPoint::Updated, 1, QPointF(110, 160));
    CHECK(touches == 4 && lastPoints.first().toMap().value("state").toString() == "cancel");
    sendWheel(&window, 12);
    CHECK(rotaries == 0);

    // an object that is not a window: not counted (each event is seen once per receiver)
    QObject other;
    {
        QList<QEventPoint> pts { QEventPoint(2, QEventPoint::Pressed, QPointF(1, 1), QPointF(1, 1)) };
        QTouchEvent e(QEvent::TouchBegin, QPointingDevice::primaryPointingDevice(), Qt::NoModifier, pts);
        QCoreApplication::sendEvent(&other, &e);
    }
    CHECK(touches == 4);

    // the crown too: in crown counts (12 units each at the compositor), both ways
    obs.setRotary(true);
    sendWheel(&window, 12);
    CHECK(rotaries == 1 && qFuzzyCompare(lastRotary, 1.0));
    sendWheel(&window, -36);
    CHECK(rotaries == 2 && qFuzzyCompare(lastRotary, -3.0));
    sendWheel(&window, 0);
    CHECK(rotaries == 2);
    CHECK(InputDebugObserver::counts(120) == 10.0);

    // the touches off, the crown on: still installed, touches not handed on
    obs.setTouches(false);
    CHECK(obs.installed());
    sendTouch(&window, QEvent::TouchBegin, QEventPoint::Pressed, 3, QPointF(5, 5));
    CHECK(touches == 4);

    // both off: removed
    obs.setRotary(false);
    CHECK(!obs.installed());
    sendWheel(&window, 12);
    CHECK(rotaries == 2);

    // the map QML gets
    const QVariantMap m = InputDebugObserver::pointMap(4, 1.5, 2.5, 0.75, 20, QStringLiteral("still"));
    CHECK(m.value("pressure").toDouble() == 0.75 && m.value("size").toDouble() == 20 && m.size() == 6);

    printf("tst_inputdebug: %d checks, %d failed\n", checks, failures);
    return failures ? 1 : 0;
}
