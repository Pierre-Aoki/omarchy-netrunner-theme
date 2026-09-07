# Netrunner

An [Omarchy 4](https://omarchy.org/) theme built on the hacking interfaces of
*Cyberpunk 2077* — Breach Protocol, quickhacks, the netrunner scanner.

![The Netrunner theme on a 2560x1600 desktop](Netrunner-screenshot.png)

![The theme in motion: desktop, menu, backgrounds, lock screen](Netrunner-demo.webp)

*A 47-second tour at 2x speed: desktop, the SUPER+SPACE menu, the backgrounds, the lock screen.*

## Install

```bash
omarchy theme install https://github.com/Pierre-Aoki/omarchy-netrunner-theme
omarchy theme set netrunner
```

`omarchy theme install` clones the repo directly as
`~/.config/omarchy/themes/netrunner` — it strips the `omarchy-` prefix and the
`-theme` suffix from the repo name.

Optional extras — the lock screen, the SUPER+SPACE menu, the notification
service, a matching SDDM greeter, and starship, tmux and Yazi dressing — live in
[`extras/`](extras/) and are installed separately. The theme itself needs
nothing from them.

## Palette

Built on [Cyberpunk 2077 UI Colors](https://www.color-hex.com/color-palette/1041326):

| Colour | Role in the theme |
|---|---|
| `#c5003c` | `accent`, `red`, **and body text** |
| `#880425` | `muted` — ANSI color8, borders, dark chrome |
| `#f3e600` | `yellow` — the game's signature yellow |
| `#55ead4` | `cyan` — the turquoise of the scan overlays |
| `#000000` | not used as-is: the background stays `#0f0508`, a red-tinted black |

The remaining ANSI slots are derived within those three families — crimson,
yellow, turquoise: `green #3fd9a8`, `blue #3fc2e0`, `magenta #e0105f`,
`orange #eb7a00`, plus the `bright_*` variants.

## Design decisions

### Crimson body text

Body text is `#c5003c` — red on black, not off-white. This applies everywhere
the shell uses `foreground`: bar, menus, notifications, lock screen, not just
the terminal.

**Known trade-off: 3.29:1** against the background, below the WCAG AA threshold
of 4.5:1. Readable, but tiring over long sessions. Darkening the background
does not help (3.44:1 at best on pure black) — the colour is dark by nature.

If it strains, `light_foreground` (`#e4356a`, 4.80:1) is the same hue above the
threshold; copying it into `foreground` is the whole fix:

```bash
sed -i 's/^foreground = .*/foreground = "#e4356a"/' \
  ~/.config/omarchy/themes/netrunner/colors.toml
omarchy theme set netrunner
```

`dark_foreground` is set to `#6b0a20` to match, so comments recede behind body
text instead of blending into it.

### Turquoise and green keep their hue

The rest of the theme is near-monochrome red, but `green` and `cyan` stay
themselves. That is deliberate: pushed toward red, git diffs, `ls` output and
syntax highlighting would become unreadable — additions and deletions would
look identical. Red dominates the *chrome*, which is where the identity lives.

### Selection

`#880425` goes into `muted` rather than `selection`. Used as a selection
background it would have left selected text at 3.13:1; `selection` takes a
darker derivative instead (`#5c0419`, 4.40:1).

## Backgrounds

Six generated ones, all 3840x2160, plus six collected from wallhaven. Only the
generated set is original work covered by the licence below — see
[CREDITS.md](CREDITS.md) for the provenance of the rest.

**Abstract**

- `1-breach-protocol` — the minigame's hex matrix, solution path highlighted,
  buffer along the top
- `2-daemon-uplink` — scanner HUD: concentric circles, reticle, tick marks
- `3-flatline` — the quietest of the set: circuit traces, an ECG going flat

**Figurative** — a netrunner silhouette, bob cut, in *Edgerunners* territory.
No specific character likeness is reproduced: these are silhouettes built from
paths, not derivative fan art.

- `4-moonshot` — the night city under a full moon, seen from a rooftop; the
  figure with its back turned at the railing, cyan moon rim-light, rain
- `5-monowire` — the monofilament whip drawn out in one long tapering arc
  across the frame, ground in perspective, sparks
- `6-braindance` — a bust in profile dissolving into data at the nape, glitched
  slices, cyan/magenta chromatic aberration

The three figurative ones ship with their generators in [`tools/`](tools/) —
Python-generated SVG rasterised with `rsvg-convert`. The three abstract ones
were produced the same way; their generator scripts were not kept.

**Collected** — six wallpapers from [wallhaven.cc](https://wallhaven.cc/),
named `wallhaven-<id>`. They are not mine and not MIT-licensed; each one is
credited in [CREDITS.md](CREDITS.md), and any creator who wants theirs removed
only has to ask. Note that `wallhaven-m3qwjm` is tagged *sketchy* on wallhaven
— fine for a personal desktop, worth knowing before it turns up on a lock
screen at work.

If you would rather run the theme on original artwork only:

```bash
rm ~/.config/omarchy/themes/netrunner/backgrounds/wallhaven-*
```

Cycle with `omarchy theme bg next`. To add your own backgrounds without
touching the theme directory (and without a merge conflict on the next `git
pull`), drop them in `~/.config/omarchy/backgrounds/netrunner/`.

## What a theme cannot carry

An Omarchy theme carries colours and images. The rest of this look is code, or
config for programs a theme never reaches, and lives in [`extras/`](extras/)
instead:

| | |
|---|---|
| `netrunner.lock` | Lock screen — chamfered frame, crimson chrome |
| `netrunner.menu` | Restyled SUPER+SPACE menu, turquoise selected row |
| `netrunner.notifications` | Notification popups, with a permanent glitch on crash toasts |
| SDDM greeter | Matching login screen (needs root to install) |
| starship | Shell prompt, regenerated from `colors.toml` on every theme switch |
| tmux | Status bar with the same chamfered chips |
| Yazi | Flavor regenerated from `colors.toml` on every theme switch |

```bash
extras/install.sh --all
```

The starship, tmux and Yazi pieces are the odd ones out: none of the three
hard-codes a colour. tmux names ANSI slots; the starship template and the Yazi
hook are both rendered from whichever theme is active, so all three follow
`omarchy theme set` to another theme instead of breaking.

See [`extras/README.md`](extras/README.md) for what it touches and how to undo it.

## Requirements

Omarchy 4 (Hyprland + the Quickshell-based `omarchy-shell`). `yaru-icon-theme`
supplies the `Yaru-red` icon set and ships with Omarchy's base packages, so
there is nothing extra to install.

## Licence

[MIT](LICENSE) — the palette, the plugins, the greeter, the generators, and the
six generated backgrounds.

**Except** the `backgrounds/wallhaven-*` files, which are third-party work
included with attribution and no claim of ownership. See
[CREDITS.md](CREDITS.md).
