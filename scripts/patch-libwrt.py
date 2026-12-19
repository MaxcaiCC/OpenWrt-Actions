#!/usr/bin/env python3
"""Apply local customizations to the LibWrt source tree.

* Default LAN/router IP 192.168.1.1 -> 192.168.2.1 (and .255 broadcast)
* Disable Wi-Fi packages/firmware/modules for Link NN6000 v2
"""
import pathlib
import re
import sys


def replace_assert(s: str, old: str, new: str, label: str) -> str:
    if new in s:
        print(f"ok (already applied): {label}")
        return s
    if old not in s:
        raise SystemExit(f"ERROR: pattern not found for {label}: {old[:80]!r}")
    print(f"patched: {label}")
    return s.replace(old, new, 1)


def main() -> int:
    root = pathlib.Path(sys.argv[1])

    # package/base-files/Makefile
    p = root / "package/base-files/Makefile"
    s = p.read_text()
    s = replace_assert(
        s,
        'pi_ip=$(if $(CONFIG_TARGET_PREINIT_IP),$(CONFIG_TARGET_PREINIT_IP),"192.168.1.1")',
        'pi_ip=$(if $(CONFIG_TARGET_PREINIT_IP),$(CONFIG_TARGET_PREINIT_IP),"192.168.2.1")',
        "base-files preinit pi_ip",
    )
    s = replace_assert(
        s,
        'pi_broadcast=$(if $(CONFIG_TARGET_PREINIT_BROADCAST),$(CONFIG_TARGET_PREINIT_BROADCAST),"192.168.1.255")',
        'pi_broadcast=$(if $(CONFIG_TARGET_PREINIT_BROADCAST),$(CONFIG_TARGET_PREINIT_BROADCAST),"192.168.2.255")',
        "base-files preinit pi_broadcast",
    )
    s = replace_assert(
        s,
        'json_add_string ipaddr $(if $(CONFIG_TARGET_PREINIT_IP),$(CONFIG_TARGET_PREINIT_IP),"192.168.1.1")',
        'json_add_string ipaddr $(if $(CONFIG_TARGET_PREINIT_IP),$(CONFIG_TARGET_PREINIT_IP),"192.168.2.1")',
        "base-files 99-lan-ip fallback",
    )
    p.write_text(s)

    # package/base-files/files/bin/config_generate
    p = root / "package/base-files/files/bin/config_generate"
    s = p.read_text()
    s = replace_assert(
        s,
        'lan) ipad=${ipaddr:-"192.168.1.1"} ;;',
        'lan) ipad=${ipaddr:-"192.168.2.1"} ;;',
        "config_generate LAN default IP",
    )
    p.write_text(s)

    # package/base-files/image-config.in
    p = root / "package/base-files/image-config.in"
    s = p.read_text()
    s = replace_assert(
        s,
        'prompt "IP address for preinit network messages" if PREINITOPT\n\tdefault "192.168.1.1"',
        'prompt "IP address for preinit network messages" if PREINITOPT\n\tdefault "192.168.2.1"',
        "image-config PREINIT_IP default",
    )
    s = replace_assert(
        s,
        'prompt "Broadcast address for preinit network messages" if PREINITOPT\n\tdefault "192.168.1.255"',
        'prompt "Broadcast address for preinit network messages" if PREINITOPT\n\tdefault "192.168.2.255"',
        "image-config PREINIT_BROADCAST default",
    )
    p.write_text(s)

    # target/linux/qualcommax/image/ipq60xx.mk : remove Wi-Fi packages on NN6000 v2
    p = root / "target/linux/qualcommax/image/ipq60xx.mk"
    s = p.read_text()
    wifi_block = """\tDEVICE_PACKAGES := -ipq-wifi-link_nn6000 -ath11k-firmware-ipq6018 \\
\t\t-kmod-ath11k -kmod-ath11k-ahb -kmod-ath11k-pci -kmod-ath \\
\t\t-kmod-mac80211 -kmod-cfg80211 \\
\t\t-hostapd-common -wpad-openssl -wifi-scripts -wireless-regdb -iw \\
\t\t-kmod-qca-nss-drv-wifi-meshmgr
"""
    if "define Device/link_nn6000-v2" not in s:
        raise SystemExit("ERROR: Device/link_nn6000-v2 not found in ipq60xx.mk")
    if "-kmod-qca-nss-drv-wifi-meshmgr" not in s:
        s2 = s.replace(
            "define Device/link_nn6000-v2\n\t$(Device/link_nn6000-v1)\n\tDEVICE_MODEL := NN6000 v2\n",
            "define Device/link_nn6000-v2\n\t$(Device/link_nn6000-v1)\n\tDEVICE_MODEL := NN6000 v2\n" + wifi_block,
            1,
        )
        if s2 == s:
            raise SystemExit("ERROR: failed to patch link_nn6000-v2 device recipe")
        p.write_text(s2)
        print("patched: ipq60xx link_nn6000-v2 disable Wi-Fi packages")
    else:
        print("ok (already applied): ipq60xx Wi-Fi removal")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
