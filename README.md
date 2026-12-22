# Serna Free

Serna Free is a WYSIWYG XML editor with XSLT-based rendering, DITA and
DocBook support, a content map, spell checking and a Python plugin API.

This tree is ported to **Qt 5, Python 3 and PyQt5** and builds on
**Debian 11 (bullseye)** using only packages from the Debian repositories;
nothing is downloaded during the build.

## Quick start (Debian 11)

```sh
git clone https://github.com/mik1234mc/serna-free.git
cd serna-free
./build-debian11.sh
/opt/bin/serna
```

`build-debian11.sh` installs the build dependencies with `apt` (native
architecture only, no i386 packages, no recommended extras), checks them,
builds Serna and installs it to `/opt/serna-free-4.4`. It uses `sudo` for
the apt and install steps only. A full build takes 10–20 minutes.

Options:

| Option          | Meaning                                                    |
|-----------------|------------------------------------------------------------|
| `--prefix DIR`  | install to `DIR/serna-free-4.4` (default `/opt`)           |
| `--reinstall`   | replace an existing installation                           |
| `--no-install`  | only build the package                                     |
| `--no-deps`     | do not run apt                                             |
| `--clean`       | `git clean -xdf` before building (removes old build results and **all untracked files**) |
| `--help`        | show all options                                           |

The start script `PREFIX/bin/serna` is created by the installer; if
`/usr/local/bin/serna` does not exist yet, a link to it is created too.

## Manual build

1. Install the dependencies:

   ```sh
   sudo apt-get install --no-install-recommends \
       build-essential pkg-config perl file \
       python3 python3-dev \
       qtbase5-dev qtbase5-dev-tools qttools5-dev qttools5-dev-tools \
       libqt5svg5-dev libqt5sql5-sqlite qt5-assistant \
       libqscintilla2-qt5-dev \
       sip-dev python3-sip-dev pyqt5-dev python3-pyqt5 \
       libxml2-dev libxslt1-dev xsltproc zlib1g-dev \
       libaspell-dev libhunspell-1.7-0 \
       antlr libantlr-dev default-jre-headless docbook-xsl doxygen
   ```

2. Build with the system tools only (a `python3`, `sip` or Qt from conda,
   pyenv, pip or `/usr/local` must not be picked up):

   ```sh
   export PATH=/usr/bin:/bin:/usr/sbin:/sbin
   unset PYTHONPATH PYTHONHOME LD_LIBRARY_PATH PKG_CONFIG_PATH QTDIR
   ./build.sh
   ```

   This runs `cd 3rd && ./configure && make install`, then
   `cd build && ./configure && make && make -C serna/app pkg`. Do not use
   `make -j` in `build/`.

   The result is `build/serna/serna-free-4.4.0-YYYYMMDD-linux.tgz`.
   An RPM is built only on request: `./build.sh rpm`.

3. Install:

   ```sh
   tar xzf build/serna/serna-free-*-linux.tgz -C /tmp
   cd /tmp/serna-free-4.4 && sudo ./install.sh     # asks for the prefix
   ```

To run Serna from the build tree without installing it, use
`build/serna/bin/serna.sh`.

## Running Serna without Python errors

Serna embeds the system Python 3 and loads its Python plugins
(publishing, DITA helpers, ...) through PyQt5. PyQt5 **must be the one
from Debian** (`python3-pyqt5`), because it has to use the same Qt
libraries as Serna.

A typical error is

```
ImportError: /home/USER/.local/lib/python3.9/site-packages/PyQt5/QtCore.abi3.so:
undefined symbol: _ZdaPvm, version Qt_5
```

It means that a PyQt5 installed with `pip` (which bundles its own copy of
Qt) is found before Debian's. Serna ignores `~/.local` and prefers
`/usr/lib/python3/dist-packages`, but with an older build, or if a pip
PyQt5 is installed elsewhere, do one of the following:

- start Serna with the user site directory disabled:

  ```sh
  PYTHONNOUSERSITE=1 /opt/bin/serna
  ```

- or remove the pip copy: `pip3 uninstall PyQt5 PyQt5-Qt5 PyQt5-sip`
  (add `sudo` if it was installed to `/usr/local`),

and make sure the Debian packages are installed:

```sh
sudo apt-get install python3-pyqt5
python3 -c 'import PyQt5.QtCore as q; print(q.PYQT_VERSION_STR, q.__file__)'
# expected: 5.15.2 /usr/lib/python3/dist-packages/PyQt5/QtCore...
```

Also do not run Serna from a shell with an activated virtualenv or conda
environment, or with `PYTHONPATH`/`PYTHONHOME` pointing to another Python.

If a plugin still fails, Serna offers to disable it; disabled plugins
can be enabled again on the *Plugins* tab of the Preferences dialog.

### Other messages

- `inotify_add_watch(...) failed: (No space left on device)` comes from
  ibus, not from Serna: the per-user inotify watch limit is exhausted.
  Raise it with

  ```sh
  echo fs.inotify.max_user_watches=524288 | sudo tee /etc/sysctl.d/90-inotify.conf
  sudo sysctl --system
  ```

- Spell checking needs a dictionary, e.g. `sudo apt-get install hunspell-en-us`.
- Publishing through the DITA Open Toolkit (ant) needs a separately
  installed DITA-OT 1.4; set its location in the Preferences dialog.

## Uninstall

```sh
sudo rm -rf /opt/serna-free-4.4 /opt/bin/serna /opt/bin/serna-free-4.4 \
            /usr/local/bin/serna
rm -rf ~/.serna-free-4.4        # user settings
```

## More

See [INSTALL](INSTALL) for details on the build system and other
platforms, and `serna/dist/doc-dita` for the documentation sources.
