include(../linkledge.pro)
QT += testlib
CONFIG += testcase
TARGET = linkledge-tests
SOURCES -= src/main.cpp src/client.cpp src/library.cpp src/theme.cpp src/translator.cpp
HEADERS = ../src/archive.h ../src/client.h ../src/library.h ../src/theme.h ../src/translator.h
SOURCES = ../src/archive.cpp integration.cpp ../src/client.cpp ../src/library.cpp ../src/theme.cpp ../src/translator.cpp
RESOURCES = ../src/resources.qrc
INCLUDEPATH += ../src
DEFINES += FIXTURE_PATH=\\\"$$PWD/fixture.py\\\"
