# Qt Solutions single application (vendored from
# https://github.com/qtproject/qt-solutions, BSD-3-Clause), built as a
# shared library for Serna. See README.qt-solutions.txt.
TEMPLATE = lib
TARGET   = qtsingleapplication
VERSION  = 1.0.0
CONFIG  += qt release warn_off
# the sources still use a few Qt 4 compatibility templates (header only)
DEFINES += QT_DISABLE_DEPRECATED_BEFORE=0x040800
QT      += widgets network
SRC      = $$PWD/src
INCLUDEPATH += $$SRC
SOURCES += $$SRC/qtsingleapplication.cpp \
           $$SRC/qtlocalpeer.cpp
HEADERS += $$SRC/qtsingleapplication.h \
           $$SRC/qtlocalpeer.h
