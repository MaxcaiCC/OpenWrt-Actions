# LibWrt-Actions — Link NN6000 v2 自动编译固件（ImmortalWrt PPE）

[![Build](https://github.com/MaxcaiCC/LibWrt-Actions/actions/workflows/build.yml/badge.svg)](https://github.com/MaxcaiCC/LibWrt-Actions/actions/workflows/build.yml)
[![Latest Release](https://img.shields.io/github/v/release/MaxcaiCC/LibWrt-Actions?label=latest&cacheSeconds=300)](https://github.com/MaxcaiCC/LibWrt-Actions/releases/tag/latest)

**这个仓库用于自动编译适用于 Link NN6000 v2 的 OpenWrt 固件**：基于 [VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt) 的 `owrt` 分支（内核 6.18，PPE 硬件卸载，纯有线），由 GitHub Actions 定时拉取上游最新源码并构建，产物发布在本仓库唯一的 `latest` Release 中。

- **目标设备**：Link NN6000 v2（`qualcommax/ipq60xx`，Profile `link_nn6000-v2`，IPQ6018，2GB RAM，4GB eMMC，6MB 内核分区，**定位为纯有线主路由**）。
- **技术栈变化**：不再使用厂商 NSS / ECM 栈，改用上游 `qca_edma`/`qca_ppe` 驱动与内核 flowtable / switchdev 做有线硬件卸载；**SQM 使用 `ppe_cake.qos`，可在 PPE 卸载保持开启的同时运行完整 CAKE**。
- **自动构建**：每天北京时间 **02:00**（UTC 18:00）自动构建；也可在 [Actions 页面](https://github.com/MaxcaiCC/LibWrt-Actions/actions/workflows/build.yml) 手动点击 `Run workflow`，或修改本仓库 `configs/`、`files/`、`patches/`、`scripts/` 后推送自动触发。
- **与上游同步**：每次构建重新克隆 `VIKINGYFY/immortalwrt` `owrt` 最新提交，并重新拉取外部应用仓库，不锁定旧版本。
- **单个 Release**：仓库中只保留一个名为 [`latest`](https://github.com/MaxcaiCC/LibWrt-Actions/releases/tag/latest) 的 Release；每次构建成功先删除旧 `latest` 再重建同名发布。

---

## 快速开始：下载与刷机

前往 **[Releases → latest](https://github.com/MaxcaiCC/LibWrt-Actions/releases/tag/latest)** 下载：

| 文件 | 用途 |
|---|---|
| `immortalwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-sysupgrade.bin` | 常规升级（默认保留配置） |
| `immortalwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-factory.bin` | 首次刷入 / 恢复出厂 |
| `immortalwrt-qualcommax-ipq60xx-link_nn6000-v2.manifest` | 已安装软件包清单 |
| `sha256sums.txt` | 上述文件校验值 |

**保留配置升级**（不传 `-n` 即默认保留 `/etc/config` 等配置）：

```sh
sysupgrade /tmp/immortalwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-sysupgrade.bin
```

**校验固件**（在固件与 `sha256sums.txt` 同目录执行）：

```sh
sha256sum -c sha256sums.txt
```

刷机后默认管理地址为 **http://192.168.2.1**（`192.168.2.1/24`，DHCP 地址池 `192.168.2.100–249`）。本固件已移除 Wi-Fi，请通过 **LAN 有线口**连接设备。

> ⚠️ 从旧的 LiBwrt 厂商 NSS 固件升级到本固件属于**技术栈切换**：保留配置可启动，但旧的 `/etc/config/{nss,nssqos,ecm}` 不再生效，硬件 flow offloading 与 SQM 脚本由本固件的初始化脚本重新设置。建议先完整备份配置（尤其 PPPoE 账号）。

---

## 固件包含的软件包

构建选择以 [`configs/nn6000v2.config`](configs/nn6000v2.config) 为准（完整 `.config` 快照）。按用途分类如下：

### 1. 系统基础

- 基础框架：`luci`、`uhttpd`、`dropbear`、`dnsmasq-full`、`netifd`、`procd`、`apk`、`nftables`、`fullconenat-sonic`（FullCONE NAT）
- 路由与加速：PPE 硬件卸载（`qca_edma`/`qca_ppe`、内核 flowtable/switchdev）、`qca-ppe-qos`、TCP BBR（`kmod-tcp-bbr`）、`tc-full`
- 协议支持：PPPoE、IPv6、802.1Q VLAN
- 存储：`e2fsprogs`、`f2fs-tools`、`btrfs-progs`、`ntfs3-mount`、`automount`、`block-mount`、`blkid`、`losetup`
- 工具：`cpufreq`、`ethtool`、`conntrack`、`curl`、`yq`、`tcpdump-mini`、`iftop`
- 中文本地化：`luci-i18n-base-zh-cn` 及全部已选 LuCI 应用中文包；默认语言 `zh_cn`、时区 `CST-8`

### 2. 主题与 LuCI 界面

- 默认主题 **Vantage**：`luci-theme-vantage` + `luci-app-vantage`、`-aps`、`-traffic`、`-tailscale`、`-updater`
- 备用主题 `luci-theme-bootstrap`
- `luci-app-package-manager`

### 3. 代理与 DNS

| 组件 | 包含内容 |
|---|---|
| **Nikki** | `nikki`、`luci-app-nikki`、`mihomo-meta`；预置 `geosite.dat`、`geoip.metadb` 与 Zashboard UI，国内镜像数据源，关闭自动更新 |
| **SmartDNS** | `smartdns`、`luci-app-smartdns`、中文语言包 |
| **MosDNS** | `sbwml/luci-app-mosdns` 的 `mosdns` + `luci-app-mosdns` + `geo2txt` + `v2ray-geoip/geosite` |
| **AdGuardHome** | feed 核心 + `MinimaxFlora/luci-app-adguardhome` + 中文包 |

> MosDNS 与 AdGuardHome 默认 `enabled='0'`，刷机后需在 LuCI「服务」中手动启用。

### 4. 组网、存储与监控

- EasyTier（含 LuCI）、UPnP（`miniupnpd-nftables` + `luci-app-upnp`）、Arpbind、WoL
- DiskMan + Samba 4 + hd-idle（USB 3.0 存储、UAS、exFAT/NTFS3/ext4/FAT32/F2FS/Btrfs、自动挂载、SMART、SMB 共享、硬盘休眠）
- Statistics（collectd）、vnstat2、iftop、tcpdump-mini 等监控排障工具

### 5. PPE SQM / CAKE（本次新增）

| 项目 | 说明 |
|---|---|
| `sqm-scripts` | 使用 [JuliusBairaktaris/sqm-scripts](https://github.com/JuliusBairaktaris/sqm-scripts) `openwrt-build-nol4s-pppctl` 分支，包含 `ppe_cake.qos` 与 `hw_ppe.qos` |
| `luci-app-sqm` + 中文包 | LuCI「网络 → SQM QoS」配置界面 |
| `kmod-sched-cake`、`kmod-ifb`、`tc-full` | CAKE qdisc、IFB、完整 tc 工具 |
| `qca-ppe-qos` / `luci-app-qca-ppe-qos` | PPE 硬件队列与 DSCP 分类 |
| 默认 UCI 配置 | `zz-customize` 创建 `sqm.wan`：`qdisc=cake`、`script=ppe_cake.qos`、接口自动取 WAN 物理口、**`enabled=0`**、速率留空（请在 LuCI 填入线路速率的 90–95%） |
| 硬件卸载 | `zz-customize` 默认开启 `firewall.@defaults[0].flow_offloading` 与 `flow_offloading_hw` |

> 说明：`ppe_cake.qos` 让报文在 PPE 中完成查表/NAT/封装后，仅在 CPU 经过 CAKE qdisc，卸载保持开启；因此可以同时获得 CAKE 的 per-host 公平/tin/ECN 与 PPE 的线速转发。`hw_ppe.qos` 亦随脚本提供，可在 LuCI 中改选纯硬件 tbf 整形。

> 注意：`sqm-scripts` 包自带一个默认禁用、名为 `eth1` 的示例队列（脚本为 `piece_of_cake.qos`）。本固件另建 `wan` 队列（脚本为 `ppe_cake.qos`），同样默认禁用。使用时请在 LuCI「网络 → SQM QoS」中**编辑 `wan` 队列**、填入线路速率并启用；可忽略或删除自带的 `eth1` 示例队列。

### 6. 编译配置与优化

| 项目 | 设置 |
|---|---|
| 编译选项 | `CONFIG_DEVEL=y`、`CONFIG_CCACHE=y`（CI 3G 缓存）、`CONFIG_USE_LTO=y`、`CONFIG_USE_MOLD=y`、`CONFIG_USE_GC_SECTIONS=y` |
| 目标优化 | `-Os -pipe -mcpu=cortex-a53` |
| 加速构建 | `dl/` 缓存、ccache 缓存、`tools/compile` 后将 host `gzip` 链接为 `pigz` |
| 内核体积控制 | `DEBUG_INFO_REDUCED=y`，关闭 BTF / KPROBES / BPF_EVENTS / FTRACE / PERF_EVENTS，FIT 内核保持在 6MB `KERNEL_SIZE` 以内 |

---

## 默认配置与系统改动

| 项目 | 说明 | 实现位置 |
|---|---|---|
| 默认 LAN 地址 | `192.168.2.1/24`，广播 `192.168.2.255`；仅当现有配置为出厂 `192.168.1.1` 时迁移 | `scripts/patch-libwrt.py` + `files/etc/uci-defaults/zz-customize` |
| Wi-Fi | NN6000 v2 设备配方移除 Wi-Fi 固件/驱动/hostapd/iw | `scripts/patch-libwrt.py` + `.config` |
| 主题/语言/时区 | Vantage、`zh_cn`、`CST-8 / Asia/Shanghai` | `files/etc/uci-defaults/zz-customize` |
| Nikki 预配置 | 国内镜像、关闭 geodata 自动更新、内置数据与 UI | 同上 + `files/etc/nikki/run/` |
| SQM / PPE | 开启 flow offloading，默认安装 `ppe_cake.qos` 队列（禁用、待填速率） | `files/etc/uci-defaults/zz-customize` |
| 包冲突处理 | 替换 feed 的 mosdns/adguardhome/sqm-scripts 为指定版本 | `scripts/prepare.sh`、`scripts/patch-feeds.py` |

---

## 明确不包含 / 已移除

- **厂商 NSS 栈**：无 `qca-nss-ecm`、`qca-nss-drv`、NSS qdisc；SQM 不再使用 `nssfq_codel`。
- **lanspeed**：未包含（需内核 BTF/kprobes，超出 6MB 分区）。
- **Wi-Fi**：NN6000 v2 已整体移除。
- **Tailscale 本体**：仅 Vantage Tailscale 面板。
- **默认关闭的服务**：MosDNS、AdGuardHome、Samba 4（无共享）、hd-idle、SQM 队列（待设置速率）。

---

## 目录结构

```
configs/nn6000v2.config            最终 .config（软件包选择与编译选项）
files/                             固件 rootfs 覆盖文件
  etc/uci-defaults/zz-customize    默认配置（主题/中文/LAN/Nikki/PPE SQM）
  etc/nikki/run/                   Nikki 预置 geodata/Zashboard UI
patches/                           源码改动参考 patch
scripts/prepare.sh                 克隆上游、feeds、外部应用、sqm-scripts、覆盖文件、配置
scripts/patch-feeds.py             修正 nikki/mihomo 冲突、裁剪 adguardhome 核心包
scripts/patch-libwrt.py            LAN IP 改为 192.168.2.1、移除 NN6000 v2 Wi-Fi 包
scripts/build.sh                   tools 编译 → pigz 替换 host gzip → make world
scripts/release.sh                 生成 sha256sums、更新唯一 latest Release
.github/workflows/build.yml        自动构建与发布工作流
```

工作流：每日 UTC 18:00（北京 02:00）+ 手动触发 + `configs/files/patches/scripts` 推送触发；`ubuntu-latest`，`dl/` 与 3G ccache 缓存；内置 `GITHUB_TOKEN` 发布，无需 Secrets。

---

## 本地复现

```sh
# 依赖包见 .github/workflows/build.yml
git clone https://github.com/MaxcaiCC/LibWrt-Actions.git
cd LibWrt-Actions
export REPO_DIR=$PWD
bash scripts/prepare.sh
export CCACHE_DIR=$HOME/.ccache-libwrt CCACHE_MAXSIZE=3G
bash scripts/build.sh
```

产物位于 `openwrt/bin/targets/qualcommax/ipq60xx/`，约需 60GB 可用磁盘空间。

---

## 致谢与参考

- [VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt) — owrt 分支源码与 PPE 驱动
- [JuliusBairaktaris/sqm-scripts](https://github.com/JuliusBairaktaris/sqm-scripts) — `ppe_cake.qos` / `hw_ppe.qos`
- [sbwml/luci-app-mosdns](https://github.com/sbwml/luci-app-mosdns)、[MinimaxFlora/luci-app-adguardhome](https://github.com/MinimaxFlora/luci-app-adguardhome)
- [anothaDev/luci-theme-vantage](https://github.com/anothaDev/luci-theme-vantage)、[EasyTier/luci-app-easytier](https://github.com/EasyTier/luci-app-easytier)、[nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)
