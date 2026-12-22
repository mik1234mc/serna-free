#!
#! Template for qscintilla as a Syntext 3rd component: use the system
#! QScintilla for Qt 5 (Debian: libqscintilla2-qt5-dev).
#!
#!##############################################################################
#${
    IncludeTemplate("3rd/pkg-utils");

    my $third_dir = expand_path(Project("THIRD_DIR"));
    my $qmake = "$third_dir/bin/qmake";
    my $qt_headers = `$qmake -query QT_INSTALL_HEADERS`;
    my $qt_libs = `$qmake -query QT_INSTALL_LIBS`;
    chomp $qt_headers; chomp $qt_libs;

    my ($hdr, $incdir) = find_file_in_path('Qsci/qsciscintilla.h',
                                           $qt_headers, '/usr/include',
                                           '/usr/local/include');
    tmake_error("Can't find Qsci/qsciscintilla.h, install libqscintilla2-qt5-dev")
        unless $hdr;
    my ($libname, $libdir);
    foreach my $cand (qw/qscintilla2_qt5 qscintilla2-qt5 qscintilla2/) {
        my ($found, $fpath) = find_file_in_path("lib$cand.so", $qt_libs,
                                                system_lib_dirs());
        if ($found) { ($libname, $libdir) = ($cand, $fpath); last; }
    }
    tmake_error("Can't find the QScintilla library, install libqscintilla2-qt5-dev")
        unless $libname;

    my %package = ( NAME => 'qscintilla', LIBS => $libname );
    $package{'INCLUDES'} = $incdir unless $incdir eq '/usr/include';
    my %default_libdirs = map { $_ => 1 } system_lib_dirs();
    $package{'LFLAGS'} = "-L$libdir" unless $default_libdirs{$libdir};
    write_package("$third_dir/lib/qscintilla.pkg", \%package);
    write_file("$third_dir/qscintilla/MANIFEST", '');
    Project("TMAKE_TEMPLATE=");
#$}
