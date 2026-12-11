#!/usr/bin/env bash
set -euo pipefail
# Desktop E2E smoke helper (Linux/Windows Git Bash). Runs app + prints manual checklist.
# Usage:
#   export JAVA_HOME=... YTDLP_PATH=... FFMPEG_PATH=... FFMPEG_DIR=...
#   ./packaging/scripts/smoke-local.sh [https://test-url]
URL="${1:-https://www.youtube.com/watch?v=jNQXAC9IVRw}"
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GRADLE="$ROOT/gradlew"; [ -x "$GRADLE" ] || GRADLE="gradle"

echo "== preflight =="
command -v "${JAVA_HOME:?set JAVA_HOME}/bin/java" >/dev/null
[ -x "${YTDLP_PATH:?set YTDLP_PATH}" ] || { echo "YTDLP_PATH missing: $YTDLP_PATH"; exit 1; }
[ -x "${FFMPEG_PATH:?set FFMPEG_PATH (ffmpeg binary)}" ] || { echo "FFMPEG_PATH missing: $FFMPEG_PATH"; exit 1; }
FFPROBE="${FFMPEG_DIR:-$(dirname "$FFMPEG_PATH")}/ffprobe"
[ -x "$FFPROBE" ] || echo "WARN: ffprobe not found at $FFPROBE (set FFMPEG_DIR)"
"$YTDLP_PATH" --version || true
"$FFMPEG_PATH" -version | head -1 || true

echo "== build =="
(cd "$ROOT" && "$GRADLE" :vault:test :app-desktop:classes --console=plain)

echo "== launch (manual smoke) =="
echo "URL to test: $URL"
echo "Run the app and execute packaging/SMOKE_CHECKLIST.md sections 2-7."
echo "Starting desktop app..."
(cd "$ROOT" && "$GRADLE" :app-desktop:run --console=plain)
