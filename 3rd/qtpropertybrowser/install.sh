#!/bin/sh -x

THIRD_DIR=${THIRD_DIR:-$2}

cat <<EOP > ${THIRD_DIR}/lib/qtpropertybrowser.pkg
NAME     = qtpropertybrowser
INCLUDES = ${THIRD_DIR}/qtpropertybrowser/src
LFLAGS   = -L${THIRD_DIR}/lib
LIBS     = qtpropertybrowser
EOP
