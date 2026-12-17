# baum_OS (VoidAmnesic Spec)

Spec- und Build-Artefakte für ein amnesisches Void-Linux-Live-System (runit, xbps), aus der technischen Spezifikation „VoidAmnesic".

> Dieses Repository enthält **ausschließlich** die ISO-Spec.
> Das zugehörige Kotlin-Projekt „OpenVault Media" liegt getrennt in
> [`worbiz/openvault-media`](https://github.com/worbiz/openvault-media).

## Inhalt
- `build-voidamnesic.sh` – Void-mklive-Build-Skript (x86_64, xz-komprimiertes SquashFS). Auf **Void Linux (oder Void-Build-Umgebung)** ausführen.
- `kernel-config.fragment` – Hinweis-Fragment (reiner C-Kernel, `CONFIG_RUST=n`, Hardening).
- `overlay/etc/nftables.conf` – nftables Default-Deny (OpenBSD-Pf-Logik).
- `overlay/etc/sysctl.d/99-openbsd-hardening.conf` – sysctl-Hardening.

## Build (empfohlen auf Void Linux)
Voraussetzungen (Host): `git`, `xbps`, `xz`, `squashfs-tools` (und üblicherweise Void-mklive-Abhängigkeiten).

```bash
chmod +x build-voidamnesic.sh
./build-voidamnesic.sh
```

Ausgabe: `voidamnesic-build/voidamnesic-YYYYMMDD.iso` (abhängig vom Datum/Script).
Das Build-Verzeichnis `voidamnesic-build/` ist über `.gitignore` ausgeschlossen.
Hinweis: ISO-Build ist ressourcenintensiv und benötigt Root-Rechte.

## Bekannte Abweichungen von der Ursprungs-Spec
- **`monero` entfällt** – es existiert kein `monero`-Paket in den Void-Repos; ein Eintrag in der Paketliste würde `xbps-install` und damit den gesamten Build abbrechen. (Verifiziert gegen `repo-default.voidlinux.org/current`.)
- **SquashFS-Blockgröße**: `mklive.sh` unterstützt bei `-s` nur den Kompressionstyp (`gzip|lzo|xz`). Die Spec-Werte `-b 1M -Xdict-size 1M` lassen sich über die Standard-CLI nicht übergeben und sind entfallen; die Kompression ist weiterhin `xz` (mklives Standard).
- **`brave` ist nicht in der Paketliste**, obwohl das Overlay Brave-Profile und Brave-Managed-Policies anlegt. Wer die Policies nutzen will, muss `brave` (oder `brave-bin`) ergänzen.

## Hinweis
Die Dateien stammen aus der bereitgestellten Spec. `mkiso.sh`-Optionen und Paketnamen wurden gegen den Stand von `void-linux/void-mklive` bzw. die Void-Repos geprüft; die Kernel-Build-Pipeline (`kernel-config.fragment`) bleibt unverändert ein manuelles Fragment ohne Anbindung an das Build-Skript.
