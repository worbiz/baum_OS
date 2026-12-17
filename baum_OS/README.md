# baum_OS (VoidAmnesic Spec)

Spec- und Build-Artefakte für ein amnesisches Void-Linux-Live-System (runit, xbps), aus der technischen Spezifikation „VoidAmnesic“.

## Inhalt
- `build-voidamnesic.sh` – Void-mklive-Build-Skript (x86_64, xz-komprimiertes SquashFS). Auf **Void Linux (oder Void-Build-Umgebung)** ausführen.
- `kernel-config.fragment` – Hinweis-Fragment (reiner C-Kernel, `CONFIG_RUST=n`, Hardening).
- `overlay/etc/nftables.conf` – nftables Default-Deny (OpenBSD-Pf-Logik).
- `overlay/etc/sysctl.d/99-openbsd-hardening.conf` – sysctl-Hardening.

## Build (empfohlen auf Void Linux)
Voraussetzungen (Host): `git`, `xbps`, `xz`, `squashfs-tools` (und üblicherweise Void-mklive-Abhängigkeiten).

```bash
cd baum_OS
chmod +x build-voidamnesic.sh
./build-voidamnesic.sh
```

Ausgabe: `voidamnesic-build/voidamnesic-YYYYMMDD.iso` (abhängig von Datum/Script). Hinweis: ISO-Build ist ressourcenintensiv und gehört nicht in diese PRoot/Android-Umgebung.

## Auf GitHub „laden“ (Plan)
1. In diesem Verzeichnis (oder Repo-Root) Git initialisieren, falls noch nicht geschehen:
   ```bash
   git init
   git add baum_OS
   git commit -m "Add baum_OS VoidAmnesic build spec"
   ```
2. Remote setzen (Beispiel):
   ```bash
   git remote add origin <DEIN_GITHUB_REPO_URL>
   git branch -M main
   git push -u origin main
   ```
3. Auth: SSH-Key oder `gh auth login` / Token je nach Setup. ISO-Dateien sollten i. d. R. **nicht** ins Repo (stattdessen GitHub Release/Artefakt-Storage).

## Hinweis
Die Dateien sind 1:1 aus der bereitgestellten Spec übernommen/abgeleitet. Vor Produktion prüfen: Paketnamen (z. B. `firejail`, `monero`, Brave-Pakete/Namen in Void-Repos), `mkiso.sh`-Optionen deiner `void-mklive`-Version, Kernel-Build-Pipeline.
