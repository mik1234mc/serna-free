# Qt Solutions property browser (vendored from
# https://github.com/qtproject/qt-solutions, BSD-3-Clause), built as a
# shared library for Serna. See README.qt-solutions.txt.
TEMPLATE = lib
TARGET   = qtpropertybrowser
VERSION  = 1.0.0
CONFIG  += qt release warn_off
# the sources still use a few Qt 4 compatibility templates (header only)
DEFINES += QT_DISABLE_DEPRECATED_BEFORE=0x040800
QT      += widgets
SRC      = $$PWD/src
INCLUDEPATH += $$SRC
SOURCES += $$SRC/qtpropertybrowser.cpp \
           $$SRC/qtpropertymanager.cpp \
           $$SRC/qteditorfactory.cpp \
           $$SRC/qtvariantproperty.cpp \
           $$SRC/qttreepropertybrowser.cpp \
           $$SRC/qtbuttonpropertybrowser.cpp \
           $$SRC/qtgroupboxpropertybrowser.cpp \
           $$SRC/qtpropertybrowserutils.cpp
HEADERS += $$SRC/qtpropertybrowser.h \
           $$SRC/qtpropertymanager.h \
           $$SRC/qteditorfactory.h \
           $$SRC/qtvariantproperty.h \
           $$SRC/qttreepropertybrowser.h \
           $$SRC/qtbuttonpropertybrowser.h \
           $$SRC/qtgroupboxpropertybrowser.h \
           $$SRC/qtpropertybrowserutils_p.h
RESOURCES += $$SRC/qtpropertybrowser.qrc
