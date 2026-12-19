# LibWrt-Actions — Link NN6000 v2 自动编译

基于 [LiBwrt/LibWrt](https://github.com/LiBwrt/LibWrt)（`25.12-nss` 分支）的 GitHub Actions 自动编译仓库，面向 **Link NN6000 v2**（`qualcommax/ipq60xx`，IPQ6018，4GB eMMC，NSS 硬件加速）。

- 每天北京时间 **02:00** 自动拉取上游最新源码编译；也可在 Actions 页面手动触发（`workflow_dispatch`）。
- 每次编译都会重新克隆上游最新提交，并跟踪外部应用包（`sbwml/luci-app-mosdns`、`MinimaxFlora/luci-app-adguardhome`）默认分支，与源码更新保持同步。
- **仓库中只保留一个名为 `latest` 的 Release**：每次构建成功会删除旧 `latest` 并以同名重建，覆盖旧产物，不会产生大量历史 Release。

## 固件包含内容与优化

构建配置见 [`configs/nn6000v2.config`](configs/nn6000v2.config)，主要定制：

| 项目 | 说明 |
|---|---|
| 默认 LAN / 路由器地址 | `192.168.2.1/24`（`zz-customize` 同时带迁移逻辑，不覆盖自定义地址） |
| Wi-Fi | 已从设备配方与配置中移除 Wi-Fi 固件/驱动/hostapd/iw/精简脚本（本机作为主路由，不需要 Wi-Fi） |
| 默认主题 / 语言 | Vantage 主题全套应用（含 `luci-app-vantage-aps/tailscale/traffic/updater`），简体中文（`zh_cn`） |
| 代理 / DNS | Nikki（`mihomo-meta`，预置 geosite/geoip 数据与 Zashboard UI、国内镜像下载源）、SmartDNS、MosDNS（`sbwml/luci-app-mosdns`，内置 geo2txt 与 v2ray-geoip/geosite 规则包） |
| AdGuardHome | 内核 `adguardhome 1.0.1`（仅二进制与 capabilities）+ `MinimaxFlora/luci-app-adguardhome 1.1.3`（中文界面，内核心更新/配置管理） |
| 组网 / 常用工具 | EasyTier（含 LuCI）、UPnP（`miniupnpd-nftables` + `luci-app-upnp`）、Arpbind、WoL、NSS 保留 |
| 流量 / 监控 | Statistics（collectd）、vnstat2、iftop、tcpdump-mini 等；已移除 lanspeed（不修改内核调试/BTF 配置） |
| 编译优化 | `CONFIG_DEVEL=y`、`CONFIG_CCACHE=y`（CI 使用 3G 缓存并持久化到 Actions Cache）、`CONFIG_USE_LTO=y`、`CONFIG_USE_MOLD=y`；构建时用 `pigz` 替代 host `gzip` 加速打包 |
| 内核 | 保留 `DEBUG_INFO_REDUCED=y`，关闭 BTF/KPROBES/BPF_EVENTS/FTRACE/PERF_EVENTS（控制 FIT 镜像体积在 6MB 分区限制以内） |

> 注：MosDNS 与 AdGuardHome 默认 `enabled='0'`，刷机后需在 LuCI「服务」中手动启用；默认不影响 dnsmasq 解析。

## 目录结构

```
configs/nn6000v2.config        最终 .config（含全部软件包选择与编译选项）
files/                         自定义覆盖文件（/etc 下文件：zz-customize、Nikki 预置数据等）
scripts/prepare.sh             克隆上游、更新/安装 feeds、引入外部应用包、打补丁、安装覆盖文件和配置
scripts/patch-feeds.py         修正 nikki/mihomo Makefile、裁剪 adguardhome 核心包服务文件
scripts/patch-libwrt.py        修改默认 LAN IP 为 192.168.2.1、移除 NN6000 v2 的 Wi-Fi 包
scripts/build.sh               运行编译（tools 编译 -> pigz 替换 host gzip -> make world）
scripts/release.sh             生成校验文件并发布/更新唯一的 latest Release
patches/                       上述源码改动的参考 patch（由 patch-libwrt.py 实际应用，具备幂等检查）
.github/workflows/build.yml    自动构建与发布工作流
```

## Release 产物

每次成功构建会更新唯一的 `latest` Release，包含：

- `libwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-sysupgrade.bin`
- `libwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-factory.bin`
- `libwrt-qualcommax-ipq60xx-link_nn6000-v2.manifest`
- `sha256sums.txt`

Release 说明中带有本次构建对应的上游 commit、构建时间与说明。

### 升级方式（保留配置）

```sh
sysupgrade libwrt-qualcommax-ipq60xx-link_nn6000-v2-squashfs-sysupgrade.bin
```

不要加 `-n`（默认保留 `/etc/config` 等配置）。`factory.bin` 用于恢复/首次刷机。

## 本地复现

```sh
sudo apt-get install -y <见 workflow 中依赖列表>
export REPO_DIR=$PWD
bash scripts/prepare.sh
export CCACHE_DIR=$HOME/.ccache-libwrt CCACHE_MAXSIZE=3G
bash scripts/build.sh
```

## 致谢与参考

- [LiBwrt/LibWrt](https://github.com/LiBwrt/LibWrt) — 固件源码与 NSS 目标支持
- [sbwml/luci-app-mosdns](https://github.com/sbwml/luci-app-mosdns) — MosDNS 及其 LuCI 应用、geo2txt
- [MinimaxFlora/luci-app-adguardhome](https://github.com/MinimaxFlora/luci-app-adguardhome) — AdGuardHome LuCI 应用
- [anothaDev/luci-theme-vantage](https://github.com/anothaDev/luci-theme-vantage) — Vantage 主题及套件
- [EasyTier/luci-app-easytier](https://github.com/EasyTier/luci-app-easytier)、[nikkinikki-org/OpenWrt-nikki](https://github.com/nikkinikki-org/OpenWrt-nikki)
- 工作流结构参考 [P3TERX/Actions-OpenWrt](https://github.com/P3TERX/Actions-OpenWrt)、[ophub/amlogic-s9xxx-openwrt](https://github.com/ophub/amlogic-s9xxx-openwrt) 等 OpenWrt 自动构建仓库
