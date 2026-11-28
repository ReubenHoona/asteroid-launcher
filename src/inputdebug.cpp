/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "inputdebug.h"

#include <QCoreApplication>
#include <QEvent>
#include <QTouchEvent>
#include <QWheelEvent>

InputDebugObserver::InputDebugObserver(QObject *parent) : QObject(parent)
{
}

void InputDebugObserver::update()
{
    const bool want = m_touches || m_rotary;
    if (want && !m_installed) {
        QCoreApplication::instance()->installEventFilter(this);
        m_installed = true;
    } else if (!want && m_installed) {
        QCoreApplication::instance()->removeEventFilter(this);
        m_installed = false;
    }
    emit wantedChanged();
}

void InputDebugObserver::setTouches(bool on)
{
    if (m_touches == on)
        return;
    m_touches = on;
    update();
}

void InputDebugObserver::setRotary(bool on)
{
    if (m_rotary == on)
        return;
    m_rotary = on;
    update();
}

QVariantMap InputDebugObserver::pointMap(int id, double x, double y, double pressure, double size, const QString &state)
{
    QVariantMap m;
    m.insert(QStringLiteral("id"), id);
    m.insert(QStringLiteral("x"), x);
    m.insert(QStringLiteral("y"), y);
    m.insert(QStringLiteral("pressure"), pressure);
    m.insert(QStringLiteral("size"), size);
    m.insert(QStringLiteral("state"), state);
    return m;
}

bool InputDebugObserver::eventFilter(QObject *watched, QEvent *event)
{
    // one event is seen once for each object it is sent to: only the window's copy counts
    if (!watched->isWindowType())
        return false;
    switch (event->type()) {
    case QEvent::TouchBegin:
    case QEvent::TouchUpdate:
    case QEvent::TouchEnd:
    case QEvent::TouchCancel: {
        if (!m_touches)
            break;
        auto *te = static_cast<QTouchEvent *>(event);
        const bool cancel = event->type() == QEvent::TouchCancel;
        QVariantList points;
        for (const QEventPoint &pt : te->points()) {
            QString state;
            switch (pt.state()) {
            case QEventPoint::Pressed: state = QStringLiteral("down"); break;
            case QEventPoint::Updated: state = QStringLiteral("move"); break;
            case QEventPoint::Released: state = QStringLiteral("up"); break;
            default: state = QStringLiteral("still"); break;
            }
            if (cancel)
                state = QStringLiteral("cancel");
            const QPointF p = pt.scenePosition();
            const QSizeF d = pt.ellipseDiameters();
            points.append(pointMap(pt.id(), p.x(), p.y(), pt.pressure(), qMax(d.width(), d.height()), state));
        }
        emit touch(points, double(te->timestamp()));
        break;
    }
    case QEvent::Wheel: {
        if (!m_rotary)
            break;
        auto *we = static_cast<QWheelEvent *>(event);
        if (we->angleDelta().y() != 0)
            emit rotaryInput(counts(we->angleDelta().y()), double(we->timestamp()));
        break;
    }
    default:
        break;
    }
    // never consumed
    return false;
}
