# Release Runbook (M0→Release)

## Prereqs
- Linux x86_64 VM (Ubuntu/Debian) with JDK 21, Android SDK/NDK, `appimagetool`, `makeself`, `fpm`/rpmbuild.
- Windows x64 VM with JDK 21 + WiX Toolset (or Inno) for `.msi/.exe`.
- Android device: B2 Ultra (arm64-v8a). Optional: armeabi-v7a device, x86_64 emulator.
- Network only for `fetch-bundles.sh`; build/signing steps run offline.

## 1) Pin
1. Edit `packaging/manifests/pins.lock.env` with exact versions/URLs/SHA256.
2. `./packaging/scripts/fetch-bundles.sh`
3. Unpack/rename into `packaging/bundles/` layout (see `packaging/bundles/README.md`).
4. Fill `packaging/manifests/SHA256SUMS` (real hashes). 
5. `./packaging/scripts/verify-bundles.sh` must PASS.

## 2) Build (Linux x64 VM)
```bash
export JAVA_HOME=/path/jdk21
./gradlew :vault:test :app-desktop:classes
./packaging/scripts/build-linux.sh x86_64
./packaging/scripts/build-linux.sh i686   # best-effort only
export ANDROID_HOME=/path/android-sdk
./packaging/scripts/build-android.sh
```

## 3) Build (Windows x64 VM)
```powershell
$env:JAVA_HOME="C:\jdk21"
powershell -ExecutionPolicy Bypass -File packaging\scripts\build-windows.ps1
```

## 4) Smoke
- Desktop: `./packaging/scripts/smoke-local.sh <test-url>` then follow `packaging/SMOKE_CHECKLIST.md`.
- Android B2 Ultra: `packaging/scripts/smoke-android.md`.

## 5) Sign / checksums
- Android: `apksigner sign --ks release.keystore dist/android/*.apk` + `apksigner verify`.
- Desktop: sign per OS policy (codesign/signtool/GPG) where available.
- `cd dist && sha256sum * > SHA256SUMS && cd -`

## 6) Publish gate
- All SMOKE_CHECKLIST items PASS for ship targets.
- `THIRD_PARTY_NOTICES/` complete. No plaintext leak. No floating deps.
