#${
    my @respath = ();
    my $plat_inc = join('-', map(Project("$_"), "CPU", "PLATFORM", "COMPILER"));
    $plat_inc = "universal-darwin" if (Config("darwin") and Config("universal"));
    #! No machine-dependent definitions for this CPU (e.g. x86_64, arm64):
    #! use the generic, portable ones for the platform.
    my $plat_base = expand_path(Project("PLAT_INCPATH_BASE"));
    unless (-d $plat_base . $dir_sep . $plat_inc) {
        my $generic_inc = join('-', "generic", map(Project("$_"), "PLATFORM",
                                                    "COMPILER"));
        $plat_inc = $generic_inc if -d $plat_base . $dir_sep . $generic_inc;
    }
    push @respath, Project("PLAT_INCPATH_BASE") . $dir_sep . $plat_inc;

    my $incpath = Project("INCLUDEPATH");
    my $sep = ($incpath =~ m/;/) ? ';' : '\s+';
    my %hpath = ();
    foreach $part (split(/$sep/, $incpath)) {
        $part =~ s/^\s*//;
        push @respath, $part unless($hpath{$part});
        $hpath{$part} = 1;
    }
    $incpath = join('; ', @respath);
    Project("INCLUDEPATH = $incpath");
    while($incpath =~ s^\$\((\w*)\)^$project{$1}^g) {}
    while($incpath =~ s^$dir_sep[\w]+$dir_sep\.\.^^g) {}
    Project("DEPENDPATH += $incpath");
#$}
