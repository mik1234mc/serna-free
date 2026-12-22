#!
#! Template for sip as a Syntext 3rd component: use the system SIP 4 for
#! Python 3 (Debian: sip-dev, python3-sip-dev).
#!
#!##############################################################################
#${
    IncludeTemplate("3rd/pkg-utils");
    IncludeTemplate("pkg-info");

    my $third_dir = expand_path(Project("THIRD_DIR"));
    my %package = ( NAME => 'sip', SIP => normpath("$third_dir/bin/sip") );

    my @pyinc = split /\s+/, get_package_info('python', 'INCLUDES');
    my ($sip_h, $incdir, $incsubdir) = find_file_in_path('sip.h', @pyinc);
    tmake_error("Can't find sip.h, install python3-sip-dev") unless $sip_h;
    $package{'INCLUDES'} = $incsubdir;

    my @pathlist = split(':', $ENV{'PATH'});
    my ($sip) = find_file_in_path('sip', @pathlist);
    tmake_error("Can't find the sip code generator, install sip-dev")
        unless $sip;
    my $sipver = `$sip -V`;
    chomp $sipver;
    tmake_error("$sip is SIP $sipver, SIP 4 is needed") unless $sipver =~ /^4\./;
    write_script("$third_dir/bin/sip", "exec $sip ".'"$@"');
    $package{'VERSION'} = $sipver;

    my $python = get_package_info('python', 'PYTHON');
    my $sip_dir = `$python -c "import sipconfig; print(sipconfig.Configuration().default_sip_dir)" 2>/dev/null`;
    chomp $sip_dir;
    $sip_dir = '/usr/share/sip' unless $sip_dir && -d $sip_dir;
    $package{'SIP_DIR'} = $sip_dir;

    write_package("$third_dir/lib/sip.pkg", \%package);
    write_file("$third_dir/sip/MANIFEST", '');
    Project("TMAKE_TEMPLATE=");
#$}
