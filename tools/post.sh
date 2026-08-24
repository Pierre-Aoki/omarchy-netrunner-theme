#!/usr/bin/env bash
# scanlines fines (1 ligne sur 3, -6%) — pas de grain : x6 sur le poids
# du PNG pour un effet invisible sur des aplats.
set -euo pipefail
src="$1"; dst="$2"
W=$(magick identify -format '%w' "$src"); H=$(magick identify -format '%h' "$src")
magick -size 1x3 xc:'#ffffff' -fill '#f2f2f2' -draw 'point 0,0' /tmp/scanl.png
magick "$src" \( -size "${W}x${H}" tile:/tmp/scanl.png \) \
  -compose multiply -composite -define png:compression-level=9 "$dst"
