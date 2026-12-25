#!/bin/sh
# Netzwerktest: Host, drei Clients und ein fuenfter, der abgewiesen werden muss.
# Aufruf aus dem Projektordner: GODOT=/pfad/zu/godot sh tests/netztest.sh
out=$(mktemp -d)
run() { timeout 90 "$GODOT" --headless --path . -s tests/test_match.gd -- --rolle=$1 > "$out/$1.log" 2>&1; echo $? > "$out/$1.exit"; }
run host & sleep 3
run a & run b & run c & sleep 6
run zuviel &
wait
status=0
for r in host a b c zuviel; do
	grep -E "SCRIPT|FEHLER|OK|Fehlgeschlagen|at: .*res://" "$out/$r.log"
	[ "$(cat "$out/$r.exit")" = 0 ] || { echo "Rolle $r: Code $(cat "$out/$r.exit")"; status=1; }
done
map() { timeout 90 "$GODOT" --headless --path . -s tests/test_map_netz.gd -- --rolle=$1 > "$out/map_$1.log" 2>&1; echo $? > "$out/map_$1.exit"; }
map host & sleep 3
map gast
wait
for r in map_host map_gast; do
	grep -E "SCRIPT|FEHLER|OK|Fehlgeschlagen|at: .*res://" "$out/$r.log"
	[ "$(cat "$out/$r.exit")" = 0 ] || { echo "Rolle $r: Code $(cat "$out/$r.exit")"; status=1; }
done
rm -r "$out"
exit $status
