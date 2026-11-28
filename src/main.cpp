/*
 * Copyright (C) 2015 Florent Revest <revestflo@gmail.com>
 *               2014 Aleksi Suomalainen <suomalainen.aleksi@gmail.com>
 *               2012 Timur Kristóf <venemo@fedoraproject.org>
 * All rights reserved.
 *
 * You may use this file under the terms of BSD license as follows:
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions are met:
 *     * Redistributions of source code must retain the above copyright
 *       notice, this list of conditions and the following disclaimer.
 *     * Redistributions in binary form must reproduce the above copyright
 *       notice, this list of conditions and the following disclaimer in the
 *       documentation and/or other materials provided with the distribution.
 *     * Neither the name of the author nor the
 *       names of its contributors may be used to endorse or promote products
 *       derived from this software without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND
 * ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED
 * WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE
 * DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDERS OR CONTRIBUTORS BE LIABLE FOR
 * ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES
 * (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES;
 * LOSS OF USE, DATA, OR PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND
 * ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 * (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS
 * SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 */

#include <QFont>
#include <QScreen>
#include <QQmlEngine>
#include <QQmlContext>
#include <QTranslator>
#include <QProcess>
#include <MDConfItem>

#include <lipstickqmltypes.h>
#include <homeapplication.h>
#include <lipsticksettings.h>
#include <notificationmanager.h>
#include <localemanager.h>

#include "applauncherbackground.h"
#include "firstrun.h"
#include "gesturefilterarea.h"
#include "notificationsnoozer.h"
#include "applauncher.h"
#include "watchfacereloader.h"
#include "healthlog.h"
#include "crownbutton.h"
#include "aodbrightness.h"
#include "modes.h"
#include "assistantkey.h"
#include "keyclaims.h"
#include "callstate.h"
#include "ongoingregistry.h"
#include "huboffload.h"
#include "offbody.h"
#include "lockservice.h"
#include "touchobserver.h"
#include "inputdebug.h"
#include "screenreaderinput.h"
#include "facepreviews.h"
#include "eosquietpolicy.h"
#include "wristorientation.h"
#include "worldzones.h"
#include "locationtimezone.h"
#include <eoswrist.h>

int main(int argc, char **argv)
{
    // Every touch move goes to the home screen's QML as it comes: with Qt
    // Quick's touch compression the panels took the finger on every second
    // frame only (drags at 30 Hz, flings at 60). Qt Quick reads this once,
    // at the first touch event, so setting it here is enough; it is the
    // same as QML_NO_TOUCH_COMPRESSION=1 in the service's environment (and
    // applications started from here inherit it as before).
    if (!qEnvironmentVariableIsSet("QML_NO_TOUCH_COMPRESSION"))
        qputenv("QML_NO_TOUCH_COMPRESSION", "1");

    // Registers the org.nemomobile.lipstick QML types, previously provided
    // by lipstick's QML extension plugin.
    registerLipstickTypes();
    HomeApplication app(argc, argv);

    FirstRun *firstRun = new FirstRun();

    QGuiApplication::setFont(QFont("Noto Sans"));
    Qt::ScreenOrientation nativeOrientation = app.primaryScreen()->nativeOrientation();
    QByteArray v = qgetenv("LAUNCHER_NATIVEORIENTATION");
    if (!v.isEmpty()) {
        switch (v.toInt()) {
        case 1:
            nativeOrientation = Qt::PortraitOrientation;
            break;
        case 2:
            nativeOrientation = Qt::LandscapeOrientation;
            break;
        case 4:
            nativeOrientation = Qt::InvertedPortraitOrientation;
            break;
        case 8:
            nativeOrientation = Qt::InvertedLandscapeOrientation;
            break;
        default:
            nativeOrientation = app.primaryScreen()->nativeOrientation();
        }
    }
    if (nativeOrientation == Qt::PrimaryOrientation)
        nativeOrientation = app.primaryScreen()->primaryOrientation();
    app.engine()->rootContext()->setContextProperty("nativeOrientation", nativeOrientation);
    app.engine()->rootContext()->setContextProperty("firstRun", firstRun);

    // Drops the QML component cache when a watchface is installed at runtime so
    // it shows on the homescreen live, without a launcher restart.
    WatchfaceReloader *watchfaceReloader = new WatchfaceReloader(app.engine());
    app.engine()->rootContext()->setContextProperty("watchfaceReloader", watchfaceReloader);
    // the always-on display layout for the sensor hub (stock display offload)
    HubOffload *hubOffload = new HubOffload(&app);
    app.engine()->rootContext()->setContextProperty("hubOffload", hubOffload);
    // The wrist and crown setting (wrist-orientation-03, -14): the dconf key is read here, before
    // the compositor scene exists, so the first frame is already turned (stock flips even its boot
    // animation). QML turns the root by wristOrientation.rotation (compositor.qml); the crown's sign
    // and the sensor hub follow in WristOrientation. A change drops the hub's AOD layout (it was
    // drawn for the other orientation); the next ambient update builds the turned one, never
    // one per minute.
    MDConfItem *wristKey = new MDConfItem(EosWrist::key(), &app);
    WristOrientation *wristOrientation = new WristOrientation(&app);
    wristOrientation->setMode(wristKey->value(0), true);
    QObject::connect(wristKey, &MDConfItem::valueChanged, wristOrientation,
                     [wristKey, wristOrientation] { wristOrientation->setMode(wristKey->value(0)); });
    QObject::connect(wristOrientation, &WristOrientation::flipChanged, hubOffload, &HubOffload::invalidate);
    app.engine()->rootContext()->setContextProperty("wristOrientation", wristOrientation);
    // whether the watch is on the wrist (the hub's off-body sensor, on change
    // only): Settings > Display > Always-on when off wrist, Silence when off wrist
    OffBody *offBody = new OffBody(&app);
    app.engine()->rootContext()->setContextProperty("offBody", offBody);
    // the screen lock: the credential store and whether the watch is locked (qml/lock/Keyguard.qml;
    // Settings sets the PIN or pattern over the session bus, org.asteroidos.launcher.Lock)
    LockService *lockService = new LockService(&app);
    app.engine()->rootContext()->setContextProperty("lockService", lockService);
    // the multi-finger taps of the accessibility features (magnification, vibration watch); it takes
    // no touch and is not installed while both are off
    TouchObserver *touchObserver = new TouchObserver(&app);
    app.engine()->rootContext()->setContextProperty("touchObserver", touchObserver);
    // R7 C-19: Developer options > Pointer location, Show taps, Show rotary input (qml/compositor/InputDebug.qml):
    // the touches and the crown as the window gets them; not installed while the three are off
    InputDebugObserver *inputDebugObserver = new InputDebugObserver(&app);
    app.engine()->rootContext()->setContextProperty("inputDebugObserver", inputDebugObserver);
    // R8 C-08: the screen reader's gestures (qml/a11y/ScreenReader.qml): every touch while the reader runs, the
    // crown while it moves the focus; not installed while the reader is off
    ScreenReaderInput *screenReaderInput = new ScreenReaderInput(&app);
    app.engine()->rootContext()->setContextProperty("screenReaderInput", screenReaderInput);
    // the cached previews of the watch face picker (~/.cache/asteroid-launcher/face-previews)
    FacePreviews *facePreviews = new FacePreviews(QString(), &app);
    app.engine()->rootContext()->setContextProperty("facePreviews", facePreviews);
    // the World clock complication's time zones (A-13): offsets with summer time, the zone chooser's list
    WorldZones *worldZones = new WorldZones(&app);
    app.engine()->rootContext()->setContextProperty("worldZones", worldZones);
    // R8 C-12: Settings > Date & time > Use location: the time zone from a fix another program makes (it never
    // starts one); listening only while Use location, Automatic time zone and Location are on
    {
        LocationTimeZone *locationZone = new LocationTimeZone(&app);
        MDConfItem *useLocation = new MDConfItem(QStringLiteral("/org/asteroidos/settings/location-time-zone"), &app);
        MDConfItem *autoZone = new MDConfItem(QStringLiteral("/org/asteroidos/settings/auto-time-zone"), &app);
        MDConfItem *locationOn = new MDConfItem(QStringLiteral("/org/asteroidos/settings/location-enabled"), &app);
        const auto apply = [locationZone, useLocation, autoZone, locationOn] {
            locationZone->setConditions(useLocation->value(false).toBool(), autoZone->value(true).toBool(),
                                        locationOn->value(true).toBool());
        };
        for (MDConfItem *item : {useLocation, autoZone, locationOn})
            QObject::connect(item, &MDConfItem::valueChanged, locationZone, apply);
        apply();
        // Settings shows Use location and its caption from now on
        MDConfItem supported(QStringLiteral("/org/asteroidos/settings/location-time-zone-supported"));
        if (!supported.value(false).toBool())
            supported.set(true);
    }

    qmlRegisterType<AppLauncherBackground>("org.asteroid.launcher", 1, 0, "AppLauncherBackground");
    qmlRegisterType<GestureFilterArea>("org.asteroid.launcher", 1, 0, "GestureFilterArea");
    qmlRegisterType<NotificationSnoozer>("org.asteroid.launcher", 1, 0, "NotificationSnoozer");
    qmlRegisterType<AppLauncher>("org.asteroid.launcher", 1, 0, "AppLauncher");
    qmlRegisterType<HealthLog>("org.asteroid.launcher", 1, 0, "HealthLog");

    // The crown button as Wear OS uses it (mce sends power_button_trigger)
    CrownButton *crownButton = new CrownButton();
    // Settings > Display > Always-on brightness, to the panel driver
    new AodBrightness(&app);
    // Bedtime, Theater, Battery saver and Extra dim, as Wear OS (modes.h):
    // what they change, and the user's settings they keep
    ModesEngine *modes = new ModesEngine(&app);
    app.engine()->rootContext()->setContextProperty("modes", modes);
    // Bedtime and Theater make the notification server quiet: no feedback or
    // banner from any poster but an alarm's (lipstick eosquietpolicy.h)
    NotificationManager *notificationManager = NotificationManager::instance();
    // ...and an alarm only with the sound and vibration the modes' Customize
    // pages allow (Theater: vibration only)
    QObject::connect(modes, &ModesEngine::changed, notificationManager,
                     [modes, notificationManager] {
                         notificationManager->setQuiet(modes->quiet());
                         notificationManager->setDnd(modes->doNotDisturb());
                         notificationManager->setAlarmMask(modes->alarmMask());
                     });
    notificationManager->setQuiet(modes->quiet());
    // Do Not Disturb holds the watch's own posters too (heads-up-alerts-17): the same
    // dconf key as the phone's (btsyncd); alarms, calls and the critical battery warning pass
    notificationManager->setDnd(modes->doNotDisturb());
    notificationManager->setAlarmMask(modes->alarmMask());
    // Settings > Apps & notifications > App notifications: the watch apps and system services whose
    // notifications are off (dconf /org/asteroidos/notifications/disabled-apps, CR-18); the server drops
    // their posts (lipstick eosdisabledapps.h). Follows the key on change; nothing polls.
    {
        MDConfItem *disabled = new MDConfItem(QStringLiteral("/org/asteroidos/notifications/disabled-apps"), &app);
        auto applyDisabled = [disabled, notificationManager] {
            notificationManager->setDisabledApps(disabled->value(QStringList()).toStringList());
        };
        QObject::connect(disabled, &MDConfItem::valueChanged, &app, applyDisabled);
        applyDisabled();
    }
    // Settings > Vibration > 'Silence when off wrist' (stock: no sound or vibration
    // off the wrist or charging): dconf /org/asteroidos/notifications/silence-off-wrist;
    // never set before, it takes the old 'quiet on the charger' value (eosquietpolicy.h).
    // Follows the hub's off-body sensor (on change) and the charger; nothing polls.
    {
        MDConfItem *silence = new MDConfItem(QStringLiteral("/org/asteroidos/notifications/silence-off-wrist"), &app);
        MDConfItem oldKey(QStringLiteral("/org/asteroidos/notifications/quiet-on-charger"));
        if (!silence->value().isValid())
            silence->set(EosQuiet::silenceDefault(oldKey.value().isValid(), oldKey.value(true).toBool()));
        auto applySilence = [silence, offBody, modes, notificationManager] {
            notificationManager->setSilenced(EosQuiet::silenced(silence->value(false).toBool(),
                                                                offBody->offBody(), modes->charging()));
        };
        QObject::connect(silence, &MDConfItem::valueChanged, &app, applySilence);
        QObject::connect(offBody, &OffBody::changed, &app, applySilence);
        QObject::connect(modes, &ModesEngine::chargingChanged, &app, applySilence);
        applySilence();
    }
    app.engine()->rootContext()->setContextProperty("crownButton", crownButton);
    // The assistant: a hold of the side button (as the stock Pixel Watch 2;
    // mce sends power_button_trigger), and Open()/Ask() on the session bus
    AssistantKey *assistantKey = new AssistantKey(&app);
    app.engine()->rootContext()->setContextProperty("assistantKey", assistantKey);
    // Which key the window in front takes for itself (the alarm presenter:
    // its side button = dismiss, the crown is not its: it goes to the face and
    // the alarm keeps ringing, Q49; an exercise app: its side button), on
    // the session bus: org.asteroidos.launcher.Keys at /org/asteroidos/launcher/keys
    KeyClaims *keyClaims = new KeyClaims(&app);
    app.engine()->rootContext()->setContextProperty("keyClaims", keyClaims);

    // The state of the phone call (0 none, 1 ringing, 2 in progress: lipstickSettings.callState,
    // set by IncomingCall.qml) for the apps that stay quiet in a call: the session bus object
    // org.asteroidos.launcher.Call at /org/asteroidos/launcher/call (CR-03) and the dconf key
    // /org/asteroidos/phone/call-active (CR-09). Event driven: only a change of the state sends.
    CallStateService *callState = new CallStateService(&app);
    QObject::connect(LipstickSettings::instance(), &LipstickSettings::callStateChanged, callState,
                     [callState] { callState->setState(LipstickSettings::instance()->callState()); });
    callState->setState(LipstickSettings::instance()->callState());

    // The ongoing activities (a running timer or stopwatch, a call, media, a workout): the face
    // chip, the privacy status icons. Apps publish on the session bus, org.asteroidos.launcher.Ongoing
    // at /org/asteroidos/launcher/ongoing, or with a notification carrying the x-eos-ongoing hints
    // (ongoingregistry.h, W2-launcher-status)
    OngoingRegistry *ongoingRegistry = new OngoingRegistry(&app);
    app.engine()->rootContext()->setContextProperty("ongoingRegistry", ongoingRegistry);

    // Give these to the environment inside the launcher's wayland compositor
    // Fixes a bug where some applications wouldn't launch, eg. terminal or browser
    setenv("EGL_PLATFORM", "wayland", 1);
    setenv("QT_QPA_PLATFORM", "wayland", 1);
    setenv("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1", 1);

    // Load the compositor scene last: it instantiates the home screen (and the
    // overlays), which rely on the context properties and types set up above.
    app.setCompositorPath("qrc:/Launcher/compositor.qml");
    return app.exec();
}
