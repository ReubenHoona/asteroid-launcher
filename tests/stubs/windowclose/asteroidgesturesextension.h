/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 *
 * A stand-in for lipstick's gestures extension in tests/tst_windowclose.cpp: the window only asks a client's
 * gesture surface to close its keyboard (closeKeyboard), which no client of that test has.
 */

#ifndef ASTEROIDGESTURESEXTENSION_H
#define ASTEROIDGESTURESEXTENSION_H

class AsteroidGestureSurface
{
public:
    bool sendCloseKeyboard() { return false; }
};

#endif // ASTEROIDGESTURESEXTENSION_H
