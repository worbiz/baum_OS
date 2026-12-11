#!/usr/bin/env bash
set -euo pipefail
# Builds Linux desktop distributions (run on matching arch host, or cross with matching JDK/ffmpeg).
# Requires: JDK 21, Gradle, bundled deps in packaging/bundles/linux-<arch>/
ARCH="${1:-x86_64}" # x86_64 | i686
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
BUNDLES="$ROOT/packaging/bundles/linux-$ARCH"
OUT="$ROOT/dist/linux-$ARCH"
mkdir -p "$OUT"

export JAVA_HOME="${JAVA_HOME:?set JDK 21}"
"$ROOT/gradlew" :app-desktop:packageDeb :app-desktop:packageRpm || true

# AppImage (requires appimagetool + jpackage app-image)
"$ROOT/gradlew" :app-desktop:packageUberJarForCurrentOS
APPDIR="$OUT/AppDir"
mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/lib/openvault" "$APPDIR/usr/share/applications"
cp "$ROOT/app-desktop/build/compose/jars/"*.jar "$APPDIR/usr/lib/openvault/" || true
# bundle jre + ffmpeg + yt-dlp + deno from $BUNDLES (offline)
[ -d "$BUNDLES/jre" ] && cp -r "$BUNDLES/jre" "$APPDIR/usr/lib/openvault/jre"
[ -d "$BUNDLES/bin" ] && cp -r "$BUNDLES/bin" "$APPDIR/usr/lib/openvault/bin"
cat > "$APPDIR/usr/bin/openvault-media" << 'RUN'
#!/usr/bin/env bash
HERE="$(dirname "$(readlink -f "$0")")/../lib/openvault"
export PATH="$HERE/bin:$HERE/jre/bin:$PATH"
export JAVA_HOME="$HERE/jre"
exec "$HERE/jre/bin/java" -Dfile.encoding=UTF-8 -jar "$HERE"/*.jar "$@"
RUN
chmod +x "$APPDIR/usr/bin/openvault-media"
cat > "$APPDIR/AppRun" << 'RUN'
#!/usr/bin/env bash
HERE="$(dirname "$(readlink -f "$0")")"
exec "$HERE/usr/bin/openvault-media" "$@"
RUN
chmod +x "$APPDIR/AppRun"
if command -v appimagetool >/dev/null 2>&1; then
  appimagetool "$APPDIR" "$OUT/OpenVaultMedia-$ARCH.AppImage"
fi

# .run self-extracting (offline)
if command -v makeself >/dev/null 2>&1; then
  makeself "$APPDIR" "$OUT/OpenVaultMedia-$ARCH.run" "OpenVault Media" ./AppRun
fi

echo "Linux artifacts in $OUT (deb/rpm via jpackage; AppImage/run when tools present). Bundle deps under $BUNDLES."
