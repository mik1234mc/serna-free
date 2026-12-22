#!/bin/bash
#
# Builds and installs Serna Free on Debian and Ubuntu.
#
# Tested on Debian 11 (bullseye) and Ubuntu 22.04, 24.04 and 26.04; meant
# for Debian 12 (bookworm) and 13 (trixie) as well. Everything Serna needs
# is taken from the distribution's repositories (on Ubuntu: main and
# universe); nothing else is downloaded. Packages are installed for the
# native architecture only (e.g. "qtbase5-dev:amd64"), so no foreign (i386)
# packages are pulled in even if multiarch is enabled.
#
# Usage: ./build-linux.sh [options]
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
#                    apply FILE (the Qt 5 port) to it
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
die() { echo "build-linux.sh: $*" >&2; exit 1; }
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

SUPPORTED="Debian 11, 12, 13 and Ubuntu 22.04, 24.04, 26.04"
if [ -r /etc/os-release ]; then
    . /etc/os-release
    case "${ID:-}:${VERSION_ID:-}" in
        debian:11|debian:12|debian:13|ubuntu:22.04|ubuntu:24.04|ubuntu:26.04) ;;
        *) echo "Warning: this script is meant for $SUPPORTED;" \
                "this is ${PRETTY_NAME:-unknown}" >&2 ;;
    esac
fi
command -v apt-get >/dev/null || [ $DO_DEPS = 0 ] ||
    die "apt-get not found: this script needs a Debian based system" \
        "(or install the dependencies yourself and use --no-deps)"

ARCH=$(dpkg --print-architecture)

# Build dependencies. "a|b" means the first of a or b that is available.
PKGS="
    build-essential pkg-config perl file bison zip
    python3 python3-dev
    qtbase5-dev qtbase5-dev-tools qttools5-dev qttools5-dev-tools
    libqt5svg5-dev libqt5sql5-sqlite qt5-assistant
    libqscintilla2-qt5-dev
    pyqt5-dev python3-pyqt5
    libxml2-dev libxslt1-dev xsltproc zlib1g-dev
    libaspell-dev
    antlr libantlr-dev default-jre-headless docbook-xsl doxygen
"
# The Python bindings are generated with SIP 6 (sip-build) where the
# distribution's PyQt5 is built with it (Debian >= 12, Ubuntu >= 22.04),
# and with SIP 4 otherwise (Debian 11)
SIP6_PKGS="sip-tools python3-sipbuild"
SIP4_PKGS="sip-dev python3-sip-dev"
# optional: the hunspell library loaded by the spell checker at run time
OPT_PKGS="libhunspell-1.7-0t64|libhunspell-1.7-0|libhunspell-1.6-0"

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
    # the package qualified with the native architecture ("Architecture:
    # all" packages stay unqualified), empty if it is not available
    pkg_arch() {
        local a
        a=$( (apt-cache show --no-all-versions "$1:$ARCH" 2>/dev/null || true) |
            awk '/^Architecture:/ { print $2; exit }')
        case "$a" in
            "")  ;;
            all) echo "$1" ;;
            *)   echo "$1:$ARCH" ;;
        esac
    }
    apt_pkgs=
    unavailable=
    add_pkgs() {  # add_pkgs required|optional PACKAGE...
        local kind=$1 p q alt
        shift
        for p in "$@"; do
            q=
            for alt in ${p//|/ }; do
                q=$(pkg_arch "$alt")
                [ -z "$q" ] || break
            done
            if [ -n "$q" ]; then
                apt_pkgs="$apt_pkgs $q"
            elif [ "$kind" = required ]; then
                unavailable="$unavailable ${p//|/ or }"
            fi
        done
    }
    add_pkgs required $PKGS
    sip_pkgs=
    for p in $SIP6_PKGS; do [ -n "$(pkg_arch $p)" ] || sip_pkgs=none; done
    if [ "$sip_pkgs" != none ]; then
        sip_pkgs=$SIP6_PKGS
    else
        sip_pkgs=$SIP4_PKGS
    fi
    add_pkgs required $sip_pkgs
    add_pkgs optional $OPT_PKGS
    if [ -n "$unavailable" ]; then
        echo "These packages are not available from your apt sources:" >&2
        for p in $unavailable; do echo "  - $p" >&2; done
        case "${ID:-}" in
            ubuntu) hint="enable the \"universe\" component (sudo add-apt-repository universe)" ;;
            *)      hint="check the \"main\" component in /etc/apt/sources.list" ;;
        esac
        die "$hint; supported are $SUPPORTED"
    fi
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
[ -d 3rd/qt/system ] || die "'$SRC' is not the Qt 5 port of Serna" \
    "(3rd/qt/system is missing); apply the patch first"

if [ $CLEAN = 1 ]; then
    [ -d .git ] || die "--clean needs a git checkout"
    msg "Removing previous build results"
    git clean -xdfq -e build-linux.sh -e build-debian11.sh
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
PYQT_TOML=$($PY -c 'import os, PyQt5; print(os.path.join(os.path.dirname(PyQt5.__file__), "bindings", "QtCore", "QtCore.toml"))' \
            2>/dev/null || true)
missing=
check() { "$@" >/dev/null 2>&1 || missing="$missing\n  - $desc"; }
desc="Python 3 embedding (python3-dev)";    check pkg-config --exists python3-embed
desc="PyQt5 for $PY (python3-pyqt5)";       check $PY -c 'import PyQt5.QtCore'
# SIP 6 (sip-build) is used when it is installed and PyQt5 has its
# sip-build bindings (Debian >= 12, Ubuntu >= 22.04), SIP 4 otherwise
# (Debian 11, whose pyqt5-dev also ships QtCore.toml but no SIP 6)
if [ -n "$PYQT_TOML" ] && [ -f "$PYQT_TOML" ] &&
   sip-build -V 2>/dev/null | grep -q '^6\.'; then
    : SIP 6
elif sip -V 2>/dev/null | grep -q '^4\.'; then
    desc="sip.h in $PYINC (python3-sip-dev)"; check test -f "$PYINC/sip.h"
    desc="PyQt5 .sip files (pyqt5-dev)"
    check sh -c 'ls /usr/share/sip/PyQt5/QtCore/QtCoremod.sip \
                    /usr/lib/python3/dist-packages/PyQt5/bindings/QtCore/QtCoremod.sip \
                    2>/dev/null | grep -q .'
else
    missing="$missing\n  - SIP: sip-tools and python3-sipbuild (SIP 6), or on"
    missing="$missing Debian 11 sip-dev and python3-sip-dev (SIP 4)"
fi
desc="Qt 5 (qtbase5-dev)";                  check pkg-config --exists Qt5Core Qt5Widgets
desc="QtHelp (qttools5-dev)";               check pkg-config --exists Qt5Help
desc="Qt 5 tools (qttools5-dev-tools)";     check test -x /usr/lib/qt5/bin/lrelease
desc="QScintilla (libqscintilla2-qt5-dev)"
check sh -c 'ls /usr/include/*/qt5/Qsci/qsciscintilla.h /usr/include/qt5/Qsci/qsciscintilla.h 2>/dev/null | grep -q .'
desc="xsltproc";                            check command -v xsltproc
desc="bison";                               check command -v bison
desc="zip";                                 check command -v zip
desc="antlr (antlr, libantlr-dev)";         check test -f /usr/share/java/antlr.jar
desc="java (default-jre-headless)";         check command -v java
if [ -n "$missing" ]; then
    printf "Missing build dependencies:$missing\n" >&2
    echo "Diagnostics:" >&2
    ( set +e
      echo "  python3: $PY ($($PY -V 2>&1)), include dir: $PYINC"
      $PY -c 'import PyQt5.QtCore as q; print("  PyQt5", q.PYQT_VERSION_STR, q.__file__)' 2>&1 | sed 's/^/  /' | tail -2
      for t in sip sip-build; do
          if command -v $t >/dev/null; then
              echo "  $t: $(command -v $t) $($t -V 2>&1)"
          else
              echo "  $t: not installed"
          fi
      done
      dpkg -L python3-sip-dev pyqt5-dev 2>/dev/null |
          grep -E '/sip\.h$|/QtCore/QtCore(mod\.sip|\.toml)$' | sed 's/^/  found: /'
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
