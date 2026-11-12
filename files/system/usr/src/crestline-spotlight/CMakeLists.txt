cmake_minimum_required(VERSION 3.22)
project(crestline-spotlight VERSION 0.1 LANGUAGES CXX)

find_package(Qt6 6.6 REQUIRED COMPONENTS Gui Network Qml Quick Widgets)
find_package(LayerShellQt REQUIRED)
find_package(KF6Runner REQUIRED)
find_package(KF6WindowSystem REQUIRED)
include(GNUInstallDirs)

qt_standard_project_setup(REQUIRES 6.6)

qt_add_executable(crestline-spotlight main.cpp)
qt_add_qml_module(crestline-spotlight
    URI Crestline.Spotlight
    QML_FILES Main.qml ResultRow.qml
    SOURCES searchhelper.h searchhelper.cpp
)

target_link_libraries(crestline-spotlight PRIVATE
    Qt6::Gui Qt6::Network Qt6::Qml Qt6::Quick Qt6::Widgets
    LayerShellQt::Interface
    KF6::Runner KF6::WindowSystem
)

install(TARGETS crestline-spotlight RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES org.crestline.spotlight.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
