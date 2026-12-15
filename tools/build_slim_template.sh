#!/usr/bin/env bash
# Builds a slimmer Godot 4.5 web export template (no 3D, no unused modules): about 24 MB wasm
# instead of 38 MB, so it fits under hosts with a 32 MB file limit. Takes about 15 minutes on 4 cores.
# Needs: git, python3, pip install scons, and emsdk 4.0.10 (https://github.com/emscripten-core/emsdk).
# Usage: tools/build_slim_template.sh <work folder>     -> prints the path of the template zip
# Then:  SLIM_TEMPLATE=/path/to/that.zip tools/build_web.sh /path/to/godot
# Keep in sync with what the game uses: it needs 2D, GUI controls, GDScript, SVG/PNG/JPG/WebP,
# Ogg Vorbis and mp3. If you start using 3D, physics or networking, remove those flags.
set -euo pipefail
W="${1:?Usage: tools/build_slim_template.sh <work folder>}"
mkdir -p "$W" && cd "$W"
[ -d emsdk ] || git clone -q --depth 1 https://github.com/emscripten-core/emsdk.git
[ -d godot ] || git clone -q --depth 1 -b 4.5-stable https://github.com/godotengine/godot.git
(cd emsdk && ./emsdk install 4.0.10 && ./emsdk activate 4.0.10)
source emsdk/emsdk_env.sh
cd godot
scons platform=web target=template_release threads=no dlink_enabled=no \
	disable_3d=yes optimize=size lto=full debug_symbols=no \
	modules_enabled_by_default=no module_gdscript_enabled=yes module_text_server_fb_enabled=yes \
	module_freetype_enabled=yes module_svg_enabled=yes module_regex_enabled=yes module_jpg_enabled=yes \
	module_webp_enabled=yes module_ogg_enabled=yes module_vorbis_enabled=yes module_minimp3_enabled=yes -j"$(nproc)"
ls -la "$PWD"/bin/*.zip
