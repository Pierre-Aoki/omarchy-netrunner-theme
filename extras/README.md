# Extras

The theme directory carries colours and images. These three pieces are code —
two Quickshell plugins and an SDDM greeter — so they install separately.

None of this is required. `omarchy theme set netrunner` gives you the full
colour scheme on its own.

```bash
extras/install.sh --plugins    # lock screen + menu, no root
extras/install.sh --sddm       # login screen, needs sudo
extras/install.sh --all
extras/install.sh --uninstall  # add --sddm to also remove the greeter
```

## What it installs

### `--plugins`

Copies `netrunner.lock` and `netrunner.menu` into `~/.config/omarchy/plugins/`
and edits `~/.config/omarchy/shell.json` to use them:

- adds `netrunner.lock` to `plugins` — a service plugin is active purely by
  being listed there
- swaps `omarchy.menu` for `netrunner.menu` in `bar.layout.left`
- adds `omarchy.lock` and `omarchy.menu` to `disabledPlugins`, so the stock
  versions do not run alongside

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

`extras/install.sh --uninstall` removes the plugins and restores the stock lock
screen and menu — it round-trips `shell.json` back to exactly what it was.
Add `--sddm` to also remove the greeter and its config file.

## The accessibility split, if you edit these

The theme's crimson `#c5003c` is 3.29:1 on the dark background, below WCAG AA.
It is accepted for chrome — rules, frames, wordmark — but not for running text.
`Main.qml` puts body text on `cText #f0d7dd`, never on crimson. Keep that split
if you change these files.
