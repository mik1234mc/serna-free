#!/usr/bin/env python3
#
# Generates the C++ code of the SernaApiCore Python bindings with SIP 6
# (sip-build). It produces the same files as "sip -j1" of SIP 4 does:
#
#   sip<Module>part0.cpp, sipAPI<Module>.h (and sip.h)
#
# in the current directory; they are compiled by the normal build.
#
# Usage: sip6gen.py --sip-build SIP_BUILD --srcdir DIR --pyqt-dir DIR
#                   --sip-module NAME --abi-version X.Y MODULE
#
import argparse
import glob
import os
import shutil
import subprocess
import sys


def toml_str(s):
    return '"%s"' % s.replace('\\', '\\\\').replace('"', '\\"')


def toml_list(items):
    return '[' + ', '.join(toml_str(i) for i in items) + ']'


def sip_version(sip_build):
    out = subprocess.run([sip_build, '-V'], stdout=subprocess.PIPE,
                         universal_newlines=True, check=True).stdout
    return tuple(int(p) for p in out.strip().split('.')[:2])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--sip-build', default='sip-build')
    ap.add_argument('--srcdir', required=True)
    ap.add_argument('--pyqt-dir', required=True)
    ap.add_argument('--sip-module', default='PyQt5.sip')
    ap.add_argument('--abi-version', default='')
    ap.add_argument('module')
    args = ap.parse_args()

    outdir = os.getcwd()
    workdir = os.path.join(outdir, 'sip6')
    builddir = os.path.join(workdir, 'build')
    if os.path.isdir(builddir):
        shutil.rmtree(builddir)
    os.makedirs(workdir, exist_ok=True)

    # an empty file %Included by the main .sip file (SIP 4 build: '//')
    with open(os.path.join(workdir, 'clear_ft.sip'), 'w') as f:
        f.write('//\n')

    srcdir = os.path.abspath(args.srcdir)
    version = sip_version(args.sip_build)
    lines = ['[build-system]',
             'requires = ["sip >=6"]',
             'build-backend = "sipbuild.api"',
             '']
    # the PEP 621 [project] table is used by SIP >= 6.8, older versions
    # want [tool.sip.metadata]
    if version >= (6, 8):
        lines += ['[project]']
    else:
        lines += ['[tool.sip.metadata]']
    lines += ['name = %s' % toml_str(args.module),
              'version = "4.4"',
              '',
              '[tool.sip.project]',
              'sip-module = %s' % toml_str(args.sip_module),
              'sip-files-dir = %s' % toml_str(srcdir),
              'sip-include-dirs = %s' % toml_list(
                  [workdir, srcdir, os.path.abspath(args.pyqt_dir)])]
    if args.abi_version:
        lines += ['abi-version = %s' % toml_str(args.abi_version)]
    lines += ['',
              '[tool.sip.bindings.%s]' % args.module,
              'sip-file = %s' % toml_str(args.module + '.sip'),
              'concatenate = 1',
              '']
    with open(os.path.join(workdir, 'pyproject.toml'), 'w') as f:
        f.write('\n'.join(lines))

    cmd = [args.sip_build, '--no-compile', '--build-dir', builddir]
    print(' '.join(cmd), flush=True)
    res = subprocess.run(cmd, cwd=workdir, stdout=subprocess.PIPE,
                         stderr=subprocess.STDOUT, universal_newlines=True)
    for line in res.stdout.splitlines():
        # PyQt5's own .sip files trigger lots of deprecation warnings
        if 'is deprecated and will be removed' not in line:
            print(line)
    if res.returncode:
        sys.exit(res.returncode)

    gendir = os.path.join(builddir, args.module)
    generated = glob.glob(os.path.join(gendir, '*.cpp')) + \
        glob.glob(os.path.join(gendir, '*.h')) + \
        glob.glob(os.path.join(builddir, 'sip.h'))
    names = [os.path.basename(g) for g in generated]
    part0 = 'sip%spart0.cpp' % args.module
    if part0 not in names:
        sys.exit('sip6gen.py: %s was not generated (got: %s)'
                 % (part0, ', '.join(names)))
    for g in generated:
        shutil.copy(g, outdir)


if __name__ == '__main__':
    main()
