# Android Smoke (B2 Ultra / arm64)

## Prep
1. Build signed APK with pinned ABI libs (`packaging/scripts/build-android.sh`).
2. Ensure `app-android/src/main/jniLibs/arm64-v8a/` contains `libffmpeg.so`, `libffprobe.so`, and yt-dlp engine binary/lib expected by `YtDlpEngineAdapter`.
3. Install: `adb install -r dist/android/*arm64-v8a*.apk`

## Smoke
- Launch -> init vault (passphrase) -> lock -> unlock wrong pass (fail) -> unlock correct.
- Download test URL (480-1280p) over network; confirm item appears.
- Play from vault.
- Convert to MP3 and OGG (320kbps/44.1kHz) -> both playable.
- Edit metadata field, reopen to confirm; strip metadata.
- Export one item to Download, one to Music; confirm visible in system players.
- Inspect `adb shell run-as io.opencode.vaultmedia ls files/vault/objects` -> only `.chk` files.
- Reboot app / lock: no plaintext copies outside vault/export targets.

## Capture
`adb logcat -s OpenVault,yt-dlp,ffmpeg` + screenshot of library + exported file properties.
