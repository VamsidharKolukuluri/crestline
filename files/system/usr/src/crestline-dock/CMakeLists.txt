cmake_minimum_required(VERSION 3.22)
project(crestline-dock VERSION 0.1 LANGUAGES CXX)

find_package(Qt6 6.6 REQUIRED COMPONENTS Gui Qml Quick Widgets)
find_package(LayerShellQt REQUIRED)
find_package(KF6WindowSystem REQUIRED)
find_package(KF6IconThemes REQUIRED) # icon theme change notices (Dark Mode)
include(GNUInstallDirs)

qt_standard_project_setup(REQUIRES 6.6)

qt_add_executable(crestline-dock main.cpp)
qt_add_qml_module(crestline-dock
    URI Crestline.Dock
    QML_FILES Main.qml DockItem.qml TrashAlert.qml
    SOURCES dockhelper.h dockhelper.cpp
)

target_link_libraries(crestline-dock PRIVATE
    Qt6::Gui Qt6::Qml Qt6::Quick Qt6::Widgets
    LayerShellQt::Interface
    KF6::WindowSystem
    KF6::IconThemes
)

install(TARGETS crestline-dock RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES org.crestline.dock.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
