#!
#! Template for python as a Syntext 3rd component: use the system Python 3
#! (Debian: python3, python3-dev) for both the build tools and the embedded
#! interpreter.
#!
#!##############################################################################
#${
    IncludeTemplate("3rd/pkg-utils.t");

    my $third_dir = expand_path(Project("THIRD_DIR"));
    my $script = normpath("$third_dir/bin/python");

    my @pathlist = split(':', $ENV{'PATH'});
    my ($pyexe) = find_file_in_path('python3', @pathlist);
    tmake_error("Can't find python3") unless $pyexe;

    my $version_info = `$pyexe -c "import sys; print('%d %d %d' % sys.version_info[:3])"`;
    my @ver = ($version_info =~ m/^(\d+) (\d+) (\d+)/);
    tmake_error("Can't determine the version of $pyexe") unless @ver;
    my $versfx = "$ver[0].$ver[1]";

    #! Python >= 3.8 needs the -embed package to link the interpreter in
    my $pkg;
    foreach my $pcname ("python-$versfx-embed", "python3-embed",
                        "python-$versfx", "python3") {
        $pkg = find_package($pcname);
        last if $pkg;
    }
    tmake_error("Can't find the python $versfx development package") unless $pkg;

    write_script($script, "exec $pyexe \"\$\@\"");
    my %package = %{$pkg};
    $package{'NAME'} = 'python';
    $package{'PYTHON'} = $script;
    $package{'VERSFX'} = $versfx;
    $package{'VERSION'} = join('.', @ver);
    write_file("$third_dir/python/MANIFEST", '');
    Project("TMAKE_TEMPLATE=");
    write_package("$third_dir/lib/python.pkg", \%package);
#$}
