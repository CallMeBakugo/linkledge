QT += core gui network qml quick quickcontrols2
CONFIG += c++17 release
TARGET = linkledge
TEMPLATE = app
SOURCES += src/main.cpp src/client.cpp src/archive.cpp src/library.cpp src/theme.cpp src/translator.cpp
HEADERS += src/client.h src/archive.h src/library.h src/theme.h src/translator.h
LIBS += -lqt6keychain
RESOURCES += src/resources.qrc
