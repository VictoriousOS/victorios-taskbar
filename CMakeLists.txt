cmake_minimum_required(VERSION 3.20)
project(victorios-taskbar VERSION 0.2.1)

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(ECM 6.0 REQUIRED NO_MODULE)
set(CMAKE_MODULE_PATH ${ECM_MODULE_PATH})
include(KDEInstallDirs)
include(KDECMakeSettings)
include(KDECompilerSettings NO_POLICY_SCOPE)
include(ECMQtDeclareLoggingCategory)

find_package(Qt6 REQUIRED COMPONENTS Core DBus Gui Qml Quick Widgets WaylandClient)
if(Qt6_VERSION VERSION_GREATER_EQUAL "6.10.0")
    find_package(Qt6 REQUIRED COMPONENTS GuiPrivate)   # the private Qt modules are separate since 6.10
endif()
find_package(KF6 REQUIRED COMPONENTS Config CoreAddons GlobalAccel I18n IconThemes ItemModels KIO Notifications Service
                                     StatusNotifierItem WindowSystem XmlGui Package)
find_package(Plasma REQUIRED)
find_package(PlasmaQuick REQUIRED)
find_package(Wayland REQUIRED COMPONENTS Client)
find_package(PlasmaWaylandProtocols REQUIRED)
find_package(PlasmaActivities REQUIRED)
find_package(PlasmaActivitiesStats REQUIRED)
find_package(KSysGuard REQUIRED)
find_package(LibNotificationManager REQUIRED)

# the taskbar itself: a fork of Plasma's task manager (C++ and QML)
add_subdirectory(taskbar)

# the Action Center: a fork of Plasma's notifications applet (the notification server and its
# popups, the notification history, Focus assist and the quick actions)
add_subdirectory(actioncenter)

# the notification area: a fork of Plasma's system tray (a containment holding Plasma's own
# tray applets, network, volume, battery..., and the apps' status notifier icons)
add_subdirectory(notificationarea)

# the buttons around it, and the clock (QML only)
foreach(applet startbutton search taskview showdesktop clock)
    plasma_install_package(applets/org.victorios.${applet} org.victorios.${applet})
endforeach()

# the panel layouts (Windows 10, 11 and 7)
foreach(layout windows10 windows11 windows7 windows95 windows98)
    install(DIRECTORY layout-templates/org.victorios.taskbar.${layout}
            DESTINATION ${KDE_INSTALL_DATADIR}/plasma/layout-templates)
endforeach()

# helper for Shift+right-click > Cascade / Stacked / Side by side
install(PROGRAMS libexec/arrange DESTINATION libexec/victorios-taskbar)
# the Action Center's quick actions (Wi-Fi, Bluetooth, airplane mode, Night light, ...)
install(PROGRAMS libexec/quick-actions DESTINATION libexec/victorios-taskbar)
