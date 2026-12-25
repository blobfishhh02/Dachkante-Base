#!/bin/bash
# Laeuft bei Vercel nach jedem Push: baut die Windows- und Linux-Version und die Download-Seite nach public/.
set -euo pipefail
VERSION=4.8
RELEASE=https://github.com/godotengine/godot/releases/download/$VERSION-stable
BUILD=$(date -u +%s)
URL="https://${VERCEL_PROJECT_PRODUCTION_URL:?missing production URL}"

mkdir -p /tmp/godot out public
curl -sSfL "$RELEASE/Godot_v$VERSION-stable_linux.x86_64.zip" -o /tmp/godot/godot.zip
python3 ci/fetch.py zip /tmp/godot/godot.zip /tmp/godot
GODOT=/tmp/godot/Godot_v$VERSION-stable_linux.x86_64
chmod +x "$GODOT"
TEMPLATES="$HOME/.local/share/godot/export_templates/$VERSION.stable"
python3 ci/fetch.py remote "$RELEASE/Godot_v$VERSION-stable_export_templates.tpz" "$TEMPLATES" \
	templates/windows_release_x86_64.exe templates/windows_debug_x86_64.exe \
	templates/linux_release.x86_64

printf '{"build": %s, "url": "%s"}\n' "$BUILD" "$URL" > build.json
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-release "Windows Desktop" out/Ledgefire.exe
test -f out/Ledgefire.exe && test -f out/Ledgefire.pck

# Linux (Kubuntu usw.): dasselbe Paket, nur mit dem Linux-Programm.
cp "$TEMPLATES/linux_release.x86_64" out/Ledgefire.x86_64
chmod +x out/Ledgefire.x86_64
# Kurz starten: bricht den Build ab, wenn die Linux-Version nicht hochkommt.
out/Ledgefire.x86_64 --headless --main-pack out/Ledgefire.pck --quit-after 120 2>&1 | tee out/smoke.log
if grep -E "SCRIPT ERROR|Parse Error" out/smoke.log; then exit 1; fi

cp web/* public/
cp out/Ledgefire.pck public/Ledgefire.pck
python3 ci/fetch.py package "$BUILD" "$VERSION.0"
ls -l public
