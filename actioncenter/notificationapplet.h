/*
    SPDX-FileCopyrightText: 2018 Kai Uwe Broulik <kde@privat.broulik.de>

    SPDX-License-Identifier: GPL-2.0-only OR GPL-3.0-only OR LicenseRef-KDE-Accepted-GPL
*/

#pragma once

#include <QQuickItem>
#include <QSet>
#include <QWindow>

#include <Plasma/Applet>

namespace Plasma
{
class Containment;
}

class QRect;

class InputDisabler : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    Q_INVOKABLE void makeTransparentForInput(QQuickItem *item);
};

class NotificationApplet : public Plasma::Applet
{
    Q_OBJECT

    Q_PROPERTY(QWindow *focussedPlasmaDialog READ focussedPlasmaDialog NOTIFY focussedPlasmaDialogChanged)
    Q_PROPERTY(QQuickItem *systemTrayRepresentation READ systemTrayRepresentation CONSTANT)
    // VictoriOS: true while Plasma's own notifications applet is also loaded in this shell
    // (in a Plasma system tray, say). It shows the popups then, and we stand back, so that
    // there is only ever one set of popups.
    Q_PROPERTY(bool plasmaNotificationsPresent READ plasmaNotificationsPresent NOTIFY plasmaNotificationsPresentChanged)

public:
    explicit NotificationApplet(QObject *parent, const KPluginMetaData &data, const QVariantList &args);
    ~NotificationApplet() override;

    void init() override;
    void configChanged() override;

    QWindow *focussedPlasmaDialog() const;
    QQuickItem *systemTrayRepresentation() const;

    Q_INVOKABLE bool isPrimaryScreen(const QRect &rect) const;

    Q_INVOKABLE void forceActivateWindow(QWindow *window);

    bool plasmaNotificationsPresent() const;

Q_SIGNALS:
    void focussedPlasmaDialogChanged();
    void plasmaNotificationsPresentChanged();

private:
    void watchContainment(Plasma::Containment *containment);
    void updatePlasmaNotificationsPresent();
    bool m_plasmaNotificationsPresent = false;
    QSet<Plasma::Containment *> m_watched;
    QSet<Plasma::Applet *> m_watchedApplets;
};
