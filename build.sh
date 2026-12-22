#!/bin/sh
#
# Usage: ./build.sh [configure options]
#
# The options (e.g. "syspkg" to use the libraries and tools installed on the
# system where possible, see INSTALL) are passed to both 3rd/configure and
# build/configure.

DIR=$(dirname $0)

cd ${DIR} || exit $?
(cd 3rd && ./configure "$@" && make install) || exit $?
cd build && exec ./build.sh "$@"
