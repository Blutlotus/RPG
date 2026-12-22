#!/usr/bin/env bash
# Exportiert das Spiel als Browser-Version nach build/web.
# Nutzung: tools/export_web.sh [Pfad zu Godot]
set -euo pipefail
GODOT="${1:-/opt/godot/Godot_v4.8-stable_linux.x86_64}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/build/web"
rm -rf "$OUT" && mkdir -p "$OUT"
"$GODOT" --headless --path "$ROOT/game" --import >/dev/null 2>&1 || true
"$GODOT" --headless --path "$ROOT/game" res://tests/tests.tscn
"$GODOT" --headless --path "$ROOT/game" --export-release "Web" "$OUT/index.html" >/dev/null
# Seite auf Deutsch stellen, Beschreibung ergänzen, Ladebildschirm abdunkeln
python3 - "$OUT/index.html" <<'PY'
import sys
p = sys.argv[1]
s = open(p, encoding="utf-8").read()
s = s.replace('<html lang="en">', '<html lang="de">', 1)
meta = ('<meta name="claude:search" content="Browser-Prototyp eines isometrischen, rundenbasierten '
        'Dark-Fantasy-Taktik-RPGs. Man führt eine kleine Söldnertruppe auf einem Raster gegen Goblins, '
        'mit Initiative-Zugreihenfolge, Waffendreieck, Rüstungseffektivität und Tagesablauf. Ähnlich wie '
        'Final Fantasy Tactics oder Fire Emblem, mit Platzhaltergrafik.">')
s = s.replace('</title>', '</title>\n\t\t' + meta, 1)
s = s.replace('background-color: #242424;', 'background-color: #0f0c0e;', 1)
# Der Artifact-Server liefert keine .pck-Dateien aus. Darum werden die Spieldaten
# als Base64 in eine .js-Datei gepackt und beim Laden wieder ausgepackt.
loader = """<script src="index.pck.js"></script>
		<script>
(function () {
	const realFetch = window.fetch.bind(window);
	window.fetch = function (input, init) {
		const url = String(typeof input === 'string' ? input : (input && input.url) || '').split('?')[0];
		if (url.endsWith('index.pck') && window.GAME_PCK_B64) {
			const bin = atob(window.GAME_PCK_B64);
			const bytes = new Uint8Array(bin.length);
			for (let i = 0; i < bin.length; i++) bytes[i] = bin.charCodeAt(i);
			return Promise.resolve(new Response(bytes, { status: 200, headers: { 'Content-Type': 'application/octet-stream', 'Content-Length': String(bytes.length) } }));
		}
		if (url.endsWith('.wasm')) {
			return realFetch(input, init).then((r) => r.ok ? new Response(r.body, { status: r.status, headers: { 'Content-Type': 'application/wasm', 'Content-Length': r.headers.get('Content-Length') || '' } }) : r);
		}
		return realFetch(input, init);
	};
})();
		</script>
		<script src="index.js"></script>"""
assert '<script src="index.js"></script>' in s
s = s.replace('<script src="index.js"></script>', loader, 1)
open(p, "w", encoding="utf-8").write(s)
PY
python3 - "$OUT" <<'PY'
import base64, os, sys
out = sys.argv[1]
data = open(os.path.join(out, "index.pck"), "rb").read()
with open(os.path.join(out, "index.pck.js"), "w") as f:
    f.write("// Spieldaten (Godot-PCK, Base64). Automatisch erzeugt von tools/export_web.sh.\n")
    f.write("window.GAME_PCK_B64 = \"" + base64.b64encode(data).decode() + "\";\n")
os.remove(os.path.join(out, "index.pck"))
PY
ls -la "$OUT"
