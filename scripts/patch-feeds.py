#!/usr/bin/env python3
"""Patch feed Makefiles after `./scripts/feeds install -a`.

1. feeds/nikki: remove the CONFLICTS between mihomo-meta and mihomo-alpha
   (kconfig recursive dependency) and pin the mihomo-meta source tarball hash.
2. feeds/packages/net/adguardhome: keep only the AdGuardHome binary and its
   capabilities file; the LuCI app (MinimaxFlora/luci-app-adguardhome) manages
   the service, config and init scripts itself.
"""
import pathlib
import re
import sys


def main() -> int:
    root = pathlib.Path(sys.argv[1])

    # --- nikki mihomo variants -------------------------------------------
    meta_hash = "fa3601c3d6648add7a9c78302e5d297781306b13d05302ad4ddc9f29b98357a3"
    for name in ("mihomo-meta", "mihomo-alpha"):
        p = root / "feeds" / "nikki" / name / "Makefile"
        if not p.exists():
            print(f"WARN: {p} not found")
            continue
        s = p.read_text()
        s2 = re.sub(r"^\s*CONFLICTS:=mihomo-(?:meta|alpha)\s*\n", "", s, flags=re.M)
        if name == "mihomo-meta":
            s2 = re.sub(
                r"^PKG_MIRROR_HASH:=.*$",
                f"PKG_MIRROR_HASH:={meta_hash}",
                s2,
                count=1,
                flags=re.M,
            )
        if s2 != s:
            p.write_text(s2)
            print(f"patched {p}")
        else:
            print(f"ok (already patched or unchanged) {p}")

    # --- adguardhome core package ----------------------------------------
    p = root / "feeds" / "packages" / "net" / "adguardhome" / "Makefile"
    if not p.exists():
        print(f"ERROR: {p} not found", file=sys.stderr)
        return 1
    s = p.read_text()
    s2 = re.sub(
        r"define Package/adguardhome/conffiles\n.*?\nendef\n\n",
        "",
        s,
        count=1,
        flags=re.S,
    )
    new_install = """define Package/adguardhome/install
\t$(call GoPackage/Package/Install/Bin,$(1))
\t$(INSTALL_DIR) $(1)/etc/capabilities
\t$(INSTALL_CONF) ./files/adguardhome.json $(1)/etc/capabilities/adguardhome.json
endef"""
    s3 = re.sub(
        r"define Package/adguardhome/install\n.*?\nendef",
        new_install,
        s2,
        count=1,
        flags=re.S,
    )
    if s3 == s or "adguardhome.init" in s3:
        print("ERROR: failed to strip adguardhome core package service files", file=sys.stderr)
        return 1
    if s3 != s:
        p.write_text(s3)
        print(f"patched {p}")
    else:
        print("ok adguardhome")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
