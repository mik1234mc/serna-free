#!
#! Template for sip as a Syntext 3rd component: use the system SIP.
#!
#! Two flavours are supported, depending on how the system PyQt5 was built:
#!
#!  - SIP 6 (sip-build; Debian >= 12, Ubuntu >= 22.04: sip-tools): used when
#!    it is installed and PyQt5 ships its bindings for sip-build
#!    (PyQt5/bindings/QtCore/QtCore.toml)
#!  - SIP 4 (sip; Debian 11: sip-dev, python3-sip-dev) otherwise. Debian 11's
#!    pyqt5-dev has QtCore.toml as well, but PyQt5 is built with SIP 4 there
#!
#!##############################################################################
#${
    IncludeTemplate("3rd/pkg-utils");
    IncludeTemplate("pkg-info");

    my $third_dir = expand_path(Project("THIRD_DIR"));
    my %package = ( NAME => 'sip' );
    my @pathlist = split(':', $ENV{'PATH'});
    my $python = get_package_info('python', 'PYTHON');

    my $pyqt_toml = `$python -c "import os, PyQt5; print(os.path.join(os.path.dirname(PyQt5.__file__), 'bindings', 'QtCore', 'QtCore.toml'))" 2>/dev/null`;
    chomp $pyqt_toml;
    my ($sip_build) = find_file_in_path('sip-build', @pathlist);

    my $sip6ver = $sip_build ? `$sip_build -V 2>/dev/null` : '';
    chomp $sip6ver;
    if ($pyqt_toml && -f $pyqt_toml && $sip6ver =~ /^6\./) {
        my $sipver = $sip6ver;
        write_script("$third_dir/bin/sip-build", "exec $sip_build ".'"$@"');
        $package{'SIP_FLAVOUR'} = 6;
        $package{'SIP'} = normpath("$third_dir/bin/sip-build");
        $package{'VERSION'} = $sipver;
        #! sip.h is generated together with the bindings
        $package{'INCLUDES'} = '';
    }
    else {
        my ($sip) = find_file_in_path('sip', @pathlist);
        tmake_error("Can't find the SIP code generator: install sip-tools " .
                    "and python3-sipbuild (SIP 6), or on Debian 11 sip-dev " .
                    "and python3-sip-dev (SIP 4)") unless $sip;

        my @pyinc = split /\s+/, get_package_info('python', 'INCLUDES');
        my ($sip_h, $incdir, $incsubdir) = find_file_in_path('sip.h', @pyinc);
        tmake_error("Can't find sip.h, install python3-sip-dev") unless $sip_h;
        $package{'INCLUDES'} = $incsubdir;
        my $sipver = `$sip -V`;
        chomp $sipver;
        tmake_error("$sip is SIP $sipver, SIP 4 is needed")
            unless $sipver =~ /^4\./;
        write_script("$third_dir/bin/sip", "exec $sip ".'"$@"');
        $package{'SIP_FLAVOUR'} = 4;
        $package{'SIP'} = normpath("$third_dir/bin/sip");
        $package{'VERSION'} = $sipver;

        my $sip_dir = `$python -c "import sipconfig; print(sipconfig.Configuration().default_sip_dir)" 2>/dev/null`;
        chomp $sip_dir;
        $sip_dir = '/usr/share/sip' unless $sip_dir && -d $sip_dir;
        $package{'SIP_DIR'} = $sip_dir;
    }

    write_package("$third_dir/lib/sip.pkg", \%package);
    write_file("$third_dir/sip/MANIFEST", '');
    Project("TMAKE_TEMPLATE=");
#$}
