#!/usr/bin/env bash
# Builds the slim web demo and packs it for the claude.ai artifact host into build/artifact/.
# (The host cannot serve .pck files, so the game data is stored as base64 text and decoded by a
# small snippet in index.html. The wasm must stay under 32 MiB, hence the slim template.)
# Usage: SLIM_TEMPLATE=/path/to/slim_web_template_4.5.zip tools/prepare_artifact.sh /path/to/godot
# The slim template zip is in the project files: web-template/slim_web_template_4.5.zip.
# Then ask Claude to publish build/artifact/ over the existing artifact:
#   publish_files slug d6e6a799-3b07-42d6-ab67-373af210bce7 (get base_version with get_artifact), all files in build/artifact/.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${SLIM_TEMPLATE:?Set SLIM_TEMPLATE to the slim web template zip}"
tools/build_web.sh "${1:-godot}" >/dev/null
rm -rf build/artifact && cp -r build/web build/artifact
cd build/artifact
base64 -w0 index.pck > index.pck.b64.txt 2>/dev/null || base64 index.pck | tr -d '\n' > index.pck.b64.txt
rm index.pck
python3 - <<'PY'
s = open('index.html').read()
s = s.replace('</title>', '</title>\n\t\t<meta name="claude:search" content="A playable demo of a roguelike horse-girl racing visual novel built in Godot. Read story scenes, make choices, hold and release a burst button to race a rival, and unlock endings across runs. Dark menu screens with simple drawn characters on a green race track.">', 1)
shim = """<script>
// Hosting shim: the .pck is stored as base64 text (this host cannot serve .pck files).
const _fetch = window.fetch.bind(window);
window.fetch = async (url, opts) => {
  if (String(url).endsWith('index.pck')) {
    const txt = await (await _fetch('index.pck.b64.txt')).text();
    const bin = Uint8Array.from(atob(txt), c => c.charCodeAt(0));
    return new Response(bin, {status: 200, headers: {'Content-Type': 'application/octet-stream', 'Content-Length': String(bin.length)}});
  }
  return _fetch(url, opts);
};
</script>
"""
s = s.replace('<script src="index.js"></script>', shim + '<script src="index.js"></script>', 1)
open('index.html', 'w').write(s)
PY
ls -la
