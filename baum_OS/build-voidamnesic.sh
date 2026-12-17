#!/usr/bin/env bash
# build-voidamnesic.sh - Amnesisches Void Linux Live-ISO (Tails-Ersatz)
# Voraussetzungen: Host mit Void Linux oder xbps-static + git + xz + squashfs-tools

set -euo pipefail

WORKDIR="$(pwd)/voidamnesic-build"
ARCH="x86_64"
REPO="https://repo-default.voidlinux.org/current"
ISO_NAME="voidamnesic-$(date +%Y%m%d).iso"
ROOTFS_OVERLAY="${WORKDIR}/overlay"

echo "[*] Initialisiere Build-Verzeichnis..."
mkdir -p "${WORKDIR}" "${ROOTFS_OVERLAY}/etc/nftables.conf.d" \
         "${ROOTFS_OVERLAY}/etc/sysctl.d" \
         "${ROOTFS_OVERLAY}/etc/skel/.config/brave-profiles" \
         "${ROOTFS_OVERLAY}/etc/runit/runsvdir/default"

# 1. void-mklive klonen
if [ ! -d "${WORKDIR}/void-mklive" ]; then
    git clone https://github.com/void-linux/void-mklive.git "${WORKDIR}/void-mklive"
fi

# 2. Paketliste (maximal schlank, 0% systemd, 0% KI vorinstalliert)
PACKAGES=(
    # Basis, Init & Sicherheit
    "base-minimal" "runit" "xbps" "nftables" "cryptsetup" "btrfs-progs"
    "squashfs-tools" "xz" "sudo" "bash" "coreutils" "util-linux"
    # Grafik & Desktop (XLibre + MATE Minimal)
    "xorg-minimal" "mate-desktop" "mate-panel" "mate-session-manager"
    "mate-terminal" "marco" "caja" "lightdm" "lightdm-gtk-greeter"
    # Anonymisierung & Proxies
    "tor" "i2pd" "proxychains-ng" "dnsmasq"
    # Kryptografie (Post-Quantum-fähiges GnuPG / OpenPGP)
    "gnupg" "pinentry-gtk"
    # Virtualisierung, Jails & Krypto (maximal schlank: ohne VirtualBox, Monero als CLI)
    "firejail" "monero"
)

# 3. Brave-Profile vorbereiten (I2P, Onion, Lokinet, IPFS) & KI radikal deaktivieren
for profile in i2p onion loki ipfs; do
    mkdir -p "${ROOTFS_OVERLAY}/etc/skel/.config/brave-profiles/${profile}"
done

mkdir -p "${ROOTFS_OVERLAY}/etc/brave/policies/managed"
cat <<'EOF' > "${ROOTFS_OVERLAY}/etc/brave/policies/managed/no-ai.json"
{
  "BraveAIChatEnabled": false,
  "BraveRewardsDisabled": true,
  "BraveWalletDisabled": true,
  "BraveVPNDisabled": 1,
  "BraveNewsDisabled": true,
  "BraveStatsPingEnabled": false,
  "BraveP3AEnabled": false
}
EOF

# 4. Proxychains für Tor/I2P vorkonfigurieren
cat <<'EOF' > "${ROOTFS_OVERLAY}/etc/proxychains.conf"
strict_chain
proxy_dns
remote_dns_subnet 224
tcp_read_time_out 15000
tcp_connect_time_out 8000
[ProxyList]
socks5 127.0.0.1 9050
socks5 127.0.0.1 4447
EOF

# 5. runit-Dienste aktivieren (kein systemd!)
for svc in tor i2pd nftables lightdm; do
    ln -sf "/etc/sv/${svc}" "${ROOTFS_OVERLAY}/etc/runit/runsvdir/default/${svc}"
done

# 6. Live-ISO mit xz-SquashFS-Kompression erstellen
echo "[*] Baue Live-ISO (${ISO_NAME}) mit xz-Kompression..."
cd "${WORKDIR}/void-mklive"
./mkiso.sh \
    -a "${ARCH}" \
    -r "${REPO}" \
    -p "${PACKAGES[*]}" \
    -I "${ROOTFS_OVERLAY}" \
    -S "-comp xz -b 1M -Xdict-size 1M" \
    -o "${WORKDIR}/${ISO_NAME}"

echo "[+] Fertig: ${WORKDIR}/${ISO_NAME}"
