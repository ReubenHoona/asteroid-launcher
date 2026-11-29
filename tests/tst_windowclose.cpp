/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: BSD-3-Clause
 *
 * R10 exit: a client window whose removal QML delays (delayRemove, R5 B-05) is removed once QML clears it. The real
 * LipstickCompositorWindow (lipstick/src/compositor/lipstickcompositorwindow.cpp, compiled from a copy so that its
 * includes find the stand-ins of tests/stubs/windowclose) on a real QWaylandCompositor; a wayland client in a thread
 * of the test maps a 64 x 64 shm surface, then destroys it (an application that closes its window) or disconnects
 * (one stopped with SIGTERM). The compositor is a stand-in that notes the windows it is told are gone
 * (windowDestroyed: the real one forgets the window and emits windowRemoved, AppLifecycle.onWindowRemoved).
 *
 * Image 84 (t84x): Settings stopped with the display off stayed on screen as its frozen last frame. AppLifecycle
 * cleared delayRemove at once, but lipstick never removed the window: LipstickCompositor::onSurfaceDying was to mark
 * it closed, and it finds the window through surface->views(), which Qt has emptied by then
 * (QWaylandSurfacePrivate::notifyViewsAboutDestruction drops every view before it emits surfaceDestroyed). So no
 * windowRemoved came for any window that closed itself since R5 B-05; the exit motion with the display on hid that
 * (the face was put in front before the exit), and the window item stayed, with its kept buffer.
 *   QT_QPA_PLATFORM=offscreen XDG_RUNTIME_DIR=<a private dir> ./tst_windowclose
 */

#include "lipstickcompositor.h"
#include "lipstickcompositorwindow.h"

#include <QCoreApplication>
#include <QElapsedTimer>
#include <QGuiApplication>
#include <QPointer>
#include <QTimer>
#include <QWaylandCompositor>
#include <QWaylandSurface>
#include <QWaylandView>

#include <wayland-client.h>

#include <atomic>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <functional>
#include <thread>
#include <sys/mman.h>
#include <unistd.h>

static int failures = 0;
static int checks = 0;
#define CHECK(cond) do { checks++; if (!(cond)) { fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #cond); failures++; } } while (0)

// The main thread runs the compositor: its events, posted events and deferred deletes (as QTest::qWait does)
static bool waitFor(const std::function<bool()> &done, int ms)
{
    QElapsedTimer t;
    t.start();
    for (;;) {
        QCoreApplication::processEvents(QEventLoop::AllEvents, 5);
        QCoreApplication::sendPostedEvents(nullptr, QEvent::DeferredDelete);
        if (done())
            return true;
        if (t.elapsed() >= ms)
            return false;
        usleep(1000);
    }
}

/* ---- a wayland client in a thread of its own (its round trips block only that thread) ------------------------ */

struct Client
{
    enum End { DestroySurface, Disconnect };
    enum Stage { Starting, Mapped, Ending, Ended, Failed };

    Client(const QByteArray &socket, End how) : socketName(socket), end(how)
    {
        thread = std::thread([this] { run(); });
    }
    ~Client()
    {
        quit = true;
        // the compositor keeps running while the client winds down
        if (waitFor([this] { return finished.load(); }, 5000))
            thread.join();
        else
            thread.detach();
    }
    void run();

    QByteArray socketName;
    End end;
    std::thread thread;
    std::atomic<int> stage{Starting};
    std::atomic<bool> quit{false};
    std::atomic<bool> finished{false};
    wl_compositor *compositor = nullptr;
    wl_shm *shm = nullptr;
};

static void registryGlobal(void *data, wl_registry *registry, uint32_t name, const char *interface, uint32_t)
{
    Client *c = static_cast<Client *>(data);
    if (strcmp(interface, wl_compositor_interface.name) == 0)
        c->compositor = static_cast<wl_compositor *>(wl_registry_bind(registry, name, &wl_compositor_interface, 1));
    else if (strcmp(interface, wl_shm_interface.name) == 0)
        c->shm = static_cast<wl_shm *>(wl_registry_bind(registry, name, &wl_shm_interface, 1));
}
static void registryRemove(void *, wl_registry *, uint32_t) { }
static const wl_registry_listener registryListener = { registryGlobal, registryRemove };

void Client::run()
{
    wl_display *d = wl_display_connect(socketName.constData());
    if (!d) {
        stage = Failed;
        finished = true;
        return;
    }
    wl_registry *registry = wl_display_get_registry(d);
    wl_registry_add_listener(registry, &registryListener, this);
    wl_display_roundtrip(d);
    const int w = 64, h = 64, stride = w * 4, size = stride * h;
    char path[] = "/tmp/tst_windowclose-XXXXXX";
    const int fd = (compositor && shm) ? mkstemp(path) : -1;
    if (fd < 0 || ftruncate(fd, size) != 0) {
        if (fd >= 0) {
            unlink(path);
            close(fd);
        }
        stage = Failed;
        wl_display_disconnect(d);
        finished = true;
        return;
    }
    unlink(path);
    uint32_t *px = static_cast<uint32_t *>(mmap(nullptr, size, PROT_READ | PROT_WRITE, MAP_SHARED, fd, 0));
    if (px != MAP_FAILED)
        for (int i = 0; i < w * h; i++)
            px[i] = 0xffe01010;
    wl_shm_pool *pool = wl_shm_create_pool(shm, fd, size);
    wl_buffer *buffer = wl_shm_pool_create_buffer(pool, 0, w, h, stride, WL_SHM_FORMAT_ARGB8888);
    wl_surface *surface = wl_compositor_create_surface(compositor);
    wl_surface_attach(surface, buffer, 0, 0);
    wl_surface_damage(surface, 0, 0, w, h);
    wl_surface_commit(surface);
    wl_display_roundtrip(d);
    stage = Mapped;
    while (stage.load() < Ending && !quit)
        usleep(1000);
    if (end == DestroySurface && !quit) {
        // the application closes its window and lives on a while (a Qt client destroys the surface, then quits)
        wl_surface_destroy(surface);
        wl_display_flush(d);
        stage = Ended;
        while (!quit)
            usleep(1000);
        wl_buffer_destroy(buffer);
        wl_shm_pool_destroy(pool);
        wl_display_flush(d);
    }
    // stopped (SIGTERM): the connection goes, and with it every object of the client
    wl_display_disconnect(d);
    if (stage.load() < Ended)
        stage = Ended;
    if (px != MAP_FAILED)
        munmap(px, size);
    close(fd);
    finished = true;
}

/* ---- the compositor side ------------------------------------------------------------------------------------- */

static LipstickCompositorWindow *created = nullptr;
static int nextId = 1;
// what LipstickCompositor::onSurfaceDying's lookup (lipstickcompositor.cpp surfaceWindow: the first view's render
// object) finds at the surface's surfaceDestroyed
static bool viewsEmptyAtDestroy = false;
static QObject *lookupAtDestroy = nullptr;

struct Scenario
{
    const char *name;
    Client::End end;
    // AppLifecycle sets delayRemove on every application window (not on a system alert)
    bool delay;
    // QML clears delayRemove this long after closing(): 0 at once (appClosedItself's at-once branch: the display off,
    // a window in the background), 250 at the end of the exit motion (display on), -1 never
    int clearAfterMs;
};

static void run(QWaylandCompositor &compositor, const Scenario &s)
{
    fprintf(stderr, "-- %s\n", s.name);
    created = nullptr;
    viewsEmptyAtDestroy = false;
    lookupAtDestroy = &compositor;
    LipstickCompositor::instance()->removed.clear();

    Client client(compositor.socketName(), s.end);
    const bool mapped = waitFor([&] {
        return (client.stage.load() == Client::Mapped && created) || client.stage.load() == Client::Failed;
    }, 20000);
    CHECK(mapped && client.stage.load() == Client::Mapped && created);
    if (!mapped || !created || client.stage.load() != Client::Mapped)
        return;

    QPointer<LipstickCompositorWindow> w = created;
    const int id = w->windowId();
    if (s.delay)
        w->setDelayRemove(true);
    QElapsedTimer clock;
    bool closing = false;
    qint64 closingAt = -1, clearedAt = -1, removedAt = -1;
    LipstickCompositorWindow *raw = w.data();
    QObject::connect(raw, &QObject::destroyed, [&] { removedAt = clock.elapsed(); });
    QObject::connect(raw, &LipstickCompositorWindow::closing, raw, [&, raw] {
        closing = true;
        closingAt = clock.elapsed();
        if (s.clearAfterMs == 0) {
            // AppLifecycle.appClosedItself, at once: finishExit() in the closing() handler
            clearedAt = closingAt;
            raw->setDelayRemove(false);
        } else if (s.clearAfterMs > 0) {
            // the exit motion's end: finishExit()
            QTimer::singleShot(s.clearAfterMs, raw, [&, raw] {
                clearedAt = clock.elapsed();
                raw->setDelayRemove(false);
            });
        }
    });
    clock.start();
    client.stage = Client::Ending;

    CHECK(waitFor([&] { return closing || w.isNull(); }, 5000));
    CHECK(closing == s.delay);
    // the reason the compositor could not mark the window closed: at the surface's surfaceDestroyed Qt has dropped
    // the views, so the lookup finds nothing (the window has to mark itself)
    CHECK(viewsEmptyAtDestroy);
    CHECK(lookupAtDestroy == nullptr);

    if (!s.delay) {
        // a system alert (no delayRemove): the item goes as before R5 B-05
        CHECK(waitFor([&] { return w.isNull(); }, 1000));
    } else if (s.clearAfterMs == 0) {
        // the end at once: removed now, not by the safety net
        CHECK(waitFor([&] { return w.isNull(); }, 1000));
        CHECK(removedAt >= 0 && removedAt - closingAt < 1000);
    } else if (s.clearAfterMs > 0) {
        // the exit: the frame is kept while it plays, the window goes when it ends
        CHECK(waitFor([&] { return w.isNull(); }, s.clearAfterMs + 1500));
        CHECK(clearedAt >= 0 && removedAt >= clearedAt);
        CHECK(removedAt >= 0 && removedAt - clearedAt < 1000);
    } else {
        // QML never clears it: still kept at 2.6 s (an exit at the 10x transition animation scale lasts 2.5 s),
        // gone after the 3 s safety net (a coarse timer: QTimer::singleShot over 2 s may fire 5 % early, 2.85 s)
        waitFor([&] { return w.isNull(); }, 2600);
        CHECK(!w.isNull());
        CHECK(waitFor([&] { return w.isNull(); }, 3000));
        CHECK(removedAt >= 0 && removedAt - closingAt >= 2600);
    }
    CHECK(LipstickCompositor::instance()->removed.contains(id));
    fprintf(stderr, "   closing %s at %lld ms, delayRemove cleared at %lld ms, removed %s at %lld ms\n",
            closing ? "yes" : "no", (long long)closingAt, (long long)clearedAt, w.isNull() ? "yes" : "no",
            (long long)removedAt);
    if (!w.isNull())
        delete w.data();
}

int main(int argc, char **argv)
{
    if (qEnvironmentVariableIsEmpty("QT_QPA_PLATFORM"))
        qputenv("QT_QPA_PLATFORM", "offscreen");
    if (qEnvironmentVariableIsEmpty("XDG_RUNTIME_DIR")) {
        fprintf(stderr, "tst_windowclose: XDG_RUNTIME_DIR is not set (the compositor's socket goes there)\n");
        return 2;
    }
    QGuiApplication app(argc, argv);
    QWaylandCompositor compositor;
    compositor.setSocketName(QByteArray("tst-windowclose-") + QByteArray::number(getpid()));
    QObject::connect(&compositor, &QWaylandCompositor::surfaceCreated, [](QWaylandSurface *surface) {
        // as LipstickCompositor::onSurfaceCreated (createView)
        created = new LipstickCompositorWindow(nextId++, QString(), surface);
        // connected after the window's own handler, as LipstickCompositor::surfaceMapped connects onSurfaceDying
        QObject::connect(surface, &QWaylandSurface::surfaceDestroyed, [surface] {
            viewsEmptyAtDestroy = surface->views().isEmpty();
            lookupAtDestroy = surface->views().isEmpty() ? nullptr : surface->views().first()->renderObject();
        });
    });
    compositor.create();

    const Scenario scenarios[] = {
        { "an end at once (display off, or a window in the background): delayRemove cleared in closing()",
          Client::DestroySurface, true, 0 },
        { "the same for an application stopped with SIGTERM (its connection goes)", Client::Disconnect, true, 0 },
        { "the exit motion with the display on: the frame kept 250 ms, then the window goes",
          Client::DestroySurface, true, 250 },
        { "QML never clears delayRemove: the safety net removes it after 3 s", Client::Disconnect, true, -1 },
        { "no delayRemove (a system alert): the window goes as before, no closing()",
          Client::DestroySurface, false, 0 },
    };
    for (const Scenario &s : scenarios)
        run(compositor, s);

    if (failures) {
        fprintf(stderr, "tst_windowclose: %d of %d checks failed\n", failures, checks);
        return 1;
    }
    fprintf(stderr, "tst_windowclose: all %d checks passed\n", checks);
    return 0;
}
