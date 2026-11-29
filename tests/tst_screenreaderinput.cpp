/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R8 C-08: the screen reader's touch and crown input (src/screenreaderinput.*): the gestures of TalkBack for Wear
// on synthetic touch streams with their own clock (swipes and two-part swipes, explore by touch, single, double and
// held taps with one and two fingers, the wrist flip, the crown steps), and on a window: nothing reaches it while
// the reader is on except two fingers dragging, passed through as one finger, and the crown only when it scrolls.
//   ./tst_screenreaderinput   (offscreen platform)

#include "screenreaderinput.h"

#include <QGuiApplication>
#include <QPointingDevice>
#include <QTouchEvent>
#include <QWheelEvent>
#include <QWindow>
#include <qpa/qwindowsysteminterface.h>
#include <cstdio>

static int failures = 0;
static int checks = 0;
#define CHECK(cond) do { checks++; if (!(cond)) { fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failures++; } } while (0)

struct Seen {
    QStringList swipes;
    QStringList taps;
    QList<QPointF> explored;
    int exploreEnds = 0;
    QList<int> steps;
    QStringList passed;
    void clear() { swipes.clear(); taps.clear(); explored.clear(); exploreEnds = 0; steps.clear(); passed.clear(); }
};

static void hook(ScreenReaderInput &in, Seen &s)
{
    QObject::connect(&in, &ScreenReaderInput::swipe, [&s](int f, const QString &a, const QString &b) {
        s.swipes << QStringLiteral("%1:%2%3").arg(f).arg(a, b.isEmpty() ? QString() : QStringLiteral("+") + b);
    });
    QObject::connect(&in, &ScreenReaderInput::tap, [&s](int f, int t, bool h, double x, double y) {
        s.taps << QStringLiteral("%1x%2%3@%4,%5").arg(f).arg(t).arg(QString::fromLatin1(h ? "hold" : "")).arg(qRound(x)).arg(qRound(y));
    });
    QObject::connect(&in, &ScreenReaderInput::explore, [&s](double x, double y) { s.explored << QPointF(x, y); });
    QObject::connect(&in, &ScreenReaderInput::exploreEnd, [&s]() { s.exploreEnds++; });
    QObject::connect(&in, &ScreenReaderInput::crownStep, [&s](int d) { s.steps << d; });
    QObject::connect(&in, &ScreenReaderInput::passed, [&s](int ph, double x, double y) {
        s.passed << QStringLiteral("%1@%2,%3").arg(ph).arg(qRound(x)).arg(qRound(y));
    });
}

// a straight stroke of one finger from a to b in ms milliseconds, a point every 10 ms
static void stroke(ScreenReaderInput &in, int id, QPointF a, QPointF b, qint64 t0, qint64 ms, bool lift = true)
{
    in.feed(ScreenReaderInput::Down, id, a, t0);
    const int n = int(ms / 10);
    for (int i = 1; i <= n; i++)
        in.feed(ScreenReaderInput::Move, id, a + (b - a) * (double(i) / n), t0 + i * 10);
    if (lift)
        in.feed(ScreenReaderInput::Up, id, b, t0 + ms);
}

class RecWindow : public QWindow
{
public:
    QStringList touches;
    int wheels = 0;
protected:
    bool event(QEvent *e) override
    {
        switch (e->type()) {
        case QEvent::TouchBegin:
        case QEvent::TouchUpdate:
        case QEvent::TouchEnd: {
            auto *te = static_cast<QTouchEvent *>(e);
            for (const QEventPoint &p : te->points())
                touches << QStringLiteral("%1:%2@%3,%4").arg(int(e->type())).arg(p.id()).arg(qRound(p.scenePosition().x()))
                                   .arg(qRound(p.scenePosition().y()));
            e->accept();
            return true;
        }
        case QEvent::Wheel:
            wheels++;
            return true;
        default:
            return QWindow::event(e);
        }
    }
};

static void sendTouch(QWindow *w, const QPointingDevice *dev, QEvent::Type type, const QList<QEventPoint> &pts, ulong t)
{
    QTouchEvent e(type, dev, Qt::NoModifier, pts);
    e.setTimestamp(t);
    QCoreApplication::sendEvent(w, &e);
}

static void sendWheel(QWindow *w, int dy, ulong t)
{
    QWheelEvent e(QPointF(192, 192), QPointF(192, 192), QPoint(), QPoint(0, dy), Qt::NoButton, Qt::NoModifier,
                  Qt::NoScrollPhase, false);
    e.setTimestamp(t);
    QCoreApplication::sendEvent(w, &e);
}

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    Seen s;
    ScreenReaderInput in;
    in.setManualClock(true);
    in.setDensity(2.0);   // 2 px per dp: 1 cm = 126 px, the swipe is confirmed at 107 px, the slop is 16 px
    hook(in, s);

    // ---- swipes ---------------------------------------------------------------------------------------
    stroke(in, 0, QPointF(100, 192), QPointF(280, 192), 1000, 100);
    CHECK(s.swipes == QStringList{ "1:right" });
    CHECK(s.explored.isEmpty() && s.taps.isEmpty());
    s.clear();
    stroke(in, 0, QPointF(280, 192), QPointF(100, 200), 2000, 100);
    stroke(in, 0, QPointF(192, 300), QPointF(190, 100), 3000, 100);
    stroke(in, 0, QPointF(192, 100), QPointF(200, 300), 4000, 100);
    CHECK((s.swipes == QStringList{ "1:left", "1:up", "1:down" }));
    s.clear();
    // right then up: volume up (TalkBack values-watch pref_shortcut_right_and_up)
    in.feed(ScreenReaderInput::Down, 0, QPointF(100, 250), 5000);
    for (int i = 1; i <= 10; i++)
        in.feed(ScreenReaderInput::Move, 0, QPointF(100 + 15 * i, 250), 5000 + 10 * i);
    for (int i = 1; i <= 10; i++)
        in.feed(ScreenReaderInput::Move, 0, QPointF(250, 250 - 15 * i), 5100 + 10 * i);
    in.feed(ScreenReaderInput::Up, 0, QPointF(250, 100), 5210);
    CHECK(s.swipes == QStringList{ "1:right+up" });
    s.clear();
    // a small hook at the end is not a second leg
    in.feed(ScreenReaderInput::Down, 0, QPointF(100, 250), 6000);
    for (int i = 1; i <= 10; i++)
        in.feed(ScreenReaderInput::Move, 0, QPointF(100 + 15 * i, 250), 6000 + 10 * i);
    in.feed(ScreenReaderInput::Move, 0, QPointF(250, 210), 6110);
    in.feed(ScreenReaderInput::Up, 0, QPointF(250, 210), 6120);
    CHECK(s.swipes == QStringList{ "1:right" });
    s.clear();
    // the crown on the left: the picture is turned, and the swipes with it
    in.setFlipped(true);
    stroke(in, 0, QPointF(100, 192), QPointF(280, 192), 7000, 100);
    CHECK(s.swipes == QStringList{ "1:left" });
    in.setFlipped(false);
    s.clear();

    // ---- explore by touch ---------------------------------------------------------------------------------
    // too slow for a swipe: it explores as it goes
    stroke(in, 0, QPointF(100, 192), QPointF(250, 192), 8000, 1000);
    CHECK(s.swipes.isEmpty());
    CHECK(s.explored.size() > 10);
    CHECK(s.exploreEnds == 1);
    s.clear();
    // a finger resting: after the double tap timeout it explores where it is, then as it moves
    in.feed(ScreenReaderInput::Down, 0, QPointF(120, 130), 10000);
    CHECK(in.deadline() == 10300);
    in.expire(10299);
    CHECK(s.explored.isEmpty());
    in.expire(10300);
    CHECK(s.explored.size() == 1 && s.explored.first() == QPointF(120, 130));
    in.feed(ScreenReaderInput::Move, 0, QPointF(140, 160), 10400);
    CHECK(s.explored.size() == 2 && s.explored.last() == QPointF(140, 160));
    in.feed(ScreenReaderInput::Up, 0, QPointF(140, 160), 10500);
    CHECK(s.exploreEnds == 1 && s.taps.isEmpty());
    s.clear();
    // a single tap explores where it was, once the double tap timeout has passed
    in.feed(ScreenReaderInput::Down, 0, QPointF(200, 210), 11000);
    in.feed(ScreenReaderInput::Up, 0, QPointF(202, 211), 11060);
    CHECK(s.explored.isEmpty());
    CHECK(in.deadline() == 11360);
    in.expire(11360);
    CHECK(s.explored.size() == 1 && s.explored.first() == QPointF(200, 210));
    CHECK(s.taps.isEmpty());
    s.clear();

    // ---- taps -----------------------------------------------------------------------------------------
    // a double tap: activate (and no explore)
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 150), 12000);
    in.feed(ScreenReaderInput::Up, 0, QPointF(150, 150), 12050);
    in.feed(ScreenReaderInput::Down, 0, QPointF(160, 155), 12200);
    in.feed(ScreenReaderInput::Up, 0, QPointF(160, 155), 12250);
    CHECK(s.taps == QStringList{ "1x2@150,150" });
    in.expire(13000);
    CHECK(s.explored.isEmpty());
    s.clear();
    // double tap and hold: the long press, at the long press timeout of the second down
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 150), 14000);
    in.feed(ScreenReaderInput::Up, 0, QPointF(150, 150), 14050);
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 150), 14200);
    CHECK(in.deadline() == 14600);
    in.expire(14600);
    CHECK(s.taps == QStringList{ "1x2hold@150,150" });
    in.feed(ScreenReaderInput::Up, 0, QPointF(150, 150), 15000);
    CHECK(s.taps.size() == 1 && s.explored.isEmpty());
    s.clear();
    // the second tap too late: two single taps, two explores
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 150), 16000);
    in.feed(ScreenReaderInput::Up, 0, QPointF(150, 150), 16050);
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 150), 16400);
    in.feed(ScreenReaderInput::Up, 0, QPointF(150, 150), 16450);
    in.expire(16750);
    CHECK(s.explored.size() == 2 && s.taps.isEmpty());
    s.clear();
    // two fingers double tap and hold: the media control (TalkBack values-watch pref_shortcut_2finger_2tap_hold)
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 190), 17000);
    in.feed(ScreenReaderInput::Down, 1, QPointF(230, 190), 17010);
    in.feed(ScreenReaderInput::Up, 0, QPointF(150, 190), 17060);
    in.feed(ScreenReaderInput::Up, 1, QPointF(230, 190), 17070);
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 190), 17200);
    in.feed(ScreenReaderInput::Down, 1, QPointF(230, 190), 17205);
    in.expire(17600);
    CHECK(s.taps == QStringList{ "2x2hold@230,190" });
    in.feed(ScreenReaderInput::Up, 0, QPointF(150, 190), 17900);
    in.feed(ScreenReaderInput::Up, 1, QPointF(230, 190), 17910);
    CHECK(s.taps.size() == 1 && s.passed.isEmpty());
    s.clear();
    // two fingers tap once
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 190), 18000);
    in.feed(ScreenReaderInput::Down, 1, QPointF(230, 190), 18010);
    in.feed(ScreenReaderInput::Up, 0, QPointF(150, 190), 18060);
    in.feed(ScreenReaderInput::Up, 1, QPointF(230, 190), 18070);
    in.expire(18370);
    CHECK(s.taps == QStringList{ "2x1@230,190" });
    CHECK(s.explored.isEmpty());
    s.clear();

    // ---- two fingers drag: passed through as the first finger -------------------------------------------------
    CHECK(!in.passingThrough());
    in.feed(ScreenReaderInput::Down, 0, QPointF(20, 190), 19000);
    in.feed(ScreenReaderInput::Down, 1, QPointF(30, 250), 19020);
    in.feed(ScreenReaderInput::Move, 1, QPointF(60, 250), 19040);
    CHECK(in.passingThrough());
    CHECK((s.passed == QStringList{ "0@20,190" }));
    in.feed(ScreenReaderInput::Move, 0, QPointF(120, 190), 19060);
    in.feed(ScreenReaderInput::Move, 1, QPointF(130, 250), 19060);
    in.feed(ScreenReaderInput::Up, 0, QPointF(200, 190), 19100);
    CHECK((s.passed == QStringList{ "0@20,190", "1@120,190", "2@120,190" }));
    CHECK(!in.passingThrough());
    in.feed(ScreenReaderInput::Up, 1, QPointF(200, 250), 19110);
    CHECK(s.swipes.isEmpty() && s.taps.isEmpty() && s.explored.isEmpty());
    s.clear();

    // ---- R9: a finger on the screen (no notification is read meanwhile) -----------------------------------------
    CHECK(!in.touching());
    int touchingChanges = 0;
    QObject::connect(&in, &ScreenReaderInput::touchingChanged, [&touchingChanges]() { touchingChanges++; });
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 150), 19500);
    CHECK(in.touching());
    in.feed(ScreenReaderInput::Down, 1, QPointF(200, 150), 19510);
    in.feed(ScreenReaderInput::Up, 0, QPointF(150, 150), 19520);
    CHECK(in.touching());
    in.feed(ScreenReaderInput::Up, 1, QPointF(200, 150), 19530);
    CHECK(!in.touching());
    CHECK(touchingChanges == 2);
    in.expire(19900);
    in.feed(ScreenReaderInput::Down, 0, QPointF(150, 150), 19950);
    in.feed(ScreenReaderInput::Cancel, -1, QPointF(), 19960);
    CHECK(!in.touching());
    in.expire(20000);
    s.clear();

    // ---- the crown --------------------------------------------------------------------------------------------
    // a step every 69.4 counts (52 dp of stock scroll), negative angles (a list going on) forward
    in.crown(-120 * 69, 20000);
    CHECK(s.steps.isEmpty());
    in.crown(-120, 20100);
    CHECK(s.steps == QList<int>{ 1 });
    in.crown(-120 * 70, 20120);
    CHECK(s.steps.size() == 1);   // at most one step per 50 ms
    in.crown(-120, 20200);
    CHECK((s.steps == QList<int>{ 1, 1 }));
    // the other way starts again from nothing
    in.crown(120 * 69, 20300);
    CHECK(s.steps.size() == 2);
    in.crown(120 * 2, 20400);
    CHECK((s.steps == QList<int>{ 1, 1, -1 }));
    s.clear();

    // ---- on a window ----------------------------------------------------------------------------------------
    QPointingDevice *touch = new QPointingDevice(QStringLiteral("test touch"), 77, QInputDevice::DeviceType::TouchScreen,
                                                 QPointingDevice::PointerType::Finger, QInputDevice::Capability::Position,
                                                 10, 0);
    QWindowSystemInterface::registerInputDevice(touch);
    RecWindow w;
    w.resize(384, 384);
    w.show();
    ScreenReaderInput live;
    Seen ls;
    hook(live, ls);
    live.setDensity(2.0);
    // off: the window gets everything
    sendTouch(&w, touch, QEvent::TouchBegin, { QEventPoint(1, QEventPoint::Pressed, QPointF(50, 60), QPointF(50, 60)) }, 100);
    sendTouch(&w, touch, QEvent::TouchEnd, { QEventPoint(1, QEventPoint::Released, QPointF(50, 60), QPointF(50, 60)) }, 150);
    CHECK(w.touches.size() == 2);
    sendWheel(&w, -120, 160);
    CHECK(w.wheels == 1);
    w.touches.clear();
    // on: nothing reaches the window, the reader sees the gesture
    live.setEnabled(true);
    sendTouch(&w, touch, QEvent::TouchBegin, { QEventPoint(1, QEventPoint::Pressed, QPointF(100, 192), QPointF(100, 192)) }, 1000);
    for (int i = 1; i <= 10; i++)
        sendTouch(&w, touch, QEvent::TouchUpdate, { QEventPoint(1, QEventPoint::Updated, QPointF(100 + 18 * i, 192), QPointF(100 + 18 * i, 192)) }, 1000 + 10 * i);
    sendTouch(&w, touch, QEvent::TouchEnd, { QEventPoint(1, QEventPoint::Released, QPointF(280, 192), QPointF(280, 192)) }, 1110);
    CHECK(w.touches.isEmpty());
    CHECK(ls.swipes == QStringList{ "1:right" });
    // the crown goes to the scene, unless it moves the focus
    sendWheel(&w, -120, 1200);
    CHECK(w.wheels == 2);
    live.setCrownToFocus(true);
    sendWheel(&w, -120 * 70, 1300);
    CHECK(w.wheels == 2);
    CHECK(ls.steps == QList<int>{ 1 });
    live.setCrownToFocus(false);
    // two fingers dragging: the window gets one finger, from where the first went down
    sendTouch(&w, touch, QEvent::TouchBegin, { QEventPoint(1, QEventPoint::Pressed, QPointF(20, 190), QPointF(20, 190)) }, 2000);
    sendTouch(&w, touch, QEvent::TouchUpdate, { QEventPoint(1, QEventPoint::Stationary, QPointF(20, 190), QPointF(20, 190)),
                                                QEventPoint(2, QEventPoint::Pressed, QPointF(20, 250), QPointF(20, 250)) }, 2010);
    sendTouch(&w, touch, QEvent::TouchUpdate, { QEventPoint(1, QEventPoint::Updated, QPointF(80, 190), QPointF(80, 190)),
                                                QEventPoint(2, QEventPoint::Updated, QPointF(80, 250), QPointF(80, 250)) }, 2030);
    sendTouch(&w, touch, QEvent::TouchUpdate, { QEventPoint(1, QEventPoint::Updated, QPointF(160, 190), QPointF(160, 190)),
                                                QEventPoint(2, QEventPoint::Updated, QPointF(160, 250), QPointF(160, 250)) }, 2050);
    sendTouch(&w, touch, QEvent::TouchEnd, { QEventPoint(1, QEventPoint::Released, QPointF(160, 190), QPointF(160, 190)),
                                             QEventPoint(2, QEventPoint::Released, QPointF(160, 250), QPointF(160, 250)) }, 2070);
    CHECK(w.touches.size() >= 3);
    if (w.touches.size() >= 3) {
        CHECK(w.touches.first().startsWith(QStringLiteral("%1:").arg(int(QEvent::TouchBegin))));
        CHECK(w.touches.first().endsWith(QStringLiteral("@20,190")));
        CHECK(w.touches.last().startsWith(QStringLiteral("%1:").arg(int(QEvent::TouchEnd))));
        CHECK(w.touches.last().endsWith(QStringLiteral("@160,190")));
        // one finger only, never the real ids
        for (const QString &t : std::as_const(w.touches))
            CHECK(!t.contains(QStringLiteral(":1@")) && !t.contains(QStringLiteral(":2@")));
    }
    CHECK(ls.taps.isEmpty());
    // off again: everything to the window
    live.setEnabled(false);
    w.touches.clear();
    sendTouch(&w, touch, QEvent::TouchBegin, { QEventPoint(1, QEventPoint::Pressed, QPointF(50, 60), QPointF(50, 60)) }, 3000);
    CHECK(w.touches.size() == 1);
    sendTouch(&w, touch, QEvent::TouchEnd, { QEventPoint(1, QEventPoint::Released, QPointF(50, 60), QPointF(50, 60)) }, 3050);

    printf("Totals: %d checks, %d failed\n", checks, failures);
    return failures ? 1 : 0;
}
