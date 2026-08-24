# Background generators

Backgrounds `4-`, `5-` and `6-` are produced by these scripts. Nothing is
downloaded: it is all SVG generated in Python, then rasterised.

The scripts are commented in French.

## Dependencies

`python3`, `rsvg-convert` (librsvg), `magick` (ImageMagick 7).

## Regenerate

```bash
cd tools
for g in gen1_moonshot gen2_monowire gen3_braindance; do python3 "$g.py"; done
for f in 4-moonshot 5-monowire 6-braindance; do
  rsvg-convert -w 3840 -h 2160 "$f.svg" -o "$f.raw.png"
  ./post.sh "$f.raw.png" "../backgrounds/$f.png"
done
rm -f ./*.svg ./*.raw.png
```

## Layout

- `figure.py` — the shared silhouettes, in normalised coordinates (`STANDING`
  seen from behind, `REACHING` arm outstretched, `PROFILE` bust in profile).
  Each silhouette is a list of subpaths sharing one `fill`: the union comes
  from overlap, so there is no boolean operation to perform.
- `gen*.py` — one composition each; 2560x1440 working canvas (16:9), final
  render at 3840x2160.
- `post.sh` — fine scanlines (every third line, -6%). No grain: over flat fills
  it multiplies PNG size by six for an invisible effect.

The three abstract backgrounds (`1-`, `2-`, `3-`) were made the same way, but
their generator scripts were not kept.
