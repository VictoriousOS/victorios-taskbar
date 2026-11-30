/*
    SPDX-FileCopyrightText: 2018 Kai Uwe Broulik <kde@privat.broulik.de>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

#include "notificationapplet.h"

#include <QGuiApplication>
#include <QJSEngine>
#include <QJSValue>
#include <QQuickWindow>
#include <QScreen>
#include <QTimer>

#include <KX11Extras>

#include <Plasma/Containment>
#include <Plasma/Corona>
#include <PlasmaQuick/AppletQuickItem>
#include <PlasmaQuick/Dialog>
#include <PlasmaQuick/PlasmaWindow>

void InputDisabler::makeTransparentForInput(QQuickItem *item)
{
    if (item) {
        item->setAcceptedMouseButtons(Qt::NoButton);
        item->setAcceptHoverEvents(false);
        item->setAcceptTouchEvents(false);
        item->unsetCursor();
    }
}

NotificationApplet::NotificationApplet(QObject *parent, const KPluginMetaData &data, const QVariantList &args)
    : Plasma::Applet(parent, data, args)
{
    connect(qApp, &QGuiApplication::focusWindowChanged, this, &NotificationApplet::focussedPlasmaDialogChanged);
}

NotificationApplet::~NotificationApplet() = default;

void NotificationApplet::init()
{
    // VictoriOS: watch for Plasma's notifications applet anywhere in the shell
    auto *c = containment();
    if (!c || !c->corona()) {
        return;
    }
    connect(c->corona(), &Plasma::Corona::containmentAdded, this, [this](Plasma::Containment *added) {
        watchContainment(added);
        updatePlasmaNotificationsPresent();
    });
    const auto containments = c->corona()->containments();
    for (Plasma::Containment *cont : containments) {
        watchContainment(cont);
    }
    QTimer::singleShot(0, this, &NotificationApplet::updatePlasmaNotificationsPresent);
}

static const auto s_plasmaNotifications = QStringLiteral("org.kde.plasma.notifications");

void NotificationApplet::watchContainment(Plasma::Containment *cont)
{
    if (!cont || m_watched.contains(cont)) {
        return;
    }
    m_watched.insert(cont);
    connect(cont, &QObject::destroyed, this, [this, cont] {
        m_watched.remove(cont);
    });
    // queued: an applet being added isn't fully set up yet, one being removed is still listed
    const auto update = [this] {
        QTimer::singleShot(0, this, &NotificationApplet::updatePlasmaNotificationsPresent);
    };
    connect(cont, &Plasma::Containment::appletAdded, this, [this, update](Plasma::Applet *applet) {
        // a system tray inside a panel is a containment of its own
        watchContainment(qobject_cast<Plasma::Containment *>(applet));
        update();
    });
    connect(cont, &Plasma::Containment::appletRemoved, this, update);
    const auto applets = cont->applets();
    for (Plasma::Applet *applet : applets) {
        if (auto *nested = qobject_cast<Plasma::Containment *>(applet)) {
            watchContainment(nested);
        }
    }
}

// Plasma's notifications applets in a containment. Removed ones count too until they are really
// gone: Plasma keeps a removed panel around for a while (to undo the removal), and its
// notifications applet keeps showing popups all that time.
static void findPlasmaNotifications(const Plasma::Containment *cont, QList<Plasma::Applet *> &found)
{
    const auto applets = cont->applets();
    for (Plasma::Applet *applet : applets) {
        if (applet->pluginMetaData().pluginId() == s_plasmaNotifications) {
            found.append(applet);
        }
        if (auto *nested = qobject_cast<const Plasma::Containment *>(applet)) {
            findPlasmaNotifications(nested, found);
        }
    }
}

void NotificationApplet::updatePlasmaNotificationsPresent()
{
    QList<Plasma::Applet *> found;
    if (auto *c = containment(); c && c->corona()) {
        const auto containments = c->corona()->containments();
        for (const Plasma::Containment *cont : containments) {
            findPlasmaNotifications(cont, found);
        }
    }
    for (Plasma::Applet *applet : std::as_const(found)) {
        // look again once it's gone
        if (!m_watchedApplets.contains(applet)) {
            m_watchedApplets.insert(applet);
            connect(applet, &QObject::destroyed, this, [this, applet] {
                m_watchedApplets.remove(applet);
                QTimer::singleShot(0, this, &NotificationApplet::updatePlasmaNotificationsPresent);
            });
        }
    }
    const bool present = !found.isEmpty();
    if (present != m_plasmaNotificationsPresent) {
        m_plasmaNotificationsPresent = present;
        Q_EMIT plasmaNotificationsPresentChanged();
    }
}

bool NotificationApplet::plasmaNotificationsPresent() const
{
    return m_plasmaNotificationsPresent;
}

void NotificationApplet::configChanged()
{
}

static bool isPlasmaWindow(QWindow *window)
{
    if (qobject_cast<PlasmaQuick::Dialog *>(window) || qobject_cast<PlasmaQuick::PlasmaWindow *>(window)) {
        return true;
    }
    return false;
}

QWindow *NotificationApplet::focussedPlasmaDialog() const
{
    auto *focusWindow = qApp->focusWindow();
    if (isPlasmaWindow(focusWindow)) {
        return focusWindow;
    }
    if (focusWindow) {
        if (isPlasmaWindow(focusWindow->transientParent())) {
            return focusWindow->transientParent();
        }
    }

    return nullptr;
}

QQuickItem *NotificationApplet::systemTrayRepresentation() const
{
    auto *c = containment();
    if (!c) {
        return nullptr;
    }

    // VictoriOS: Plasma's system tray, or the VictoriOS notification area (its fork)
    if (strcmp(c->metaObject()->className(), "SystemTray") != 0 && strcmp(c->metaObject()->className(), "NotificationArea") != 0) {
        return nullptr;
    }

    return PlasmaQuick::AppletQuickItem::itemForApplet(c);
}

bool NotificationApplet::isPrimaryScreen(const QRect &rect) const
{
    QScreen *screen = QGuiApplication::primaryScreen();
    if (!screen) {
        return false;
    }

    // HACK
    return rect == screen->geometry();
}

void NotificationApplet::forceActivateWindow(QWindow *window)
{
    if (window && window->winId()) {
        KX11Extras::forceActiveWindow(window->winId());
    }
}

K_PLUGIN_CLASS_WITH_JSON(NotificationApplet, "metadata.json")

#include "notificationapplet.moc"

#include "moc_notificationapplet.cpp"
