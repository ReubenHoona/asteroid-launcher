/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#include "locationtimezone.h"

#include <QDBusPendingCall>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDebug>
#include <QElapsedTimer>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <QTimeZone>

#include <cmath>
#include <memory>

namespace {

// ISO 6709 sign-degrees-minutes[-seconds], e.g. "+4230" or "-0361029"
double parseIso6709(const QString &value, int degreeDigits)
{
    const double sign = value.startsWith(QLatin1Char('-')) ? -1.0 : 1.0;
    const QString digits = value.mid(1);
    const double degrees = digits.left(degreeDigits).toDouble();
    const double minutes = digits.mid(degreeDigits, 2).toDouble();
    const double seconds = digits.length() > degreeDigits + 2 ? digits.mid(degreeDigits + 2, 2).toDouble() : 0.0;
    return sign * (degrees + minutes / 60.0 + seconds / 3600.0);
}

// an IANA name: letters, digits and _+- in parts, no "..", at most 64 characters (asteroid-btsyncd's rule)
bool zoneName(const QString &name)
{
    static const QRegularExpression re(QStringLiteral("^[A-Za-z0-9_+-]+(/[A-Za-z0-9_+-]+)*$"));
    return !name.isEmpty() && name.size() <= 64 && re.match(name).hasMatch();
}

}

LocationTimeZone::LocationTimeZone(QObject *parent, const QDBusConnection &session, const QDBusConnection &system)
    : QObject(parent), m_session(session), m_system(system),
      m_tables({QStringLiteral("/usr/share/zoneinfo/zone1970.tab"), QStringLiteral("/usr/share/zoneinfo/zone.tab")}),
      m_localtime(QStringLiteral("/etc/localtime"))
{
    auto timer = std::make_shared<QElapsedTimer>();
    timer->start();
    m_clock = [timer] { return timer->elapsed(); };
}

void LocationTimeZone::setZoneTables(const QStringList &paths)
{
    m_tables = paths;
    m_zones.clear();
    m_zonesRead = false;
}

void LocationTimeZone::setLocaltimePath(const QString &path)
{
    m_localtime = path;
}

void LocationTimeZone::setClock(const std::function<qint64()> &clock)
{
    m_clock = clock;
}

bool LocationTimeZone::wanted(bool useLocation, bool autoZone, bool locationOn)
{
    return useLocation && autoZone && locationOn;
}

void LocationTimeZone::setConditions(bool useLocation, bool autoZone, bool locationOn)
{
    listen(wanted(useLocation, autoZone, locationOn));
}

void LocationTimeZone::listen(bool on)
{
    if (on == m_listening)
        return;
    const QString service = QString::fromLatin1(ProviderService);
    const QString path = QString::fromLatin1(ProviderPath);
    const QString iface = QString::fromLatin1(PositionInterface);
    const QString member = QStringLiteral("PositionChanged");
    if (on) {
        m_listening = m_session.connect(service, path, iface, member, this, SLOT(positionMessage(QDBusMessage)));
        // a new start looks at the first fix again
        m_lastLookMs = -1;
    } else {
        m_session.disconnect(service, path, iface, member, this, SLOT(positionMessage(QDBusMessage)));
        m_listening = false;
    }
}

QList<LocationTimeZone::Zone> LocationTimeZone::readZoneTable(const QString &path)
{
    static const QRegularExpression coordinates(QStringLiteral("^([+-]\\d{4}(?:\\d{2})?)([+-]\\d{5}(?:\\d{2})?)$"));
    QList<Zone> zones;
    QFile file(path);
    if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
        return zones;
    while (!file.atEnd()) {
        const QString line = QString::fromUtf8(file.readLine()).trimmed();
        if (line.isEmpty() || line.startsWith(QLatin1Char('#')))
            continue;
        const QStringList fields = line.split(QLatin1Char('\t'));
        if (fields.size() < 3)
            continue;
        const QRegularExpressionMatch match = coordinates.match(fields.at(1));
        if (!match.hasMatch() || !zoneName(fields.at(2)))
            continue;
        zones.append({parseIso6709(match.captured(1), 2), parseIso6709(match.captured(2), 3), fields.at(2)});
    }
    return zones;
}

double LocationTimeZone::distanceKm(double lat1, double lon1, double lat2, double lon2)
{
    const double rad = M_PI / 180.0;
    const double dLat = (lat2 - lat1) * rad;
    const double dLon = (lon2 - lon1) * rad;
    const double a = std::sin(dLat / 2) * std::sin(dLat / 2)
            + std::cos(lat1 * rad) * std::cos(lat2 * rad) * std::sin(dLon / 2) * std::sin(dLon / 2);
    return 6371.0 * 2 * std::atan2(std::sqrt(a), std::sqrt(1 - a));
}

QString LocationTimeZone::nearestZone(const QList<Zone> &zones, double latitude, double longitude)
{
    QString nearest;
    double best = 0;
    for (const Zone &z : zones) {
        const double d = distanceKm(latitude, longitude, z.latitude, z.longitude);
        if (nearest.isEmpty() || d < best) {
            nearest = z.name;
            best = d;
        }
    }
    return nearest;
}

QString LocationTimeZone::zoneOfLink(const QString &target)
{
    const int at = target.indexOf(QLatin1String("zoneinfo/"));
    if (at < 0)
        return QString();
    QString zone = target.mid(at + 9);
    // the posix/ and right/ copies name the same zones
    if (zone.startsWith(QLatin1String("posix/")))
        zone = zone.mid(6);
    else if (zone.startsWith(QLatin1String("right/")))
        zone = zone.mid(6);
    return zoneName(zone) ? zone : QString();
}

bool LocationTimeZone::due(qint64 nowMs, qint64 lastMs, double latitude, double longitude, double lastLatitude,
                           double lastLongitude)
{
    if (lastMs < 0 || nowMs < lastMs || nowMs - lastMs >= qint64(LookMinutes) * 60000)
        return true;
    return distanceKm(latitude, longitude, lastLatitude, lastLongitude) >= LookKm;
}

QString LocationTimeZone::zoneInForce() const
{
    const QFileInfo link(m_localtime);
    if (link.isSymLink()) {
        const QString zone = zoneOfLink(link.symLinkTarget());
        if (!zone.isEmpty())
            return zone;
    }
    return QString::fromLatin1(QTimeZone::systemTimeZoneId());
}

void LocationTimeZone::positionMessage(const QDBusMessage &message)
{
    // PositionChanged(i fields, i timestamp, d latitude, d longitude, d altitude, (idd) accuracy)
    const QList<QVariant> args = message.arguments();
    if (!m_listening || args.size() < 4)
        return;
    const int fields = args.at(0).toInt();
    if (!(fields & FieldLatitude) || !(fields & FieldLongitude))
        return;
    bool latOk = false, lonOk = false;
    const double latitude = args.at(2).toDouble(&latOk);
    const double longitude = args.at(3).toDouble(&lonOk);
    if (!latOk || !lonOk || !std::isfinite(latitude) || !std::isfinite(longitude) || std::fabs(latitude) > 90
            || std::fabs(longitude) > 180)
        return;
    const qint64 now = m_clock();
    if (!due(now, m_lastLookMs, latitude, longitude, m_lastLatitude, m_lastLongitude))
        return;
    m_lastLookMs = now;
    m_lastLatitude = latitude;
    m_lastLongitude = longitude;
    look(latitude, longitude);
}

void LocationTimeZone::look(double latitude, double longitude)
{
    if (!m_zonesRead) {
        m_zonesRead = true;
        for (const QString &table : m_tables) {
            m_zones = readZoneTable(table);
            if (!m_zones.isEmpty())
                break;
        }
        if (m_zones.isEmpty())
            qWarning() << "Time zone from the location: no time zone table";
    }
    const QString zone = nearestZone(m_zones, latitude, longitude);
    if (zone.isEmpty() || zone == zoneInForce())
        return;
    QDBusMessage set = QDBusMessage::createMethodCall(QStringLiteral("org.freedesktop.timedate1"),
                                                      QStringLiteral("/org/freedesktop/timedate1"),
                                                      QStringLiteral("org.freedesktop.timedate1"),
                                                      QStringLiteral("SetTimezone"));
    set << zone << false;   // not interactive
    QDBusPendingCallWatcher *watcher = new QDBusPendingCallWatcher(m_system.asyncCall(set), this);
    connect(watcher, &QDBusPendingCallWatcher::finished, this, [this, zone](QDBusPendingCallWatcher *w) {
        QDBusPendingReply<> reply = *w;
        w->deleteLater();
        if (reply.isError()) {
            qWarning() << "Time zone from the location not set:" << reply.error().name();
            return;
        }
        // the zone's name says where the watch is: not logged
        qInfo() << "Time zone set from a location fix";
        emit zoneSet(zone);
    });
}
