#!/usr/bin/env bash
# build-voidamnesic.sh - Amnesisches Void Linux Live-ISO (Tails-Ersatz)
# Voraussetzungen: Host mit Void Linux oder xbps-static + git + xz + squashfs-tools
#
# HINWEIS zur Optionen-Übergabe (B1):
#   mkiso.sh kennt NUR -a/-b/-d/-t/-r/-h/-V und beendet bei jeder anderen
#   Option mit usage + Exit 1. -p/-I/-s/-o sind mklive.sh-Optionen und müssen
#   nach dem `--`-Trenner stehen, sonst wird das Skript nie ausgeführt.
#   mklive.sh hängt mehrfach angegebene -p/-I/-S an (append), -o gewinnt
#   (letzte Zuweisung), daher ist die Übergabe nach `--` unkritisch.

set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
WORKDIR="${SCRIPT_DIR}/voidamnesic-build"
ARCH="x86_64"
REPO="https://repo-default.voidlinux.org/current"
ISO_NAME="voidamnesic-$(date +%Y%m%d).iso"
ROOTFS_OVERLAY="${WORKDIR}/overlay"

echo "[*] Initialisiere Build-Verzeichnis..."
mkdir -p "${WORKDIR}" "${ROOTFS_OVERLAY}/etc/skel/.config/brave-profiles" \
         "${ROOTFS_OVERLAY}/etc/runit/runsvdir/default"

# 0. Repo-Overlay (nftables + sysctl-Härtung) ins Build-Overlay übernehmen.
#    OHNE diesen Schritt landen die Härtungsdateien nie im ISO-Image (B3).
cp -a "${SCRIPT_DIR}/overlay/." "${ROOTFS_OVERLAY}/"

# 1. void-mklive klonen
if [ ! -d "${WORKDIR}/void-mklive" ]; then
    git clone https://github.com/void-linux/void-mklive.git "${WORKDIR}/void-mklive"
fi

# 2. Paketliste (maximal schlank, 0% systemd, 0% KI vorinstalliert)
#    Hinweis: "monero" entfaellt, es existiert kein solches Paket in den
#    Void-Repos (sonst bricht xbps-install den Build ab).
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
    # Jails (maximal schlank: ohne VirtualBox, ohne Krypto-Wallet - kein monero-Paket)
    "firejail"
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
#    Symlinks werden nach dem Paket-Install von mklive ueber -I kopiert.
for svc in tor i2pd nftables lightdm; do
    ln -sf "/etc/sv/${svc}" "${ROOTFS_OVERLAY}/etc/runit/runsvdir/default/${svc}"
done

# 6. Live-ISO mit xz-SquashFS-Kompression erstellen
#    Alle mklive.sh-Optionen nach `--` (siehe Kopf-Hinweis).
#    -s xz  = SquashFS-Kompression. mklive.sh unterstuetzt hier NUR den
#             Kompressionstyp (gzip|lzo|xz); die bisherigen Flags
#             "-b 1M -Xdict-size 1M" sind keine gueltigen -s-Argumente und
#             wuerden mklive.sh zum Abbruch bringen (B2).
echo "[*] Baue Live-ISO (${ISO_NAME}) mit xz-Kompression..."
cd "${WORKDIR}/void-mklive"
./mkiso.sh \
    -a "${ARCH}" \
    -r "${REPO}" \
    -- \
    -p "${PACKAGES[*]}" \
    -I "${ROOTFS_OVERLAY}" \
    -s xz \
    -o "${WORKDIR}/${ISO_NAME}"

echo "[+] Fertig: ${WORKDIR}/${ISO_NAME}"
