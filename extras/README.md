# Extras

The theme directory carries colours and images. Everything here is either code
— three Quickshell plugins and an SDDM greeter — or config for a program a
theme never reaches, so it installs separately.

None of this is required. `omarchy theme set netrunner` gives you the full
colour scheme on its own.

```bash
extras/install.sh --plugins    # lock screen, menu, notifications — no root
extras/install.sh --starship   # shell prompt
extras/install.sh --tmux       # tmux status bar
extras/install.sh --yazi       # Yazi flavor
extras/install.sh --sddm       # login screen, needs sudo
extras/install.sh --all
extras/install.sh --uninstall  # add --starship / --tmux / --yazi / --sddm to also undo those
```

## What it installs

### `--plugins`

Copies `netrunner.lock`, `netrunner.menu` and `netrunner.notifications` into
`~/.config/omarchy/plugins/` and edits `~/.config/omarchy/shell.json` to use
them:

- adds `netrunner.lock` and `netrunner.notifications` to `plugins` — a service
  plugin is active purely by being listed there
- swaps `omarchy.menu` for `netrunner.menu` in `bar.layout.left`
- adds `omarchy.lock`, `omarchy.menu` and `omarchy.notifications` to
  `disabledPlugins`, so the stock versions do not run alongside

That last one is not cosmetic for the notification service. Two notification
daemons both claim the `org.freedesktop.Notifications` bus name, and only one
of them wins — leave `omarchy.notifications` enabled and you get whichever
started first.

`netrunner.notifications` is the stock service with a glitch on top: crash
toasts get a chromatic-aberration burst on entry, then short shudders that
repeat for as long as the toast is on screen. The shudders are deliberately
briefer and gentler than the entrance — the text has to stay readable between
two of them, or the notification stops doing its job. `GlitchIn.qml` is a pure
overlay: it samples the card, covers it, and withdraws. It must be a *sibling*
of the card it decorates, never a child — a `ShaderEffectSource` sampling one
of its own ancestors loops on itself and Qt draws a black square.

The two fringe colours in `GlitchIn.qml` are the one deliberate exception to
this repo's colours-from-`colors.toml` rule. An RGB split reads as cyan and
magenta on any background; deriving it from the palette would make it
invisible on a monochrome theme.

Then runs `omarchy restart shell`. A restart, not a hot-reload: the plugin
reloader does not rebuild bar-widget instances, so a swapped menu widget would
otherwise not appear until the next reboot.

Anything it displaces is copied to `<file>.bak.<epoch>` first, `shell.json`
included. Re-running is safe — the edits are idempotent.

**One caveat about `shell.json`.** A user `shell.json` *replaces* the shipped
defaults outright; the shell does not deep-merge the two (see
`applyShellConfig` in `/usr/share/omarchy/shell/shell.qml`). If you have no
user `shell.json` yet, the installer seeds one from the defaults before
patching, so nothing disappears from your bar.

### `--starship`

Installs `starship.toml.tpl` into `~/.config/omarchy/themed/` and appends a
marker-delimited block to your `.bashrc` that points `STARSHIP_CONFIG` at the
file Omarchy generates from it, then re-applies the current theme so the prompt
exists straight away.

Nothing in the template is a colour. Omarchy renders every
`~/.config/omarchy/themed/*.tpl` into `~/.local/state/omarchy/current/theme/`
on each `omarchy theme set`, resolving the role names against the *active*
theme's `colors.toml` — so a user template is not limited to the configs
Omarchy ships one for. Switch to another Omarchy theme and the prompt follows;
it is never pinned to Netrunner.

That rendering only happens on the way through `omarchy theme set`. Dropping
the template in is not enough on its own, which is why the installer re-applies
the theme you already have — the operation is idempotent.

The export is appended rather than inserted ahead of Omarchy's bash rc, even
though that rc is what runs `starship init bash`. The init never reads the
config: only `starship prompt` does, once per prompt, in a fresh process. So
the export works wherever in `.bashrc` it lands, and appending keeps it out of
the block the file tells you not to touch. It is guarded, so a missing
generated file falls back to your own `~/.config/starship.toml` rather than
leaving you with a bare prompt.

The directory chip is opened with U+E0BA and closed with U+E0BC, the same
Powerline triangles the tmux status bar uses, cutting the corner at 45° like
`ChamferBox.qml`. The same warning applies, and it is worth repeating because
here it fails silently in a way tmux does not: strip those glyphs and
`[](fg:…)` becomes `[]`, which is still valid TOML that starship accepts
without a word. A square chip is the only symptom.

Two colour choices are not arbitrary. The repository root takes
`bright_yellow` — the one thing worth finding at a glance — while the path
itself sits on `selection_foreground`, not on the accent: at 3.29:1 the accent
is chrome, never running text. And `up_to_date` is empty, so a clean tree says
nothing at all; yellow is kept for a git state that actually wants a look.

Only bash is wired up. `STARSHIP_CONFIG` is a plain environment variable, so
zsh or fish users can point at the same generated file from their own rc.

### `--tmux`

Drops `netrunner.tmux.conf` into `~/.config/tmux/` and appends one line to your
`tmux.conf`:

```tmux
source-file ~/.config/tmux/netrunner.tmux.conf
```

It does not replace your `tmux.conf`. The file sets colours, formats and border
styles only — no prefix, no key bindings, no options that change behaviour — so
there is nothing in it that needs to overwrite your own config. Appended rather
than prepended, so it wins over any status styling you set earlier in the file.
If the line is already there, it is left alone. A running server is reloaded in
place.

It expects true colour and a Nerd Font — keep these in your own `tmux.conf`:

```tmux
set -g  default-terminal "tmux-256color"
set -ag terminal-overrides ",*:RGB"
```

The session and host chips are closed with U+E0BA, the Powerline triangle that
cuts the corner at 45° — the status-bar echo of `ChamferBox.qml` and of
Hyprland's `decoration:rounding_power = 1.0`. That glyph sits in the Unicode
private use area, and a badly configured editor will silently turn it into an
empty string; if your chips come out square, that is what happened.

### `--yazi`

Installs `yazi-flavor.hook` into `~/.config/omarchy/hooks/theme-set.d/` and
points `~/.config/yazi/theme.toml` at the flavor it generates, then runs it
once so the flavor exists straight away.

Nothing in this directory contains a colour. The hook reads the *active*
theme's `colors.toml` on every `omarchy theme set` and regenerates
`~/.config/yazi/flavors/omarchy.yazi/flavor.toml` from it. Switch to another
Omarchy theme and Yazi follows; it is never pinned to Netrunner.

It copes with both `colors.toml` schemas in the wild: Omarchy 4 names its roles
(`muted`, `lighter_background`, `cyan`), while themes carried over from 3.x
only have `accent`, `foreground`, `background` and `color0`–`color15`. Each
role is resolved from a preference list, and the hook fails loudly rather than
writing a half-coloured flavor — a partly-coloured file only shows its fault
later, in use.

Two choices there are not just colour. File names are never tinted with the
accent: on this theme it lands at 3.29:1, so entries keep the terminal's
inherited colour. And the status-bar separators are bevels rather than the
default rounded pills, to carry the same cut corner.

Your own `yazi.toml` and `keymap.toml` are not touched — layout and key
bindings are yours, not the theme's.

### `--sddm`

Copies the greeter to `/usr/share/sddm/themes/netrunner/` and writes
`/etc/sddm.conf.d/10-theme.conf` with `Current=netrunner`. Both need `sudo`.
Takes effect at the next login screen.

`Main.qml` scales off `u = min(width/1920, height/1080)`, so it holds from
1920x1080 up. It picks its session list defensively: entries are sorted to put
`omarchy.desktop` ahead of `hyprland-uwsm.desktop` (both match "uwsm", and scan
order alone is not deterministic), and `keyboard` is accessed behind a guard
because it is absent in some SDDM builds.

## Undoing it

`extras/install.sh --uninstall` on its own removes the plugins and restores the
stock lock screen, menu and notifications — it round-trips `shell.json` back to
exactly what it was.

Naming a target narrows it to that target: `--uninstall --tmux` removes the
tmux file and its `source-file` line and leaves the shell alone. `--uninstall
--sddm` drops the greeter and its config file. `--uninstall --starship` takes
the template, the generated prompt and the `.bashrc` block back out — including
the blank line the installer added, so repeated cycles do not stack empty lines
— and your own `~/.config/starship.toml` takes over again in the next shell.
Combine them freely.

## The accessibility split, if you edit these

The theme's crimson `#c5003c` is 3.29:1 on the dark background, below WCAG AA.
It is accepted for chrome — rules, frames, wordmark — but not for running text.
`Main.qml` puts body text on `cText #f0d7dd`, never on crimson. Keep that split
if you change these files.
