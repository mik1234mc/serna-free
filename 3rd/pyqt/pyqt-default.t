#!
#! Template for PyQt as a Syntext 3rd component: use the system PyQt5
#! (Debian: python3-pyqt5, pyqt5-dev, pyqt5-dev-tools).
#!
#!##############################################################################
#${
    IncludeTemplate("3rd/pkg-utils");
    IncludeTemplate("pkg-info");

    my $third_dir = expand_path(Project("THIRD_DIR"));
    my $python = get_package_info('python', 'PYTHON');
    my %package = ( NAME => 'pyqt' );

    `$python -c "import PyQt5.QtCore" 2>/dev/null`;
    tmake_error("Can't import PyQt5.QtCore with $python, install python3-pyqt5") if $?;
    #! only needed (and available) for SIP 4 builds
    my $sip_flags = `$python -c "from PyQt5.QtCore import PYQT_CONFIGURATION as c; print(c['sip_flags'])" 2>/dev/null`;
    chomp $sip_flags;
    $package{'PYQT_SIP_FLAGS'} = $sip_flags;

    #! Name of the sip module PyQt5 was built with: since PyQt5 5.11 it is
    #! the private PyQt5.sip module. Our bindings must use the same one.
    my $sip_module = 'sip';
    `$python -c "import PyQt5.sip" 2>/dev/null`;
    $sip_module = 'PyQt5.sip' unless $?;
    $package{'SIP_MODULE_NAME'} = $sip_module;

    #! The PyQt5 .sip files: Debian installs them into <sip dir>/PyQt5,
    #! PyQt5 >= 5.15 built with sip-build into the package's bindings dir.
    my $pyqt_mod_dir = `$python -c "import os, PyQt5; print(os.path.dirname(PyQt5.__file__))"`;
    chomp $pyqt_mod_dir;
    my @cands = ("$pyqt_mod_dir/bindings");
    my $sip_dir = get_package_info('sip', 'SIP_DIR');
    push @cands, "$sip_dir/PyQt5" if $sip_dir;
    push @cands, '/usr/share/sip/PyQt5',
                 '/usr/lib/python3/dist-packages/PyQt5/bindings';
    my $pyqt_dir;
    foreach (@cands) {
        if (-f "$_/QtCore/QtCoremod.sip") { $pyqt_dir = $_; last; }
    }
    tmake_error("Can't find the PyQt5 .sip files, install pyqt5-dev")
        unless $pyqt_dir;
    $package{'PYQT_DIR'} = $pyqt_dir;

    #! SIP 6 builds: the ABI of the sip module PyQt5 was built for; the
    #! bindings must not use a newer one
    if (open(TOML, "$pyqt_dir/QtCore/QtCore.toml")) {
        while (<TOML>) {
            $package{'SIP_ABI_VERSION'} = $1
                if /^\s*sip-abi-version\s*=\s*"([0-9.]+)"/;
        }
        close(TOML);
    }
    $package{'PYQT_MODDIR'} = $pyqt_mod_dir;

    write_package("$third_dir/lib/pyqt.pkg", \%package);
    write_file("$third_dir/pyqt/MANIFEST", '');
    Project("TMAKE_TEMPLATE=");
#$}
