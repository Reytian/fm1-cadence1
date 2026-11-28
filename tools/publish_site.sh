#!/bin/sh
# SPDX-License-Identifier: MPL-2.0
# The CADENCE-1 site on GitHub Pages (https://reytian.github.io/fm1-cadence1/), made by fm1-base's
# tools/make_site.py: the front page (app/site/landing.md, {{VERSION}} filled in), the web installer (install/),
# the browser emulator (emu/) and the package the installer writes (firmware/).
#   tools/publish_site.sh VERSION           build it into app/build/site
#   tools/publish_site.sh VERSION --push    and push it to the gh-pages branch, replacing what is there
# The package is the released one, dist/cadence-1-VERSION.fwsc (the Release's asset); PKG=... names another.
# Unlike fm1-base's tools/publish_site.sh, this does not rebuild the firmware, and the site has no manual.
set -eu
cd "$(dirname "$0")/.."
V="${1:?usage: tools/publish_site.sh VERSION [--push]}"
PKG="${PKG:-dist/cadence-1-$V.fwsc}"
[ -f "$PKG" ] || { echo "publish_site.sh: no package $PKG"; exit 1; }
PY="${PYTHON:-python3}"
if [ -z "${PYTHON:-}" ] && [ -x "$HOME/fm1/venv/bin/python" ]; then
    PY="$HOME/fm1/venv/bin/python"
fi
REPO=https://github.com/Reytian/fm1-cadence1
OUT=app/build/site

./build.sh --web --release "$V"
"$PY" base/tools/make_site.py app "$PKG" "$V" "$OUT"
# the licences of the package's other parts (the piano recordings, the notation symbols, the font) beside it
for f in dist/licenses/*; do
    [ -e "$OUT/firmware/$(basename "$f")" ] || cp "$f" "$OUT/firmware/"
done
# fm1-base's header links manual/, which this site does not have; the front page starts in Chinese
"$PY" - "$OUT/index.html" <<'EOF'
import sys
from pathlib import Path
p = Path(sys.argv[1])
t = p.read_text(encoding="utf-8")
for s in ('<a href="manual/">Manual</a>', '<html lang="en">'):
    if t.count(s) != 1:
        raise SystemExit(f"publish_site.sh: expected {s} once in the front page")
t = t.replace('<a href="manual/">Manual</a>', "").replace('<html lang="en">', '<html lang="zh-CN">')
p.write_text(t, encoding="utf-8")
EOF
echo "site     $OUT"

if [ "${2:-}" = "--push" ]; then
    SHA="$(git rev-parse --short HEAD)"
    cd "$OUT"
    rm -rf .git
    git init -q -b gh-pages
    git add -A
    git commit -q -m "Site for CADENCE-1 $V (from $SHA)"
    git push -q -f "$REPO.git" gh-pages
    rm -rf .git
    echo "pushed the site for CADENCE-1 $V to gh-pages"
fi
