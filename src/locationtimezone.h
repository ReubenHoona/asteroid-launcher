/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

#ifndef LOCATIONTIMEZONE_H
#define LOCATIONTIMEZONE_H

#include <QDBusConnection>
#include <QDBusMessage>
#include <QList>
#include <QObject>
#include <QString>
#include <QStringList>

#include <functional>

/*
 * R8 C-12: Settings > System > Date & time > Use location (stock pref_locationTimeZoneDetection,
 * clockwork_location_time_zone_detection_enabled, default off): the time zone from where the watch is.
 *
 * Ours takes it only from a fix that is being made anyway: another program has the GNSS on (a workout, Maps,
 * setup's place page) and the GeoClue hybris provider (session bus) sends PositionChanged. This listens to that
 * signal (a match rule: it neither starts the provider nor turns the GNSS on, and nothing comes while the watch
 * sleeps) only while Use location, Automatic time zone and Location are all on (setConditions, from main.cpp's
 * dconf keys), and has no match rule at all otherwise. A fix with a latitude and a longitude is looked at when
 * it is the first, LookMinutes after the last look, or LookKm from it: it maps to the zone whose principal city
 * (tzdata zone1970.tab, else zone.tab) is nearest, as setup's place page does (FirstRun::timezoneForPosition),
 * and when that is not the zone in force (/etc/localtime) timedate1 SetTimezone sets it. No timer runs.
 * Nothing of the position is kept beyond the last look's, in memory, nor logged.
 */
class LocationTimeZone : public QObject
{
    Q_OBJECT
public:
    static constexpr const char *ProviderService = "org.freedesktop.Geoclue.Providers.Hybris";
    static constexpr const char *ProviderPath = "/org/freedesktop/Geoclue/Providers/Hybris";
    static constexpr const char *PositionInterface = "org.freedesktop.Geoclue.Position";
    // GeoClue's PositionFields
    static const int FieldLatitude = 1;
    static const int FieldLongitude = 2;
    // a fix is looked at this long after the last look, or this far from it
    static const int LookMinutes = 15;
    static constexpr double LookKm = 10.0;

    struct Zone {
        double latitude;
        double longitude;
        QString name;
    };

    explicit LocationTimeZone(QObject *parent = nullptr, const QDBusConnection &session = QDBusConnection::sessionBus(),
                              const QDBusConnection &system = QDBusConnection::systemBus());

    // Use location, Automatic time zone and Location: listen while all three are on
    void setConditions(bool useLocation, bool autoZone, bool locationOn);
    bool listening() const { return m_listening; }

    // tests: other zone tables, another /etc/localtime, a clock (monotonic ms)
    void setZoneTables(const QStringList &paths);
    void setLocaltimePath(const QString &path);
    void setClock(const std::function<qint64()> &clock);

    // the pure parts
    static bool wanted(bool useLocation, bool autoZone, bool locationOn);
    static QList<Zone> readZoneTable(const QString &path);
    static QString nearestZone(const QList<Zone> &zones, double latitude, double longitude);
    // the zone of a link target such as "../usr/share/zoneinfo/Europe/Paris"; empty if none
    static QString zoneOfLink(const QString &target);
    static double distanceKm(double lat1, double lon1, double lat2, double lon2);
    // whether a fix is looked at (lastMs < 0: none looked at yet)
    static bool due(qint64 nowMs, qint64 lastMs, double latitude, double longitude, double lastLatitude,
                    double lastLongitude);

signals:
    // timedate1 took the zone (tests)
    void zoneSet(const QString &zone);

private slots:
    void positionMessage(const QDBusMessage &message);

private:
    void listen(bool on);
    void look(double latitude, double longitude);
    QString zoneInForce() const;

    QDBusConnection m_session;
    QDBusConnection m_system;
    bool m_listening = false;
    QStringList m_tables;
    QString m_localtime;
    QList<Zone> m_zones;
    bool m_zonesRead = false;
    std::function<qint64()> m_clock;
    qint64 m_lastLookMs = -1;
    double m_lastLatitude = 0;
    double m_lastLongitude = 0;
};

#endif // LOCATIONTIMEZONE_H
