#!/usr/bin/env bash
# Publish firmware to the single rolling "latest" GitHub release (assets overwritten each run).
set -euo pipefail

REPO_DIR="${REPO_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"
SRC="${SRC:-$REPO_DIR/openwrt}"
ART="$SRC/bin/targets/qualcommax/ipq60xx"
OUT="$REPO_DIR/release"
TAG="${RELEASE_TAG:-latest}"

rm -rf "$OUT"
mkdir -p "$OUT"

SYS=$(ls "$ART"/libwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-sysupgrade.bin)
FAC=$(ls "$ART"/libwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-factory.bin)
MAN=$(ls "$ART"/libwrt-qualcommax-ipq60xx-link_nn6000-v2.manifest)
cp "$SYS" "$FAC" "$MAN" "$OUT/"
(
  cd "$OUT"
  sha256sum ./*.bin ./*.manifest > sha256sums.txt
)

UPSTREAM_COMMIT="$(cd "$SRC" && git log -1 --format='%H')"
UPSTREAM_SUBJECT="$(cd "$SRC" && git log -1 --format='%s')"
UPSTREAM_BRANCH="${UPSTREAM_BRANCH:-25.12-nss}"
BUILT_AT="$(date -u +'%Y-%m-%d %H:%M:%S UTC')"
REPO_SHA="${GITHUB_SHA:-unknown}"

NOTES=$(cat <<EOF
LibWrt firmware for **Link NN6000 v2** (qualcommax / ipq60xx), rolling \`latest\` build.

- Upstream: [LiBwrt/LibWrt](${UPSTREAM_URL:-https://github.com/LiBwrt/LibWrt}) branch \`${UPSTREAM_BRANCH}\`
- Upstream commit: \`${UPSTREAM_COMMIT}\` — ${UPSTREAM_SUBJECT}
- Build workflow commit: \`${REPO_SHA}\`
- Built at: ${BUILT_AT}

Included / customized:
- Default LAN IP \`192.168.2.1\`, Wi-Fi modules removed, NSS offload preserved
- Vantage theme + apps, Nikki (pre-seeded geodata/UI), SmartDNS, EasyTier, UPnP, Arpbind, WoL, and monitoring tools
- mosdns + luci-app-mosdns (sbwml), AdGuardHome + luci-app-adguardhome (MinimaxFlora)
- USB 3.0 storage (xhci/UAS, exFAT/NTFS3/ext4/FAT32/f2fs/btrfs, automount) + DiskMan, Samba 4, hd-idle
- Optimizations: LTO, mold, ccache (DEVEL); kernel debug info reduced

Assets:
- \`*-squashfs-sysupgrade.bin\` — keep-settings upgrade: \`sysupgrade <file>\` (default keeps config; do **not** add \`-n\`)
- \`*-squashfs-factory.bin\` — factory / recovery image
- \`*.manifest\`, \`sha256sums.txt\`

Only one release (\`${TAG}\`) is kept; assets are replaced on every successful build.
EOF
)

export GH_TOKEN="${GH_TOKEN:?GH_TOKEN is required}"
export GITHUB_REPOSITORY="${GITHUB_REPOSITORY:?GITHUB_REPOSITORY is required}"

echo "==> Removing previous release tag '$TAG' (if any)"
if gh release view "$TAG" >/dev/null 2>&1; then
  gh release delete "$TAG" --yes --cleanup-tag || {
    gh release delete "$TAG" --yes || true
    gh api -X DELETE "repos/${GITHUB_REPOSITORY}/git/refs/tags/${TAG}" || true
  }
fi
if gh api "repos/${GITHUB_REPOSITORY}/git/refs/tags/${TAG}" >/dev/null 2>&1; then
  gh api -X DELETE "repos/${GITHUB_REPOSITORY}/git/refs/tags/${TAG}" || true
fi

echo "==> Creating release '$TAG'"
gh release create "$TAG" "$OUT"/*.bin "$OUT"/*.manifest "$OUT/sha256sums.txt" \
  --target "$( [ -n "${GITHUB_SHA:-}" ] && echo "$GITHUB_SHA" || echo main )" \
  --title "LibWrt NN6000 v2 — latest" \
  --notes "$NOTES" \
  --latest

echo "==> Published:"
gh release view "$TAG" --json url,assets --jq '.url, (.assets[] | "\(.name)  \(.size)")'
