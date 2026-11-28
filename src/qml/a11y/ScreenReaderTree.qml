/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: BSD-3-Clause
 */

import QtQuick
import org.asteroid.controls

/*
 * The launcher's own nodes for the screen reader (AUDIT-72 C-08): the agent of
 * org.asteroid.controls over the compositor's scene (ScreenReader.qml sets root and
 * windowLayer). A file of its own, loaded only while the reader runs, so that the
 * compositor loads where the controls have no agent.
 */
Item {
    property bool eosA11yHidden: true
    readonly property alias agent: agent
    ScreenReaderAgent { id: agent }
}
