set(SRC
	main.cpp
	applauncherbackground.cpp
	firstrun.cpp
	gesturefilterarea.cpp
	applauncher.cpp
	notificationsnoozer.cpp
	watchfacereloader.cpp
	healthlog.cpp
	crownbutton.cpp
	aodbrightness.cpp
	modescore.cpp
	modes.cpp
	mediamute.cpp
	assistantkey.cpp
	keyclaims.cpp
	callstate.cpp
	ongoingregistry.cpp
	huboffload.cpp
	offbody.cpp
	lockservice.cpp
	touchobserver.cpp
	inputdebug.cpp
	screenreaderinput.cpp
	facepreviews.cpp
	wristorientation.cpp
	worldzones.cpp
	locationtimezone.cpp
	eoslayout.c)
set(HEADERS
	applauncherbackground.h
	eosbootfeedback.h
	firstrun.h
	gesturefilterarea.h
	swipevelocity.h
	applauncher.h
	notificationsnoozer.h
	watchfacereloader.h
	healthlog.h
	crownbutton.h
	aodbrightness.h
	modescore.h
	modes.h
	mediamute.h
	assistantkey.h
	keyclaims.h
	callstate.h
	ongoingregistry.h
	huboffload.h
	offbody.h
	lockservice.h
	eoslock.h
	touchobserver.h
	inputdebug.h
	screenreaderinput.h
	eostouch.h
	facepreviews.h
	wristorientation.h
	worldzones.h
	locationtimezone.h
	eoshubdigits.h
	eoslayout.h)

add_executable(asteroid-launcher ${SRC} ${HEADERS} resources-qml.qrc)

set(QML_FILES
	qml/MainScreen.qml
	qml/today/Today.qml
	qml/compositor/compositor.qml
	qml/compositor/WindowWrapperBase.qml
	qml/compositor/CircleMaskShader.qml
	qml/compositor/LaunchSplash.qml
	qml/compositor/NightLight.qml
	qml/misc/Splash.qml
	qml/misc/PanelsGrid.qml
	qml/misc/ShutdownScreen.qml
	qml/misc/ModeScreen.qml
	qml/misc/BluetoothAgent.qml
	qml/misc/BootFeedback.qml
	qml/system/FindPhone.qml
	qml/system/PhoneAway.qml
	qml/system/SmartLinks.qml
	qml/system/MediaAutoLaunch.qml
	qml/system/NavAutoLaunch.qml
	qml/system/GoalCelebration.qml
	qml/system/goals.js
	qml/system/PhoneLanguage.qml
	qml/system/phonelanguage.js
	qml/system/VolumePopup.qml
	qml/system/VolumeStepSound.qml
	qml/system/LiveUpdate.qml
	qml/system/liveupdate.js
	qml/system/HrAlert.qml
	qml/system/hralert.js
	qml/system/ThermalUi.qml
	qml/system/thermal.js
	qml/system/smartlinks.js
	qml/misc/desktop.js
	qml/misc/tray.js
	qml/misc/pager.js
	qml/misc/AppDrawer.qml
	qml/misc/Recents.qml
	qml/misc/recents.js
	qml/misc/FacePicker.qml
	qml/misc/FaceAddList.qml
	qml/misc/FaceFavourites.qml
	qml/misc/FaceStyle.qml
	qml/misc/FacePreviewRenderer.qml
	qml/misc/CurvedTopText.qml
	qml/misc/RoundMask.qml
	qml/misc/facepicker.js
	qml/notifications/NotificationStream.qml
	qml/notifications/NotificationCard.qml
	qml/notifications/NotificationText.qml
	qml/notifications/NotificationPicture.qml
	qml/notifications/NotificationConversation.qml
	qml/notifications/NotificationMessageHeader.qml
	qml/notifications/NotificationBlockingMenu.qml
	qml/tiles/TileBase.qml
	qml/tiles/TileCard.qml
	qml/tiles/TileTime.qml
	qml/tiles/CircleGrid.qml
	qml/tiles/AssistantTileEditor.qml
	qml/tiles/clocklogic.js
	qml/tiles/tileactions.js
	qml/tiles/EmptyTile.qml
	qml/tiles/TileAddList.qml
	qml/tiles/tileseditor.js
	qml/tiles/TilesEditor.qml
	qml/tiles/HeartRateTile.qml
	qml/tiles/StepsTile.qml
	qml/tiles/WeatherTile.qml
	qml/tiles/AgendaTile.qml
	qml/tiles/TimerTile.qml
	qml/tiles/MediaTile.qml
	qml/tiles/AssistantTile.qml
	qml/tiles/AlarmTile.qml
	qml/tiles/BatteryTile.qml
	qml/tiles/WeatherSource.qml
	qml/tiles/SleepTile.qml
	qml/tiles/FocusMetricsTile.qml
	qml/tiles/CardioLoadTile.qml
	qml/tiles/ExerciseTile.qml
	qml/tiles/LastActivityTile.qml
	qml/tiles/LastActivitySource.qml
	qml/tiles/SolarTile.qml
	qml/tiles/UvTile.qml
	qml/tiles/FavoritesTile.qml
	qml/tiles/ContactTile.qml
	qml/tiles/MapsTile.qml
	qml/tiles/QuickAddTile.qml
	qml/tiles/tilecontent.js
	qml/tiles/exercisetypes.js
	qml/complications/ComplicationSources.qml
	qml/complications/ComplicationView.qml
	qml/complications/AgendaSource.qml
	qml/complications/ClockSource.qml
	qml/complications/MediaSource.qml
	qml/complications/HealthSource.qml
	qml/complications/ContactSource.qml
	qml/complications/complications.js
	qml/complications/FaceEditor.qml
	qml/complications/EditorSelector.qml
	qml/complications/EditorListPage.qml
	qml/complications/EditorSheet.qml
	qml/complications/EditorOptionsList.qml
	qml/complications/EditorProviderList.qml
	qml/complications/EditorParamList.qml
	qml/complications/EditorDatePage.qml
	qml/complications/EditorSlotsPage.qml
	qml/complications/EditorBoolPage.qml
	qml/complications/EditorDots.qml
	qml/complications/WorldClockChooser.qml
	qml/complications/faceeditor.js
	qml/home/FaceColors.qml
	qml/home/SimpleFace.qml
	qml/assistant/AssistantOverlay.qml
	qml/assistant/AssistantActions.qml
	qml/assistant/AssistantAgenda.qml
	qml/assistant/AssistantHealth.qml
	qml/assistant/HotwordArm.qml
	qml/assistant/AssistantGlow.qml
	qml/assistant/AssistantSpark.qml
	qml/notifications/NotificationActions.qml
	qml/notifications/NotificationActionsPage.qml
	qml/notifications/CardActions.qml
	qml/notifications/cardactions.js
	qml/notifications/NotificationRemote.qml
	qml/notifications/NotificationInputButton.qml
	qml/notifications/NotificationPhoneIcon.qml
	qml/notifications/NotificationProgress.qml
	qml/notifications/NotificationButton.qml
	qml/notifications/NotificationIndicator.qml
	qml/notifications/NotificationView.qml
	qml/notifications/NotificationsPanel.qml
	qml/notifications/NotificationPreview.qml
	qml/notifications/Glanceable.qml
	qml/notifications/HunBubble.qml
	qml/notifications/HeadsUpDetail.qml
	qml/notifications/headsup.js
	qml/notifications/IncomingCall.qml
	qml/calls/InCall.qml
	qml/calls/CallAudio.qml
	qml/calls/CallVolumeArc.qml
	qml/calls/CallVolume.qml
	qml/calls/IncomingCallMore.qml
	qml/calls/InCallMore.qml
	qml/calls/InCallKeypad.qml
	qml/notifications/PhoneAlarm.qml
	qml/notifications/FindWatch.qml
	qml/quickpanel/QuickPanel.qml
	qml/quickpanel/QuickPanelToggle.qml
	qml/quickpanel/ModeDialog.qml
	qml/quickpanel/StatusTray.qml
	qml/quickpanel/qs.js
	qml/firstrun/FirstRunConfig.qml
	qml/firstrun/SetupCharge.qml
	qml/firstrun/SetupCheck.qml
	qml/firstrun/SetupCode.qml
	qml/firstrun/SetupComplete.qml
	qml/firstrun/SetupConnecting.qml
	qml/firstrun/SetupDate.qml
	qml/firstrun/SetupFirst.qml
	qml/firstrun/SetupGps.qml
	qml/firstrun/SetupHelp.qml
	qml/firstrun/SetupInstructions.qml
	qml/firstrun/SetupList.qml
	qml/firstrun/SetupTime.qml
	qml/firstrun/Tutorial.qml
	qml/firstrun/TutorialHint.qml
	qml/firstrun/setup.js
	qml/firstrun/tutorial.js
	qml/firstrun/WhatsNew.qml
	qml/firstrun/whatsnew.js
	qml/compositor/KeyRouter.qml
	qml/compositor/keymap.js
	qml/compositor/lifecycle.js
	qml/compositor/windowmotion.js
	qml/compositor/AppOpen.qml
	qml/compositor/WatchfaceReveal.qml
	qml/compositor/AppLifecycle.qml
	qml/compositor/WindowTransitions.qml
	qml/compositor/OverlayArbiter.qml
	qml/compositor/InputDebug.qml
	qml/compositor/DebugLayoutOverlay.qml
	qml/home/FaceLayer.qml
	qml/home/Trays.qml
	qml/home/TilesRing.qml
	qml/home/TilesIndicator.qml
	qml/home/AmbientController.qml
	qml/home/ChargingController.qml
	qml/charging/charging.js
	qml/charging/Bolt.qml
	qml/charging/ChargingScreen.qml
	qml/charging/ChargerProblem.qml
	qml/home/HomeOverlays.qml
	qml/home/StatusSlot.qml
	qml/home/ambient.js
	qml/home/requests.js
	qml/home/status.js
	qml/home/unread.js
	qml/home/ongoing.js
	qml/home/StatusSources.qml
	qml/home/FaceStatusIcon.qml
	qml/home/LiveSpace.qml
	qml/home/FaceOverlayRow.qml
	qml/home/OngoingFeed.qml
	qml/home/MediaOngoing.qml
	qml/home/LiveChips.qml
	qml/home/LiveMenu.qml
	qml/compositor/AmbientLite.qml
	qml/compositor/BurnInMask.qml
	qml/system/PowerMenu.qml
	qml/system/TouchLock.qml
	qml/system/Sos.qml
	qml/system/CrashDialog.qml
	qml/system/AppErrors.qml
	qml/system/ScreenshotOverlay.qml
	qml/system/system.js
	qml/lock/lock.js
	qml/lock/PinPad.qml
	qml/lock/PatternPad.qml
	qml/lock/Keyguard.qml
	qml/lock/BootupLock.qml
	qml/lock/LockoutDialog.qml
	qml/a11y/a11y.js
	qml/a11y/Magnifier.qml
	qml/a11y/ColorCorrection.qml
	qml/a11y/VibrationWatch.qml
	qml/a11y/ScreenReader.qml
	qml/a11y/ScreenReaderTree.qml
)

set_source_files_properties(qml/MainScreen.qml                       PROPERTIES QT_RESOURCE_ALIAS MainScreen.qml)
set_source_files_properties(qml/today/Today.qml                      PROPERTIES QT_RESOURCE_ALIAS Today.qml)
set_source_files_properties(qml/compositor/compositor.qml            PROPERTIES QT_RESOURCE_ALIAS compositor.qml)
set_source_files_properties(qml/compositor/WindowWrapperBase.qml     PROPERTIES QT_RESOURCE_ALIAS compositor/WindowWrapperBase.qml)
set_source_files_properties(qml/compositor/CircleMaskShader.qml      PROPERTIES QT_RESOURCE_ALIAS compositor/CircleMaskShader.qml)
set_source_files_properties(qml/compositor/LaunchSplash.qml          PROPERTIES QT_RESOURCE_ALIAS compositor/LaunchSplash.qml)
set_source_files_properties(qml/compositor/NightLight.qml            PROPERTIES QT_RESOURCE_ALIAS compositor/NightLight.qml)
set_source_files_properties(qml/misc/Splash.qml                      PROPERTIES QT_RESOURCE_ALIAS Splash.qml)
set_source_files_properties(qml/misc/PanelsGrid.qml                  PROPERTIES QT_RESOURCE_ALIAS PanelsGrid.qml)
set_source_files_properties(qml/misc/ShutdownScreen.qml              PROPERTIES QT_RESOURCE_ALIAS system/ShutdownScreen.qml)
set_source_files_properties(qml/misc/ModeScreen.qml                  PROPERTIES QT_RESOURCE_ALIAS system/ModeScreen.qml)
set_source_files_properties(qml/misc/BluetoothAgent.qml              PROPERTIES QT_RESOURCE_ALIAS connectivity/BluetoothAgent.qml)
set_source_files_properties(qml/misc/BootFeedback.qml               PROPERTIES QT_RESOURCE_ALIAS BootFeedback.qml)
set_source_files_properties(qml/system/FindPhone.qml                 PROPERTIES QT_RESOURCE_ALIAS system/FindPhone.qml)
set_source_files_properties(qml/system/PhoneAway.qml                 PROPERTIES QT_RESOURCE_ALIAS system/PhoneAway.qml)
set_source_files_properties(qml/system/SmartLinks.qml                PROPERTIES QT_RESOURCE_ALIAS system/SmartLinks.qml)
set_source_files_properties(qml/system/MediaAutoLaunch.qml           PROPERTIES QT_RESOURCE_ALIAS system/MediaAutoLaunch.qml)
set_source_files_properties(qml/system/NavAutoLaunch.qml             PROPERTIES QT_RESOURCE_ALIAS system/NavAutoLaunch.qml)
set_source_files_properties(qml/system/GoalCelebration.qml           PROPERTIES QT_RESOURCE_ALIAS system/GoalCelebration.qml)
set_source_files_properties(qml/system/goals.js                      PROPERTIES QT_RESOURCE_ALIAS system/goals.js)
set_source_files_properties(qml/system/PhoneLanguage.qml             PROPERTIES QT_RESOURCE_ALIAS system/PhoneLanguage.qml)
set_source_files_properties(qml/system/phonelanguage.js              PROPERTIES QT_RESOURCE_ALIAS system/phonelanguage.js)
set_source_files_properties(qml/system/VolumePopup.qml               PROPERTIES QT_RESOURCE_ALIAS system/VolumePopup.qml)
set_source_files_properties(qml/system/VolumeStepSound.qml           PROPERTIES QT_RESOURCE_ALIAS system/VolumeStepSound.qml)
set_source_files_properties(qml/system/LiveUpdate.qml                PROPERTIES QT_RESOURCE_ALIAS system/LiveUpdate.qml)
set_source_files_properties(qml/system/liveupdate.js                 PROPERTIES QT_RESOURCE_ALIAS system/liveupdate.js)
set_source_files_properties(qml/system/HrAlert.qml                   PROPERTIES QT_RESOURCE_ALIAS system/HrAlert.qml)
set_source_files_properties(qml/system/hralert.js                    PROPERTIES QT_RESOURCE_ALIAS system/hralert.js)
set_source_files_properties(qml/system/ThermalUi.qml                 PROPERTIES QT_RESOURCE_ALIAS system/ThermalUi.qml)
set_source_files_properties(qml/system/thermal.js                    PROPERTIES QT_RESOURCE_ALIAS system/thermal.js)
set_source_files_properties(qml/system/smartlinks.js                 PROPERTIES QT_RESOURCE_ALIAS system/smartlinks.js)
set_source_files_properties(qml/misc/desktop.js                      PROPERTIES QT_RESOURCE_ALIAS desktop.js)
set_source_files_properties(qml/firstrun/FirstRunConfig.qml         PROPERTIES QT_RESOURCE_ALIAS firstrun/FirstRunConfig.qml)
set_source_files_properties(qml/firstrun/SetupCharge.qml            PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupCharge.qml)
set_source_files_properties(qml/firstrun/SetupCheck.qml             PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupCheck.qml)
set_source_files_properties(qml/firstrun/SetupCode.qml              PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupCode.qml)
set_source_files_properties(qml/firstrun/SetupComplete.qml          PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupComplete.qml)
set_source_files_properties(qml/firstrun/SetupConnecting.qml        PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupConnecting.qml)
set_source_files_properties(qml/firstrun/SetupDate.qml              PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupDate.qml)
set_source_files_properties(qml/firstrun/SetupFirst.qml             PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupFirst.qml)
set_source_files_properties(qml/firstrun/SetupGps.qml               PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupGps.qml)
set_source_files_properties(qml/firstrun/SetupHelp.qml              PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupHelp.qml)
set_source_files_properties(qml/firstrun/SetupInstructions.qml      PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupInstructions.qml)
set_source_files_properties(qml/firstrun/SetupList.qml              PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupList.qml)
set_source_files_properties(qml/firstrun/SetupTime.qml              PROPERTIES QT_RESOURCE_ALIAS firstrun/SetupTime.qml)
set_source_files_properties(qml/firstrun/Tutorial.qml               PROPERTIES QT_RESOURCE_ALIAS firstrun/Tutorial.qml)
set_source_files_properties(qml/firstrun/TutorialHint.qml           PROPERTIES QT_RESOURCE_ALIAS firstrun/TutorialHint.qml)
set_source_files_properties(qml/firstrun/setup.js                   PROPERTIES QT_RESOURCE_ALIAS firstrun/setup.js)
set_source_files_properties(qml/firstrun/tutorial.js                PROPERTIES QT_RESOURCE_ALIAS firstrun/tutorial.js)
set_source_files_properties(qml/firstrun/WhatsNew.qml                PROPERTIES QT_RESOURCE_ALIAS firstrun/WhatsNew.qml)
set_source_files_properties(qml/firstrun/whatsnew.js                 PROPERTIES QT_RESOURCE_ALIAS firstrun/whatsnew.js)
set_source_files_properties(qml/misc/tray.js                         PROPERTIES QT_RESOURCE_ALIAS tray.js)
set_source_files_properties(qml/misc/pager.js                        PROPERTIES QT_RESOURCE_ALIAS pager.js)
set_source_files_properties(qml/misc/AppDrawer.qml                   PROPERTIES QT_RESOURCE_ALIAS AppDrawer.qml)
set_source_files_properties(qml/misc/Recents.qml                     PROPERTIES QT_RESOURCE_ALIAS Recents.qml)
set_source_files_properties(qml/misc/recents.js                      PROPERTIES QT_RESOURCE_ALIAS recents.js)
set_source_files_properties(qml/misc/FacePicker.qml                  PROPERTIES QT_RESOURCE_ALIAS FacePicker.qml)
set_source_files_properties(qml/misc/FaceAddList.qml              PROPERTIES QT_RESOURCE_ALIAS FaceAddList.qml)
set_source_files_properties(qml/misc/FaceFavourites.qml           PROPERTIES QT_RESOURCE_ALIAS FaceFavourites.qml)
set_source_files_properties(qml/misc/FaceStyle.qml                PROPERTIES QT_RESOURCE_ALIAS FaceStyle.qml)
set_source_files_properties(qml/misc/FacePreviewRenderer.qml      PROPERTIES QT_RESOURCE_ALIAS FacePreviewRenderer.qml)
set_source_files_properties(qml/misc/CurvedTopText.qml            PROPERTIES QT_RESOURCE_ALIAS CurvedTopText.qml)
set_source_files_properties(qml/misc/RoundMask.qml                PROPERTIES QT_RESOURCE_ALIAS RoundMask.qml)
set_source_files_properties(qml/misc/facepicker.js                PROPERTIES QT_RESOURCE_ALIAS facepicker.js)
set_source_files_properties(qml/notifications/NotificationStream.qml    PROPERTIES QT_RESOURCE_ALIAS NotificationStream.qml)
set_source_files_properties(qml/notifications/NotificationCard.qml      PROPERTIES QT_RESOURCE_ALIAS NotificationCard.qml)
set_source_files_properties(qml/notifications/NotificationText.qml      PROPERTIES QT_RESOURCE_ALIAS NotificationText.qml)
set_source_files_properties(qml/notifications/NotificationPicture.qml   PROPERTIES QT_RESOURCE_ALIAS NotificationPicture.qml)
set_source_files_properties(qml/notifications/NotificationConversation.qml PROPERTIES QT_RESOURCE_ALIAS NotificationConversation.qml)
set_source_files_properties(qml/notifications/NotificationMessageHeader.qml PROPERTIES QT_RESOURCE_ALIAS NotificationMessageHeader.qml)
set_source_files_properties(qml/notifications/NotificationBlockingMenu.qml PROPERTIES QT_RESOURCE_ALIAS NotificationBlockingMenu.qml)
set_source_files_properties(qml/tiles/TileBase.qml                   PROPERTIES QT_RESOURCE_ALIAS tiles/TileBase.qml)
set_source_files_properties(qml/tiles/TileCard.qml                        PROPERTIES QT_RESOURCE_ALIAS tiles/TileCard.qml)
set_source_files_properties(qml/tiles/TileTime.qml                        PROPERTIES QT_RESOURCE_ALIAS tiles/TileTime.qml)
set_source_files_properties(qml/tiles/CircleGrid.qml                      PROPERTIES QT_RESOURCE_ALIAS tiles/CircleGrid.qml)
set_source_files_properties(qml/tiles/AssistantTileEditor.qml             PROPERTIES QT_RESOURCE_ALIAS tiles/AssistantTileEditor.qml)
set_source_files_properties(qml/tiles/clocklogic.js                       PROPERTIES QT_RESOURCE_ALIAS tiles/clocklogic.js)
set_source_files_properties(qml/tiles/tileactions.js                      PROPERTIES QT_RESOURCE_ALIAS tiles/tileactions.js)
set_source_files_properties(qml/tiles/EmptyTile.qml                  PROPERTIES QT_RESOURCE_ALIAS tiles/EmptyTile.qml)
set_source_files_properties(qml/tiles/TileAddList.qml                  PROPERTIES QT_RESOURCE_ALIAS tiles/TileAddList.qml)
set_source_files_properties(qml/tiles/tileseditor.js                  PROPERTIES QT_RESOURCE_ALIAS tiles/tileseditor.js)
set_source_files_properties(qml/tiles/TilesEditor.qml                PROPERTIES QT_RESOURCE_ALIAS tiles/TilesEditor.qml)
set_source_files_properties(qml/tiles/HeartRateTile.qml              PROPERTIES QT_RESOURCE_ALIAS tiles/HeartRateTile.qml)
set_source_files_properties(qml/tiles/StepsTile.qml                  PROPERTIES QT_RESOURCE_ALIAS tiles/StepsTile.qml)
set_source_files_properties(qml/tiles/WeatherTile.qml                PROPERTIES QT_RESOURCE_ALIAS tiles/WeatherTile.qml)
set_source_files_properties(qml/tiles/AgendaTile.qml                 PROPERTIES QT_RESOURCE_ALIAS tiles/AgendaTile.qml)
set_source_files_properties(qml/tiles/TimerTile.qml                  PROPERTIES QT_RESOURCE_ALIAS tiles/TimerTile.qml)
set_source_files_properties(qml/tiles/MediaTile.qml                  PROPERTIES QT_RESOURCE_ALIAS tiles/MediaTile.qml)
set_source_files_properties(qml/tiles/AssistantTile.qml              PROPERTIES QT_RESOURCE_ALIAS tiles/AssistantTile.qml)
set_source_files_properties(qml/tiles/AlarmTile.qml                  PROPERTIES QT_RESOURCE_ALIAS tiles/AlarmTile.qml)
set_source_files_properties(qml/tiles/BatteryTile.qml                PROPERTIES QT_RESOURCE_ALIAS tiles/BatteryTile.qml)
set_source_files_properties(qml/tiles/WeatherSource.qml          PROPERTIES QT_RESOURCE_ALIAS tiles/WeatherSource.qml)
set_source_files_properties(qml/tiles/SleepTile.qml              PROPERTIES QT_RESOURCE_ALIAS tiles/SleepTile.qml)
set_source_files_properties(qml/tiles/FocusMetricsTile.qml       PROPERTIES QT_RESOURCE_ALIAS tiles/FocusMetricsTile.qml)
set_source_files_properties(qml/tiles/CardioLoadTile.qml         PROPERTIES QT_RESOURCE_ALIAS tiles/CardioLoadTile.qml)
set_source_files_properties(qml/tiles/ExerciseTile.qml           PROPERTIES QT_RESOURCE_ALIAS tiles/ExerciseTile.qml)
set_source_files_properties(qml/tiles/LastActivityTile.qml       PROPERTIES QT_RESOURCE_ALIAS tiles/LastActivityTile.qml)
set_source_files_properties(qml/tiles/LastActivitySource.qml     PROPERTIES QT_RESOURCE_ALIAS tiles/LastActivitySource.qml)
set_source_files_properties(qml/tiles/SolarTile.qml              PROPERTIES QT_RESOURCE_ALIAS tiles/SolarTile.qml)
set_source_files_properties(qml/tiles/UvTile.qml                 PROPERTIES QT_RESOURCE_ALIAS tiles/UvTile.qml)
set_source_files_properties(qml/tiles/FavoritesTile.qml          PROPERTIES QT_RESOURCE_ALIAS tiles/FavoritesTile.qml)
set_source_files_properties(qml/tiles/ContactTile.qml            PROPERTIES QT_RESOURCE_ALIAS tiles/ContactTile.qml)
set_source_files_properties(qml/tiles/MapsTile.qml               PROPERTIES QT_RESOURCE_ALIAS tiles/MapsTile.qml)
set_source_files_properties(qml/tiles/QuickAddTile.qml           PROPERTIES QT_RESOURCE_ALIAS tiles/QuickAddTile.qml)
set_source_files_properties(qml/tiles/tilecontent.js             PROPERTIES QT_RESOURCE_ALIAS tiles/tilecontent.js)
set_source_files_properties(qml/tiles/exercisetypes.js           PROPERTIES QT_RESOURCE_ALIAS tiles/exercisetypes.js)
set_source_files_properties(qml/complications/ComplicationSources.qml PROPERTIES QT_RESOURCE_ALIAS complications/ComplicationSources.qml)
set_source_files_properties(qml/complications/ComplicationView.qml   PROPERTIES QT_RESOURCE_ALIAS complications/ComplicationView.qml)
set_source_files_properties(qml/complications/AgendaSource.qml       PROPERTIES QT_RESOURCE_ALIAS complications/AgendaSource.qml)
set_source_files_properties(qml/complications/ClockSource.qml        PROPERTIES QT_RESOURCE_ALIAS complications/ClockSource.qml)
set_source_files_properties(qml/complications/MediaSource.qml        PROPERTIES QT_RESOURCE_ALIAS complications/MediaSource.qml)
set_source_files_properties(qml/complications/HealthSource.qml       PROPERTIES QT_RESOURCE_ALIAS complications/HealthSource.qml)
set_source_files_properties(qml/complications/ContactSource.qml      PROPERTIES QT_RESOURCE_ALIAS complications/ContactSource.qml)
set_source_files_properties(qml/complications/complications.js       PROPERTIES QT_RESOURCE_ALIAS complications/complications.js)
set_source_files_properties(qml/complications/FaceEditor.qml         PROPERTIES QT_RESOURCE_ALIAS complications/FaceEditor.qml)
set_source_files_properties(qml/complications/EditorSelector.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorSelector.qml)
set_source_files_properties(qml/complications/EditorListPage.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorListPage.qml)
set_source_files_properties(qml/complications/EditorSheet.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorSheet.qml)
set_source_files_properties(qml/complications/EditorOptionsList.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorOptionsList.qml)
set_source_files_properties(qml/complications/EditorProviderList.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorProviderList.qml)
set_source_files_properties(qml/complications/EditorParamList.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorParamList.qml)
set_source_files_properties(qml/complications/EditorDatePage.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorDatePage.qml)
set_source_files_properties(qml/complications/EditorSlotsPage.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorSlotsPage.qml)
set_source_files_properties(qml/complications/EditorBoolPage.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorBoolPage.qml)
set_source_files_properties(qml/complications/EditorDots.qml PROPERTIES QT_RESOURCE_ALIAS complications/EditorDots.qml)
set_source_files_properties(qml/complications/WorldClockChooser.qml PROPERTIES QT_RESOURCE_ALIAS complications/WorldClockChooser.qml)
set_source_files_properties(qml/complications/faceeditor.js PROPERTIES QT_RESOURCE_ALIAS complications/faceeditor.js)
set_source_files_properties(qml/home/FaceColors.qml PROPERTIES QT_RESOURCE_ALIAS home/FaceColors.qml)
set_source_files_properties(qml/home/SimpleFace.qml PROPERTIES QT_RESOURCE_ALIAS home/SimpleFace.qml)
set_source_files_properties(qml/assistant/AssistantOverlay.qml       PROPERTIES QT_RESOURCE_ALIAS assistant/AssistantOverlay.qml)
set_source_files_properties(qml/assistant/AssistantActions.qml       PROPERTIES QT_RESOURCE_ALIAS assistant/AssistantActions.qml)
set_source_files_properties(qml/assistant/AssistantAgenda.qml        PROPERTIES QT_RESOURCE_ALIAS assistant/AssistantAgenda.qml)
set_source_files_properties(qml/assistant/AssistantHealth.qml        PROPERTIES QT_RESOURCE_ALIAS assistant/AssistantHealth.qml)
set_source_files_properties(qml/assistant/HotwordArm.qml             PROPERTIES QT_RESOURCE_ALIAS assistant/HotwordArm.qml)
set_source_files_properties(qml/assistant/AssistantGlow.qml          PROPERTIES QT_RESOURCE_ALIAS assistant/AssistantGlow.qml)
set_source_files_properties(qml/assistant/AssistantSpark.qml         PROPERTIES QT_RESOURCE_ALIAS assistant/AssistantSpark.qml)
set_source_files_properties(qml/notifications/NotificationActions.qml   PROPERTIES QT_RESOURCE_ALIAS NotificationActions.qml)
set_source_files_properties(qml/notifications/NotificationActionsPage.qml PROPERTIES QT_RESOURCE_ALIAS NotificationActionsPage.qml)
set_source_files_properties(qml/notifications/CardActions.qml PROPERTIES QT_RESOURCE_ALIAS CardActions.qml)
set_source_files_properties(qml/notifications/cardactions.js PROPERTIES QT_RESOURCE_ALIAS cardactions.js)
set_source_files_properties(qml/notifications/NotificationRemote.qml PROPERTIES QT_RESOURCE_ALIAS NotificationRemote.qml)
set_source_files_properties(qml/notifications/NotificationInputButton.qml PROPERTIES QT_RESOURCE_ALIAS NotificationInputButton.qml)
set_source_files_properties(qml/notifications/NotificationPhoneIcon.qml PROPERTIES QT_RESOURCE_ALIAS NotificationPhoneIcon.qml)
set_source_files_properties(qml/notifications/NotificationProgress.qml PROPERTIES QT_RESOURCE_ALIAS NotificationProgress.qml)
set_source_files_properties(qml/notifications/NotificationButton.qml    PROPERTIES QT_RESOURCE_ALIAS NotificationButton.qml)
set_source_files_properties(qml/notifications/NotificationIndicator.qml PROPERTIES QT_RESOURCE_ALIAS NotificationIndicator.qml)
set_source_files_properties(qml/notifications/NotificationView.qml      PROPERTIES QT_RESOURCE_ALIAS NotificationView.qml)
set_source_files_properties(qml/notifications/NotificationsPanel.qml    PROPERTIES QT_RESOURCE_ALIAS NotificationsPanel.qml)
set_source_files_properties(qml/notifications/NotificationPreview.qml   PROPERTIES QT_RESOURCE_ALIAS notifications/NotificationPreview.qml)
set_source_files_properties(qml/notifications/Glanceable.qml   PROPERTIES QT_RESOURCE_ALIAS notifications/Glanceable.qml)
set_source_files_properties(qml/notifications/HunBubble.qml   PROPERTIES QT_RESOURCE_ALIAS notifications/HunBubble.qml)
set_source_files_properties(qml/notifications/HeadsUpDetail.qml   PROPERTIES QT_RESOURCE_ALIAS notifications/HeadsUpDetail.qml)
set_source_files_properties(qml/notifications/headsup.js   PROPERTIES QT_RESOURCE_ALIAS notifications/headsup.js)
set_source_files_properties(qml/notifications/IncomingCall.qml          PROPERTIES QT_RESOURCE_ALIAS IncomingCall.qml)
set_source_files_properties(qml/calls/InCall.qml                   PROPERTIES QT_RESOURCE_ALIAS InCall.qml)
set_source_files_properties(qml/calls/CallAudio.qml                PROPERTIES QT_RESOURCE_ALIAS CallAudio.qml)
set_source_files_properties(qml/calls/CallVolumeArc.qml            PROPERTIES QT_RESOURCE_ALIAS CallVolumeArc.qml)
set_source_files_properties(qml/calls/CallVolume.qml               PROPERTIES QT_RESOURCE_ALIAS CallVolume.qml)
set_source_files_properties(qml/calls/IncomingCallMore.qml         PROPERTIES QT_RESOURCE_ALIAS IncomingCallMore.qml)
set_source_files_properties(qml/calls/InCallMore.qml               PROPERTIES QT_RESOURCE_ALIAS InCallMore.qml)
set_source_files_properties(qml/calls/InCallKeypad.qml             PROPERTIES QT_RESOURCE_ALIAS InCallKeypad.qml)
set_source_files_properties(qml/notifications/PhoneAlarm.qml            PROPERTIES QT_RESOURCE_ALIAS PhoneAlarm.qml)
set_source_files_properties(qml/notifications/FindWatch.qml             PROPERTIES QT_RESOURCE_ALIAS FindWatch.qml)
set_source_files_properties(qml/quickpanel/QuickPanel.qml            PROPERTIES QT_RESOURCE_ALIAS QuickPanel.qml)
set_source_files_properties(qml/quickpanel/QuickPanelToggle.qml      PROPERTIES QT_RESOURCE_ALIAS QuickPanelToggle.qml)
set_source_files_properties(qml/quickpanel/ModeDialog.qml            PROPERTIES QT_RESOURCE_ALIAS ModeDialog.qml)
set_source_files_properties(qml/quickpanel/StatusTray.qml            PROPERTIES QT_RESOURCE_ALIAS StatusTray.qml)
set_source_files_properties(qml/quickpanel/qs.js                     PROPERTIES QT_RESOURCE_ALIAS qs.js)
set_source_files_properties(qml/compositor/KeyRouter.qml                  PROPERTIES QT_RESOURCE_ALIAS compositor/KeyRouter.qml)
set_source_files_properties(qml/compositor/keymap.js                      PROPERTIES QT_RESOURCE_ALIAS compositor/keymap.js)
set_source_files_properties(qml/compositor/lifecycle.js                   PROPERTIES QT_RESOURCE_ALIAS compositor/lifecycle.js)
set_source_files_properties(qml/compositor/windowmotion.js                PROPERTIES QT_RESOURCE_ALIAS compositor/windowmotion.js)
set_source_files_properties(qml/compositor/AppOpen.qml                    PROPERTIES QT_RESOURCE_ALIAS compositor/AppOpen.qml)
set_source_files_properties(qml/compositor/WatchfaceReveal.qml            PROPERTIES QT_RESOURCE_ALIAS compositor/WatchfaceReveal.qml)
set_source_files_properties(qml/compositor/AppLifecycle.qml               PROPERTIES QT_RESOURCE_ALIAS compositor/AppLifecycle.qml)
set_source_files_properties(qml/compositor/WindowTransitions.qml          PROPERTIES QT_RESOURCE_ALIAS compositor/WindowTransitions.qml)
set_source_files_properties(qml/compositor/OverlayArbiter.qml             PROPERTIES QT_RESOURCE_ALIAS compositor/OverlayArbiter.qml)
set_source_files_properties(qml/compositor/InputDebug.qml                 PROPERTIES QT_RESOURCE_ALIAS compositor/InputDebug.qml)
set_source_files_properties(qml/compositor/DebugLayoutOverlay.qml         PROPERTIES QT_RESOURCE_ALIAS compositor/DebugLayoutOverlay.qml)
set_source_files_properties(qml/home/FaceLayer.qml                        PROPERTIES QT_RESOURCE_ALIAS home/FaceLayer.qml)
set_source_files_properties(qml/home/Trays.qml                            PROPERTIES QT_RESOURCE_ALIAS home/Trays.qml)
set_source_files_properties(qml/home/TilesRing.qml                        PROPERTIES QT_RESOURCE_ALIAS home/TilesRing.qml)
set_source_files_properties(qml/home/TilesIndicator.qml                   PROPERTIES QT_RESOURCE_ALIAS home/TilesIndicator.qml)
set_source_files_properties(qml/home/AmbientController.qml                PROPERTIES QT_RESOURCE_ALIAS home/AmbientController.qml)
set_source_files_properties(qml/home/ChargingController.qml               PROPERTIES QT_RESOURCE_ALIAS home/ChargingController.qml)
set_source_files_properties(qml/charging/charging.js                      PROPERTIES QT_RESOURCE_ALIAS charging/charging.js)
set_source_files_properties(qml/charging/Bolt.qml                         PROPERTIES QT_RESOURCE_ALIAS charging/Bolt.qml)
set_source_files_properties(qml/charging/ChargingScreen.qml               PROPERTIES QT_RESOURCE_ALIAS charging/ChargingScreen.qml)
set_source_files_properties(qml/charging/ChargerProblem.qml               PROPERTIES QT_RESOURCE_ALIAS charging/ChargerProblem.qml)
set_source_files_properties(qml/home/HomeOverlays.qml                     PROPERTIES QT_RESOURCE_ALIAS home/HomeOverlays.qml)
set_source_files_properties(qml/home/StatusSlot.qml                       PROPERTIES QT_RESOURCE_ALIAS home/StatusSlot.qml)
set_source_files_properties(qml/home/ambient.js                           PROPERTIES QT_RESOURCE_ALIAS home/ambient.js)
set_source_files_properties(qml/home/requests.js                          PROPERTIES QT_RESOURCE_ALIAS home/requests.js)
set_source_files_properties(qml/home/status.js                    PROPERTIES QT_RESOURCE_ALIAS home/status.js)
set_source_files_properties(qml/home/unread.js                    PROPERTIES QT_RESOURCE_ALIAS home/unread.js)
set_source_files_properties(qml/home/ongoing.js                   PROPERTIES QT_RESOURCE_ALIAS home/ongoing.js)
set_source_files_properties(qml/home/StatusSources.qml            PROPERTIES QT_RESOURCE_ALIAS home/StatusSources.qml)
set_source_files_properties(qml/home/FaceStatusIcon.qml           PROPERTIES QT_RESOURCE_ALIAS home/FaceStatusIcon.qml)
set_source_files_properties(qml/home/LiveSpace.qml                PROPERTIES QT_RESOURCE_ALIAS home/LiveSpace.qml)
set_source_files_properties(qml/home/FaceOverlayRow.qml           PROPERTIES QT_RESOURCE_ALIAS home/FaceOverlayRow.qml)
set_source_files_properties(qml/home/OngoingFeed.qml              PROPERTIES QT_RESOURCE_ALIAS home/OngoingFeed.qml)
set_source_files_properties(qml/home/MediaOngoing.qml             PROPERTIES QT_RESOURCE_ALIAS home/MediaOngoing.qml)
set_source_files_properties(qml/home/LiveChips.qml                PROPERTIES QT_RESOURCE_ALIAS home/LiveChips.qml)
set_source_files_properties(qml/home/LiveMenu.qml                 PROPERTIES QT_RESOURCE_ALIAS home/LiveMenu.qml)
set_source_files_properties(qml/compositor/AmbientLite.qml                PROPERTIES QT_RESOURCE_ALIAS compositor/AmbientLite.qml)
set_source_files_properties(qml/compositor/BurnInMask.qml                 PROPERTIES QT_RESOURCE_ALIAS compositor/BurnInMask.qml)
set_source_files_properties(qml/system/PowerMenu.qml                PROPERTIES QT_RESOURCE_ALIAS system/PowerMenu.qml)
set_source_files_properties(qml/system/TouchLock.qml                PROPERTIES QT_RESOURCE_ALIAS system/TouchLock.qml)
set_source_files_properties(qml/system/Sos.qml                      PROPERTIES QT_RESOURCE_ALIAS system/Sos.qml)
set_source_files_properties(qml/system/CrashDialog.qml              PROPERTIES QT_RESOURCE_ALIAS system/CrashDialog.qml)
set_source_files_properties(qml/system/AppErrors.qml                PROPERTIES QT_RESOURCE_ALIAS system/AppErrors.qml)
set_source_files_properties(qml/system/ScreenshotOverlay.qml        PROPERTIES QT_RESOURCE_ALIAS system/ScreenshotOverlay.qml)
set_source_files_properties(qml/system/system.js                    PROPERTIES QT_RESOURCE_ALIAS system/system.js)
set_source_files_properties(qml/lock/lock.js PROPERTIES QT_RESOURCE_ALIAS lock/lock.js)
set_source_files_properties(qml/lock/PinPad.qml PROPERTIES QT_RESOURCE_ALIAS lock/PinPad.qml)
set_source_files_properties(qml/lock/PatternPad.qml PROPERTIES QT_RESOURCE_ALIAS lock/PatternPad.qml)
set_source_files_properties(qml/lock/Keyguard.qml PROPERTIES QT_RESOURCE_ALIAS lock/Keyguard.qml)
set_source_files_properties(qml/lock/BootupLock.qml PROPERTIES QT_RESOURCE_ALIAS lock/BootupLock.qml)
set_source_files_properties(qml/lock/LockoutDialog.qml PROPERTIES QT_RESOURCE_ALIAS lock/LockoutDialog.qml)
set_source_files_properties(qml/a11y/a11y.js PROPERTIES QT_RESOURCE_ALIAS a11y/a11y.js)
set_source_files_properties(qml/a11y/Magnifier.qml PROPERTIES QT_RESOURCE_ALIAS a11y/Magnifier.qml)
set_source_files_properties(qml/a11y/ColorCorrection.qml PROPERTIES QT_RESOURCE_ALIAS a11y/ColorCorrection.qml)
set_source_files_properties(qml/a11y/VibrationWatch.qml PROPERTIES QT_RESOURCE_ALIAS a11y/VibrationWatch.qml)
set_source_files_properties(qml/a11y/ScreenReader.qml PROPERTIES QT_RESOURCE_ALIAS a11y/ScreenReader.qml)
set_source_files_properties(qml/a11y/ScreenReaderTree.qml PROPERTIES QT_RESOURCE_ALIAS a11y/ScreenReaderTree.qml)

asteroid_app_qml_module(asteroid-launcher ${QML_FILES})

qt_add_shaders(
    asteroid-launcher "asteroid-launcher_shaders"
    FILES
        "qml/compositor/circlemaskshader.frag"
        "shaders/assistant-glow.frag"
        "shaders/colorfilter.frag"
        "shaders/masked-spartan.frag"
        "shaders/speed-dial-mask.frag"
)

target_link_libraries(
	asteroid-launcher
	PRIVATE
		Qt6::Quick
		Qt6::WaylandCompositor
		Qt6::DBus
		lipstick
		Timed::Timed
		PkgConfig::mlite6
)

install(
	TARGETS asteroid-launcher
	DESTINATION ${CMAKE_INSTALL_BINDIR}
)

# eos-lockd: the root helper that keeps the screen lock credential and the count of wrong tries (lockhelper.h),
# D-Bus activated on the system bus as org.asteroidos.LockHelper
add_executable(eos-lockd eos-lockd.cpp lockhelper.cpp lockhelper.h eoslock.h)
set_target_properties(eos-lockd PROPERTIES AUTOMOC ON)
target_link_libraries(eos-lockd PRIVATE Qt6::Core Qt6::DBus)
install(
	TARGETS eos-lockd
	DESTINATION ${CMAKE_INSTALL_BINDIR}
)
install(
	FILES ../lockd/eos-lockd.service
	DESTINATION ${CMAKE_INSTALL_PREFIX}/lib/systemd/system
)
install(
	FILES ../lockd/org.asteroidos.LockHelper.service
	DESTINATION ${CMAKE_INSTALL_DATADIR}/dbus-1/system-services
)
install(
	FILES ../lockd/org.asteroidos.LockHelper.conf
	DESTINATION ${CMAKE_INSTALL_DATADIR}/dbus-1/system.d
)

install(
	DIRECTORY watchfaces
	DESTINATION ${CMAKE_INSTALL_DATADIR}/asteroid-launcher
)
# the kit of the eos faces (EosFace, facekit.js): beside watchfaces/ so the face lists do not show it
install(
	DIRECTORY eoskit
	DESTINATION ${CMAKE_INSTALL_DATADIR}/asteroid-launcher
)
install(
	DIRECTORY watchfaces-img
	DESTINATION ${CMAKE_INSTALL_DATADIR}/asteroid-launcher
)
install(
	DIRECTORY watchfaces-preview
	DESTINATION ${CMAKE_INSTALL_DATADIR}/asteroid-launcher
)
install(
	DIRECTORY shaders
	DESTINATION ${CMAKE_INSTALL_DATADIR}/asteroid-launcher
)
install(
	DIRECTORY applauncher
	DESTINATION ${CMAKE_INSTALL_DATADIR}/asteroid-launcher
)
# the launcher's own entries of the app list (no program: MainScreen.launchApp answers them)
install(
	FILES desktop/asteroid-find-my-phone.desktop
	DESTINATION ${CMAKE_INSTALL_DATADIR}/applications
)
