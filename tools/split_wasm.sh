#!/usr/bin/env bash
# Splits build/web/index.wasm into parts under 20 MB and patches index.html so the page joins them
# again. Use it when a host limits single files (for example 32 MB per file).
# Usage: tools/split_wasm.sh [build folder]    (default build/web, run tools/build_web.sh first)
set -euo pipefail
cd "$(dirname "$0")/.."
DIR="${1:-build/web}"
cd "$DIR"
rm -f index.wasm.part*
split -b 20000000 -d index.wasm index.wasm.part
N=$(ls index.wasm.part* | wc -l)
rm index.wasm
python3 - "$N" <<'PY'
import sys
n = int(sys.argv[1])
patch = """<script>
// Split-wasm loader: index.wasm is stored as index.wasm.part00 .. and joined here (tools/split_wasm.sh).
const _fetch = window.fetch.bind(window);
window.fetch = async (url, opts) => {
  if (String(url).endsWith('index.wasm')) {
    const parts = [];
    for (let i = 0; i < %d; i++) parts.push(await (await _fetch(url + '.part' + String(i).padStart(2, '0'))).arrayBuffer());
    return new Response(new Blob(parts, {type: 'application/wasm'}), {status: 200, headers: {'Content-Type': 'application/wasm'}});
  }
  return _fetch(url, opts);
};
</script>
""" % n
s = open('index.html').read()
if 'Split-wasm loader' not in s:
    s = s.replace('<script src="index.js"></script>', patch + '<script src="index.js"></script>', 1)
    open('index.html', 'w').write(s)
PY
ls -la index.wasm.part*
