#!/usr/bin/env bash
# Copies final art from a source folder into assets/ with the right names.
# Usage: tools/import_art.sh <source folder>        e.g. tools/import_art.sh /path/to/game-art/final
# Source names it understands (case does not matter, .png only):
#   oguri_neutral.png, oguri-smug.png, oguri/shocked.png   -> assets/characters/oguri/<expr>.png
#   bg_tok.png or tok.png (anything that is not a character) -> assets/bg/tok.png
# Character ids come from data/characters.json, expressions from data/art.json.
set -euo pipefail
SRC="${1:?Usage: tools/import_art.sh <source folder>}"
cd "$(dirname "$0")/.."
IDS=$(grep -oE '^\s*"[a-z0-9_]+": *\{' data/characters.json | grep -oE '"[a-z0-9_]+"' | tr -d '"')
EXPRS=$(grep -m1 '"expressions"' data/art.json | grep -oE '"[a-z]+"' | tr -d '"' | grep -v '^expressions$')
EXPRS="$EXPRS smile surprised sad serious" # old placeholder names are accepted too
copied=0; skipped=0
while IFS= read -r -d '' f; do
	stem=$(basename "$f" | sed 's/\.[Pp][Nn][Gg]$//' | tr 'A-Z' 'a-z')
	parent=$(basename "$(dirname "$f")" | tr 'A-Z' 'a-z')
	dest=""
	for id in $IDS; do
		for e in $EXPRS; do
			if [[ "$stem" == "${id}_${e}" || "$stem" == "${id}-${e}" ]]; then dest="assets/characters/$id/$e.png"; fi
			if [[ "$parent" == "$id" && "$stem" == "$e" ]]; then dest="assets/characters/$id/$e.png"; fi
		done
	done
	if [[ -z "$dest" ]]; then
		bg="${stem#bg_}"; bg="${bg#bg-}"
		if [[ "$bg" =~ ^[a-z0-9_]+$ ]]; then dest="assets/bg/$bg.png"; fi
	fi
	if [[ -z "$dest" ]]; then echo "skipped (name not understood): $f"; skipped=$((skipped+1)); continue; fi
	mkdir -p "$(dirname "$dest")"
	cp "$f" "$dest"
	echo "$f -> $dest"
	copied=$((copied+1))
done < <(find "$SRC" -type f \( -iname '*.png' \) -print0)
echo "Copied $copied file(s), skipped $skipped. Open the project in Godot once so it imports the new art."
