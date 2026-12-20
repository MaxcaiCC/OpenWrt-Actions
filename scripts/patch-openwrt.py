#!/usr/bin/env python3
"""Apply local customizations to the VIKINGYFY/immortalwrt owrt source tree.

* Default LAN/router IP 192.168.1.1 -> 192.168.2.1 (and .255 broadcast)
* Disable Wi-Fi packages/firmware/modules for Link NN6000 v2
"""
import pathlib
import sys


def replace_assert(s, old, new, label):
    if new in s:
        print(f"ok (already applied): {label}")
        return s
    if old not in s:
        raise SystemExit(f"ERROR: pattern not found for {label}: {old[:80]!r}")
    print(f"patched: {label}")
    return s.replace(old, new, 1)


def main():
    root = pathlib.Path(sys.argv[1])

    p = root / "package/base-files/Makefile"
    s = p.read_text()
    s = replace_assert(s,
        'pi_ip=$(if $(CONFIG_TARGET_PREINIT_IP),$(CONFIG_TARGET_PREINIT_IP),"192.168.1.1")',
        'pi_ip=$(if $(CONFIG_TARGET_PREINIT_IP),$(CONFIG_TARGET_PREINIT_IP),"192.168.2.1")',
        "base-files preinit pi_ip")
    s = replace_assert(s,
        'pi_broadcast=$(if $(CONFIG_TARGET_PREINIT_BROADCAST),$(CONFIG_TARGET_PREINIT_BROADCAST),"192.168.1.255")',
        'pi_broadcast=$(if $(CONFIG_TARGET_PREINIT_BROADCAST),$(CONFIG_TARGET_PREINIT_BROADCAST),"192.168.2.255")',
        "base-files preinit pi_broadcast")
    s = replace_assert(s,
        'json_add_string ipaddr $(if $(CONFIG_TARGET_PREINIT_IP),$(CONFIG_TARGET_PREINIT_IP),"192.168.1.1")',
        'json_add_string ipaddr $(if $(CONFIG_TARGET_PREINIT_IP),$(CONFIG_TARGET_PREINIT_IP),"192.168.2.1")',
        "base-files 99-lan-ip fallback")
    p.write_text(s)

    p = root / "package/base-files/files/bin/config_generate"
    s = p.read_text()
    s = replace_assert(s, 'lan) ipad=${ipaddr:-"192.168.1.1"} ;;',
                       'lan) ipad=${ipaddr:-"192.168.2.1"} ;;',
                       "config_generate LAN default IP")
    p.write_text(s)

    p = root / "package/base-files/image-config.in"
    s = p.read_text()
    s = replace_assert(s,
        'prompt "IP address for preinit network messages" if PREINITOPT\n\tdefault "192.168.1.1"',
        'prompt "IP address for preinit network messages" if PREINITOPT\n\tdefault "192.168.2.1"',
        "image-config PREINIT_IP default")
    s = replace_assert(s,
        'prompt "Broadcast address for preinit network messages" if PREINITOPT\n\tdefault "192.168.1.255"',
        'prompt "Broadcast address for preinit network messages" if PREINITOPT\n\tdefault "192.168.2.255"',
        "image-config PREINIT_BROADCAST default")
    p.write_text(s)

    p = root / "target/linux/qualcommax/image/ipq60xx.mk"
    s = p.read_text()
    marker = "-wifi-disabled-nn6000v2"
    if marker in s:
        print("ok (already applied): ipq60xx Wi-Fi removal")
        return 0
    lines = s.splitlines(True)
    out = []
    inserted = False
    for line in lines:
        out.append(line)
        if not inserted and line.strip() == "define Device/link_nn6000-v2":
            out.append("\tDEVICE_PACKAGES := -ipq-wifi-link_nn6000 -ath11k-firmware-ipq6018 \\\n")
            out.append("\t\t-kmod-ath11k -kmod-ath11k-ahb -kmod-ath11k-pci -kmod-ath \\\n")
            out.append("\t\t-kmod-mac80211 -kmod-cfg80211 -hostapd-common -wpad-openssl \\\n")
            out.append("\t\t-wifi-scripts -wireless-regdb -iw # " + marker + "\n")
            inserted = True
    if not inserted:
        raise SystemExit("ERROR: Device/link_nn6000-v2 not found")
    p.write_text("".join(out))
    print("patched: ipq60xx NN6000 v2 Wi-Fi removal")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
