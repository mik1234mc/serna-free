#!/bin/sh -x

THIRD_DIR=${THIRD_DIR:-$2}

cat <<EOP > ${THIRD_DIR}/lib/qtsingleapplication.pkg
NAME     = qtsingleapplication
INCLUDES = ${THIRD_DIR}/qtsingleapplication/src
LFLAGS   = -L${THIRD_DIR}/lib
LIBS     = qtsingleapplication
EOP
