/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef INPUTDEBUG_H
#define INPUTDEBUG_H

#include <QObject>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

/* R7 C-19: Developer options > Pointer location, Show taps and Show rotary input (stock PointerLocationView,
 * the input manager's show_touches spots and FocusEventDebugView's rotary views, all drawn over everything).
 * Every touch and crown event the compositor's window gets goes to the overlay (qml/compositor/InputDebug.qml)
 * as it comes. The filter is on the application only while a switch wants it (as TouchObserver), takes only the
 * window's copy of an event and never consumes one: nothing changes for the applications. */
class InputDebugObserver : public QObject
{
    Q_OBJECT
    Q_PROPERTY(bool touches READ touches WRITE setTouches NOTIFY wantedChanged)
    Q_PROPERTY(bool rotary READ rotary WRITE setRotary NOTIFY wantedChanged)
    Q_PROPERTY(bool installed READ installed NOTIFY wantedChanged)

public:
    explicit InputDebugObserver(QObject *parent = nullptr);

    bool touches() const { return m_touches; }
    bool rotary() const { return m_rotary; }
    bool installed() const { return m_installed; }
    void setTouches(bool on);
    void setRotary(bool on);

    /* one touch point as QML gets it: {id, x, y (the window's px), pressure, size (the touch's diameter in px),
     * state: "down", "move", "still", "up" or "cancel"} */
    static QVariantMap pointMap(int id, double x, double y, double pressure, double size, const QString &state);
    /* the crown's turn in a wheel event, in crown counts: the compositor's window gets 12 angle units a count
     * (lipstick hands the clients whole counts, LipstickCompositorWindow::wheelEvent; stock's AXIS_SCROLL is
     * 0.0117 a count, pixart_pat9126.idc) */
    static double counts(int angleDeltaY) { return angleDeltaY / 12.0; }

signals:
    void wantedChanged();
    /* the points of one touch event, at its time (ms) */
    void touch(const QVariantList &points, double timeMs);
    /* one crown event: its turn in crown counts (the sign of Qt's wheel), at its time (ms) */
    void rotaryInput(double value, double timeMs);

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void update();

    bool m_touches = false;
    bool m_rotary = false;
    bool m_installed = false;
};

#endif // INPUTDEBUG_H
