#!
#! Template for qscintilla as a Syntext 3rd component
#!
#!
#!##############################################################################
#${
    IncludeTemplate("3rd/pkg-utils");
    my $third_dir = Project("THIRD_DIR");

    my %package = ( NAME => 'docbook' );
    if (Config("syspkg") || Config("syspkgonly")) {
    	my $docbook_dir = "/usr/share/xml/docbook/stylesheet/docbook-xsl";
    	unless (-e $docbook_dir) {
		tmake_error("Could not find docbook stylesheet directory \"$docbook_dir\"\n");
	}
	write_script("$third_dir/bin/docbook2html", <<__EOF__);
DOCBOOK_DIR="$docbook_dir"; export DOCBOOK_DIR
XSLTPROC="$third_dir/bin/xsltproc"; export XSLTPROC
exec $third_dir/docbook/docbook2html.sh "\$@"
__EOF__
#! the DocBook publishing settings (plugins/docbook/*.sdt) use
#! $SERNA_STYLESHEETS/docbook-xsl-1.68.1: link it to the system copy
	write_file("$third_dir/docbook/MANIFEST", <<__EOF__);
data:\${inst_prefix}/\${serna}/xml/stylesheets:$docbook_dir
    docbook-xsl-1.68.1 -> $docbook_dir
__EOF__
        Project("TMAKE_TEMPLATE=");
        return;
    }

    write_file("$third_dir/docbook/MANIFEST", "include:MANIFEST.docbook");
#$}
