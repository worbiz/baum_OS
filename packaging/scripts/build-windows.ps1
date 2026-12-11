# Builds Windows x64 installers (run on Windows with JDK 21 + WiX/Inno).
$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Bundles = Join-Path $Root "packaging\bundles\windows-x64"
$Out = Join-Path $Root "dist\windows-x64"
New-Item -ItemType Directory -Force -Path $Out | Out-Null

# jpackage produces .exe/.msi; bundle ffmpeg/yt-dlp/deno into app image resource dir.
& "$Root\gradlew.bat" ":app-desktop:packageExe" ":app-desktop:packageMsi"
Copy-Item "$Root\app-desktop\build\compose\binaries\main\*" $Out -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Windows artifacts in $Out. Place pinned ffmpeg/yt-dlp/python-runtime in $Bundles and wire via jpackage --app-content."
