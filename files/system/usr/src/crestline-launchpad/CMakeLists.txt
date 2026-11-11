cmake_minimum_required(VERSION 3.22)
project(crestline-launchpad VERSION 0.1 LANGUAGES CXX)

find_package(Qt6 6.6 REQUIRED COMPONENTS Gui Qml Quick)
find_package(LayerShellQt REQUIRED)
find_package(KF6Service REQUIRED)
find_package(KF6KIO REQUIRED)
find_package(KF6WindowSystem REQUIRED)
include(GNUInstallDirs)

qt_standard_project_setup(REQUIRES 6.6)

qt_add_executable(crestline-launchpad main.cpp)
qt_add_qml_module(crestline-launchpad
    URI Crestline.Launchpad
    QML_FILES Main.qml AppTile.qml
    SOURCES appmodel.h appmodel.cpp
)

target_link_libraries(crestline-launchpad PRIVATE
    Qt6::Gui Qt6::Qml Qt6::Quick
    LayerShellQt::Interface
    KF6::Service KF6::KIOGui KF6::WindowSystem
)

install(TARGETS crestline-launchpad RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES org.crestline.launchpad.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
