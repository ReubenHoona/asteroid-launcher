/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef SCREENREADERINPUT_H
#define SCREENREADERINPUT_H

#include <QElapsedTimer>
#include <QHash>
#include <QList>
#include <QObject>
#include <QPointF>
#include <QPointer>
#include <QTimer>

class QPointingDevice;
class QTouchEvent;
class QWheelEvent;
class QWindow;

/*
 * The screen reader's touch and crown input (AUDIT-72 C-08; stock TalkBack for Wear and android's
 * TouchExplorer): while the reader is on, every touch of the launcher's window is taken before the
 * scene sees it (an application event filter, as TouchObserver and RotaryInput) and turned into
 * the reader's gestures; nothing reaches an application or the launcher's own items except:
 *  - two fingers dragging: passed through as one finger (the first one down), from where it went
 *    down, so that two fingers scroll a list, swipe from the left edge back and pull the panels in
 *    (TalkBack Wear's training: "swipe up or down with 2 fingers", "use 2 fingers to swipe right from
 *    the edge of the screen" to go back; android TouchExplorer's dragging state);
 *  - what the reader sends itself (the agents' taps: mouse events, never taken here).
 *
 * Gestures (TalkBack values-watch: service_detected_gesture_list; integers and dimens):
 *  - swipe(1, first, second): a one-finger swipe; first "right", "left", "up", "down" and second
 *    the direction of a second leg ("" for none: the two-part swipes right then up and right then
 *    down are the volume). A swipe is confirmed when the finger has gone
 *    config_gesture_confirm_distance_cm 0.85 cm (53.5 dp) within
 *    config_max_time_to_start_swipe_ms_per_cm 200 ms per cm moved; a leg is at least 0.25 cm.
 *  - tap(fingers, taps, held, x, y): one finger tapping twice (activate), twice and holding
 *    (long press: the second down held for the long press timeout 400 ms); two fingers tapping
 *    1 to 3 times, or twice and holding (TalkBack values-watch: media control). The taps follow
 *    android's: up within the tap timeout... the next down within the double tap timeout (300 ms)
 *    and the double tap slop (100 dp), no finger moving more than the touch slop (8 dp).
 *  - explore(x, y) and exploreEnd(): a single tap explores where it was once the double tap
 *    timeout has passed (android sends the hover of a tap after it); a finger that rests or moves
 *    slowly (not a swipe by the double tap timeout, android's determine user intent timeout)
 *    explores under it as it moves, until it is lifted.
 *  - crownStep(direction): with crownToFocus, the crown moves the focus (TalkBack
 *    MotionEventController: the axis summed, reset on a turn the other way, one step per 52 dp of
 *    scroll at most every 50 ms; scroll px = counts x 0.0117 x 64 dp, so a step is 69.4 counts,
 *    about 3 detents), +1 next (the turn that scrolls a list on: Qt's negative angle), -1 previous.
 *    Without it the crown goes to the scene (RotaryInput scrolls).
 * x and y are window pixels. flipped: the picture is turned by 180 degrees (the crown on the left,
 * WristOrientation): the directions and the crown turn with it.
 *
 * Battery: with enabled false the filter is not installed and no timer exists. On, the only timer
 * is one single shot while a gesture waits for its end (a few hundred ms), never polling.
 */
class ScreenReaderInput : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)
    Q_PROPERTY(double density READ density WRITE setDensity NOTIFY densityChanged)
    Q_PROPERTY(bool crownToFocus READ crownToFocus WRITE setCrownToFocus NOTIFY crownToFocusChanged)
    Q_PROPERTY(bool flipped READ flipped WRITE setFlipped NOTIFY flippedChanged)
    Q_PROPERTY(bool passingThrough READ passingThrough NOTIFY passingThroughChanged)
    // a finger is on the screen (R9: TalkBack's EventFilter reads no notification while the user touches it)
    Q_PROPERTY(bool touching READ touching NOTIFY touchingChanged)
    // the tests: no timer, the test calls expire()
    Q_PROPERTY(bool manualClock READ manualClock WRITE setManualClock)

public:
    explicit ScreenReaderInput(QObject *parent = nullptr);
    ~ScreenReaderInput() override;

    enum Phase { Down, Move, Up, Cancel };
    Q_ENUM(Phase)

    // stock values (see the header)
    static constexpr qint64 TAP_TIMEOUT_MS = 100;
    static constexpr qint64 DOUBLE_TAP_TIMEOUT_MS = 300;
    static constexpr qint64 LONG_PRESS_MS = 400;
    static constexpr double TOUCH_SLOP_DP = 8;
    static constexpr double DOUBLE_TAP_SLOP_DP = 100;
    static constexpr double DP_PER_CM = 160.0 / 2.54;
    static constexpr double CONFIRM_CM = 0.85;
    static constexpr double START_MS_PER_CM = 200;
    static constexpr double LEG_CM = 0.25;
    static constexpr double CROWN_STEP_COUNTS = 52.0 / (0.0117 * 64.0);
    static constexpr qint64 CROWN_STEP_MS = 50;

    bool enabled() const { return m_enabled; }
    void setEnabled(bool on);
    double density() const { return m_density; }
    void setDensity(double dp);
    bool crownToFocus() const { return m_crownToFocus; }
    void setCrownToFocus(bool on);
    bool flipped() const { return m_flipped; }
    void setFlipped(bool on);
    bool passingThrough() const { return m_state == Dragging; }
    bool touching() const { return m_touching; }
    bool manualClock() const { return m_manualClock; }
    void setManualClock(bool on);

    // the tests: one point of a touch stream (window pixels, ms), the clock reaching t, a crown event
    Q_INVOKABLE void feed(int phase, int id, const QPointF &p, qint64 t);
    Q_INVOKABLE void expire(qint64 t);
    Q_INVOKABLE void crown(int angleDelta, qint64 t);
    // when the open gesture ends if nothing else happens (ms of the events' clock), -1 none
    qint64 deadline() const { return m_deadline; }

signals:
    void enabledChanged();
    void densityChanged();
    void crownToFocusChanged();
    void flippedChanged();
    void passingThroughChanged();
    void touchingChanged();
    void swipe(int fingers, const QString &first, const QString &second);
    void tap(int fingers, int taps, bool held, double x, double y);
    void explore(double x, double y);
    void exploreEnd();
    void crownStep(int direction);
    // a touch was passed through (tests): phase, window pixels
    void passed(int phase, double x, double y);

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private slots:
    void timeout();

private:
    enum State { Idle, Detecting, Swiping, Exploring, TapWait, SecondDown, Multi, MultiWait, MultiSecond, Dragging, Ignore };
    struct Finger {
        QPointF start;
        QPointF now;
        qint64 t0 = 0;
    };

    void reset();
    void setState(State s);
    void updateTouching();
    void feedPoint(int phase, int id, const QPointF &p, qint64 t);
    void arm(qint64 at);
    double px(double dp) const { return dp * m_density; }
    double cm(double d) const { return d / px(DP_PER_CM); }
    QString direction(const QPointF &d) const;
    void finishSwipe();
    void startDrag(qint64 t);
    void pass(int phase, const QPointF &p);
    void handleTouch(QWindow *window, QTouchEvent *event);
    bool handleWheel(QWheelEvent *event);

    bool m_enabled = false;
    bool m_installed = false;
    double m_density = 1.0;
    bool m_crownToFocus = false;
    bool m_flipped = false;
    State m_state = Idle;
    bool m_touching = false;
    QHash<int, Finger> m_fingers;
    int m_firstId = -1;
    int m_maxFingers = 0;
    int m_seqFingers = 0;
    int m_taps = 0;
    QPointF m_tapAt;
    qint64 m_lastUp = 0;
    qint64 m_secondDown = 0;
    QList<QPointF> m_path;
    qint64 m_deadline = -1;
    // the time of the event being handled (the events' clock)
    qint64 m_now = 0;
    bool m_manualClock = false;
    QTimer m_timer;
    QElapsedTimer m_clock;
    // the window and the device of the touches being passed through
    QPointer<QWindow> m_window;
    const QPointingDevice *m_device = nullptr;
    bool m_injecting = false;
    int m_passId = 0x7e050;
    QPointF m_passLast;
    // the crown
    double m_crownSum = 0;
    qint64 m_lastStep = -1000;
};

#endif // SCREENREADERINPUT_H
