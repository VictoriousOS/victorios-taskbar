# The VictoriOS notification area: KDE Plasma's system tray (plasma-workspace v6.6.7, see
# UPSTREAM) as a standalone containment applet, org.victorios.notificationarea.
# VictoriOS: the C++ keeps Plasma's translation domain, so its strings stay translated. Plasma's
# private QML module (org.kde.plasma.private.systemtray) isn't built: this applet's QML doesn't
# use it, and Plasma's own tray installs it.
add_definitions(-DTRANSLATION_DOMAIN=\"plasma_applet_org.kde.plasma.systemtray\")

# libdbusmenuqt: application menus of the status notifier icons (plasma-workspace builds it
# as a static library, not installed, so it comes along)
add_subdirectory(libdbusmenuqt)

set(systemtray_SRCS
    dbusserviceobserver.cpp dbusserviceobserver.h
    plasmoidregistry.cpp plasmoidregistry.h
    statusnotifieritemhost.cpp statusnotifieritemhost.h
    statusnotifieritemsource.cpp statusnotifieritemsource.h
    systemtraysettings.cpp systemtraysettings.h
    systemtraytypes.cpp
    systemtraymodel.cpp
    sortedsystemtraymodel.cpp sortedsystemtraymodel.h
)

qt_add_dbus_interface(systemtray_SRCS ${KSTATUSNOTIFIERITEM_DBUS_INTERFACES_DIR}/kf6_org.kde.StatusNotifierWatcher.xml statusnotifierwatcher_interface)
qt_add_dbus_interface(systemtray_SRCS dbus/org.freedesktop.DBus.Properties.xml dbusproperties)

set(statusnotifieritem_xml ${KSTATUSNOTIFIERITEM_DBUS_INTERFACES_DIR}/kf6_org.kde.StatusNotifierItem.xml)
set_source_files_properties(${statusnotifieritem_xml} PROPERTIES
   NO_NAMESPACE false
   INCLUDE "systemtraytypes.h"
   CLASSNAME OrgKdeStatusNotifierItem
)
qt_add_dbus_interface(systemtray_SRCS ${statusnotifieritem_xml} statusnotifieritem_interface)

ecm_qt_declare_logging_category(systemtray_SRCS HEADER debug.h
                                            IDENTIFIER SYSTEM_TRAY
                                            CATEGORY_NAME org.victorios.notificationarea
                                            DEFAULT_SEVERITY Info
                                            DESCRIPTION "VictoriOS notification area"
                                        )
add_library(notificationarea_static STATIC ${systemtray_SRCS})
target_include_directories(notificationarea_static PUBLIC ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_CURRENT_BINARY_DIR})
target_link_libraries(notificationarea_static
    PUBLIC
        Qt::DBus
        Qt::Gui
        Qt::GuiPrivate
        Qt::Quick
        KF6::ConfigCore
        KF6::IconThemes
        KF6::I18n
        KF6::ItemModels
        KF6::WindowSystem
        KF6::XmlGui
        Plasma::Plasma
        Plasma::PlasmaQuick
        dbusmenuqt
)

set_property(TARGET notificationarea_static PROPERTY POSITION_INDEPENDENT_CODE ON)

find_package(X11)
set(HAVE_X11 ${X11_FOUND})
configure_file(config-X11.h.cmake ${CMAKE_CURRENT_BINARY_DIR}/config-X11.h)

plasma_add_applet(org.victorios.notificationarea
    CPP_SOURCES
        systemtray.cpp
    QML_SOURCES
        qml/AbstractItem.qml
        qml/ConfigGeneral.qml
        qml/CurrentItemHighLight.qml
        qml/ExpanderArrow.qml
        qml/ItemLoader.qml
        qml/PlasmoidItem.qml
        qml/PulseAnimation.qml
        qml/SystemTrayState.qml
        qml/CompactApplet.qml
        qml/config.qml
        qml/ExpandedRepresentation.qml
        qml/HiddenItemsView.qml
        qml/main.qml
        qml/PlasmoidPopupsContainer.qml
        qml/StatusNotifierItem.qml
    RESOURCES
        main.xml
)

target_link_libraries(org.victorios.notificationarea PRIVATE notificationarea_static)
