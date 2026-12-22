#
# Template for SIP
#
#${
    my $pyqt_dir = get_package_info('pyqt', 'PYQT_DIR');
    Project("PYQT_DIR = $pyqt_dir");
    my $sip = get_package_info('sip', 'SIP');
    Project("SIP = $sip");
    my $sip_flavour = get_package_info('sip', 'SIP_FLAVOUR');
    $sip_flavour = 4 unless $sip_flavour;
    Project("SIP_FLAVOUR = $sip_flavour");
    #! PyQt5 >= 5.11 uses a private copy of sip (PyQt5.sip); generated
    #! modules must refer to the same one
    my $sip_modname = get_package_info('pyqt', 'SIP_MODULE_NAME');
    $sip_modname = 'sip' unless $sip_modname;
    Project("SIP_MODULE_NAME = $sip_modname");
    Project("SIP_ABI_VERSION = " . get_package_info('pyqt', 'SIP_ABI_VERSION'));
    if ($sip_flavour == 4) {
        my $pyqt_sipflags = get_package_info('pyqt', 'PYQT_SIP_FLAGS');
        Project("SIP_OPTIONS += $pyqt_sipflags");
        Project("SIP_OPTIONS += -n $sip_modname")
            if ($sip_modname ne 'sip');
    }
#$}
PYQT_DIR    = #$ ExpandPathName("PYQT_DIR");

SIP_SOURCES = #$ ExpandGlue("SIP_SOURCES", " \\\n\t\t", " \\\n\t\t", "\n");
SIP_MODULE  = #$ Expand("SIP_MODULE");

SIP_MODULE_CPP = sip$(SIP_MODULE)part0.cpp
SIP            = #$ ExpandPathName("SIP");
SIP_SRCDIR     = #$ Expand("srcdir"); $text =~ s^\\^$\/^g; #! For sip to emit correct #line directives
SIP_OPTIONS    = #$ Expand("SIP_OPTIONS");

#$ DisableOutput() if (Project("SIP_FLAVOUR") != 4);
$(SIP_MODULE_CPP): $(SIP_SOURCES)
	echo // > clear_ft.sip
	$(SIP) $(SIP_OPTIONS) $(SIP_SRCDIR)/$(SIP_MODULE).sip
#$ EnableOutput() if (Project("SIP_FLAVOUR") != 4);
#$ DisableOutput() if (Project("SIP_FLAVOUR") == 4);
SIP_MODULE_NAME = #$ Expand("SIP_MODULE_NAME");
SIP_ABI_VERSION = #$ Expand("SIP_ABI_VERSION");

$(SIP_MODULE_CPP): $(SIP_SOURCES) $(SIP_SRCDIR)/sip6gen.py
	$(THIRD_DIR)/bin/python $(SIP_SRCDIR)/sip6gen.py --sip-build $(SIP) \
	    --srcdir $(SIP_SRCDIR) --pyqt-dir $(PYQT_DIR) \
	    --sip-module $(SIP_MODULE_NAME) --abi-version "$(SIP_ABI_VERSION)" \
	    $(SIP_MODULE)
#$ EnableOutput() if (Project("SIP_FLAVOUR") == 4);
#${
    if (Project("PLATFORM") eq "darwin") {
        @lflags = grep { 0 == /((-dynamic_?lib)|(-install_name)|(.*\.dylib))/ } (split(/\s+/, Project("TMAKE_LFLAGS")));
        push @lflags, ("-bundle");
        Project("TMAKE_LFLAGS = " . join(' ', @lflags));
        Project("TMAKE_LFLAGS_SHLIB = ", "TMAKE_LFLAGS_SONAME = ");
    }
    if (!$is_unix && Config("release")) {
        my $lpath = expand_path('$(top_builddir)/serna/lib/serna.pro');
        my $libvars = ScanProjectRaw($lpath);
        my ($ldir, $lname) = map { $$libvars{$_} } qw/DESTDIR TARGET_FILE/;
        Project("LIBS += $ldir\\$lname");
    }
#$}
#$ Project("FILETOOLS = RM"); IncludeTemplate("filetools");
clean: sipclean

sipclean:
	$(RM) *SernaApiCore*.h *SernaApiCore*.cpp
	$(RM) -r sip6
