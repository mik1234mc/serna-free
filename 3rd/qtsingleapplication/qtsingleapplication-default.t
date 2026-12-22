#!
#! Template for qtsingleapplication as a Syntext 3rd component (vendored sources)
#!
#${
    my $third_dir = expand_path(Project("THIRD_DIR"));
    write_file("$third_dir/qtsingleapplication/MANIFEST", 'include:MANIFEST.qtsingleapplication');
#$}
