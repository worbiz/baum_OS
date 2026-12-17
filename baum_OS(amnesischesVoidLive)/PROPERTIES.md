# baum_OS — Eigenschaften (Spec/Repo-Stand)

## Ziel/Name
- Projektname im Repo: `baum_OS` (technische Spec: „VoidAmnesic Live-OS“).
- Konzept: amnesisches Void-Linux-Live-System nach Tails-Prinzip, Fokus auf Minimalität und Härtung (runit/xbps, kein systemd laut Ziel).

## Plattform & Build
- Basis: Void Linux, Init `runit`, Paketmanager `xbps` (kein systemd im Zielsystem).
- Architektur (Script): `x86_64`.
- Build-Tooling: `void-mklive` (wird im Script geklont, falls nicht vorhanden).
- Build-Host: empfohlen Void Linux (oder Void-Build-Umgebung); ISO-Build ist ressourcenintensiv.
- Script: `build-voidamnesic.sh`
- Workdir (Script): `./voidamnesic-build`
- Overlay (Script): `./voidamnesic-build/overlay` — wird via `cp -a overlay/.` aus dem Repo befüllt und per `mklive.sh -I` ins Rootfs kopiert (nftables + sysctl landen dadurch tatsächlich im Image)
- Repo-URL im Script: `https://repo-default.voidlinux.org/current`
- ISO-Name (Script): `voidamnesic-YYYYMMDD.iso`
- SquashFS-Kompression (Script): `xz` (via `mklive.sh -s xz`; `-s` akzeptiert nur den Typ `gzip|lzo|xz`, Block-/Dict-Größe aus der Spec entfallen)

## Paketset (aus build-voidamnesic.sh)
- Basis/Sicherheit: `base-minimal`, `runit`, `xbps`, `nftables`, `cryptsetup`, `btrfs-progs`, `squashfs-tools`, `xz`, `sudo`, `bash`, `coreutils`, `util-linux`
- Desktop/Grafik: `xorg-minimal`, `mate-desktop`, `mate-panel`, `mate-session-manager`, `mate-terminal`, `marco`, `caja`, `lightdm`, `lightdm-gtk-greeter`
- Anonymisierung/Proxy: `tor`, `i2pd`, `proxychains-ng`, `dnsmasq`
- Kryptografie: `gnupg`, `pinentry-gtk`
- Isolation (schlank): `firejail`. **`monero` entfällt** – kein `monero`-Paket in den Void-Repos (sonst bricht `xbps-install` den Build ab).
- Ziel: keine vorinstallierten KI-Pakete; Brave-Telemetrie/KI in Policies deaktiviert (siehe unten).

## Overlay-Dateien (im Repo)
- `overlay/etc/nftables.conf` — nftables, Default-Deny (OpenBSD-Pf-ähnliche Logik)
  - `input` drop; erlaubt `lo`, `ct state established,related`; drop invalid.
  - `forward` drop.
  - `output` drop; erlaubt `lo`, `established,related`.
  - Erlaubt ausgehend (nach Datei): `meta skuid "tor"` TCP `80,443,9001,9030`; `meta skuid "i2pd"` TCP/UDP `1-65535`; DHCP UDP `67,68`; sonst `counter drop`.
- `overlay/etc/sysctl.d/99-openbsd-hardening.conf`
  - `kernel.kptr_restrict=2`, `kernel.dmesg_restrict=1`, `kernel.unprivileged_bpf_disabled=1`, `kernel.yama.ptrace_scope=2`
  - `net.ipv4.conf.all.rp_filter=1`, keine ICMP-Redirects (`accept_redirects=0`, `send_redirects=0`)
  - IPv6 deaktiviert (`net.ipv6.conf.all.disable_ipv6=1`, `net.ipv6.conf.default.disable_ipv6=1`)
- Brave-Profile-Verzeichnisse (angelegt): `overlay/etc/skel/.config/brave-profiles/{i2p,onion,loki,ipfs}`
- Brave Managed Policy: `overlay/etc/brave/policies/managed/no-ai.json` (u. a. `BraveAIChatEnabled=false`, Rewards/Wallet/VPN/News/Stats/P3A deaktiviert)
- Proxychains: `overlay/etc/proxychains.conf` (`strict_chain`, `proxy_dns`, SOCKS5 `127.0.0.1:9050` und `127.0.0.1:4447`)
- runit-Enablement (Symlinks): `overlay/etc/runit/runsvdir/default/{tor,i2pd,nftables,lightdm}`

## Kernel-Hinweis
- `kernel-config.fragment` (Auszug): `CONFIG_RUST=n`, Signierung/Module, Hardening-Flags (u. a. YAMA, Hardened Usercopy, Init-on-alloc/free, SLAB-Hardening, Page Table Isolation, `KEXEC=n`, `HIBERNATION=n`, `USER_NS=y`). Keine vollständige Kernel-.config im Repo.

## Persistenz (laut Spec, nicht vollständig im Repo abgebildet)
- Konzept: LUKS2 (Argon2id, AES-XTS-512) + Btrfs (zstd), Subvolumes für z. B. GnuPG/Monero/Thunderbird/Jails (siehe ursprüngliche Spezifikation).

## GitHub
- Remote (bekannt): `https://github.com/worbiz/baum_OS.git` (Branch `main`).
