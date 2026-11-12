cmake_minimum_required(VERSION 3.22)
project(crestline-about VERSION 0.1 LANGUAGES CXX)

find_package(Qt6 6.6 REQUIRED COMPONENTS Gui OpenGL Qml Quick)
include(GNUInstallDirs)

qt_standard_project_setup(REQUIRES 6.6)

qt_add_executable(crestline-about main.cpp)
qt_add_qml_module(crestline-about
    URI Crestline.About
    QML_FILES Main.qml
    SOURCES systeminfo.h systeminfo.cpp
)

target_link_libraries(crestline-about PRIVATE Qt6::Gui Qt6::OpenGL Qt6::Qml Qt6::Quick)

install(TARGETS crestline-about RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES org.crestline.about.desktop DESTINATION ${CMAKE_INSTALL_DATADIR}/applications)
