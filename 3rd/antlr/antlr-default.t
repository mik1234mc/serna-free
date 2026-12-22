#${
    IncludeTemplate("3rd/pkg-utils.t");
    IncludeTemplate("pkg-info");
    my $third_dir = expand_path(Project("THIRD_DIR"));
    my $java = get_package_info("java", "JAVA");
    my $antlr_classpath = "$third_dir/antlr";

    #! With syspkg, use the distribution's ANTLR 2.7.x if it is installed
    #! (Debian: packages "antlr" and "libantlr-dev").
    my %syspkg;
    if ($is_unix && (Config("syspkg") || Config("syspkgonly"))) {
        my $jar;
        foreach ('/usr/share/java/antlr.jar', '/usr/share/java/antlr2.jar') {
            if (-f $_) { $jar = $_; last; }
        }
        my $incdir = find_header('antlr/AST.hpp');
        my ($libdir, $libname);
        foreach my $cand ('antlr-pic', 'antlr') {
            foreach my $ext ('a', 'so') {
                my ($found, $fpath) = find_file_in_path("lib$cand.$ext",
                                                        system_lib_dirs());
                if ($found) { ($libdir, $libname) = ($fpath, $cand); last; }
            }
            last if $libname;
        }
        if ($jar && $incdir && $libname) {
            $antlr_classpath = $jar;
            $syspkg{'LIBS'} = $libname;
            $syspkg{'INCLUDES'} = $incdir unless $incdir eq '/usr/include';
            my %default_libdirs = map { $_ => 1 } system_lib_dirs();
            $syspkg{'LFLAGS'} = "-L$libdir" unless $default_libdirs{$libdir};
        }
        elsif (Config("syspkgonly")) {
            tmake_error("Can't find antlr package");
        }
    }
    my $antlr = "$java -classpath $antlr_classpath antlr.Tool";
    my $antlr_script = "$third_dir/bin/antlr";
    $antlr_script .= '.bat' unless $is_unix;
    write_script($antlr_script, $antlr);

    my %pkg = ( NAME => 'antlr' );
    $pkg{'ANTLR'} = normpath($antlr_script);
    $pkg{'ANTLR_CLASSPATH'} = $antlr_classpath;
    if (%syspkg) {
        grep { $pkg{$_} = $syspkg{$_} } (keys %syspkg);
        write_package("$third_dir/lib/antlr.pkg", \%pkg);
        Project("TMAKE_TEMPLATE=");
        return;
    }
    if ($is_unix) {
        $pkg{'INCLUDES'} = '$(THIRD_DIR)/antlr/include';
        $pkg{'LIBS'} 	 = 'antlr';
        $pkg{'LFLAGS'}   = '-L$(THIRD_DIR)/lib';
    }
    else {
        my $d = 'd' if Config("debug");
        $pkg{'INCLUDES'} = '$(THIRD_DIR)/antlr/include';
        $pkg{'LIBS'} 	 = "\$(THIRD_DIR)\\lib\\antlr$d.lib";
    }
    write_package("$third_dir/lib/antlr.pkg", \%pkg);

    return unless Config("darwin");
    my $sdkroot = "/Developer/SDKs/MacOSX10.4u.sdk";
    my $debug_cflags = Config("debug") ? "-O0 -g" : "-O2";
    my $arch_cflags = (Config("universal")) ? "-arch ppc -arch i386" : "";
    my $debug_lflags = Config("debug") ? "-g" : "";

    my %opts = (
        cflags => "$debug_cflags $arch_cflags -isysroot $sdkroot",
        cxxflags => "$debug_cflags $arch_cflags -isysroot $sdkroot",
        ldflags => "$debug_lflags $arch_cflags -Wl,-syslibroot,$sdkroot -Wl,-search_paths_first"
    );

    my @env;

    foreach (keys %opts) {
        push @env, uc($_).'="'.$opts{$_}.'"';
    }

    Project("PACKAGE_CFG_ENV += ".join(' ', @env));
    if (Config("ppc")) {
        Project("PACKAGE_CFG_OPTIONS += ppc-freebsd");
    }
    else {
        Project("PACKAGE_CFG_OPTIONS += i386-freebsd");
    }
#$}
