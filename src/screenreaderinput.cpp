/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "screenreaderinput.h"

#include <QCoreApplication>
#include <QEvent>
#include <QLineF>
#include <QPointingDevice>
#include <QTouchEvent>
#include <QWheelEvent>
#include <QWindow>

namespace {
double dist(const QPointF &a, const QPointF &b) { return QLineF(a, b).length(); }
}

ScreenReaderInput::ScreenReaderInput(QObject *parent) : QObject(parent)
{
    m_timer.setSingleShot(true);
    connect(&m_timer, &QTimer::timeout, this, &ScreenReaderInput::timeout);
    m_clock.start();
}

ScreenReaderInput::~ScreenReaderInput()
{
    if (m_installed && QCoreApplication::instance())
        QCoreApplication::instance()->removeEventFilter(this);
}

void ScreenReaderInput::setEnabled(bool on)
{
    if (m_enabled == on)
        return;
    m_enabled = on;
    if (on && !m_installed && QCoreApplication::instance()) {
        QCoreApplication::instance()->installEventFilter(this);
        m_installed = true;
    } else if (!on) {
        if (m_installed && QCoreApplication::instance())
            QCoreApplication::instance()->removeEventFilter(this);
        m_installed = false;
        if (m_state == Dragging)
            pass(Cancel, m_passLast);
        reset();
        m_crownSum = 0;
    }
    emit enabledChanged();
}

void ScreenReaderInput::setDensity(double dp)
{
    if (dp <= 0 || m_density == dp)
        return;
    m_density = dp;
    emit densityChanged();
}

void ScreenReaderInput::setCrownToFocus(bool on)
{
    if (m_crownToFocus == on)
        return;
    m_crownToFocus = on;
    m_crownSum = 0;
    emit crownToFocusChanged();
}

void ScreenReaderInput::setFlipped(bool on)
{
    if (m_flipped == on)
        return;
    m_flipped = on;
    emit flippedChanged();
}

void ScreenReaderInput::setManualClock(bool on)
{
    m_manualClock = on;
    if (on)
        m_timer.stop();
}

void ScreenReaderInput::setState(State s)
{
    const bool wasDragging = m_state == Dragging;
    m_state = s;
    if (wasDragging != (s == Dragging))
        emit passingThroughChanged();
}

void ScreenReaderInput::reset()
{
    setState(Idle);
    m_fingers.clear();
    m_firstId = -1;
    m_maxFingers = 0;
    m_seqFingers = 0;
    m_taps = 0;
    m_path.clear();
    arm(-1);
    updateTouching();
}

void ScreenReaderInput::updateTouching()
{
    const bool now = !m_fingers.isEmpty();
    if (now == m_touching)
        return;
    m_touching = now;
    emit touchingChanged();
}

void ScreenReaderInput::arm(qint64 at)
{
    m_deadline = at;
    if (at < 0 || m_manualClock) {
        m_timer.stop();
        return;
    }
    m_timer.start(int(qMax<qint64>(1, at - m_now)));
}

void ScreenReaderInput::timeout()
{
    expire(m_deadline);
}

QString ScreenReaderInput::direction(const QPointF &delta) const
{
    const QPointF d = m_flipped ? -delta : delta;
    if (qAbs(d.x()) >= qAbs(d.y()))
        return d.x() > 0 ? QStringLiteral("right") : QStringLiteral("left");
    return d.y() > 0 ? QStringLiteral("down") : QStringLiteral("up");
}

/* The legs of the stroke: samples a quarter of a centimetre apart, a leg per run of one direction
 * (android's GestureManifold: one direction is a swipe, two a two-part swipe, more is nothing) */
void ScreenReaderInput::finishSwipe()
{
    struct Leg { QString dir; double len; };
    QList<Leg> legs;
    const double step = px(LEG_CM * DP_PER_CM);
    if (m_path.size() < 2)
        return;
    QPointF last = m_path.first();
    auto add = [&](const QPointF &p) {
        const QString d = direction(p - last);
        const double len = dist(p, last);
        if (!legs.isEmpty() && legs.last().dir == d)
            legs.last().len += len;
        else
            legs.append({ d, len });
        last = p;
    };
    for (int i = 1; i < m_path.size(); i++) {
        if (dist(m_path[i], last) >= step)
            add(m_path[i]);
    }
    if (dist(m_path.last(), last) >= step / 2)
        add(m_path.last());
    // a leg shorter than a sample is a wobble: dropped, and the legs around it joined
    QList<Leg> clean;
    for (const Leg &l : std::as_const(legs)) {
        if (l.len < step)
            continue;
        if (!clean.isEmpty() && clean.last().dir == l.dir)
            clean.last().len += l.len;
        else
            clean.append(l);
    }
    if (clean.size() == 1) {
        emit swipe(1, clean.first().dir, QString());
    } else if (clean.size() == 2) {
        // the second leg is half the confirm distance at least, else the swipe is the first leg
        if (clean.last().len >= px(CONFIRM_CM * DP_PER_CM) / 2)
            emit swipe(1, clean.first().dir, clean.last().dir);
        else
            emit swipe(1, clean.first().dir, QString());
    }
}

void ScreenReaderInput::startDrag(qint64 t)
{
    Q_UNUSED(t);
    auto it = m_fingers.find(m_firstId);
    if (it == m_fingers.end())
        it = m_fingers.begin();
    if (it == m_fingers.end())
        return;
    m_firstId = it.key();
    arm(-1);
    setState(Dragging);
    pass(Down, it->start);
    if (it->now != it->start)
        pass(Move, it->now);
}

void ScreenReaderInput::pass(int phase, const QPointF &p)
{
    m_passLast = p;
    if (m_window && m_device) {
        // one finger of its own (a new id each time), sent to the window as the touches come: the scene delivers
        // it as any touch (the launcher's items, an application's surface)
        const bool last = phase == Up || phase == Cancel;
        const QEventPoint::State st = phase == Down ? QEventPoint::State::Pressed
                                    : last ? QEventPoint::State::Released : QEventPoint::State::Updated;
        const QEvent::Type type = phase == Down ? QEvent::TouchBegin : last ? QEvent::TouchEnd : QEvent::TouchUpdate;
        QTouchEvent ev(type, m_device, Qt::NoModifier, { QEventPoint(m_passId, st, p, m_window->mapToGlobal(p)) });
        ev.setTimestamp(quint64(qMax<qint64>(0, m_now)));
        m_injecting = true;
        QCoreApplication::sendEvent(m_window, &ev);
        m_injecting = false;
    }
    if (phase == Up || phase == Cancel)
        m_passId++;
    emit passed(phase, p.x(), p.y());
}

void ScreenReaderInput::feed(int phase, int id, const QPointF &p, qint64 t)
{
    feedPoint(phase, id, p, t);
    updateTouching();
}

void ScreenReaderInput::feedPoint(int phase, int id, const QPointF &p, qint64 t)
{
    m_now = t;
    switch (phase) {
    case Down: {
        switch (m_state) {
        case Idle:
            m_fingers.insert(id, { p, p, t });
            m_firstId = id;
            m_maxFingers = 1;
            m_path = { p };
            setState(Detecting);
            arm(t + DOUBLE_TAP_TIMEOUT_MS);
            break;
        case TapWait:
            if (t - m_lastUp <= DOUBLE_TAP_TIMEOUT_MS && dist(p, m_tapAt) <= px(DOUBLE_TAP_SLOP_DP)) {
                m_fingers.insert(id, { p, p, t });
                m_firstId = id;
                m_secondDown = t;
                setState(SecondDown);
                arm(t + LONG_PRESS_MS);
            } else {
                // the tap before was a single one: it explores where it was
                const QPointF at = m_tapAt;
                reset();
                emit explore(at.x(), at.y());
                feed(Down, id, p, t);
            }
            break;
        case MultiWait:
            if (t - m_lastUp <= DOUBLE_TAP_TIMEOUT_MS && dist(p, m_tapAt) <= px(DOUBLE_TAP_SLOP_DP)) {
                m_fingers.insert(id, { p, p, t });
                m_firstId = id;
                m_maxFingers = 1;
                m_secondDown = t;
                setState(MultiSecond);
                arm(t + LONG_PRESS_MS);
            } else {
                const int fingers = m_seqFingers, taps = m_taps;
                const QPointF at = m_tapAt;
                reset();
                emit tap(fingers, taps, false, at.x(), at.y());
                feed(Down, id, p, t);
            }
            break;
        case Detecting:
        case Exploring:
        case Swiping:
            if (m_state == Exploring)
                emit exploreEnd();
            // a second finger: a fresh two-finger sequence from where the fingers are now
            for (auto it = m_fingers.begin(); it != m_fingers.end(); ++it)
                it->start = it->now;
            m_fingers.insert(id, { p, p, t });
            m_maxFingers = qMax(m_maxFingers, int(m_fingers.size()));
            setState(Multi);
            arm(-1);
            break;
        case Multi:
        case MultiSecond:
            m_fingers.insert(id, { p, p, t });
            m_maxFingers = qMax(m_maxFingers, int(m_fingers.size()));
            if (m_state == MultiSecond && m_maxFingers > m_seqFingers) {
                setState(Ignore);
                arm(-1);
            }
            break;
        case SecondDown:
            m_fingers.insert(id, { p, p, t });
            setState(Ignore);
            arm(-1);
            break;
        case Dragging:
        case Ignore:
            m_fingers.insert(id, { p, p, t });
            break;
        }
        break;
    }
    case Move: {
        auto it = m_fingers.find(id);
        if (it == m_fingers.end())
            return;
        it->now = p;
        switch (m_state) {
        case Detecting: {
            m_path.append(p);
            const double d = dist(p, it->start);
            if (d >= px(CONFIRM_CM * DP_PER_CM)) {
                arm(-1);
                if (t - it->t0 <= START_MS_PER_CM * cm(d)) {
                    setState(Swiping);
                } else {
                    // too slow for a swipe: the finger explores
                    setState(Exploring);
                    emit explore(p.x(), p.y());
                }
            }
            break;
        }
        case Swiping:
            m_path.append(p);
            break;
        case Exploring:
            emit explore(p.x(), p.y());
            break;
        case SecondDown:
            if (dist(p, it->start) > px(TOUCH_SLOP_DP)) {
                setState(Ignore);
                arm(-1);
            }
            break;
        case Multi:
        case MultiSecond:
            if (dist(p, it->start) > px(TOUCH_SLOP_DP))
                startDrag(t);
            break;
        case Dragging:
            if (id == m_firstId)
                pass(Move, p);
            break;
        default:
            break;
        }
        break;
    }
    case Up: {
        auto it = m_fingers.find(id);
        if (it == m_fingers.end())
            return;
        const Finger f = *it;
        m_fingers.erase(it);
        switch (m_state) {
        case Detecting:
            if (dist(f.now, f.start) <= px(TOUCH_SLOP_DP)) {
                m_taps = 1;
                m_tapAt = f.start;
                m_lastUp = t;
                setState(TapWait);
                arm(t + DOUBLE_TAP_TIMEOUT_MS);
            } else {
                // a short slide: where it ended is explored
                reset();
                emit explore(f.now.x(), f.now.y());
                emit exploreEnd();
            }
            break;
        case Swiping:
            m_path.append(f.now);
            finishSwipe();
            reset();
            break;
        case Exploring:
            reset();
            emit exploreEnd();
            break;
        case SecondDown: {
            const bool quick = t - m_secondDown < LONG_PRESS_MS;
            const QPointF at = m_tapAt;
            reset();
            if (quick)
                emit tap(1, 2, false, at.x(), at.y());
            break;
        }
        case Multi:
            if (m_fingers.isEmpty()) {
                m_seqFingers = m_maxFingers;
                m_taps = 1;
                m_tapAt = f.start;
                m_lastUp = t;
                setState(MultiWait);
                arm(t + DOUBLE_TAP_TIMEOUT_MS);
            }
            break;
        case MultiSecond:
            if (m_fingers.isEmpty()) {
                if (m_maxFingers != m_seqFingers) {
                    reset();
                    break;
                }
                m_taps++;
                m_lastUp = t;
                setState(MultiWait);
                arm(t + DOUBLE_TAP_TIMEOUT_MS);
            }
            break;
        case Dragging:
            if (id == m_firstId) {
                pass(Up, f.now);
                if (m_fingers.isEmpty())
                    reset();
                else
                    setState(Ignore);
            }
            break;
        case Ignore:
            if (m_fingers.isEmpty())
                reset();
            break;
        default:
            break;
        }
        break;
    }
    default: {
        if (m_state == Dragging)
            pass(Cancel, m_passLast);
        const bool exploring = m_state == Exploring;
        reset();
        if (exploring)
            emit exploreEnd();
        break;
    }
    }
}

void ScreenReaderInput::expire(qint64 t)
{
    if (m_deadline < 0 || t < m_deadline)
        return;
    m_now = t;
    m_deadline = -1;
    switch (m_state) {
    case Detecting: {
        // resting, not a swipe: the finger explores
        setState(Exploring);
        auto it = m_fingers.find(m_firstId);
        if (it != m_fingers.end())
            emit explore(it->now.x(), it->now.y());
        break;
    }
    case TapWait: {
        const QPointF at = m_tapAt;
        reset();
        emit explore(at.x(), at.y());
        break;
    }
    case SecondDown: {
        setState(Ignore);
        emit tap(1, 2, true, m_tapAt.x(), m_tapAt.y());
        break;
    }
    case MultiWait: {
        const int fingers = m_seqFingers, taps = m_taps;
        const QPointF at = m_tapAt;
        reset();
        emit tap(fingers, taps, false, at.x(), at.y());
        break;
    }
    case MultiSecond:
        setState(Ignore);
        emit tap(m_seqFingers, m_taps + 1, true, m_tapAt.x(), m_tapAt.y());
        break;
    default:
        break;
    }
}

void ScreenReaderInput::crown(int angleDelta, qint64 t)
{
    if (angleDelta == 0)
        return;
    const double counts = angleDelta / 120.0;
    if (m_crownSum * counts > 0)
        m_crownSum += counts;
    else
        m_crownSum = counts;
    if (qAbs(m_crownSum) >= CROWN_STEP_COUNTS && t - m_lastStep >= CROWN_STEP_MS) {
        // Qt's wheel: a positive angle scrolls towards the start
        const int dir = m_crownSum > 0 ? -1 : 1;
        m_crownSum -= (m_crownSum > 0 ? 1 : -1) * CROWN_STEP_COUNTS;
        m_lastStep = t;
        emit crownStep(dir);
    }
}

void ScreenReaderInput::handleTouch(QWindow *window, QTouchEvent *event)
{
    m_window = window;
    m_device = event->pointingDevice();
    const qint64 t = qint64(event->timestamp());
    if (event->type() == QEvent::TouchCancel) {
        feed(Cancel, -1, QPointF(), t);
        return;
    }
    for (const QEventPoint &pt : event->points()) {
        switch (pt.state()) {
        case QEventPoint::Pressed: feed(Down, pt.id(), pt.scenePosition(), t); break;
        case QEventPoint::Updated: feed(Move, pt.id(), pt.scenePosition(), t); break;
        case QEventPoint::Released: feed(Up, pt.id(), pt.scenePosition(), t); break;
        default: break;
        }
    }
}

bool ScreenReaderInput::handleWheel(QWheelEvent *event)
{
    if (!m_crownToFocus)
        return false;
    const int a = event->angleDelta().y();
    if (a == 0)
        return false;
    crown(m_flipped ? -a : a, qint64(event->timestamp()));
    return true;
}

bool ScreenReaderInput::eventFilter(QObject *watched, QEvent *event)
{
    // what the reader passes through itself, and every copy an item gets of it
    if (m_injecting || !watched->isWindowType())
        return false;
    switch (event->type()) {
    case QEvent::TouchBegin:
    case QEvent::TouchUpdate:
    case QEvent::TouchEnd:
    case QEvent::TouchCancel:
        handleTouch(static_cast<QWindow *>(watched), static_cast<QTouchEvent *>(event));
        event->accept();
        return true;
    case QEvent::Wheel:
        return handleWheel(static_cast<QWheelEvent *>(event));
    default:
        return false;
    }
}
