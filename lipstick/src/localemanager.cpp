/***************************************************************************
**
** Copyright (C) 2017 Florent Revest <revestflo@gmail.com>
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

#include "localemanager.h"
#include "eoscatalogues.h"

#include <QLocale>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusVariant>
#include <QDBusPendingCall>
#include <QDebug>
#include <QQmlEngine>

LocaleManager::LocaleManager(HomeApplication *app) : QDBusAbstractAdaptor(app)
{
    m_app = app;

    // English fallback catalog, so that ids missing from the current locale's
    // catalog (or locales without a catalog at all) render as English text
    // instead of raw message ids. Installed first: translators are searched
    // most-recently-installed first, so the locale catalog below wins.
    m_fallbackTranslator = new QTranslator(this);
    if (m_fallbackTranslator->load("asteroid-launcher.en", "/usr/share/translations"))
        m_app->installTranslator(m_fallbackTranslator);

    m_translator = new QTranslator(this);
    loadLocaleCatalog();

    QDBusConnection::systemBus().registerObject("/org/nemomobile/lipstick/localemanager", this, QDBusConnection::ExportAllSlots);

    // A language set through systemd-localed by any path (Settings and the phone's language also call
    // selectLocale; setup, localectl and others only localed) is the launcher's at once, and with it the user
    // manager's LANG and a restarted booster, so the apps and services started next have it too (R6 K-05, C-03;
    // an app also takes the system's language when it starts: qml-asteroid LocaleFollower::adoptSystemLanguage).
    // One D-Bus match rule, nothing runs until the language changes.
    QDBusConnection::systemBus().connect(QString(), "/org/freedesktop/locale1", "org.freedesktop.DBus.Properties",
                                         "PropertiesChanged", this,
                                         SLOT(localedChanged(QString,QVariantMap,QStringList)));
}

static QStringList localeList(const QVariant &v)
{
    if (v.canConvert<QDBusArgument>())
        return qdbus_cast<QStringList>(v.value<QDBusArgument>());
    if (v.canConvert<QDBusVariant>())
        return localeList(v.value<QDBusVariant>().variant());
    return v.toStringList();
}

void LocaleManager::localedChanged(const QString &interface, const QVariantMap &changed, const QStringList &)
{
    if (interface != QLatin1String("org.freedesktop.locale1"))
        return;
    const auto it = changed.constFind(QStringLiteral("Locale"));
    if (it == changed.constEnd())
        return;
    for (const QString &entry : localeList(it.value())) {
        if (entry.startsWith(QLatin1String("LANG="))) {
            const QString lang = entry.mid(5).trimmed();
            // the same language (Settings' own selectLocale came first): nothing (selectLocale checks)
            if (!lang.isEmpty())
                selectLocale(lang);
            return;
        }
    }
}

void LocaleManager::loadLocaleCatalog()
{
    // the locale's catalogue as every program of the image chooses it (eoscatalogues.h): an English region of
    // en_001 (the phone's en-NZ) reads en_GB's (R6 K-05), a region without one the language's (de_AT: de_DE, R5 C-04)
    if (!EosCatalogues::load(m_translator, QStringLiteral("asteroid-launcher"), QStringLiteral("/usr/share/translations"),
                             QLocale()))
        qDebug() << "asteroid-launcher: Failed to load" << QLocale().name() << "translations";
    m_app->installTranslator(m_translator);
}

QString LocaleManager::getEmptyString()
{
    return "";
}

void LocaleManager::selectLocale(QString locale)
{
    // Already active, skip the retranslation and booster restart
    if (qgetenv("LANG") == locale.toUtf8())
        return;

    QLocale::setDefault(QLocale(locale));
    qputenv("LANG", locale.toUtf8());

    m_app->removeTranslator(m_translator);
    loadLocaleCatalog();

    // Stock: Configuration.setLocale and every activity and SysUI is recreated at once, no reboot.
    // Every qsTr() / qsTrId() binding of the running QML is evaluated again with the new catalog, not
    // only those that append changesObserver (109 of 226 qsTrId lines before), and the bindings that
    // call Qt.locale() follow localeRevision (locale-formats-02).
    if (m_app->engine())
        m_app->engine()->retranslate();
    m_revision++;
    emit localeRevisionChanged();

    // Propagate the locale to apps: newly spawned processes inherit it from
    // the user session, and the booster respawns with it for prelaunching
    QDBusMessage setEnvironment = QDBusMessage::createMethodCall("org.freedesktop.systemd1", "/org/freedesktop/systemd1", "org.freedesktop.systemd1.Manager", "SetEnvironment");
    setEnvironment << (QStringList() << ("LANG=" + locale));
    QDBusConnection::sessionBus().asyncCall(setEnvironment);
    QDBusMessage restartBooster = QDBusMessage::createMethodCall("org.freedesktop.systemd1", "/org/freedesktop/systemd1", "org.freedesktop.systemd1.Manager", "RestartUnit");
    restartBooster << QString("booster-asteroid-qt6.service") << QString("replace");
    QDBusConnection::sessionBus().asyncCall(restartBooster);

    emit localeChanged();
    emit emptyStringChanged();
}

