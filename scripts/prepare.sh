#!/usr/bin/env bash
# Prepare mainline openwrt/openwrt master, feeds, external apps and config.
set -euo pipefail

REPO_DIR="${REPO_DIR:-$(cd "$(dirname "$0")/.." && pwd)}"
UPSTREAM_URL="${UPSTREAM_URL:-https://github.com/openwrt/openwrt.git}"
UPSTREAM_BRANCH="${UPSTREAM_BRANCH:-main}"
SRC="${SRC:-$REPO_DIR/openwrt}"

echo "==> REPO_DIR=$REPO_DIR"
echo "==> SRC=$SRC"
echo "==> Upstream: $UPSTREAM_URL ($UPSTREAM_BRANCH)"

if [ "${SKIP_CLONE:-0}" = "1" ] && [ -d "$SRC/.git" ]; then
  echo "==> SKIP_CLONE=1: reusing existing clone in $SRC"
  git -C "$SRC" fetch --depth 1 origin "$UPSTREAM_BRANCH" 2>/dev/null || true
  git -C "$SRC" reset --hard FETCH_HEAD 2>/dev/null || true
else
  rm -rf "$SRC"
  git clone --depth 1 -b "$UPSTREAM_BRANCH" "$UPSTREAM_URL" "$SRC"
fi
cd "$SRC"
git log -1 --format='%H %s' | tee "$REPO_DIR/upstream-commit.txt"

echo "==> Extra feeds"
[ -f feeds.conf ] || cp feeds.conf.default feeds.conf
cat >> feeds.conf <<'EOF'
src-git easytier https://github.com/EasyTier/luci-app-easytier.git;main
src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git;main
src-git maofan https://github.com/huladabang/luci-theme-maofan.git;main
EOF
python3 - <<'PY'
from pathlib import Path
p = Path('feeds.conf')
lines = p.read_text().splitlines()
seen = {}
out = []
for ln in lines:
    s = ln.strip()
    if not s or s.startswith('#'):
        continue
    parts = s.split()
    if len(parts) >= 2 and parts[0] == 'src-git':
        seen[parts[1]] = s
    else:
        out.append(s)
p.write_text('\n'.join(out + list(seen.values())) + '\n')
PY
cat feeds.conf

echo "==> feeds update/install"
./scripts/feeds update -a
./scripts/feeds install -a

echo "==> External application packages"
rm -rf /tmp/mosdns-repo /tmp/agh-repo /tmp/argon-repo /tmp/iluci
git clone --depth 1 https://github.com/sbwml/luci-app-mosdns.git /tmp/mosdns-repo
rm -rf package/mosdns package/luci-app-mosdns package/geo2txt package/feeds/packages/mosdns
cp -r /tmp/mosdns-repo/mosdns package/mosdns
cp -r /tmp/mosdns-repo/luci-app-mosdns package/luci-app-mosdns
cp -r /tmp/mosdns-repo/geo2txt package/geo2txt

git clone --depth 1 https://github.com/MinimaxFlora/luci-app-adguardhome.git /tmp/agh-repo
rm -rf package/luci-app-adguardhome package/feeds/luci/luci-app-adguardhome
mkdir -p package/luci-app-adguardhome
cp -r /tmp/agh-repo/Makefile /tmp/agh-repo/htdocs /tmp/agh-repo/po /tmp/agh-repo/root package/luci-app-adguardhome/

git clone --depth 1 -b master https://github.com/jerrykuku/luci-theme-argon.git /tmp/argon-repo
rm -rf package/luci-theme-argon
cp -r /tmp/argon-repo package/luci-theme-argon
rm -rf package/luci-theme-argon/.git

git clone --depth 1 --filter=blob:none --sparse https://github.com/immortalwrt/luci.git /tmp/iluci
git -C /tmp/iluci sparse-checkout set applications/luci-app-diskman applications/luci-app-arpbind
rm -rf package/luci-app-diskman package/luci-app-arpbind
cp -r /tmp/iluci/applications/luci-app-diskman package/luci-app-diskman
cp -r /tmp/iluci/applications/luci-app-arpbind package/luci-app-arpbind
# these Makefiles include ../../luci.mk (luci-feed layout); ship luci.mk at the
# tree root so they resolve when copied into package/
cp feeds/luci/luci.mk luci.mk
sed -i 's|include ../../luci.mk|include $(TOPDIR)/luci.mk|' \
  package/luci-app-diskman/Makefile package/luci-app-arpbind/Makefile

echo "==> Apply patches"
python3 "$REPO_DIR/scripts/patch-feeds.py" "$SRC"
python3 "$REPO_DIR/scripts/patch-openwrt.py" "$SRC"

echo "==> Fetch Nikki runtime assets (geodata + UI) into overlay"
bash "$REPO_DIR/scripts/fetch_nikki.sh"

echo "==> Install overlay files and build config"
rm -rf "$SRC/files"
cp -a "$REPO_DIR/files" "$SRC/files"
cp "$REPO_DIR/configs/nn6000v2.config" "$SRC/.config"

echo "==> make defconfig"
make defconfig

echo "==> Verify critical config symbols"
missing=0
for sym in \
  CONFIG_TARGET_qualcommax CONFIG_TARGET_qualcommax_ipq60xx \
  CONFIG_TARGET_qualcommax_ipq60xx_DEVICE_link_nn6000-v2 \
  CONFIG_DEVEL CONFIG_CCACHE CONFIG_USE_LTO CONFIG_USE_MOLD \
  CONFIG_PACKAGE_luci-theme-argon CONFIG_PACKAGE_luci-theme-maofan \
  CONFIG_PACKAGE_nikki CONFIG_PACKAGE_luci-app-nikki \
  CONFIG_PACKAGE_smartdns CONFIG_PACKAGE_luci-app-smartdns \
  CONFIG_PACKAGE_easytier CONFIG_PACKAGE_luci-app-easytier \
  CONFIG_PACKAGE_mosdns CONFIG_PACKAGE_luci-app-mosdns CONFIG_PACKAGE_geo2txt \
  CONFIG_PACKAGE_v2ray-geoip CONFIG_PACKAGE_v2ray-geosite \
  CONFIG_PACKAGE_adguardhome CONFIG_PACKAGE_luci-app-adguardhome \
  CONFIG_PACKAGE_luci-app-upnp CONFIG_PACKAGE_miniupnpd-nftables \
  CONFIG_PACKAGE_luci-app-arpbind CONFIG_PACKAGE_luci-app-wol \
  CONFIG_PACKAGE_luci-app-statistics CONFIG_PACKAGE_luci-app-vnstat2 \
  CONFIG_PACKAGE_luci-app-diskman CONFIG_PACKAGE_luci-app-samba4 CONFIG_PACKAGE_luci-app-hd-idle \
  CONFIG_PACKAGE_luci-i18n-base-zh-cn
do
  grep -qx "$sym=y" .config || { echo "ERROR: $sym is not enabled"; missing=1; }
done
[ "$missing" -eq 0 ] || { echo "Config verification failed"; exit 1; }

for sym in CONFIG_PACKAGE_luci-theme-vantage CONFIG_PACKAGE_luci-app-vantage \
  CONFIG_PACKAGE_sqm-scripts CONFIG_PACKAGE_luci-app-sqm \
  CONFIG_PACKAGE_qca-ppe-qos CONFIG_PACKAGE_luci-app-qca-ppe-qos \
  CONFIG_PACKAGE_luci-app-lanspeed CONFIG_PACKAGE_kmod-ath11k CONFIG_PACKAGE_wpad-openssl; do
  if grep -qx "$sym=y" .config; then echo "ERROR: $sym should be disabled"; missing=1; fi
done
[ "$missing" -eq 0 ] || { echo "Config verification failed (unwanted enabled)"; exit 1; }

echo "==> Preparation complete"
grep -E '^CONFIG_(TARGET_qualcommax_ipq60xx_DEVICE_link_nn6000-v2|USE_LTO|USE_MOLD|CCACHE|DEVEL)=' .config
