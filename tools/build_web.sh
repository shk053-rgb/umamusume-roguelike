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
rm -rf build/web && mkdir -p build/web
"$GODOT" --headless --path . --import >/dev/null 2>&1 || true
"$GODOT" --headless --path . --export-release "Web" build/web/index.html
ls -la build/web
du -sh build/web
echo "Try it:  cd build/web && python3 -m http.server 8060   then open http://localhost:8060"
