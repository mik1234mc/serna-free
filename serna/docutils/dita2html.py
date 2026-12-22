#!/usr/bin/env python3
#
# Builds the HTML version of the Serna help from its DITA map with xsltproc
# and the DITA Open Toolkit 1.2 XSLT shipped with the DITA plugin. This
# replaces running the (Java based) DITA Open Toolkit, which is not available
# in the distributions.
#
# Usage: dita2html.py MAP OUTPUT_DIR TEMP_DIR [SOURCE_DIR]
#
# Environment:
#   XSLTPROC          xsltproc command (default: xsltproc)
#   DITA_HTML_XSL     stylesheet for the topics (default: xsl/dita/dita2html.xsl)
#   XML_CATALOG_FILES additional XML catalogs
#
# For every DITA topic referenced from the map (and the maps it refers to)
# OUTPUT_DIR/<dir>/<name>.html is generated, the images used by the topics
# are copied, and OUTPUT_DIR/<map name>.html is generated as the table of
# contents.

import os
import re
import shutil
import subprocess
import sys
import xml.etree.ElementTree as ET
from xml.sax.saxutils import quoteattr

HERE = os.path.dirname(os.path.abspath(__file__))
DITA_OT_DIR = os.path.normpath(os.path.join(
    HERE, '..', 'dist', 'plugins', 'dita', 'DITA-OT1.2-src'))
TOPIC_EXTS = ('.dita', '.xml')


def fail(msg):
    sys.stderr.write('dita2html: %s\n' % msg)
    sys.exit(1)


def parse(path):
    try:
        return ET.parse(path).getroot()
    except ET.ParseError as e:
        fail('%s: %s' % (path, e))


def is_topic_ref(tref):
    href = tref.get('href')
    if not href or tref.get('scope') == 'external':
        return False
    fmt = tref.get('format', 'dita')
    if fmt != 'dita':
        return False
    return os.path.splitext(href.split('#')[0])[1] in TOPIC_EXTS


def merge_map(path, prefix=''):
    """Returns the topicref elements of the map in PATH, with nested maps
    (format="ditamap") resolved and hrefs made relative to the top map."""
    root = parse(path)
    result = []
    for child in list(root):
        if child.tag == 'topicref':
            result.append(merge_topicref(child, os.path.dirname(path), prefix))
    return root, result


def merge_topicref(tref, mapdir, prefix):
    href = tref.get('href')
    children = [merge_topicref(c, mapdir, prefix)
                for c in list(tref) if c.tag == 'topicref']
    for c in list(tref):
        if c.tag == 'topicref':
            tref.remove(c)
    if href and tref.get('format') == 'ditamap':
        sub = os.path.join(mapdir, href)
        subprefix = prefix + os.path.dirname(href)
        if subprefix:
            subprefix += '/'
        subroot, subrefs = merge_map(sub, subprefix)
        tref.attrib.pop('href')
        tref.attrib.pop('format')
        if not tref.get('navtitle') and subroot.get('title'):
            tref.set('navtitle', subroot.get('title'))
        children = subrefs + children
    elif href and '://' not in href:
        tref.set('href', prefix + href)
    for c in children:
        tref.append(c)
    return tref


def iter_topicrefs(trefs):
    for t in trefs:
        yield t
        for c in iter_topicrefs([c for c in t if c.tag == 'topicref']):
            yield c


TITLE_CACHE = {}


def topic_titles(path):
    """Returns {topic id: title} for the topics in the file at PATH (the
    first topic is also stored under the key None)."""
    if path in TITLE_CACHE:
        return TITLE_CACHE[path]
    titles = {}
    root = parse(path)
    for elem in root.iter():
        if elem.get('id') is None and elem is not root:
            continue
        title = elem.find('title')
        if title is None:
            continue
        text = ' '.join(''.join(title.itertext()).split())
        titles.setdefault(None, text)
        titles[elem.get('id')] = text
    TITLE_CACHE[path] = titles
    return titles


def html_name(href):
    return os.path.splitext(href)[0] + '.html'


LINK_RE = re.compile(r'(\b(?:href|src)=")([^"#:]+?)(\.dita|\.xml)(#[^"]*)?"')


def run_xsltproc(xsltproc, xsl, src, out, params):
    cmd = [xsltproc, '--nonet', '-o', out]
    for k, v in params.items():
        cmd += ['--stringparam', k, v]
    cmd += [xsl, src]
    proc = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                          universal_newlines=True)
    # Missing optional files and the like are only warnings for DITA-OT
    if proc.stdout.strip():
        sys.stderr.write(proc.stdout)
    if proc.returncode != 0 or not os.path.exists(out):
        fail('xsltproc failed for %s' % src)


def convert_topic(xsltproc, xsl, srcdir, outdir, href):
    src = os.path.join(srcdir, href)
    out = os.path.join(outdir, html_name(href))
    os.makedirs(os.path.dirname(out), exist_ok=True)
    depth = href.count('/')
    run_xsltproc(xsltproc, xsl, src, out, {
        'OUTEXT': '.html',
        'DITAEXT': os.path.splitext(href)[1],
        'CSSPATH': '../' * depth,
        'FILENAME': os.path.basename(href),
    })
    with open(out, encoding='utf-8') as f:
        html = f.read()
    # links to topics with either extension point to the generated HTML
    html = LINK_RE.sub(lambda m: m.group(1) + m.group(2) + '.html' +
                       (m.group(4) or '') + '"', html)
    with open(out, 'w', encoding='utf-8') as f:
        f.write(html)
    # copy the images the topic uses
    for img in re.findall(r'<img [^>]*src="([^"]+)"', html):
        if '://' in img or img.startswith('/'):
            continue
        isrc = os.path.normpath(os.path.join(os.path.dirname(src), img))
        idst = os.path.normpath(os.path.join(os.path.dirname(out), img))
        if os.path.exists(isrc) and not os.path.exists(idst):
            os.makedirs(os.path.dirname(idst), exist_ok=True)
            shutil.copy2(isrc, idst)


def referenced_topics(srcdir, href):
    """Returns the local topic files referenced from the topic HREF, as
    paths relative to SRCDIR."""
    result = []
    topicdir = os.path.dirname(href)
    try:
        root = ET.parse(os.path.join(srcdir, href)).getroot()
    except (ET.ParseError, OSError):
        return result
    for elem in root.iter():
        if elem.tag not in ('xref', 'link'):
            continue
        ref = elem.get('href')
        if not ref or elem.get('scope') in ('external', 'peer') or \
                elem.get('format') not in (None, 'dita'):
            continue
        if re.match(r'^[a-zA-Z][a-zA-Z0-9+.-]*:', ref):
            continue
        path = ref.split('#')[0]
        if not path or not re.search(r'\.(xml|dita)$', path):
            continue
        path = os.path.normpath(os.path.join(topicdir, path))
        if os.path.isfile(os.path.join(srcdir, path)):
            result.append(path.replace(os.sep, '/'))
    return result


def write_toc(xsltproc, mapfile, root, trefs, srcdir, outdir, tempdir):
    # fill in the navigation titles from the topics, as the DITA-OT
    # preprocessing does
    for t in iter_topicrefs(trefs):
        if t.get('navtitle') or not is_topic_ref(t):
            continue
        href = t.get('href')
        path, _, frag = href.partition('#')
        titles = topic_titles(os.path.join(srcdir, path))
        title = titles.get(frag or None) or titles.get(None)
        if title:
            t.set('navtitle', title)
    merged = os.path.join(tempdir, 'merged.ditamap')
    attrs = ''.join(' %s=%s' % (k, quoteattr(v)) for k, v in root.items())
    with open(merged, 'w', encoding='utf-8') as f:
        f.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        f.write('<!DOCTYPE map PUBLIC "-//OASIS//DTD DITA Map//EN" "map.dtd">\n')
        f.write('<map%s>\n' % attrs)
        for t in trefs:
            f.write(ET.tostring(t, encoding='unicode'))
        f.write('</map>\n')
    toc = os.path.join(outdir, os.path.splitext(os.path.basename(mapfile))[0]
                       + '.html')
    run_xsltproc(xsltproc, os.path.join(DITA_OT_DIR, 'xsl', 'map2htmtoc.xsl'),
                 merged, toc, {'OUTEXT': '.html', 'contenttarget': '_self'})
    with open(toc, encoding='utf-8') as f:
        html = f.read()
    html = LINK_RE.sub(lambda m: m.group(1) + m.group(2) + '.html' +
                       (m.group(4) or '') + '"', html)
    with open(toc, 'w', encoding='utf-8') as f:
        f.write(html)


def main():
    if len(sys.argv) < 4:
        fail('usage: dita2html.py MAP OUTPUT_DIR TEMP_DIR [SOURCE_DIR]')
    mapfile = os.path.abspath(sys.argv[1])
    outdir = os.path.abspath(sys.argv[2])
    tempdir = os.path.abspath(sys.argv[3])
    srcdir = os.path.abspath(sys.argv[4] if len(sys.argv) > 4
                             else os.path.dirname(mapfile))
    xsltproc = os.environ.get('XSLTPROC') or 'xsltproc'
    xsl = os.environ.get('DITA_HTML_XSL') or os.path.join(
        HERE, 'xsl', 'dita', 'dita2html.xsl')
    catalogs = [os.path.join(HERE, 'dita-catalog.xml')]
    if os.environ.get('XML_CATALOG_FILES'):
        catalogs.append(os.environ['XML_CATALOG_FILES'])
    os.environ['XML_CATALOG_FILES'] = ' '.join(catalogs)
    for d in (outdir, tempdir):
        os.makedirs(d, exist_ok=True)

    root, trefs = merge_map(mapfile)
    hrefs = []
    for t in iter_topicrefs(trefs):
        if is_topic_ref(t):
            path = t.get('href').split('#')[0]
            if path not in hrefs:
                hrefs.append(path)
    # Like the DITA-OT, also convert the topics which are only reachable
    # through cross references (xref, link) from the topics in the map
    i = 0
    while i < len(hrefs):
        href = hrefs[i]
        i += 1
        convert_topic(xsltproc, xsl, srcdir, outdir, href)
        for ref in referenced_topics(srcdir, href):
            if ref not in hrefs:
                hrefs.append(ref)
    for css in ('commonltr.css', 'commonrtl.css', 'common.css'):
        shutil.copy2(os.path.join(DITA_OT_DIR, 'resource', css), outdir)
    write_toc(xsltproc, mapfile, root, trefs, srcdir, outdir, tempdir)
    print('dita2html: %d topics converted' % len(hrefs))


if __name__ == '__main__':
    main()
