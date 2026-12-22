#!
#${

sub find_package {
    my ($pkgName) = @_;
    my $pkg;
    my $cflags = `pkg-config --cflags-only-other $pkgName 2>/dev/null`;

    unless ($?) {
        $pkg = {};
        my $libs = `pkg-config --libs-only-l $pkgName`;
        my $lflags = `pkg-config --libs-only-L $pkgName` . ' ' .
                     `pkg-config --libs-only-other $pkgName`;
        $lflags =~ s/\s+/ /g;
        $lflags =~ s/^ | $//g;
        my $includes = `pkg-config --cflags-only-I $pkgName`;
        grep { chomp $_ } ($cflags, $lflags, $libs, $includes );
        my @libs = grep { s/^-l// } (split /\s+/, $libs);
        my @includes = grep { s/^-I// } (split /\s+/, $includes);

        $pkg->{"NAME"} = $pkgName;
        $pkg->{"CFLAGS"} = $cflags;
        $pkg->{"LFLAGS"} = $lflags;
        $pkg->{"LIBS"} = join(' ', @libs);
        $pkg->{"INCLUDES"} = join(' ', @includes);
    }
    return $pkg;
}

sub dump_package {
    my ($pkg) = @_;
    my @info;
    foreach (keys %{$pkg}) {
        push @info, "$_\t\t= $pkg->{$_}";
    }
    return '' unless @info;
    return join("\n", @info)."\n";
}

sub write_package {
    my ($file, $pkg) = @_;
    my $pkgDump = dump_package($pkg);
    return unless $pkgDump;
    open(PKG, ">$file") or tmake_error("Can't open $file for writing");
    print PKG $pkgDump;
    close(PKG);
}

sub find_file_in_path {
    my ($file) = shift;
    my ($found, $fpath, $fdir);
    foreach (@_) {
        tmake_debug("try: $_/$file: ", -f "$_/$file", "\n");
        if (-f "$_/$file") {
            $fdir = "$_/$file";
            $fdir =~ s|[/\\][^/\\]*$||;
            $found = "$_/$file";
            $fpath = $_;
            last;
    	}
    }

    return map { s|[/\\]+|$dir_sep|g; $_ } ($found, $fpath, $fdir);
}

#! Library directories to search, including Debian/Ubuntu multiarch ones
#! (e.g. /usr/lib/x86_64-linux-gnu).
sub system_lib_dirs {
    my @dirs = ('/lib', '/usr/lib');
    my $multiarch = `gcc -print-multiarch 2>/dev/null`;
    chomp $multiarch;
    if ($multiarch) {
        unshift @dirs, "/lib/$multiarch", "/usr/lib/$multiarch";
    }
    push @dirs, '/lib64', '/usr/lib64';
    return @dirs;
}

sub find_library {
    my ($libname) = @_;
    my ($found, $fpath, $fdir) = find_file_in_path("lib$libname.so",
                                                   system_lib_dirs());
    return $fpath;
}

sub find_header {
    my ($header) = @_;
    my ($found, $fpath, $fdir) = find_file_in_path($header, '/usr/include');
    return $fpath;
}

sub find_package_by_config {
    my ($pkgName, $config) = @_;
    my $pkg;
    my @libs = split /\s+/, `$config --libs 2>/dev/null`;

    unless ($?) {
        $pkg = {};
        $pkg->{'NAME'} = $pkgName;
        my @cflags = split /\s+/, `$config --cflags`;
        my @lflags = grep { !/^-l/ && '-L/usr/lib' ne $_ } (@libs);
        @libs = grep { /^-l/ } (@libs);
        grep { s/^-l// } (@libs);
        my @includes = grep { /^-I/ } (@cflags);
        my @othercflags = grep { !/^-I/ } (@cflags);
        $pkg->{'LIBS'} = join(' ', @libs);
        $pkg->{'CFLAGS'} = join(' ', @othercflags) if @othercflags;
        $pkg->{'LFLAGS'} = join(' ', @lflags) if @lflags;
        $pkg->{'INCLUDES'} = join(' ', grep { s/^-I// } (@cflags));
    }
    return $pkg;
}

#! True if the system Qt is used (see 3rd/qt/qt-default.t), false if the
#! bundled Qt is built. Packages linking with Qt must follow the same choice.
sub system_qt_used {
    my ($third_dir) = @_;
    my $used = 0;
    if (open(QTPKG, "<$third_dir/lib/Qt.pkg")) {
        while (<QTPKG>) {
            $used = 1 if /^\s*SYSTEM\s*=\s*1\s*$/;
        }
        close(QTPKG);
    }
    return $used;
}

sub find_package_by_files {
    my ($header, $lib) = @_;
    my $pkg = {};
    my $incdir = find_header($header);
    return unless $incdir;
    my $libdir = find_library($lib);
    return unless $libdir;
    $incdir =~ s^/+^/^g;
    my %default_libdirs = map { $_ => 1 } system_lib_dirs();
    $pkg->{"LFLAGS"} = "-L$libdir" unless $default_libdirs{$libdir};
    $pkg->{"LIBS"} = $lib;
    my $includes = '';
    foreach ($incdir) {
        $includes .= " $_" unless $_ eq '/usr/include';
    }
    $pkg->{"INCLUDES"} = $includes if $includes;
    return $pkg;
}

#$}
