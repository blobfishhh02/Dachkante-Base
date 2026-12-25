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
	templates/windows_release_x86_64.exe templates/windows_debug_x86_64.exe

printf '{"build": %s, "url": "%s"}\n' "$BUILD" "$URL" > build.json
# Die Pakete des Relays (api/relay.js) gehoeren nicht ins Spiel.
for dir in node_modules api; do if [ -d "$dir" ]; then touch "$dir/.gdignore"; fi; done
"$GODOT" --headless --path . --import
"$GODOT" --headless --path . --export-release "Windows Desktop" out/Ledgefire.exe
test -f out/Ledgefire.exe && test -f out/Ledgefire.pck

# Linux (Kubuntu usw.): dasselbe Paket, nur mit dem Linux-Programm. Geht dabei etwas schief, wird
# Windows trotzdem veroeffentlicht; warum, steht dann auf der Seite in linux-check.txt.
set +e
(
	set -euo pipefail
	python3 ci/fetch.py remote "$RELEASE/Godot_v$VERSION-stable_export_templates.tpz" "$TEMPLATES" \
		templates/linux_release.x86_64
	cp "$TEMPLATES/linux_release.x86_64" out/Ledgefire.x86_64
	chmod +x out/Ledgefire.x86_64
	# Kurz starten, damit keine Version rausgeht, die gar nicht hochkommt. Die fertigen Vorlagen
	# nehmen kein --main-pack, sie laden die gleichnamige .pck neben sich.
	timeout 120 out/Ledgefire.x86_64 --headless --quit-after 120
) > out/linux.log 2>&1
status=$?
set -e
echo "exit $status" >> out/linux.log
cat out/linux.log
if [ "$status" -ne 0 ] || grep -qE "SCRIPT ERROR|Parse Error" out/linux.log; then
	rm -f out/Ledgefire.x86_64
fi
cp out/linux.log public/linux-check.txt

# Browser-Version (auch fuers Handy) nach public/play/. Wie bei Linux: geht sie schief, erscheinen die
# Downloads trotzdem; warum, steht dann auf der Seite in web-check.txt.
set +e
(
	set -euo pipefail
	python3 ci/fetch.py remote "$RELEASE/Godot_v$VERSION-stable_export_templates.tpz" "$TEMPLATES" \
		templates/web_nothreads_release.zip
	mkdir -p out/web
	"$GODOT" --headless --path . --export-release "Web" out/web/index.html
	test -f out/web/index.html && test -f out/web/index.wasm && test -f out/web/index.pck
) > out/web.log 2>&1
status=$?
set -e
echo "exit $status" >> out/web.log
cat out/web.log
rm -rf public/play
if [ "$status" -eq 0 ] && ! grep -qE "SCRIPT ERROR|Parse Error" out/web.log; then
	cp -r out/web public/play
fi
cp out/web.log public/web-check.txt

cp web/* public/
cp out/Ledgefire.pck public/Ledgefire.pck
python3 ci/fetch.py package "$BUILD" "$VERSION.0"
ls -l public
