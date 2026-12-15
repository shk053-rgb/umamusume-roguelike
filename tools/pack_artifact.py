#!/usr/bin/env python3
"""Turn build/web into files for the Claude artifact host (it cannot serve .pck files).

Writes OUT/index.html (build's page + a fetch shim) and OUT/index.pck.b64.txt (the .pck as base64).
The shim streams the base64 text and decodes it chunk by chunk, so the loading bar moves while
the game data downloads. index.js, index.wasm and loading.webp are used as they are.
Usage: python3 tools/pack_artifact.py OUT_DIR
"""
import base64, os, shutil, sys

SHIM = """<script>
// Hosting shim: the .pck is stored as base64 text. Stream it and decode as it arrives.
const _fetch = window.fetch.bind(window);
window.fetch = async (url, opts) => {
  if (!String(url).endsWith('index.pck')) return _fetch(url, opts);
  const res = await _fetch('index.pck.b64.txt');
  const reader = res.body.getReader();
  const dec = new TextDecoder();
  let rest = '';
  const body = new ReadableStream({
    async pull(ctrl) {
      const { done, value } = await reader.read();
      if (done) {
        if (rest) ctrl.enqueue(Uint8Array.from(atob(rest), c => c.charCodeAt(0)));
        ctrl.close();
        return;
      }
      const txt = rest + dec.decode(value, { stream: true }).replace(/\\s/g, '');
      const cut = txt.length - (txt.length % 4);
      rest = txt.slice(cut);
      if (cut > 0) ctrl.enqueue(Uint8Array.from(atob(txt.slice(0, cut)), c => c.charCodeAt(0)));
    }
  });
  return new Response(body, { status: 200, headers: { 'Content-Type': 'application/octet-stream',
    'Content-Length': String(GODOT_PCK_SIZE) } });
};
</script>
"""


def main(out: str) -> None:
    src = "build/web"
    os.makedirs(out, exist_ok=True)
    pck = open(os.path.join(src, "index.pck"), "rb").read()
    open(os.path.join(out, "index.pck.b64.txt"), "w").write(base64.b64encode(pck).decode())
    html = open(os.path.join(src, "index.html")).read()
    tag = '<script src="index.js"></script>'
    assert tag in html, "index.js script tag not found"
    shim = SHIM.replace("GODOT_PCK_SIZE", str(len(pck)))
    html = html.replace(tag, shim + tag, 1)
    open(os.path.join(out, "index.html"), "w").write(html)
    for f in ["index.js", "index.wasm", "loading.webp", "index.audio.worklet.js", "index.audio.position.worklet.js"]:
        if os.path.exists(os.path.join(src, f)):
            shutil.copy(os.path.join(src, f), os.path.join(out, f))
    print("packed", out, len(pck), "bytes of pck")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else "build/artifact")
