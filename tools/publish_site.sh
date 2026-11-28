#!/bin/sh
# SPDX-License-Identifier: MPL-2.0
# The CADENCE-1 site on GitHub Pages (https://reytian.github.io/fm1-cadence1/): the front page
# (app/site/landing.md, {{VERSION}} filled in) and the browser emulator (./build.sh --web).
#   tools/publish_site.sh VERSION           build it into app/build/site
#   tools/publish_site.sh VERSION --push    and push it to the gh-pages branch, replacing what is there
# Unlike fm1-base's tools/publish_site.sh, this site has no web installer and no manual.
set -eu
cd "$(dirname "$0")/.."
V="${1:?usage: tools/publish_site.sh VERSION [--push]}"
PY="${PYTHON:-python3}"
if [ -z "${PYTHON:-}" ] && [ -x "$HOME/fm1/venv/bin/python" ]; then
    PY="$HOME/fm1/venv/bin/python"
fi
REPO=https://github.com/Reytian/fm1-cadence1
OUT=app/build/site

./build.sh --web --release "$V"
rm -rf "$OUT"
mkdir -p "$OUT/emu"
cp app/build/emu/app.wasm app/build/emu/index.html app/build/emu/worklet.js "$OUT/emu/"
cp -R app/web/words "$OUT/words"
: > "$OUT/.nojekyll"
sed "s/{{VERSION}}/$V/g" app/site/landing.md > app/build/landing.md
TAGLINE="$(sed -n 's/^tagline *= *"\([^"]*\)".*/\1/p' app/fm1.toml)"
"$PY" base/tools/manual_html.py app/build/landing.md "$OUT/index.html" \
    --name CADENCE-1 --repo "$REPO" --tagline "$TAGLINE" --home
# fm1-base's header links install/ and manual/, which this site does not have; the page starts in Chinese
"$PY" - "$OUT/index.html" <<'EOF'
import sys
from pathlib import Path
p = Path(sys.argv[1])
t = p.read_text(encoding="utf-8")
for s in ('<a href="install/">Install</a>', '<a href="manual/">Manual</a>', '<html lang="en">'):
    if t.count(s) != 1:
        raise SystemExit(f"publish_site.sh: expected {s} once in the front page")
t = t.replace('<a href="install/">Install</a>', "").replace('<a href="manual/">Manual</a>', "")
p.write_text(t.replace('<html lang="en">', '<html lang="zh-CN">'), encoding="utf-8")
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
