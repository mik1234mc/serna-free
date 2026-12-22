#!/bin/bash
#
# Builds and installs Serna Free on Debian 11 (bullseye).
#
# Everything Serna needs is taken from the Debian repositories; nothing
# else is downloaded. Packages are installed for the native architecture
# only (e.g. "qtbase5-dev:amd64"), so no foreign (i386) packages are pulled
# in even if multiarch is enabled.
#
# Usage: ./build-debian11.sh [options]
#
#   --prefix DIR     installation prefix (default: /opt); Serna goes to
#                    DIR/serna-free-4.4 and the start script to DIR/bin/serna
#   --no-deps        do not install the build dependencies with apt
#   --no-install     only build the package, do not install it
#   --reinstall      remove an existing installation in the prefix first
#   --clean          remove all untracked files (previous build results)
#                    with "git clean -xdf" before building
#   --source DIR     Serna source tree (default: the directory of this
#                    script, or ./serna-free when the script is used on its
#                    own; see --patch)
#   --patch FILE     when the source tree does not exist yet, clone
#                    https://github.com/mik1234mc/serna-free into it and
#                    apply FILE (the Qt 5 / Debian 11 port) to it
#   -h, --help       show this help
#
set -euo pipefail

PREFIX=/opt
DO_DEPS=1
DO_INSTALL=1
REINSTALL=0
CLEAN=0
SRC=
PATCH=
UPSTREAM=https://github.com/mik1234mc/serna-free.git

usage() { sed -n '2,/^set -euo/p' "$0" | sed -e '$d' -e 's/^# \{0,1\}//'; }
die() { echo "build-debian11.sh: $*" >&2; exit 1; }
msg() { echo; echo "=== $*"; }

while [ $# -gt 0 ]; do
    case "$1" in
        --prefix)     PREFIX=${2:?}; shift ;;
        --prefix=*)   PREFIX=${1#*=} ;;
        --no-deps)    DO_DEPS=0 ;;
        --no-install) DO_INSTALL=0 ;;
        --reinstall)  REINSTALL=1 ;;
        --clean)      CLEAN=1 ;;
        --source)     SRC=${2:?}; shift ;;
        --source=*)   SRC=${1#*=} ;;
        --patch)      PATCH=${2:?}; shift ;;
        --patch=*)    PATCH=${1#*=} ;;
        -h|--help)    usage; exit 0 ;;
        *)            die "unknown option '$1' (see --help)" ;;
    esac
    shift
done

# Build only with the tools and libraries of the distribution: a python3,
# sip or qmake from e.g. conda, pyenv, pip (~/.local/bin, /usr/local/bin)
# or a manually installed Qt must not be picked up instead.
ORIG_PYTHON3=$(command -v python3 || true)
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
unset PYTHONPATH PYTHONHOME PYTHONSTARTUP PYTHONUSERBASE VIRTUAL_ENV \
      CONDA_PREFIX QTDIR QT_SELECT QT_PLUGIN_PATH LD_LIBRARY_PATH \
      PKG_CONFIG_PATH CPATH LIBRARY_PATH
export PYTHONNOUSERSITE=1

[ "$(id -u)" = 0 ] && SUDO= || SUDO=sudo
if [ -n "$SUDO" ] && ! command -v sudo >/dev/null; then
    die "run as root or install sudo"
fi

if [ -r /etc/os-release ]; then
    . /etc/os-release
    if [ "${ID:-}" != debian ] || [ "${VERSION_ID:-}" != 11 ]; then
        echo "Warning: this script is meant for Debian 11, this is" \
             "${PRETTY_NAME:-unknown}" >&2
    fi
fi

ARCH=$(dpkg --print-architecture)

# Build dependencies (all from the Debian 11 main repository)
PKGS="
    build-essential pkg-config perl file
    python3 python3-dev
    qtbase5-dev qtbase5-dev-tools qttools5-dev qttools5-dev-tools
    libqt5svg5-dev libqt5sql5-sqlite qt5-assistant
    libqscintilla2-qt5-dev
    sip-dev python3-sip-dev pyqt5-dev python3-pyqt5
    libxml2-dev libxslt1-dev xsltproc zlib1g-dev
    libaspell-dev libhunspell-1.7-0
    antlr libantlr-dev default-jre-headless docbook-xsl doxygen
"

script_dir=$(cd "$(dirname "$0")" && pwd)
if [ -z "$SRC" ]; then
    if [ -f "$script_dir/build.sh" ] && [ -d "$script_dir/3rd" ]; then
        SRC=$script_dir
    else
        SRC=$PWD/serna-free
    fi
fi

need_clone=0
[ -f "$SRC/build.sh" ] || need_clone=1
if [ $need_clone = 1 ]; then
    [ -n "$PATCH" ] || die "no Serna source tree in '$SRC'; use --source DIR" \
                           "or --patch FILE to clone and patch it"
    [ -r "$PATCH" ] || die "cannot read patch '$PATCH'"
    PATCH=$(cd "$(dirname "$PATCH")" && pwd)/$(basename "$PATCH")
    PKGS="$PKGS git"
fi

# Install the dependencies, pinned to the native architecture
if [ $DO_DEPS = 1 ]; then
    msg "Installing build dependencies ($ARCH)"
    $SUDO apt-get update
    apt_pkgs=
    for p in $PKGS; do
        # qualify architecture dependent packages with the native
        # architecture; "Architecture: all" packages stay unqualified
        a=$(apt-cache show --no-all-versions "$p:$ARCH" 2>/dev/null |
            awk '/^Architecture:/ { print $2; exit }')
        [ -n "$a" ] || die "package $p is not available; check" \
                           "/etc/apt/sources.list (Debian 11 main)"
        if [ "$a" = all ]; then
            apt_pkgs="$apt_pkgs $p"
        else
            apt_pkgs="$apt_pkgs $p:$ARCH"
        fi
    done
    $SUDO env DEBIAN_FRONTEND=noninteractive \
        apt-get install -y --no-install-recommends $apt_pkgs
fi

if [ $need_clone = 1 ]; then
    msg "Cloning $UPSTREAM into $SRC"
    git clone "$UPSTREAM" "$SRC"
    msg "Applying $PATCH"
    git -C "$SRC" apply --index --whitespace=nowarn "$PATCH"
fi

cd "$SRC"
[ -d 3rd/qt/system ] || die "'$SRC' is not the Qt 5 / Debian 11 port" \
    "(3rd/qt/system is missing); apply the patch first"

if [ $CLEAN = 1 ]; then
    [ -d .git ] || die "--clean needs a git checkout"
    msg "Removing previous build results"
    git clean -xdfq -e build-debian11.sh
elif [ -f build/sfworks/GNUmakefile ] && grep -q 'QtCore4\|lQtCore\b' \
        build/sfworks/*/GNUmakefile 2>/dev/null; then
    die "the tree contains results of an old Qt 4 build; rerun with --clean"
fi

msg "Checking the build dependencies"
if [ -n "$ORIG_PYTHON3" ] && [ "$ORIG_PYTHON3" != /usr/bin/python3 ]; then
    echo "Note: ignoring $ORIG_PYTHON3 from your PATH, using /usr/bin/python3"
fi
PY=/usr/bin/python3
PYINC=$($PY -c 'import sysconfig; print(sysconfig.get_paths()["include"])' \
        2>/dev/null || true)
missing=
check() { "$@" >/dev/null 2>&1 || missing="$missing\n  - $desc"; }
desc="sip 4 code generator (sip-dev)";      check sh -c 'sip -V | grep -q "^4\."'
desc="sip.h in $PYINC (python3-sip-dev)";   check test -f "$PYINC/sip.h"
desc="Python 3 embedding (python3-dev)";    check pkg-config --exists python3-embed
desc="PyQt5 for $PY (python3-pyqt5)";       check $PY -c 'import PyQt5.QtCore'
desc="PyQt5 .sip files (pyqt5-dev)"
check sh -c 'ls /usr/share/sip/PyQt5/QtCore/QtCoremod.sip \
                /usr/lib/python3/dist-packages/PyQt5/bindings/QtCore/QtCoremod.sip \
                2>/dev/null | grep -q .'
desc="Qt 5 (qtbase5-dev)";                  check pkg-config --exists Qt5Core Qt5Widgets
desc="QtHelp (qttools5-dev)";               check pkg-config --exists Qt5Help
desc="Qt 5 tools (qttools5-dev-tools)";     check test -x /usr/lib/qt5/bin/lrelease
desc="QScintilla (libqscintilla2-qt5-dev)"
check sh -c 'ls /usr/include/*/qt5/Qsci/qsciscintilla.h /usr/include/qt5/Qsci/qsciscintilla.h 2>/dev/null | grep -q .'
desc="xsltproc";                            check command -v xsltproc
desc="antlr (antlr, libantlr-dev)";         check test -f /usr/share/java/antlr.jar
desc="java (default-jre-headless)";         check command -v java
if [ -n "$missing" ]; then
    printf "Missing build dependencies:$missing\n" >&2
    echo "Diagnostics:" >&2
    ( set +e
      echo "  python3: $PY ($($PY -V 2>&1)), include dir: $PYINC"
      $PY -c 'import PyQt5.QtCore as q; print("  PyQt5", q.PYQT_VERSION_STR, q.__file__)' 2>&1 | sed 's/^/  /' | tail -2
      echo "  sip: $(command -v sip) $(sip -V 2>&1)"
      dpkg -L python3-sip-dev pyqt5-dev 2>/dev/null |
          grep -E '/sip\.h$|/QtCore/QtCoremod\.sip$' | sed 's/^/  found: /'
    ) >&2
    die "install the packages above (run without --no-deps) and try again;" \
        "if they are installed, please send the diagnostics"
fi

msg "Building Serna (this takes a while)"
./build.sh

TGZ=$(ls -t build/serna/serna-free-*-linux.tgz 2>/dev/null | head -1)
[ -n "$TGZ" ] || die "build finished but no package was found in build/serna"
TGZ=$PWD/$TGZ
msg "Package: $TGZ"

[ $DO_INSTALL = 1 ] || exit 0

SERNA_DIR=$( (tar -tzf "$TGZ" || true) | head -1 | cut -d/ -f1)  # serna-free-4.4
if [ -e "$PREFIX/$SERNA_DIR" ]; then
    [ $REINSTALL = 1 ] || die "$PREFIX/$SERNA_DIR already exists;" \
                              "use --reinstall to replace it"
    msg "Removing the old installation $PREFIX/$SERNA_DIR"
    $SUDO rm -rf "$PREFIX/$SERNA_DIR"
    $SUDO rm -f "$PREFIX/bin/$SERNA_DIR" "$PREFIX/bin/serna"
fi

msg "Installing to $PREFIX/$SERNA_DIR"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
tar -xzf "$TGZ" -C "$tmp"
( cd "$tmp/$SERNA_DIR" && echo "$PREFIX" | $SUDO sh ./install.sh )

if [ "$PREFIX" != /usr/local ] && [ -d /usr/local/bin ] && \
   [ ! -e /usr/local/bin/serna ]; then
    $SUDO ln -s "$PREFIX/bin/serna" /usr/local/bin/serna
    echo "Created /usr/local/bin/serna"
fi

msg "Done. Start Serna with: $PREFIX/bin/serna"
