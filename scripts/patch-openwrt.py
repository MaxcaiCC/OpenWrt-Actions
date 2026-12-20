#!/usr/bin/env python3
"""Apply local customizations to the mainline openwrt/openwrt source tree.

* Default LAN/router IP 192.168.1.1 -> 192.168.2.1 (preinit, config_generate)
* Disable Wi-Fi packages/firmware/modules for Link NN6000 v1/v2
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

    p = root / "target/linux/qualcommax/image/ipq60xx.mk"
    s = p.read_text()
    marker = "-wifi-disabled-nn6000v2"
    if marker not in s:
        old = "\tDEVICE_PACKAGES := ipq-wifi-link_nn6000 kmod-fs-f2fs f2fs-tools\n"
        new = (
            "\tDEVICE_PACKAGES := -ipq-wifi-link_nn6000 -ath11k-firmware-ipq6018 \\\n"
            "\t\t-kmod-ath11k -kmod-ath11k-ahb -kmod-ath11k-pci -kmod-ath \\\n"
            "\t\t-kmod-mac80211 -kmod-cfg80211 -hostapd-common -wpad-openssl \\\n"
            "\t\t-wpad-basic-mbedtls -wifi-scripts -wireless-regdb -iw \\\n"
            "\t\tkmod-fs-f2fs f2fs-tools # " + marker + "\n"
        )
        if old not in s:
            raise SystemExit("ERROR: NN6000 DEVICE_PACKAGES line not found")
        s = s.replace(old, new, 1)
        print("patched: ipq60xx NN6000 Wi-Fi removal")
    else:
        print("ok (already applied): ipq60xx NN6000 Wi-Fi removal")
    p.write_text(s)

    # dl_github_archive.py: honor GITHUB_TOKEN/GH_TOKEN for the GitHub API,
    # so unauthenticated rate limits (403) do not force the clone-then-pack
    # fallback whose tarball hash differs from the feed's pinned hash.
    p = root / "scripts/dl_github_archive.py"
    s = p.read_text()
    old = """        headers = {
            'Accept': 'application/vnd.github.v3+json',
            'User-Agent': 'OpenWrt',
        }
        req = urllib.request.Request(url, headers=headers)"""
    new = """        headers = {
            'Accept': 'application/vnd.github.v3+json',
            'User-Agent': 'OpenWrt',
        }
        gh_token = os.environ.get('GITHUB_TOKEN') or os.environ.get('GH_TOKEN')
        if gh_token:
            headers['Authorization'] = 'Bearer ' + gh_token
        req = urllib.request.Request(url, headers=headers)"""
    if "gh_token = os.environ.get" in s:
        print("ok (already applied): dl_github_archive token support")
    elif old not in s:
        raise SystemExit("ERROR: dl_github_archive headers pattern not found")
    else:
        s = s.replace(old, new, 1)
        p.write_text(s)
        print("patched: dl_github_archive token support")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
