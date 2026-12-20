#!/usr/bin/env bash
# Compile firmware (compiler cache / LTO / mold / pigz from config & environment)
set -euo pipefail

REPO_DIR="${REPO_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"
SRC="${SRC:-$REPO_DIR/openwrt}"
cd "$SRC"

export CCACHE_DIR="${CCACHE_DIR:-/home/runner/.ccache-openwrt}"
export CCACHE_MAXSIZE="${CCACHE_MAXSIZE:-3G}"
if command -v ccache >/dev/null 2>&1; then
  ccache -M "$CCACHE_MAXSIZE" >/dev/null 2>&1 || true
  ccache -z >/dev/null 2>&1 || true
fi

NPROC="$(nproc)"
echo "==> Building with -j$NPROC (ccache dir: $CCACHE_DIR)"

# Speed up gzip usage during image/package packaging: use pigz as host gzip.
# (Run tools compile first so the symlink is not overwritten by the host gzip build.)
if ! make -j"$NPROC" tools/compile > "$REPO_DIR/build-tools.log" 2>&1; then
  echo "ERROR: tools/compile failed"
  tail -n 120 "$REPO_DIR/build-tools.log"
  exit 1
fi
if command -v pigz >/dev/null 2>&1; then
  ln -sf "$(command -v pigz)" staging_dir/host/bin/gzip
  echo "==> host gzip -> pigz: $(command -v pigz)"
fi

set +e
make -j"$NPROC" world > "$REPO_DIR/build.log" 2>&1
rc=$?
set -e
tail -n 25 "$REPO_DIR/build.log"
if [ $rc -ne 0 ]; then
  echo "ERROR: make world failed (rc=$rc); last 180 lines:"
  tail -n 180 "$REPO_DIR/build.log"
  exit $rc
fi
if command -v ccache >/dev/null 2>&1; then
  ccache -s || true
fi
echo "==> Build success"
ls -la bin/targets/qualcommax/ipq60xx/
