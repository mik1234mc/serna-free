# TMake settings for qtsingleapplication as a Syntext 3rd component

PACKAGE_DIR         = .
MAKE_DIR            = .
SRC_PROJECT         = TMakefile.pro
PACKAGE_MAKE        = $$MAKE
PACKAGE_MAKEFILE    = GMakefile
PACKAGE_MAKEFILEOPT = -f
PACKAGE_MAKEOPTS    = THIRD_DIR=$$THIRD_DIR
PACKAGE_CLEANOPTS   = clean
INSTALL_ENV_VARS   *= THIRD_DIR

CLEANFILES      *= $(THIRD_DIR)/qtsingleapplication/MANIFEST
