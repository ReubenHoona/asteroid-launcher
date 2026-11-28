/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 */

// R8 C-12: LocationTimeZone (src/locationtimezone.h): the rule, the zone table, the link's zone, the look's
// throttle, and against a fake GeoClue hybris provider and a fake timedate1 on a private bus (the session bus is
// the system bus too):
//   dbus-run-session -- ./tst_locationtimezone
// The zones and positions are invented (Test/East, Test/West, Test/North near 0,0).

#include "locationtimezone.h"

#include <QCoreApplication>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusContext>
#include <QDBusError>
#include <QDBusMessage>
#include <QDir>
#include <QEventLoop>
#include <QFile>
#include <QTemporaryDir>
#include <QTimer>
#include <cstdio>

static int failures = 0;
static int checks = 0;
#define CHECK(cond) do { checks++; if (!(cond)) { fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failures++; } } while (0)

static void spin(int ms)
{
    QEventLoop loop;
    QTimer::singleShot(ms, &loop, &QEventLoop::quit);
    loop.exec();
}

// timedate1: SetTimezone(s zone, b interactive), what the watch's timedated takes
class FakeTimedate : public QObject, protected QDBusContext
{
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.timedate1")
public:
    QStringList zones;
    bool refuse = false;
    QString link;
    QString root;
public slots:
    void SetTimezone(const QString &zone, bool interactive)
    {
        Q_UNUSED(interactive)
        zones << zone;
        if (refuse) {
            sendErrorReply(QDBusError::AccessDenied, QStringLiteral("not allowed"));
            return;
        }
        // as timedated: /etc/localtime points at the new zone
        QFile::remove(link);
        QFile::link(root + QStringLiteral("/share/zoneinfo/") + zone, link);
    }
};

static QDBusConnection provider = QDBusConnection(QString());

// PositionChanged(i fields, i timestamp, d latitude, d longitude, d altitude, (idd) accuracy) from the connection
static void fix(QDBusConnection &from, int fields, double latitude, double longitude)
{
    QDBusMessage sig = QDBusMessage::createSignal(QString::fromLatin1(LocationTimeZone::ProviderPath),
                                                  QString::fromLatin1(LocationTimeZone::PositionInterface),
                                                  QStringLiteral("PositionChanged"));
    QDBusArgument accuracy;
    accuracy.beginStructure();
    accuracy << 3 << 20.0 << 30.0;
    accuracy.endStructure();
    sig << fields << 0 << latitude << longitude << 0.0 << QVariant::fromValue(accuracy);
    CHECK(from.send(sig));
    spin(150);
}

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    QDBusConnection bus = QDBusConnection::sessionBus();
    if (!bus.isConnected()) {
        fprintf(stderr, "no session bus (run under dbus-run-session)\n");
        return 2;
    }
    QTemporaryDir dir;
    CHECK(dir.isValid());
    const QString root = dir.path();

    // ---- the rule: all three on ----
    for (int i = 0; i < 8; i++)
        CHECK(LocationTimeZone::wanted(i & 1, i & 2, i & 4) == (i == 7));

    // ---- the zone table (zone1970.tab's format), its bad lines left out ----
    const QString table = root + QStringLiteral("/zone1970.tab");
    {
        QFile f(table);
        CHECK(f.open(QIODevice::WriteOnly));
        f.write("# an invented table\n"
                "XX\t+0000+01000\tTest/East\tthe east\n"
                "XX\t+0000-01000\tTest/West\n"
                "XX\t+4500+00000\tTest/North\n"
                "XX\tbad\tTest/Bad\n"
                "XX\t+0000+00000\t../Test\n"
                "XX\t+0000+00000\n");
    }
    const QList<LocationTimeZone::Zone> zones = LocationTimeZone::readZoneTable(table);
    CHECK(zones.size() == 3);
    CHECK(zones.size() == 3 && zones[0].name == QStringLiteral("Test/East") && zones[0].longitude == 10.0);
    CHECK(zones.size() == 3 && zones[2].latitude == 45.0);
    CHECK(LocationTimeZone::readZoneTable(root + QStringLiteral("/none.tab")).isEmpty());
    CHECK(LocationTimeZone::nearestZone(zones, 0, 5) == QStringLiteral("Test/East"));
    CHECK(LocationTimeZone::nearestZone(zones, 0.5, -3) == QStringLiteral("Test/West"));
    CHECK(LocationTimeZone::nearestZone(zones, 40, 0) == QStringLiteral("Test/North"));
    CHECK(LocationTimeZone::nearestZone({}, 0, 0).isEmpty());

    // ---- the zone in force from /etc/localtime's target ----
    CHECK(LocationTimeZone::zoneOfLink(QStringLiteral("../usr/share/zoneinfo/Etc/GMT-3")) == QStringLiteral("Etc/GMT-3"));
    CHECK(LocationTimeZone::zoneOfLink(QStringLiteral("/usr/share/zoneinfo/posix/Etc/UTC")) == QStringLiteral("Etc/UTC"));
    CHECK(LocationTimeZone::zoneOfLink(QStringLiteral("/usr/share/zoneinfo/Test/East")) == QStringLiteral("Test/East"));
    CHECK(LocationTimeZone::zoneOfLink(QStringLiteral("/etc/other")).isEmpty());
    CHECK(LocationTimeZone::zoneOfLink(QStringLiteral("/usr/share/zoneinfo/../x")).isEmpty());

    // ---- when a fix is looked at: the first, 15 minutes on, or 10 km away ----
    CHECK(LocationTimeZone::due(5000, -1, 0, 0, 0, 0));
    CHECK(!LocationTimeZone::due(60000, 0, 0, 0, 0, 0));
    CHECK(LocationTimeZone::due(15 * 60000, 0, 0, 0, 0, 0));
    CHECK(!LocationTimeZone::due(60000, 0, 0, 0.05, 0, 0));    // about 5.6 km
    CHECK(LocationTimeZone::due(60000, 0, 0, 0.2, 0, 0));      // about 22 km
    CHECK(LocationTimeZone::due(1000, 5000, 0, 0, 0, 0));      // a clock that went back
    CHECK(LocationTimeZone::distanceKm(0, 0, 0, 1) > 111 && LocationTimeZone::distanceKm(0, 0, 0, 1) < 112);

    // ---- on the bus: the fake timedate1, the fake provider, /etc/localtime in the test's folder ----
    CHECK(QDir().mkpath(root + QStringLiteral("/share/zoneinfo/Test")));
    for (const char *z : {"East", "West", "North"}) {
        QFile f(root + QStringLiteral("/share/zoneinfo/Test/") + QLatin1String(z));
        CHECK(f.open(QIODevice::WriteOnly));
    }
    const QString localtime = root + QStringLiteral("/localtime");
    CHECK(QFile::link(root + QStringLiteral("/share/zoneinfo/Test/West"), localtime));
    FakeTimedate timedate;
    timedate.link = localtime;
    timedate.root = root;
    CHECK(bus.registerService(QStringLiteral("org.freedesktop.timedate1")));
    CHECK(bus.registerObject(QStringLiteral("/org/freedesktop/timedate1"), &timedate, QDBusConnection::ExportAllSlots));
    provider = QDBusConnection::connectToBus(QDBusConnection::SessionBus, QStringLiteral("fake-provider"));
    CHECK(provider.isConnected());
    CHECK(provider.registerService(QString::fromLatin1(LocationTimeZone::ProviderService)));

    qint64 now = 0;
    LocationTimeZone ltz;
    ltz.setZoneTables({root + QStringLiteral("/none.tab"), table});
    ltz.setLocaltimePath(localtime);
    ltz.setClock([&now] { return now; });
    int set = 0;
    QString lastSet;
    QObject::connect(&ltz, &LocationTimeZone::zoneSet, [&](const QString &z) { set++; lastSet = z; });

    // off: no match rule, a fix changes nothing
    CHECK(!ltz.listening());
    fix(provider, 3, 0, 5);
    CHECK(timedate.zones.isEmpty());
    ltz.setConditions(true, true, false);       // Location off
    CHECK(!ltz.listening());
    ltz.setConditions(true, false, true);       // Automatic time zone off
    CHECK(!ltz.listening());

    // on: the first fix sets the nearest zone
    ltz.setConditions(true, true, true);
    CHECK(ltz.listening());
    fix(provider, 3, 0, 5);
    CHECK(timedate.zones == QStringList{QStringLiteral("Test/East")});
    CHECK(set == 1 && lastSet == QStringLiteral("Test/East"));
    // a minute on, close by: not looked at; a fix without a longitude: none
    now += 60000;
    fix(provider, 3, 0.01, 5.01);
    now += 15 * 60000;
    fix(provider, 1, 0, -3);
    CHECK(timedate.zones.size() == 1);
    // 16 minutes on: looked at, the zone in force already
    fix(provider, 3, 0, 5);
    CHECK(timedate.zones.size() == 1);
    // the same signal from another sender than the provider: nothing
    now += 60 * 60000;
    fix(bus, 3, 0, -3);
    CHECK(timedate.zones.size() == 1);
    // far away: the zone there
    fix(provider, 3, 0, -3);
    CHECK(timedate.zones.size() == 2 && timedate.zones.last() == QStringLiteral("Test/West"));
    CHECK(set == 2 && lastSet == QStringLiteral("Test/West"));
    // timedate1 refuses: nothing taken, tried again at the next look
    timedate.refuse = true;
    fix(provider, 3, 40, 0);
    CHECK(timedate.zones.size() == 3 && set == 2);
    timedate.refuse = false;
    now += 15 * 60000;
    fix(provider, 3, 40, 0.01);
    CHECK(timedate.zones.size() == 4 && set == 3 && lastSet == QStringLiteral("Test/North"));

    // Use location off: the match rule goes, a fix changes nothing
    ltz.setConditions(false, true, true);
    CHECK(!ltz.listening());
    now += 60 * 60000;
    fix(provider, 3, 0, 5);
    CHECK(timedate.zones.size() == 4);
    // and on again: the first fix is looked at at once
    ltz.setConditions(true, true, true);
    fix(provider, 3, 0, 5);
    CHECK(timedate.zones.size() == 5 && timedate.zones.last() == QStringLiteral("Test/East"));

    printf("tst_locationtimezone: %d checks, %d failed\n", checks, failures);
    return failures ? 1 : 0;
}

#include "tst_locationtimezone.moc"
