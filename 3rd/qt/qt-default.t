#
# Qt template: use the Qt 5 installed on the system (e.g. the Debian
# packages qtbase5-dev, libqt5svg5-dev, qttools5-dev, qttools5-dev-tools).
#
# The Qt 4 module names used throughout the build (QtCore, QtGui, ...) are
# kept as package names and mapped onto the corresponding Qt 5 modules.
#
#${
    IncludeTemplate("3rd/pkg-utils");
    my $third_dir = expand_path(Project("THIRD_DIR"));

    #! Serna package name => pkg-config modules
    my %modules = (
        QtCore    => 'Qt5Core',
        QtGui     => 'Qt5Gui Qt5Widgets Qt5PrintSupport',
        QtNetwork => 'Qt5Network',
        QtXml     => 'Qt5Xml',
        QtSql     => 'Qt5Sql',
        QtSvg     => 'Qt5Svg',
        QtHelp    => 'Qt5Help',
    );
    my @tools = qw/qmake lupdate lrelease uic moc rcc assistant
                   qhelpgenerator/;

    my $core = find_package('Qt5Core');
    tmake_error("Can't find Qt 5 (pkg-config Qt5Core), install qtbase5-dev")
        unless $core;

    my %package = ( NAME => "Qt", SYSTEM => 1 );
    my $host_bins = `pkg-config --variable=host_bins Qt5Core`;
    chomp $host_bins;
    my @pathlist = split(':', $ENV{'PATH'});
    unshift @pathlist, $host_bins if $host_bins;
    foreach my $t (@tools) {
        my ($tool) = find_file_in_path($t, @pathlist);
        ($tool) = find_file_in_path("$t-qt5", @pathlist) unless $tool;
        unless ($tool) {
            #! assistant and qhelpgenerator are only needed for the help
            tmake_error("Can't find the Qt 5 tool $t") unless
                $t eq 'assistant' || $t eq 'qhelpgenerator';
            next;
        }
        write_script("$third_dir/bin/$t", "exec $tool ".'"$@"');
        $package{uc($t)} = normpath("$third_dir/bin/$t");
    }
    write_package("$third_dir/lib/Qt.pkg", \%package);

    foreach my $name (sort keys %modules) {
        my $pkg = find_package($modules{$name});
        tmake_error("Can't find the Qt 5 module(s) $modules{$name}")
            unless $pkg || $name eq 'QtHelp';
        next unless $pkg;
        $pkg->{'NAME'} = $name;
        #! Qt 5 is built with -reduce-relocations: code using it must be
        #! compiled as position independent code
        $pkg->{'CFLAGS'} = join(' ', grep { $_ } ($pkg->{'CFLAGS'}, '-fPIC'));
        write_package("$third_dir/lib/$name.pkg", $pkg);
    }
    write_file("$third_dir/qt/MANIFEST", '');
    Project("TMAKE_TEMPLATE=");
#$}
