#${
    if ((Config("qtgui") || (Config("darwin") && Config("qtexternal"))) && (Config("app") || Config("dll"))) {
        Project('SYS_LIBS = $$QT_SYSLIBS $$SYS_LIBS');
    }
    IncludeTemplate("pkg-info");
    if (0 != $is_unix) {
        IncludeTemplate("unix");
    }
    else {
        IncludeTemplate("win32");
    }
#$}
