#!/bin/ksh
# build_openbsd_amnesic.sh
# Minimalistisches, gehaertetes OpenBSD-Live-System (Amnesic/Tails-Konzept).
# Ausfuehren als root auf einem OpenBSD-Host derselben Version/Architektur.
#
# Verwendung:
#   ./build_openbsd_amnesic.sh [-y] <image.img|sd1>
#
# Umgebung:
#   IMG_SIZE=8G ROOT_SIZE=2.5G SWAP_SIZE=512M PERSIST_SIZE=4G
#   KDF_ROUNDS=524288 INSTALL_PKGS=1
#   PKGS="..." OPT_PKGS="..." LIVE_PASS_HASH="..."
#   BOOT_DISK=sd1   # Geraetename des Ziels beim Booten (fuer fstab)
#
set -euo pipefail
PATH="/sbin:/usr/sbin:/bin:/usr/bin:/usr/local/sbin:/usr/local/bin:${PATH:-}"

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)

die() { echo "[-] $*" >&2; exit 1; }
log() { echo "[+] $*"; }

FORCE=0
if [ "${1:-}" = "-y" ]; then
	FORCE=1
	shift
fi
TARGET="${1:-}"
[ -n "$TARGET" ] || { echo "Verwendung: $0 [-y] <image.img|sd1>"; exit 1; }

[ "$(uname -s)" = "OpenBSD" ] || die "Dieses Skript muss auf OpenBSD laufen."
[ "$(id -u)" -eq 0 ] || die "Dieses Skript muss als root laufen."
[ -d "${SCRIPT_DIR}/overlay" ] || die "overlay/ fehlt neben dem Skript."

ARCH=$(uname -m)
OPENBSD_VER=$(uname -r)
VER_SHORT="${OPENBSD_VER%.*}${OPENBSD_VER#*.}"
MIRROR="${MIRROR:-https://cdn.openbsd.org/pub/OpenBSD/${OPENBSD_VER}/${ARCH}}"
WORKDIR="${WORKDIR:-/tmp/obsd_live_build}"
MNT_ROOT="${WORKDIR}/mnt_root"
LIVE_USER="anon"
ROOT_SIZE="${ROOT_SIZE:-2.5G}"
SWAP_SIZE="${SWAP_SIZE:-512M}"
PERSIST_SIZE="${PERSIST_SIZE:-4G}"
IMG_SIZE="${IMG_SIZE:-8G}"
KDF_ROUNDS="${KDF_ROUNDS:-524288}"
INSTALL_PKGS="${INSTALL_PKGS:-1}"
PKGS="${PKGS:-tor i2pd proxychains-ng gnupg neomutt restic fluxbox openbox i3}"
OPT_PKGS="${OPT_PKGS:-thunderbird tor-browser wireguard-tools kubo monero pinentry-gtk2 lokinet headscale frp briar cwtch hax crush-cli sysjail}"

size_to_sectors() {
	awk -v s="$1" 'BEGIN {
		if (s ~ /^[0-9]+$/) { print s; exit }
		if (s ~ /[kK]$/) { sub(/[kK]$/, "", s); printf "%.0f\n", s * 1024 / 512; exit }
		if (s ~ /[mM]$/) { sub(/[mM]$/, "", s); printf "%.0f\n", s * 1024 * 1024 / 512; exit }
		if (s ~ /[gG]$/) { sub(/[gG]$/, "", s); printf "%.0f\n", s * 1024 * 1024 * 1024 / 512; exit }
		print "0"
	}'
}

ROOT_SECTORS=$(size_to_sectors "$ROOT_SIZE")
SWAP_SECTORS=$(size_to_sectors "$SWAP_SIZE")
PERSIST_SECTORS=$(size_to_sectors "$PERSIST_SIZE")
[ "$ROOT_SECTORS" -gt 0 ] || die "Ungueltige ROOT_SIZE: ${ROOT_SIZE}"
[ "$SWAP_SECTORS" -gt 0 ] || die "Ungueltige SWAP_SIZE: ${SWAP_SIZE}"
[ "$PERSIST_SECTORS" -gt 0 ] || die "Ungueltige PERSIST_SIZE: ${PERSIST_SIZE}"

case "$TARGET" in
/dev/*) TARGET="${TARGET#/dev/}" ;;
esac

if [ -c "/dev/${TARGET}" ]; then
	IMAGE_MODE=0
	DISK="$TARGET"
else
	IMAGE_MODE=1
	IMG_PATH="$TARGET"
fi

if [ "$IMAGE_MODE" -eq 1 ]; then
	BOOT_DISK="${BOOT_DISK:-sd1}"
else
	BOOT_DISK="${BOOT_DISK:-${DISK}}"
fi

if [ "$IMAGE_MODE" -eq 0 ]; then
	ROOT_DISK=$(df / | awk 'NR==2 {print $1}' | sed 's#^/dev/##; s/[a-p]$//')
	[ "$DISK" != "$ROOT_DISK" ] || die "Ziel /dev/${DISK} ist das Root-Disk."
	if [ "$FORCE" -ne 1 ]; then
		echo "WARNUNG: /dev/${DISK} wird vollstaendig ueberschrieben."
		printf 'Zum Fortfahren YES eingeben: '
		read -r ANSWER
		[ "$ANSWER" = "YES" ] || die "Abgebrochen."
	fi
fi

mkdir -p "$WORKDIR/sets"
if mount | grep -q " on ${MNT_ROOT} "; then
	umount "$MNT_ROOT"
fi
rm -rf "$MNT_ROOT"
mkdir -p "$MNT_ROOT"

VND=""
cleanup() {
	set +e
	if mount | grep -q " on ${MNT_ROOT} "; then
		umount "$MNT_ROOT"
	fi
	if [ -n "$VND" ]; then
		vnconfig -u "$VND"
	fi
}
trap cleanup EXIT INT TERM

if [ "$IMAGE_MODE" -eq 1 ]; then
	if [ ! -e "$IMG_PATH" ]; then
		log "Erzeuge Image ${IMG_PATH} (${IMG_SIZE})..."
		truncate -s "$IMG_SIZE" "$IMG_PATH"
	fi
	NEED_BYTES=$(((64 + ROOT_SECTORS + SWAP_SECTORS + PERSIST_SECTORS) * 512))
	FILE_BYTES=$(stat -f %z "$IMG_PATH")
	[ "$FILE_BYTES" -ge "$NEED_BYTES" ] || die "Image ist zu klein (${FILE_BYTES} < ${NEED_BYTES} Bytes)."
	VND=$(for n in 0 1 2 3 4 5 6 7 8 9; do
		if vnconfig -l 2>/dev/null | grep -q "^vnd${n}: not in use"; then
			echo "vnd${n}"
			break
		fi
	done)
	[ -n "$VND" ] || die "Kein freies vnd(4)-Geraet gefunden."
	vnconfig "$VND" "$IMG_PATH"
	DISK="$VND"
	log "Image ${IMG_PATH} als /dev/${DISK} eingebunden."
fi

log "Lade OpenBSD ${OPENBSD_VER}-Sets von ${MIRROR}..."
SETS="base${VER_SHORT}.tgz comp${VER_SHORT}.tgz man${VER_SHORT}.tgz xbase${VER_SHORT}.tgz xshare${VER_SHORT}.tgz xfont${VER_SHORT}.tgz xserv${VER_SHORT}.tgz bsd bsd.mp"
for s in $SETS; do
	if [ ! -s "$WORKDIR/sets/$s" ]; then
		log "  ${s}"
		ftp -o "$WORKDIR/sets/$s" "$MIRROR/$s" || die "Download ${s} fehlgeschlagen."
	fi
done
if [ ! -s "$WORKDIR/sets/SHA256.sig" ]; then
	ftp -o "$WORKDIR/sets/SHA256.sig" "$MIRROR/SHA256.sig" || die "Download SHA256.sig fehlgeschlagen."
fi
( cd "$WORKDIR/sets" && signify -C -p "/etc/signify/openbsd-${VER_SHORT}-base.pub" -x SHA256.sig ) ||
	die "Signaturpruefung fehlgeschlagen."

log "Partitioniere /dev/${DISK} (GPT)..."
fdisk -iy -g "$DISK"
TOTAL_SECTORS=$(disklabel "$DISK" 2>/dev/null | awk '/total sectors:/ {print $3; exit}')
[ -n "$TOTAL_SECTORS" ] || die "Konnte Gesamtzahl der Sektoren nicht ermitteln."
ROOT_OFF=64
SWAP_OFF=$((ROOT_OFF + ROOT_SECTORS))
PERSIST_OFF=$((SWAP_OFF + SWAP_SECTORS))
PERSIST_END=$((PERSIST_OFF + PERSIST_SECTORS))
[ "$PERSIST_END" -le "$TOTAL_SECTORS" ] ||
	die "Ziel zu klein: ${PERSIST_END} > ${TOTAL_SECTORS} Sektoren."
disklabel -E "$DISK" <<EOF
a a ${ROOT_OFF} ${ROOT_SECTORS} 4.2BSD
a b ${SWAP_OFF} ${SWAP_SECTORS} swap
a d ${PERSIST_OFF} ${PERSIST_SECTORS} RAID
w
q
EOF

log "Erzeuge Root-Dateisystem..."
newfs -b 16384 -f 2048 "/dev/r${DISK}a"

log "Erzeuge softraid-CRYPTO-Partition (AES-256-XTS, KDF ${KDF_ROUNDS})..."
BEFORE_DISKS=$(sysctl -n hw.disknames)
bioctl -c C -r "$KDF_ROUNDS" -l "/dev/${DISK}d" softraid0 || die "bioctl fehlgeschlagen."
CRYPTO_DEV=""
for _ in 1 2 3 4 5 6 7 8 9 10; do
	CRYPTO_DEV=$(bioctl softraid0 2>/dev/null | awk '/CRYPTO/ {print $NF; exit}')
	case "$CRYPTO_DEV" in
	sd*) break ;;
	*) CRYPTO_DEV="" ;;
	esac
	sleep 1
done
if [ -z "$CRYPTO_DEV" ]; then
	AFTER_DISKS=$(sysctl -n hw.disknames)
	BEFORE_LIST=$(echo "$BEFORE_DISKS" | tr ',' '\n' | sed 's/:.*//')
	for _d in $(echo "$AFTER_DISKS" | tr ',' '\n' | sed 's/:.*//'); do
		if ! echo "$BEFORE_LIST" | grep -qx "$_d"; then
			CRYPTO_DEV="$_d"
			break
		fi
	done
fi
[ -n "$CRYPTO_DEV" ] || die "Crypto-Volume konnte nicht ermittelt werden."
log "Crypto-Volume: /dev/${CRYPTO_DEV}"
newfs -b 16384 -f 2048 "/dev/r${CRYPTO_DEV}a"

log "Mounte Root-Dateisystem..."
mount "/dev/${DISK}a" "$MNT_ROOT"

for s in base comp man xbase xshare xfont xserv; do
	log "Entpacke ${s}${VER_SHORT}.tgz..."
	tar -xphf "$WORKDIR/sets/${s}${VER_SHORT}.tgz" -C "$MNT_ROOT"
done

cp "$WORKDIR/sets/bsd" "$MNT_ROOT/bsd"
chmod 755 "$MNT_ROOT/bsd"
if [ -f "$WORKDIR/sets/bsd.mp" ]; then
	cp "$WORKDIR/sets/bsd.mp" "$MNT_ROOT/bsd.mp"
	chmod 755 "$MNT_ROOT/bsd.mp"
fi
cp /usr/mdec/boot "$MNT_ROOT/boot"
chmod 755 "$MNT_ROOT/boot"

log "Erzeuge Geraetedateien..."
( cd "$MNT_ROOT/dev" && ./MAKEDEV all )

if [ "$INSTALL_PKGS" -eq 1 ]; then
	log "Installiere Pakete..."
	echo "https://cdn.openbsd.org/pub/OpenBSD/${OPENBSD_VER}/packages/${ARCH}/" >"$MNT_ROOT/etc/installurl"
	if [ -f /etc/resolv.conf ]; then
		cp /etc/resolv.conf "$MNT_ROOT/etc/resolv.conf"
	fi
	chroot "$MNT_ROOT" /usr/sbin/pkg_add -I $PKGS || die "Paketinstallation fehlgeschlagen."
	for p in $OPT_PKGS; do
		chroot "$MNT_ROOT" /usr/sbin/pkg_add -I "$p" ||
			log "Optionales Paket nicht verfuegbar: ${p}"
	done
	rm -f "$MNT_ROOT/etc/resolv.conf"
	mkdir -p "$MNT_ROOT/usr/local/share/amnesic"
	if [ -d "$MNT_ROOT/var/db/pkg" ]; then
		cp -Rp "$MNT_ROOT/var/db/pkg" "$MNT_ROOT/usr/local/share/amnesic/pkgdb"
	fi
fi

log "Kopiere Overlay..."
cp -Rp "$SCRIPT_DIR/overlay/." "$MNT_ROOT/"

for p in i2p onion loki ipfs; do
	mkdir -p "$MNT_ROOT/etc/skel/.config/helium-profiles/${p}"
done
echo amnesic >"$MNT_ROOT/etc/myname"
mkdir -p "$MNT_ROOT/persist"

cat >"$MNT_ROOT/etc/fstab" <<EOF
/dev/${BOOT_DISK}a / ffs ro 1 1
/dev/${BOOT_DISK}b none swap sw
EOF

echo "permit persist keepenv ${LIVE_USER} as root" >"$MNT_ROOT/etc/doas.conf"
chmod 600 "$MNT_ROOT/etc/doas.conf"

log "Lege Benutzer ${LIVE_USER} an..."
if [ -n "${LIVE_PASS_HASH:-}" ]; then
	chroot "$MNT_ROOT" /usr/sbin/useradd -m -s /bin/ksh -G wheel -p "$LIVE_PASS_HASH" "$LIVE_USER"
else
	chroot "$MNT_ROOT" /usr/sbin/useradd -m -s /bin/ksh -G wheel "$LIVE_USER"
fi
chmod 700 "$MNT_ROOT/home/${LIVE_USER}/.gnupg" 2>/dev/null || true

sync
log "Unmounte Root-Dateisystem..."
umount "$MNT_ROOT"

log "Installiere Bootloader..."
installboot -v "$DISK" || die "installboot fehlgeschlagen."

if [ "$IMAGE_MODE" -eq 1 ]; then
	vnconfig -u "$VND"
	VND=""
	sync
	log "Fertig: ${IMG_PATH}"
else
	sync
	log "Fertig: /dev/${DISK}"
fi
