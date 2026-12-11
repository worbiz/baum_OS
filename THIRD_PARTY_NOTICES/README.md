# Third-Party Notices (release bundle)

Include license/notice texts for every bundled component before distributing installers/APKs.

Required (when bundled):
- yt-dlp (Unlicense; source offers/build artifacts may include third-party components — review `THIRD_PARTY_LICENSES.txt` from the pinned yt-dlp release)
- FFmpeg / ffprobe (LGPL build selected; include build config + license texts; no GPL/nonfree components for default build)
- deno/node (if bundled as JS runtime)
- Python runtime (if used for yt-dlp on Android/targets that need it)
- JDK runtime (GPLv2+CE / vendor terms as applicable)
- BouncyCastle (MIT-like), Kotlin/Compose/AndroidX/Okio/SLF4J (Apache-2.0 etc.)

Store one file per component: `THIRD_PARTY_NOTICES/<component>-LICENSE.txt` and record version in `packaging/manifests/pins.lock.env`.
