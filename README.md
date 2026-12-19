# LibWrt-Actions — Link NN6000 v2 自动编译固件

[![Build](https://github.com/MaxcaiCC/LibWrt-Actions/actions/workflows/build.yml/badge.svg)](https://github.com/MaxcaiCC/LibWrt-Actions/actions/workflows/build.yml)
[![Latest Release](https://img.shields.io/github/v/release/MaxcaiCC/LibWrt-Actions?label=latest&cacheSeconds=300)](https://github.com/MaxcaiCC/LibWrt-Actions/releases/tag/latest)

**这个仓库用于自动编译适用于 Link NN6000 v2 的 OpenWrt 固件**：基于 [LiBwrt/LibWrt](https://github.com/LiBwrt/LibWrt) 的 `25.12-nss` 分支，由 GitHub Actions 定时拉取上游最新源码并构建，产物发布在本仓库唯一的 `latest` Release 中，可直接下载刷机。

- **目标设备**：Link NN6000 v2（`qualcommax/ipq60xx`，Profile `link_nn6000-v2`，IPQ6018 四核 Cortex-A53，2GB RAM，4GB eMMC，**定位为纯有线主路由**）。
- **预置能力**：Vantage 中文主题套件、Nikki / SmartDNS / MosDNS / AdGuardHome、EasyTier / UPnP / Arpbind / WoL，以及 **USB 3.0 存储扩展 + DiskMan + Samba 4 文件共享 + hd-idle 硬盘休眠**、流量监控与排障工具。
- **自动构建**：每天北京时间 **02:00**（UTC 18:00）自动构建；也可在 [Actions 页面](https://github.com/MaxcaiCC/LibWrt-Actions/actions/workflows/build.yml) 手动点击 `Run workflow`，或修改本仓库 `configs/`、`files/`、`patches/`、`scripts/` 后推送自动触发。
- **与上游同步**：每次构建都会重新克隆 `LiBwrt/LibWrt` `25.12-nss` 最新提交，并重新拉取外部应用仓库（[`sbwml/luci-app-mosdns`](https://github.com/sbwml/luci-app-mosdns)、[`MinimaxFlora/luci-app-adguardhome`](https://github.com/MinimaxFlora/luci-app-adguardhome)）默认分支，不锁定旧版本。
- **单个 Release**：仓库中只保留一个名为 [`latest`](https://github.com/MaxcaiCC/LibWrt-Actions/releases/tag/latest) 的 Release；每次构建成功会先删除旧 `latest` 再重建同名发布，历史产物不会堆积。
- **构建耗时参考**：首次（冷缓存）约 2 小时；命中 `dl` 与 ccache 缓存后约 1.5 小时，实际随 GitHub Runner 负载波动。

---

## 快速开始：下载与刷机

前往 **[Releases → latest](https://github.com/MaxcaiCC/LibWrt-Actions/releases/tag/latest)** 下载：

| 文件 | 用途 |
|---|---|
| `libwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-sysupgrade.bin` | 常规升级（默认保留配置） |
| `libwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-factory.bin` | 首次刷入 / 恢复出厂 |
| `libwrt-qualcommax-ipq60xx-link_nn6000-v2.manifest` | 已安装软件包清单 |
| `sha256sums.txt` | 上述文件校验值 |

**保留配置升级**（不传 `-n` 即默认保留 `/etc/config` 等配置）：

```sh
# 在路由器上执行（建议先备份配置）
sysupgrade /tmp/libwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-sysupgrade.bin
```

**校验固件**（在固件与 `sha256sums.txt` 同目录执行）：

```sh
sha256sum -c sha256sums.txt
```

刷机后默认管理地址为 **http://192.168.2.1**（`192.168.2.1/24`，DHCP 地址池 `192.168.2.100–249`）。本固件已移除 Wi-Fi，请通过 **LAN 有线口**连接设备。

> ⚠️ 刷机有风险，请先确认机型为 NN6000 v2 并备份配置；本仓库仅负责按配置自动打包，固件功能与稳定性取决于上游 LibWrt 源码。每次升级前请阅读 Release 说明中的上游 commit。

---

## 固件包含的软件包

构建选择以 [`configs/nn6000v2.config`](configs/nn6000v2.config) 为准（完整 `.config` 快照，含全部依赖选择，共启用约 410 个包）。具体版本随上游每日更新，以下按用途分类说明：

### 1. 系统基础

| 类别 | 包含内容 |
|---|---|
| 基础框架 | `luci`、`luci-mod-admin-full`、`uhttpd`、`dropbear`、`dnsmasq-full`、`netifd`、`procd`、`apk`、`nftables`（`nftables-json`、`kmod-nft-core/nat/offload/fib/socket/tproxy`） |
| 路由与加速 | **NSS 硬件加速全套**（`kmod-qca-nss-drv`、`ecm`、`dp`、`ssdk` 等 21 个 kmod 及 NSS 固件）、**FullCONE NAT**（`kmod-nft-fullcone`）、**TCP BBR**（`kmod-tcp-bbr`）、`tc-full` |
| 协议支持 | PPPoE（`ppp`、`ppp-mod-pppoe`）、IPv6（`luci-proto-ipv6`）、`6rd` |
| 存储与文件系统 | `e2fsprogs`、`f2fs-tools`、`btrfs-progs`、`ntfs3-mount`、`automount`、`blkid`、`losetup` |
| 硬件与系统工具 | `cpufreq`（`luci-app-cpufreq`）、`ethtool`、`conntrack`、`curl`、`yq`、`shellsync` |
| 中文本地化 | `default-settings-chn`、`luci-i18n-base-zh-cn` 及全部已选 LuCI 应用的中文语言包；默认语言 `zh_cn`、时区 `CST-8` |

### 2. 主题与 LuCI 界面

- 默认主题 **Vantage**：`luci-theme-vantage` + Vantage 全家桶
  - `luci-app-vantage`（总览 / 控制台）
  - `luci-app-vantage-aps`（AP 管理面板）
  - `luci-app-vantage-traffic`（基于 conntrack 的每设备流量统计）
  - `luci-app-vantage-tailscale`（Tailscale 状态 / 控制面板；**tailscale 本体未预装**，可按需另行安装）
  - `luci-app-vantage-updater`（固件更新）
- 保留 `luci-theme-bootstrap` 作为备用主题
- `luci-app-package-manager`（软件包管理界面）

### 3. 代理与 DNS

| 组件 | 包含包 / 说明 |
|---|---|
| **Nikki** | `nikki`、`luci-app-nikki`、`mihomo-meta`（Meta 内核）；`files/etc/nikki/run/` 预置 `geosite.dat`、`geoip.metadb` 与 Zashboard UI，开箱即用；默认数据源设为国内镜像（`gh-proxy.com`），并关闭自动更新 |
| **SmartDNS** | `smartdns`、`luci-app-smartdns` 及中文语言包 |
| **MosDNS** | 来自 `sbwml/luci-app-mosdns` 的 `mosdns` + `luci-app-mosdns` + `geo2txt`，自带 `v2ray-geoip`、`v2ray-geosite` 规则数据 |
| **AdGuardHome** | feed 的 `adguardhome` 核心（仅保留二进制与 capabilities）+ `MinimaxFlora/luci-app-adguardhome`（中文界面、核心更新与配置管理） |

> **注意**：MosDNS 与 AdGuardHome 默认均为 `enabled='0'`（未启动、不影响 dnsmasq 解析）。刷机后请在 LuCI「服务」中按需启用并配置端口/DNS 上游，避免与 SmartDNS 抢占 53 端口。

### 4. 组网与设备管理

| 组件 | 包含内容 |
|---|---|
| **EasyTier** | `easytier` 核心 + `luci-app-easytier`（含 Web 控制台） |
| **UPnP** | `miniupnpd-nftables` + `luci-app-upnp` |
| **ARP 绑定** | `luci-app-arpbind`（IP/MAC 绑定，防 ARP 欺骗与地址漂移） |
| **网络唤醒** | `luci-app-wol` + `etherwake` |
| **无线** | 已整体移除（见下方「明确不包含」） |

### 5. USB 3.0 存储与文件共享（轻量 NAS）

| 类别 | 包含内容 |
|---|---|
| USB 3.0 与存储驱动 | `kmod-usb3`、`kmod-usb-xhci-hcd`（xHCI 主控）、`kmod-usb-dwc3` / `dwc3-qcom`、`kmod-usb-core`、`kmod-usb-storage`、`kmod-usb-storage-uas`（UASP 高速协议）、`kmod-usb-storage-extras`、`kmod-scsi-core` |
| 文件系统 | **exFAT**（`kmod-fs-exfat`、`exfat-mkfs`、`exfat-fsck`）、**NTFS**（`kmod-fs-ntfs3`、`ntfs3-mount`）、**ext4**、**FAT32**（`kmod-fs-vfat`、`kmod-fs-msdos`）、**F2FS**、**Btrfs**（`kmod-fs-btrfs`、`btrfs-progs`） |
| 自动挂载 | `block-mount`、`automount`（插入 U 盘/移动硬盘自动挂载到 `/mnt/...`） |
| 磁盘管理 | `luci-app-diskman`（中文界面）+ `luci-i18n-diskman-zh-cn`：图形化分区、格式化、挂载/卸载、SMART 查看；配套 `parted`、`dosfstools`、`smartmontools`、`blkid`、`lsblk`、`btrfs-progs`，并带 `usbutils`（`lsusb`）便于识别设备。未启用 mdadm RAID 选项 |
| 文件共享 | `luci-app-samba4` + `samba4-server`（Samba 4，SMB/CIFS）+ `luci-i18n-samba4-zh-cn`：LuCI「网络共享」中配置共享目录、用户与权限；启用 WSD 发现（`wsdd2`）与 VFS 模块，关闭 Avahi 以精简体积 |
| 硬盘休眠 | `luci-app-hd-idle` + `hd-idle`：USB 移动硬盘空闲一定时间后自动休眠（减少发热与损耗）+ 中文语言包 |

> **注意**：Samba 4 默认随系统启动（未配置任何共享目录），在 LuCI「网络共享」中添加共享目录/用户即可使用；`hd-idle` 默认 `enabled=0`，需在 LuCI「服务 → hd-idle」中开启（默认可调整 `sda` 空闲时间）。DiskMan 在「系统 → DiskMan」使用。SMB 共享统一采用 Samba 4 方案，未包含 Ksmbd（避免重复）。

### 6. 流量监控与排障

| 工具 | 用途 |
|---|---|
| `luci-app-statistics` + `collectd` + `rrdtool1` | 系统与网络历史图表：`collectd-mod-cpu/interface/load/memory/network/ping/rrdtool/iwinfo` |
| `vnstat2`、`vnstati2`、`luci-app-vnstat2` | 按接口的长期流量统计与图表 |
| `iftop` | 实时连接带宽查看 |
| `tcpdump-mini`、`conntrack`、`tc-full`、`ethtool` | 抓包、连接跟踪与网络排障 |
| `luci-app-vantage-traffic` | Vantage 首页按设备（conntrack）统计上下行速率 |

### 7. 编译配置与优化

| 项目 | 设置 |
|---|---|
| 编译选项 | `CONFIG_DEVEL=y`、`CONFIG_CCACHE=y`、`CONFIG_USE_LTO=y`、`CONFIG_USE_MOLD=y`、`CONFIG_USE_GC_SECTIONS=y` |
| 目标优化 | `-Os -pipe -mcpu=cortex-a53`（`CONFIG_TARGET_OPTIMIZATION`） |
| 加速构建 | CI 使用 3G ccache 并持久化到 Actions Cache；`dl/` 下载缓存；`tools/compile` 后将 host `gzip` 链接为 `pigz` 加速打包 |
| 内核体积控制 | 保留 `CONFIG_KERNEL_DEBUG_INFO_REDUCED=y`，关闭 BTF / KPROBES / BPF_EVENTS / FTRACE / PERF_EVENTS，使 FIT 内核保持在设备 6MB `HLOS` 分区限制以内 |
| NSS | 完整保留上游 NSS 驱动 / ECM / DP / SSDK，不修改其配置，不影响硬件加速卸载 |

---

## 默认配置与系统改动

除 `.config` 选择外，仓库通过 `files/` 覆盖和补丁对源码做了以下定制：

| 项目 | 说明 | 实现位置 |
|---|---|---|
| 默认 LAN 地址 | 由 `192.168.1.1` 改为 **`192.168.2.1/24`**，广播地址 `192.168.2.255`；仅当现有配置仍为出厂默认 `192.168.1.1` 时才迁移，不覆盖用户自定义地址 | `scripts/patch-libwrt.py`（改 `config_generate`、`preinit`、`base-files` 默认值）+ `files/etc/uci-defaults/zz-customize` |
| 默认主题与语言 | Vantage 主题、`zh_cn`、时区 `CST-8 / Asia/Shanghai` | `files/etc/uci-defaults/zz-customize` |
| Nikki 预配置 | 预设国内镜像下载源、关闭 geodata 自动更新；数据与 UI 已随固件内置 | 同上 + `files/etc/nikki/run/` |
| LuCI 资源缓存刷新 | 启动后 `touch /lib/apk/db/installed`，使静态资源 `?v=` 版本号随新固件变化，避免浏览器加载旧 JS | `files/etc/uci-defaults/zz-customize` |
| 包冲突/服务裁剪 | 移除 feed 版 `adguardhome` 自带 init/uci-defaults/config，避免与 `luci-app-adguardhome` 自带服务重复；修复 mosdns/adguardhome 同名包覆盖与 `mihomo` 依赖冲突 | `scripts/patch-feeds.py`、`scripts/patch-libwrt.py` |

---

## 明确不包含 / 已移除

- **Wi-Fi 相关全部移除**：设备配方及配置中移除了 `ath11k-firmware-ipq6018`、`kmod-ath11k`、`kmod-mac80211`、`kmod-cfg80211`、`ipq-wifi-link_nn6000`、`hostapd-common`、`wpad-openssl`、`wifi-scripts`、`wireless-regdb`、`iw` 以及 `kmod-qca-nss-drv-wifi-meshmgr`。本机作为纯有线主路由，不提供无线功能。
- **lanspeed**：未包含。它依赖内核 BTF/kprobes，启用后内核镜像会超过本机 6MB 分区上限，因此不引入相关内核改动。
- **内核 BTF / kprobes / ftrace / perf events**：关闭（与上一条对应）。
- **Tailscale 本体**：仅包含 Vantage 的 Tailscale 面板，`tailscale` 软件包未选中。
- **Ksmbd**：未包含，SMB 文件共享统一使用 Samba 4（`luci-app-samba4`），避免与 Ksmbd 重复。
- **默认关闭或未配置的服务**：MosDNS、AdGuardHome 默认 `enabled=0`，`hd-idle` 默认 `enabled=0`（均需在 LuCI 中手动开启）；Samba 4 默认已启动但未配置共享目录。

---

## 目录结构

```
.
├─ configs/
│  └─ nn6000v2.config            最终 .config（全部软件包选择与编译优化选项）
├─ files/                        固件 rootfs 覆盖文件（放入源码树顶层 files/）
│  ├─ etc/uci-defaults/zz-customize   首次启动默认配置（主题/中文/时区/LAN 迁移/Nikki 镜像）
│  └─ etc/nikki/run/             Nikki 预置 geosite.dat / geoip.metadb / Zashboard UI
├─ patches/                      源码改动的参考 patch（实际由 scripts/patch-*.py 幂等应用）
│  ├─ 0001-base-files-default-lan-ip.patch     默认 LAN IP 改为 192.168.2.1
│  └─ 0002-ipq60xx-disable-wifi-nn6000v2.patch 移除 NN6000 v2 的 Wi-Fi 包
├─ scripts/
│  ├─ prepare.sh                 克隆上游、更新 feeds、引入外部应用、打补丁、安装覆盖文件和配置
│  ├─ patch-feeds.py             修复 nikki/mihomo 冲突、裁剪 adguardhome 核心包服务文件
│  ├─ patch-libwrt.py            默认 LAN IP 改为 192.168.2.1、移除设备 Wi-Fi 包
│  ├─ build.sh                   tools 编译 → pigz 替换 host gzip → make world
│  └─ release.sh                 生成 sha256sums、删除旧 latest 并重建 Release
└─ .github/workflows/build.yml   自动构建与发布工作流
```

### 工作流说明

- **触发**：定时 `cron: '0 18 * * *'`（北京时间 02:00）、`workflow_dispatch`，以及 `configs/` / `files/` / `patches/` / `scripts/` / 工作流文件变更的 push。
- **运行环境**：`ubuntu-latest`，单任务超时 350 分钟；`concurrency` 串行执行，避免并发构建互相覆盖 `latest`。
- **磁盘与环境**：`jlumbroso/free-disk-space` 释放空间后安装 OpenWrt 编译依赖。
- **缓存**：`dl/`（下载源码包）与 `~/.ccache-libwrt`（3G ccache）使用 `actions/cache` 跨构建复用。
- **发布**：`scripts/release.sh` 使用内置 `GITHUB_TOKEN`（`contents: write`）发布唯一 `latest` Release，说明包含上游 commit、触发工作流 commit、构建 UTC 时间及固件定制要点。
- 无需配置任何仓库 Secrets。

---

## 自定义与二次开发

1. 修改 [`configs/nn6000v2.config`](configs/nn6000v2.config) 增删软件包或编译选项（建议本地执行 `make defconfig` 后同步更新，保持配置自洽）。
2. 在 `files/` 下添加覆盖文件（路径对应固件根目录），或在 `files/etc/uci-defaults/zz-customize` 中添加首次启动脚本。
3. 需要修改源码时，优先更新 `scripts/patch-libwrt.py` / `scripts/patch-feeds.py` 中的幂等替换逻辑，并同步更新 `patches/` 下的参考 patch。
4. 提交并推送到 `main` 后，工作流会自动触发一次构建并更新 `latest`。

---

## 本地复现

```sh
# 依赖包与 .github/workflows/build.yml 中的 apt 列表一致
git clone https://github.com/MaxcaiCC/LibWrt-Actions.git
cd LibWrt-Actions
export REPO_DIR=$PWD
bash scripts/prepare.sh

export CCACHE_DIR=$HOME/.ccache-libwrt CCACHE_MAXSIZE=3G
bash scripts/build.sh
# 产物位于 openwrt/bin/targets/qualcommax/ipq60xx/
```

本地构建约需 60GB 可用磁盘空间；`scripts/prepare.sh` 会把上游源码克隆到 `$REPO_DIR/openwrt`。

---

## 致谢与参考

- [LiBwrt/LibWrt](https://github.com/LiBwrt/LibWrt) — 固件源码与 NSS 目标支持
- [sbwml/luci-app-mosdns](https://github.com/sbwml/luci-app-mosdns) — MosDNS 及其 LuCI 应用、geo2txt、geo 规则包
- [MinimaxFlora/luci-app-adguardhome](https://github.com/MinimaxFlora/luci-app-adguardhome) — AdGuardHome LuCI 应用
- [anothaDev/luci-theme-vantage](https://github.com/anothaDev/luci-theme-vantage) — Vantage 主题及套件
- [EasyTier/luci-app-easytier](https://github.com/EasyTier/luci-app-easytier) — EasyTier 及 LuCI 应用
- [nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki) — Nikki（mihomo）LuCI 应用
- 工作流结构参考 [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt)、[ophub/amlogic-s9xxx-openwrt](https://github.com/ophub/amlogic-s9xxx-openwrt) 等 OpenWrt 自动构建仓库
