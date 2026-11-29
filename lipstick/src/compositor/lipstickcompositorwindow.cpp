/***************************************************************************
**
** Copyright (C) 2013 Jolla Ltd.
** Contact: Aaron Kennedy <aaron.kennedy@jollamobile.com>
**
** This file is part of lipstick.
**
** This library is free software; you can redistribute it and/or
** modify it under the terms of the GNU Lesser General Public
** License version 2.1 as published by the Free Software Foundation
** and appearing in the file LICENSE.LGPL included in the packaging
** of this file.
**
****************************************************************************/

#include <QCoreApplication>
#include <QWaylandCompositor>
#include <QWaylandSeat>
#include <QWaylandView>
#include <QTimer>
#include <QEvent>
#include <sys/types.h>
#include <signal.h>
#include "lipstickcompositor.h"
#include "lipstickcompositorwindow.h"
#include "asteroidgesturesextension.h"
#include "eosappkey.h"
#include "eoswrist.h"
#include <QFile>


LipstickCompositorWindow::LipstickCompositorWindow(int windowId, const QString &category,
                                                   QWaylandSurface *surface, QQuickItem *parent)
: QWaylandQuickItem(), m_windowId(windowId), m_category(category),
  m_delayRemove(false), m_windowClosed(false), m_removePosted(false),
  m_interceptingTouch(false), m_mapped(false), m_processId(0),
  m_focusOnTouch(false), m_overridesSystemGestures(false)
{
    setFlags(QQuickItem::ItemIsFocusScope | flags());

    // Handle ungrab situations
    connect(this, SIGNAL(visibleChanged()), SLOT(handleTouchCancel()));
    connect(this, SIGNAL(enabledChanged()), SLOT(handleTouchCancel()));
    connect(this, SIGNAL(touchEventsEnabledChanged()), SLOT(handleTouchCancel()));

    if(surface) {
        connect(surface, SIGNAL(surfaceDestroyed()), this, SLOT(handleSurfaceDestroyed()));
        /* eos (R7 B-05): the item's own surfaceDestroyed (its view's) comes first, before the view drops its front
         * buffer (QWaylandViewPrivate::markSurfaceAsDestroyed: clearFrontBuffer() unless bufferLocked) and before
         * the surface's surfaceDestroyed above: the place Qt documents for bufferLocked and a close animation */
        connect(this, &QWaylandQuickItem::surfaceDestroyed, this, &LipstickCompositorWindow::lockLastFrame);
        connect(surface, &QWaylandSurface::configure, this, &LipstickCompositorWindow::committed);

        m_processId = surface->client()->processId();
        if (m_processId > 1) {
            QFile cmdline(QStringLiteral("/proc/%1/cmdline").arg(m_processId));
            if (cmdline.open(QIODevice::ReadOnly))
                m_appKey = QString::fromStdString(EosAppKey::fromCmdline(cmdline.read(4096).toStdString()));
        }
        setSurface(surface);
    }
}

LipstickCompositorWindow::~LipstickCompositorWindow()
{
    // We don't want tryRemove() posting an event anymore, we're dying anyway
    m_removePosted = true;
    LipstickCompositor::instance()->windowDestroyed(this);
}

QVariant LipstickCompositorWindow::userData() const
{
    return m_data;
}

void LipstickCompositorWindow::setUserData(QVariant data)
{
    if (m_data == data)
        return;

    m_data = data;
    emit userDataChanged();
}

int LipstickCompositorWindow::windowId() const
{
    return m_windowId;
}

qint64 LipstickCompositorWindow::processId() const
{
    return m_processId;
}

bool LipstickCompositorWindow::delayRemove() const
{
    return m_delayRemove;
}

void LipstickCompositorWindow::setDelayRemove(bool delay)
{
    if (delay == m_delayRemove)
        return;

    // eos (R5 B-05): the flag was never stored, so nothing could delay the removal
    m_delayRemove = delay;
    emit delayRemoveChanged();

    tryRemove();
}

/* The client's surface is gone (it closed its window, or quit). Without delayRemove the item goes as before.
 * With it (QML set it on every application window: AppLifecycle) the item keeps the last frame it showed
 * (QWaylandQuickItem::bufferLocked, the Qt compositor examples' destroy animation) and says closing(); it is
 * removed once QML clears delayRemove (at once, or at the end of the framework task close exit, 250 ms; 2.5 s at
 * the 10x transition animation scale). 3 s at most: then it goes whatever QML did (one single shot, only at a
 * close).
 * eos (R10 exit): the window marks itself closed, here and before closing() (QML may clear delayRemove in its
 * handler). LipstickCompositor::onSurfaceDying was to do it, but it finds the window through surface->views(),
 * which Qt has emptied by then (QWaylandSurfacePrivate::notifyViewsAboutDestruction drops each view before
 * surfaceDestroyed): a window with delayRemove was never removed, so QML never had windowRemoved. Image 84: an
 * application stopped with the display off stayed in front as its kept last frame (tests/tst_windowclose.cpp). */
void LipstickCompositorWindow::handleSurfaceDestroyed()
{
    m_windowClosed = true;
    if (!m_delayRemove) {
        deleteLater();
        return;
    }
    // (already locked by the item's own surfaceDestroyed: lockLastFrame)
    lockLastFrame();
    emit closing();
    QTimer::singleShot(3000, this, [this]() { setDelayRemove(false); });
}

/* eos (R7 B-05): keep the last frame of a window whose removal is delayed: locked while the view still holds its
 * buffer, the frame stays for the exit (the paint node and the buffer both); lastFrameKept says if there was one */
void LipstickCompositorWindow::lockLastFrame()
{
    if (!m_delayRemove || isBufferLocked())
        return;
    setBufferLocked(true);
    m_lastFrameKept = view() && view()->currentBuffer().hasContent();
}

QString LipstickCompositorWindow::category() const
{
    return m_category;
}


qint16 LipstickCompositorWindow::windowFlags()
{
    return 0;
}

QVariantMap LipstickCompositorWindow::windowProperties()
{
    QVariantMap properties;
    // the client's keyboard is open (CR-45): no heads-up over it
    // (NotificationPreviewPresenter::windowSuppresses)
    if (m_keyboard.open())
        properties.insert(QStringLiteral("EOS_KEYBOARD_OPEN"), true);
    return properties;
}

void LipstickCompositorWindow::setTitle(QString title)
{
    m_title = title;
}

QString LipstickCompositorWindow::title() const
{
    return m_title;
}

void LipstickCompositorWindow::imageAddref(QQuickItem *item)
{
    Q_ASSERT(!m_refs.contains(item));
    m_refs << item;
}

void LipstickCompositorWindow::imageRelease(QQuickItem *item)
{
    Q_ASSERT(m_refs.contains(item));
    m_refs.remove(m_refs.indexOf(item));
    Q_ASSERT(!m_refs.contains(item));

    tryRemove();
}

bool LipstickCompositorWindow::canRemove() const
{
    return m_windowClosed && !m_delayRemove && m_refs.size() == 0;
}

void LipstickCompositorWindow::tryRemove()
{
    if (canRemove() && !m_removePosted) {
        m_removePosted = true;
        QCoreApplication::postEvent(this, new QEvent(QEvent::User));
    }
}

bool LipstickCompositorWindow::eventFilter(QObject *obj, QEvent *event)
{
    if (obj == window() && m_interceptingTouch) {
        switch (event->type()) {
        case QEvent::TouchUpdate: {
            QTouchEvent *te = static_cast<QTouchEvent *>(event);
            // If we get press/release, don't intercept the event, but send it through QQuickWindow.
            // These are sent through to QQuickWindow so that the integrity of the touch
            // handling is maintained.
            if (te->touchPointStates() & (Qt::TouchPointPressed | Qt::TouchPointReleased))
                return false;
            handleTouchEvent(static_cast<QTouchEvent *>(event));
            return true;
        }
        case QEvent::TouchEnd: // Intentional fall through...
        case QEvent::TouchCancel:
            obj->removeEventFilter(this);
            m_interceptingTouch = false;
        default:
            break;
        }
        return false;
    }
    if (event->type() == 6 || event->type() == 7) {
        QKeyEvent *ke = static_cast<QKeyEvent *>(event);
        QWaylandSurface *m_surface = surface();
        if (m_surface) {
            QWaylandSeat *inputDevice = m_surface->compositor()->seatFor(ke);
            if (event->type() == 6) //KeyPress
                inputDevice->setKeyboardFocus(m_surface);
            inputDevice->sendFullKeyEvent(ke);
            if (event->type() == 7) //KeyRelease
                qApp->removeEventFilter(this);
            return true;
        }
    }
    return false;
}

bool LipstickCompositorWindow::isInProcess() const
{
    return false;
}

void LipstickCompositorWindow::itemChange(ItemChange change, const ItemChangeData &data)
{
    if (change == ItemSceneChange) {
        handleTouchCancel();
    }
    QWaylandQuickItem::itemChange(change, data);
}

bool LipstickCompositorWindow::event(QEvent *e)
{
    bool rv = QWaylandQuickItem::event(e);
    if (e->type() == QEvent::User) {
        m_removePosted = false;
        if (canRemove()) delete this;
    }
    return rv;
}

void LipstickCompositorWindow::mousePressEvent(QMouseEvent *event)
{
    QWaylandSurface *m_surface = surface();
    if (m_surface && m_surface->inputRegionContains(event->pos()) && event->source() != Qt::MouseEventSynthesizedByQt) {
        QWaylandSeat *inputDevice = m_surface->compositor()->seatFor(event);
        QWaylandView *v = view();
        if (inputDevice->mouseFocus() != v) {
            inputDevice->setMouseFocus(v);
            if (m_focusOnTouch && inputDevice->keyboardFocus() != m_surface) {
                takeFocus();
            }
        }
        inputDevice->sendMousePressEvent(event->button());
    } else {
        event->ignore();
    }
}

void LipstickCompositorWindow::mouseMoveEvent(QMouseEvent *event)
{
    QWaylandSurface *m_surface = surface();
    if (m_surface && event->source() != Qt::MouseEventSynthesizedByQt) {
        QWaylandView *v = view();
        QWaylandSeat *inputDevice = m_surface->compositor()->seatFor(event);
        inputDevice->sendMouseMoveEvent(v, event->localPos(), event->globalPos());
    } else {
        event->ignore();
    }
}

void LipstickCompositorWindow::mouseReleaseEvent(QMouseEvent *event)
{
    QWaylandSurface *m_surface = surface();
    if (m_surface && event->source() != Qt::MouseEventSynthesizedByQt) {
        QWaylandSeat *inputDevice = m_surface->compositor()->seatFor(event);
        inputDevice->sendMouseReleaseEvent(event->button());
    } else {
        event->ignore();
    }
}

void LipstickCompositorWindow::wheelEvent(QWheelEvent *event)
{
    QWaylandSurface *m_surface = surface();
    if (m_surface) {
        QWaylandSeat *inputDevice = m_surface->compositor()->seatFor(event);
        QWaylandView *v = view();
        // Hover mouse above window to allow wheel events to arrive: in its
        // middle (a corner is off a round screen) and with focus, as a touch.
        if (v != inputDevice->mouseFocus()) {
            QPointF middle(width() / 2, height() / 2);
            inputDevice->sendMouseMoveEvent(v, mapToSurface(middle), mapToScene(middle));
            if (m_focusOnTouch && inputDevice->keyboardFocus() != m_surface)
                takeFocus();
        }
        // whole 1/10 notches (12 units) go to the client, the rest waits for the
        // next event of the same direction (a slow crown turn was lost entirely)
        const int dy = event->angleDelta().y();
        if (dy != 0 && m_wheelRemainder != 0 && (m_wheelRemainder > 0) != (dy > 0))
            m_wheelRemainder = 0;
        m_wheelRemainder += dy;
        const int send = m_wheelRemainder / 12 * 12;
        m_wheelRemainder -= send;
        if (send != 0)
            inputDevice->sendMouseWheelEvent(Qt::Vertical, send);
    } else {
        event->ignore();
    }
}

void LipstickCompositorWindow::touchEvent(QTouchEvent *event)
{
    if (touchEventsEnabled() && surface()) {
        handleTouchEvent(event);
        // eos: a touch for this client is a ping for it (EosAnr)
        if (event->type() == QEvent::TouchBegin)
            if (LipstickCompositor *c = LipstickCompositor::instance())
                c->noteTouchDelivered(this);

        static bool lipstick_touch_interception = qEnvironmentVariableIsEmpty("LIPSTICK_NO_TOUCH_INTERCEPTION");
        if (lipstick_touch_interception && event->type() == QEvent::TouchBegin) {
            // On TouchBegin, start intercepting
            if (event->isAccepted() && !m_interceptingTouch) {
                m_interceptingTouch = true;
                window()->installEventFilter(this);
            }
        }
    } else {
        event->ignore();
    }
}

void LipstickCompositorWindow::setBackFromAnywhere(bool enabled)
{
    if (m_backFromAnywhere == enabled)
        return;
    m_backFromAnywhere = enabled;
    emit backFromAnywhereChanged();
}

void LipstickCompositorWindow::setKeyboardOpen(bool open, AsteroidGestureSurface *from)
{
    m_keyboardSurface = from;
    if (m_keyboard.set(open))
        emit keyboardOpenChanged();
}

void LipstickCompositorWindow::keyboardSurfaceGone(AsteroidGestureSurface *from)
{
    if (from != m_keyboardSurface)
        return;
    m_keyboardSurface = nullptr;
    if (m_keyboard.surfaceGone())
        emit keyboardOpenChanged();
}

/* Stock Wear OS (SHORT_PRESS_POWER_CLOSE_IME_OR_GO_HOME): the crown closes
 * the input method first, the client keeps what was typed, the next press
 * goes Home. The client answers with set_keyboard_open(0); one that does not
 * lets the next press go Home (eoskeyboardopen.h). */
bool LipstickCompositorWindow::closeKeyboard()
{
    if (m_keyboard.crown(m_keyboardSurface != nullptr) != EosKeyboard::CloseKeyboard)
        return false;
    return m_keyboardSurface->sendCloseKeyboard();
}

/* Wear OS goes back with a swipe right from anywhere at the root of an
 * application. Lipstick sees every touch of the client (it intercepts the
 * updates), so it watches for one: 32 px to the right (2 x the 8 dp touch slop,
 * stock WearGestureInterceptionDetector), within 45 degrees of
 * the horizontal, while the client allows it (backFromAnywhere, sent per
 * touch). Then the client gets a touch cancel and the rest of the touch
 * drives the compositor's close animation through the backSwipe* signals. */
static const qreal BACK_DECIDE_PX = 32.0;
static const qreal BACK_MAX_SLOPE = 1.0;

/* The swipe follows one point, the one pressed last; other points in the
 * event are left alone (Qt's evdevtouch keeps a contact whose lift it
 * missed in every later event as a stationary point: refusing every event
 * with more than one point would end back from anywhere for good). A new
 * press while a swipe goes on (its lift never came) ends that swipe. */
bool LipstickCompositorWindow::trackBackSwipe(QTouchEvent *event)
{
    const QEventPoint *followed = nullptr;
    for (const QEventPoint &pt : event->points()) {
        if (pt.state() == QEventPoint::State::Pressed) {
            followed = &pt;
            break;
        }
    }
    if (!followed && m_backPointId >= 0)
        followed = event->pointById(m_backPointId);
    if (!followed)
        return m_backSwiping;
    const QEventPoint &p = *followed;
    const qint64 now = event->timestamp();
    // The swipe is followed in screen pixels (the window moves under the finger while it goes
    // on, so not in the window's own coordinates), turned to the user's left and right: under the
    // wrist flip (the compositor root turned 180 degrees, crown on the left) a swipe from the
    // user's left to right is leftward on the panel. The sign is taken at the press, from the
    // window's scene transform (EosWrist::axisSign), and kept for the touch (wrist-orientation-07).
    if (p.state() == QEventPoint::State::Pressed)
        m_backSign = EosWrist::axisSign(mapToScene(QPointF(1, 0)) - mapToScene(QPointF(0, 0)));
    const QPointF pos(m_backSign * p.scenePosition().x(), p.scenePosition().y());
    switch (p.state()) {
    case QEventPoint::State::Pressed:
        if (m_backSwiping) {
            m_backSwiping = false;
            emit backSwipeFinished(0, 0);
        }
        m_backPointId = p.id();
        m_backTracking = m_backFromAnywhere && !m_overridesSystemGestures;
        m_backStart = pos;
        m_backLastX = pos.x();
        m_backSpeed = 0;
        m_backLastTime = now;
        return false;
    case QEventPoint::State::Updated: {
        if (m_backSwiping || m_backTracking) {
            const qint64 dt = now - m_backLastTime;
            if (dt > 0) {
                const qreal inst = (pos.x() - m_backLastX) * 1000.0 / dt;
                m_backSpeed = dt > 100 ? inst : m_backSpeed * 0.4 + inst * 0.6;
            }
            m_backLastX = pos.x();
            m_backLastTime = now;
        }
        if (m_backSwiping) {
            emit backSwipeMoved(qMax<qreal>(0, pos.x() - m_backStart.x()));
            return true;
        }
        if (!m_backTracking)
            return false;
        if (!m_backFromAnywhere || m_overridesSystemGestures) {
            m_backTracking = false;
            return false;
        }
        const qreal dx = pos.x() - m_backStart.x();
        const qreal dy = pos.y() - m_backStart.y();
        if ((qAbs(dy) > BACK_DECIDE_PX && qAbs(dy) > qAbs(dx)) || dx < -BACK_DECIDE_PX) {
            m_backTracking = false;
            return false;
        }
        if (dx < BACK_DECIDE_PX || qAbs(dy) > dx * BACK_MAX_SLOPE)
            return false;
        // ours: the client lets go of the touch
        m_backTracking = false;
        m_backSwiping = true;
        m_backStart.setX(pos.x());
        if (QWaylandSurface *s = surface())
            s->compositor()->seatFor(event)->sendTouchCancelEvent(s->client());
        emit backSwipeStarted();
        return true;
    }
    case QEventPoint::State::Released:
        m_backTracking = false;
        m_backPointId = -1;
        if (m_backSwiping) {
            m_backSwiping = false;
            const qreal speed = now - m_backLastTime > 80 ? 0 : m_backSpeed;
            emit backSwipeFinished(qMax<qreal>(0, pos.x() - m_backStart.x()), speed);
            return true;
        }
        return false;
    default:
        return m_backSwiping;
    }
}

void LipstickCompositorWindow::handleTouchEvent(QTouchEvent *event)
{
    QList<QTouchEvent::TouchPoint> points = event->touchPoints();

    QWaylandSurface *m_surface = surface();
    if (!m_surface) {
        event->ignore();
        return;
    }

    if (trackBackSwipe(event)) {
        event->accept();
        return;
    }

    if (event->touchPointStates() & Qt::TouchPointPressed) {
        foreach (const QTouchEvent::TouchPoint &p, points) {
            if (!m_surface->inputRegionContains(p.pos().toPoint())) {
                event->ignore();
                return;
            }
        }
    }

    QWaylandSeat *inputDevice = m_surface->compositor()->seatFor(event);
    event->accept();

    QWaylandView *vview = view();
    if (vview && (!vview->surface() || vview->surface()->isCursorSurface()))
        vview = Q_NULLPTR;
    inputDevice->setMouseFocus(vview);

    QWaylandView *v = view();
    if (inputDevice->mouseFocus() != v) {
        QPoint pointPos;
        if (!points.isEmpty())
            pointPos = points.at(0).pos().toPoint();
        inputDevice->setMouseFocus(v);

        if (m_focusOnTouch && inputDevice->keyboardFocus() != m_surface) {
            takeFocus();
        }
    }
    inputDevice->sendFullTouchEvent(surface(), event);
}

void LipstickCompositorWindow::handleTouchCancel()
{
    QWaylandSurface *m_surface = surface();
    if (!m_surface)
        return;
    QWaylandSeat *inputDevice = m_surface->compositor()->defaultSeat();
    QWaylandView *v = view();
    if (inputDevice->mouseFocus() == v &&
            (!isVisible() || !isEnabled() || !touchEventsEnabled())) {
        inputDevice->sendTouchCancelEvent(surface()->client());
        inputDevice->setMouseFocus(0);
    }
    if (QWindow *w = window())
        w->removeEventFilter(this);
    m_interceptingTouch = false;
}

void LipstickCompositorWindow::terminateProcess(int killTimeout)
{
    pid_t pid = processId();
    if (pid > 0) {
        kill(pid, SIGTERM);
        QTimer::singleShot(killTimeout, this, SLOT(killProcess()));
    }
}

void LipstickCompositorWindow::killProcess()
{
    pid_t pid = processId();
    if (pid > 0) {
        kill(pid, SIGKILL);
    }
}

bool LipstickCompositorWindow::focusOnTouch() const
{
    return m_focusOnTouch;
}

void LipstickCompositorWindow::setFocusOnTouch(bool focusOnTouch)
{
    if (m_focusOnTouch == focusOnTouch)
        return;

    m_focusOnTouch = focusOnTouch;
    emit focusOnTouchChanged();
}

bool LipstickCompositorWindow::overridesSystemGestures() const
{
    return m_overridesSystemGestures;
}

void LipstickCompositorWindow::setOverridesSystemGestures(bool enabled)
{
    if (m_overridesSystemGestures == enabled)
        return;

    m_overridesSystemGestures = enabled;
    emit overridesSystemGesturesChanged();
}

