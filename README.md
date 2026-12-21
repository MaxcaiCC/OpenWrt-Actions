# OpenWrt-Actions

[![Build](https://github.com/MaxcaiCC/OpenWrt-Actions/actions/workflows/build.yml/badge.svg)](https://github.com/MaxcaiCC/OpenWrt-Actions/actions/workflows/build.yml)
[![Latest](https://img.shields.io/github/v/release/MaxcaiCC/OpenWrt-Actions?label=latest)](https://github.com/MaxcaiCC/OpenWrt-Actions/releases/tag/latest)

自动编译 **Link NN6000 v2**（IPQ6000，2GB RAM / 256GB eMMC，纯有线）的 OpenWrt 固件。基于 [openwrt/openwrt](https://github.com/openwrt/openwrt) `main` 分支，内核 6.18，qualcommax 原生 PPE 网络栈（qca_edma/qca_ppe）。

- 每周一北京时间 02:00 自动构建；push 不会触发构建，需构建时在 Actions 页面手动触发（workflow_dispatch）。
- 每次拉取上游最新代码，与源码更新同步。
- 仓库只保留一个 [`latest` Release](https://github.com/MaxcaiCC/OpenWrt-Actions/releases/tag/latest)，新构建覆盖旧产物。

## 固件包含

- **主题/语言**：Vantage 全套（默认，不含 Tailscale 应用），简体中文，默认 LAN `192.168.2.1`。
- **硬件卸载**：PPE flowtable 硬件卸载（NAT/PPPoE/VLAN，fw4 flowtable），`flow_offloading_hw` 默认开启。
- **代理/DNS**：Nikki（预置 geodata/UI，国内镜像下载）、SmartDNS、MosDNS、AdGuardHome、UPnP（允许 CGNAT 外网 IP 映射）。
- **组网/工具**：EasyTier、UPnP、Arpbind、WoL、DiskMan、Samba 4、hd-idle、statistics、vnstat2。
- **USB 存储**：USB 3.0（xhci/UAS），exFAT/NTFS3/ext4/FAT32/F2FS/Btrfs。
- **不含**：Wi-Fi 驱动、SQM/QoS 套件、Vantage Tailscale 应用。
- **优化**：LTO、mold、ccache、DEVEL

## 下载与刷机

从 [latest Release](https://github.com/MaxcaiCC/OpenWrt-Actions/releases/tag/latest) 下载 `sysupgrade.bin`、`factory.bin`、`manifest`、`sha256sums.txt`。

```sh
sha256sum -c sha256sums.txt
sysupgrade /tmp/openwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-sysupgrade.bin
```

保留配置升级不加 `-n`

## 仓库结构

```
configs/nn6000v2.config   完整 .config
files/                    rootfs 覆盖文件（默认配置；Nikki 数据构建时自动下载）
scripts/                  prepare / patch / fetch_nikki / build / release
patches/                  源码改动参考
.github/workflows/        Actions 工作流
```

本地复现：

```sh
export REPO_DIR=$PWD
bash scripts/prepare.sh
export CCACHE_DIR=$HOME/.ccache-openwrt CCACHE_MAXSIZE=3G
bash scripts/build.sh
```

## 致谢

[openwrt/openwrt](https://github.com/openwrt/openwrt) · [JuliusBairaktaris/openwrt-ppe-nss](https://github.com/JuliusBairaktaris/openwrt-ppe-nss) · [anothaDev/luci-theme-vantage](https://github.com/anothaDev/luci-theme-vantage) · [sbwml/luci-app-mosdns](https://github.com/sbwml/luci-app-mosdns) · [MinimaxFlora/luci-app-adguardhome](https://github.com/MinimaxFlora/luci-app-adguardhome)
