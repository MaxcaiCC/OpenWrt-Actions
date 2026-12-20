# LibWrt-Actions

[![Build](https://github.com/MaxcaiCC/OpenWrt-Actions/actions/workflows/build.yml/badge.svg)](https://github.com/MaxcaiCC/OpenWrt-Actions/actions/workflows/build.yml)
[![Latest](https://img.shields.io/github/v/release/MaxcaiCC/OpenWrt-Actions?label=latest)](https://github.com/MaxcaiCC/OpenWrt-Actions/releases/tag/latest)

自动编译 **Link NN6000 v2**（IPQ6018，4GB eMMC，纯有线）的 OpenWrt 固件。基于 [VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt) `owrt` 分支，内核 6.18，使用 PPE 硬件卸载（非厂商 NSS/ECM）。

- 每日北京时间 02:00 自动构建，也可手动触发或推送 `configs/files/scripts` 触发。
- 每次拉取上游最新代码，与源码更新同步。
- 仓库只保留一个 [`latest` Release](https://github.com/MaxcaiCC/OpenWrt-Actions/releases/tag/latest)，新构建覆盖旧产物。

## 固件包含

- **主题/语言**：Vantage 全套应用，简体中文，默认 LAN `192.168.2.1`。
- **代理/DNS**：Nikki（预置 geodata 与 Zashboard UI）、SmartDNS、MosDNS、AdGuardHome（后两者默认未启用）。
- **组网/工具**：EasyTier、UPnP、Arpbind、WoL、DiskMan、Samba 4、hd-idle、iftop、tcpdump、statistics。
- **SQM**：`sqm-scripts` + `ppe_cake.qos` + `luci-app-sqm` + `kmod-sched-cake` + `qca-ppe-qos`。PPE 卸载保持开启，同时运行完整 CAKE。
- **优化**：LTO、mold、ccache、DEVEL；6MB 内核分区限制下关闭 BTF/kprobes。
- **不包含**：Wi-Fi、厂商 NSS/ECM、lanspeed。

### 启用 SQM

刷机后进入 LuCI「网络 → SQM QoS」，编辑 **`wan` 队列**：填入线路速率的 90–95%，选择 `cake` / `ppe_cake.qos`，启用。默认该队列为禁用状态；包自带的 `eth1` 示例队列可忽略。

## 下载与刷机

从 [latest Release](https://github.com/MaxcaiCC/OpenWrt-Actions/releases/tag/latest) 下载 `sysupgrade.bin`、`factory.bin`、`manifest`、`sha256sums.txt`。

```sh
sha256sum -c sha256sums.txt
sysupgrade /tmp/immortalwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-sysupgrade.bin
```

保留配置升级不加 `-n`。从 LiBwrt 厂商 NSS 固件升级属于技术栈切换，请先备份配置（尤其 PPPoE）。

## 仓库结构

```
configs/nn6000v2.config   完整 .config
files/                    rootfs 覆盖文件（默认配置、Nikki 数据）
scripts/                  prepare / patch / build / release
patches/                  源码改动参考
.github/workflows/        Actions 工作流
```

本地复现：

```sh
export REPO_DIR=$PWD
bash scripts/prepare.sh
export CCACHE_DIR=$HOME/.ccache-libwrt CCACHE_MAXSIZE=3G
bash scripts/build.sh
```

## 致谢

[VIKINGYFY/immortalwrt](https://github.com/VIKINGYFY/immortalwrt) · [JuliusBairaktaris/sqm-scripts](https://github.com/JuliusBairaktaris/sqm-scripts) · [sbwml/luci-app-mosdns](https://github.com/sbwml/luci-app-mosdns) · [MinimaxFlora/luci-app-adguardhome](https://github.com/MinimaxFlora/luci-app-adguardhome) · [luci-theme-vantage](https://github.com/anothaDev/luci-theme-vantage)
