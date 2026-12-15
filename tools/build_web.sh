#!/usr/bin/env bash
# Builds the web demo into build/web/ (single-threaded, so no special server headers are needed).
# Needs: Godot 4.5 and its export templates (Godot > Editor > Manage Export Templates, or
# unzip the .tpz into ~/.local/share/godot/export_templates/4.5.stable/).
# Usage: tools/build_web.sh [path-to-godot]      (or set GODOT=...)
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${1:-${GODOT:-godot}}"
# Optional: SLIM_TEMPLATE=/path/to/slim web template zip (see tools/build_slim_template.sh)
if [ -n "${SLIM_TEMPLATE:-}" ]; then
	cp export_presets.cfg /tmp/export_presets.bak
	trap 'cp /tmp/export_presets.bak export_presets.cfg' EXIT
	sed -i "s|^custom_template/release=.*|custom_template/release=\"$SLIM_TEMPLATE\"|" export_presets.cfg
fi
# The loading screen lives in web/loading_head.html; copy it into the export preset's head_include.
python3 - <<'PY'
import re
p = "export_presets.cfg"; s = open(p).read()
h = open("web/loading_head.html").read().replace("\\", "\\\\").replace('"', '\\"')
s = re.sub(r'html/head_include=".*?(?<!\\)"', lambda m: 'html/head_include="' + h + '"', s, count=1, flags=re.S)
open(p, "w").write(s)
PY
rm -rf build/web && mkdir -p build/web
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
cp assets/cg/oguri_gray_phantom.webp build/web/loading.webp ## picture on the loading screen (web/loading_head.html)
ls -la build/web
du -sh build/web
echo "Try it:  cd build/web && python3 -m http.server 8060   then open http://localhost:8060"
