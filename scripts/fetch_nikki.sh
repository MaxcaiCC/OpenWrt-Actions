#!/usr/bin/env bash
# Download Nikki runtime assets (geodata + dashboard UI) into the files overlay.
# Called by prepare.sh before the overlay is copied into the source tree, so the
# binaries never need to live in this repository.
#
# Override with env:
#   GHPROXY   prefix prepended to GitHub URLs (default: none)
set -euo pipefail

REPO_DIR="${REPO_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"
DEST="$REPO_DIR/files/etc/nikki/run"
GHPROXY="${GHPROXY:-}"

GEOIP_URL="${GEOIP_URL:-${GHPROXY}https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geoip.metadb}"
GEOSITE_URL="${GEOSITE_URL:-${GHPROXY}https://github.com/MetaCubeX/meta-rules-dat/releases/download/latest/geosite.dat}"
UI_URL="${UI_URL:-${GHPROXY}https://github.com/Zephyruso/zashboard/archive/refs/heads/gh-pages.zip}"

mkdir -p "$DEST/ui"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fetch() { # url, output, min-bytes, label
  local url="$1" out="$2" min="$3" label="$4"
  echo "==> Downloading $label"
  curl -fSL --retry 3 --connect-timeout 30 -o "$out" "$url"
  local size
  size="$(stat -c%s "$out" 2>/dev/null || echo 0)"
  [ "$size" -ge "$min" ] || { echo "ERROR: $label too small ($size bytes), download failed"; exit 1; }
  echo "    $label: $size bytes"
}

fetch "$GEOIP_URL"   "$WORK/geoip.metadb" 1000000 "geoip.metadb"
mv "$WORK/geoip.metadb" "$DEST/geoip.metadb"

fetch "$GEOSITE_URL" "$WORK/geosite.dat"  1000000 "geosite.dat"
mv "$WORK/geosite.dat" "$DEST/geosite.dat"

echo "==> Downloading Zashboard UI"
curl -fSL --retry 3 --connect-timeout 30 -o "$WORK/ui.zip" "$UI_URL"
[ "$(stat -c%s "$WORK/ui.zip")" -ge 1000000 ] || { echo "ERROR: UI zip too small"; exit 1; }

rm -rf "$DEST/ui"
mkdir -p "$DEST/ui"
unzip -q "$WORK/ui.zip" -d "$WORK/ui-extract"
# the archive contains a single top-level dir (zashboard-gh-pages)
srcdir="$(find "$WORK/ui-extract" -mindepth 1 -maxdepth 1 -type d | head -1)"
[ -n "$srcdir" ] || { echo "ERROR: unexpected UI zip layout"; exit 1; }
cp -a "$srcdir/." "$DEST/ui/"
rm -f "$DEST/ui/.gitignore" "$DEST/ui/.nojekyll"

echo "==> Nikki assets ready:"
du -sh "$DEST"/*
