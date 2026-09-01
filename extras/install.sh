#!/usr/bin/env bash
# Netrunner extras installer.
#
# The theme itself needs nothing from this script: `omarchy theme set netrunner`
# is enough. This installs the parts a theme directory cannot carry -- the lock
# screen, the SUPER+SPACE menu, and the SDDM greeter.
set -euo pipefail

EXTRAS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
CONFIG="$HOME/.config/omarchy"
SHELL_JSON="$CONFIG/shell.json"
PLUGINS=(netrunner.lock netrunner.menu)
PLUGIN_STATE_DIR="$CONFIG/.netrunner-extras-state"
SDDM_THEME_DIR="/usr/share/sddm/themes/netrunner"
SDDM_CONFIG_DIR="/etc/sddm.conf.d"
SDDM_CONFIG="$SDDM_CONFIG_DIR/10-theme.conf"
SDDM_STATE_DIR="/var/lib/omarchy-netrunner-theme"

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33m==>\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[31m==>\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<EOF
Usage: extras/install.sh [--plugins] [--sddm] [--all] [--uninstall]

  --plugins    Lock screen + menu (Quickshell plugins, no root needed)
  --sddm       SDDM greeter theme (needs sudo, writes outside \$HOME)
  --all        Both
  --uninstall  Remove the plugins and restore the stock lock screen and menu.
               Add --sddm to also drop the greeter theme.

Nothing is installed without one of these flags.
EOF
}

need() { command -v "$1" >/dev/null 2>&1 || die "missing required command: $1"; }

backup() {
  # The repo has no version control on the target side; keep the displaced copy.
  local path="$1"
  [ -e "$path" ] || return 0
  local dest="$path.bak.$(date +%s)"
  cp -a "$path" "$dest"
  say "backed up $path -> $dest"
}

# Keep one stable snapshot of the state that predates Netrunner. Reinstalling
# must not replace it with a snapshot of an already-patched configuration.
snapshot_plugins() {
  [ ! -f "$PLUGIN_STATE_DIR/version" ] || return 0
  { [ ! -e "$PLUGIN_STATE_DIR" ] && [ ! -L "$PLUGIN_STATE_DIR" ]; } || die "incomplete plugin snapshot at $PLUGIN_STATE_DIR; move it aside and retry"

  mkdir -p "$CONFIG"
  local tmp
  tmp="$(mktemp -d "$CONFIG/.netrunner-extras-state.tmp.XXXXXX")"
  mkdir -p "$tmp/plugins"

  if [ -e "$SHELL_JSON" ] || [ -L "$SHELL_JSON" ]; then
    cp -a -- "$SHELL_JSON" "$tmp/shell.json"
    : > "$tmp/shell-json.present"
  else
    : > "$tmp/shell-json.absent"
  fi

  local p src
  for p in "${PLUGINS[@]}"; do
    src="$CONFIG/plugins/$p"
    if [ -e "$src" ] || [ -L "$src" ]; then
      cp -a -- "$src" "$tmp/plugins/$p"
      : > "$tmp/$p.present"
    else
      : > "$tmp/$p.absent"
    fi
  done

  printf '1\n' > "$tmp/version"
  mv -- "$tmp" "$PLUGIN_STATE_DIR"
  say "saved the pre-Netrunner plugin state"
}

restore_plugins_snapshot() {
  [ -f "$PLUGIN_STATE_DIR/version" ] || return 1

  local p dest
  for p in "${PLUGINS[@]}"; do
    if [ -e "$PLUGIN_STATE_DIR/$p.present" ]; then
      [ ! -e "$PLUGIN_STATE_DIR/$p.absent" ] || die "invalid plugin snapshot for $p"
      [ -e "$PLUGIN_STATE_DIR/plugins/$p" ] || [ -L "$PLUGIN_STATE_DIR/plugins/$p" ] || die "missing plugin snapshot for $p"
    else
      [ -e "$PLUGIN_STATE_DIR/$p.absent" ] || die "invalid plugin snapshot for $p"
    fi
  done
  if [ -e "$PLUGIN_STATE_DIR/shell-json.present" ]; then
    [ ! -e "$PLUGIN_STATE_DIR/shell-json.absent" ] || die "invalid shell.json snapshot"
    [ -e "$PLUGIN_STATE_DIR/shell.json" ] || [ -L "$PLUGIN_STATE_DIR/shell.json" ] || die "missing shell.json snapshot"
  else
    [ -e "$PLUGIN_STATE_DIR/shell-json.absent" ] || die "invalid shell.json snapshot"
  fi

  mkdir -p "$CONFIG/plugins"
  for p in "${PLUGINS[@]}"; do
    dest="$CONFIG/plugins/$p"
    rm -rf -- "$dest"
    if [ -e "$PLUGIN_STATE_DIR/$p.present" ]; then
      cp -a -- "$PLUGIN_STATE_DIR/plugins/$p" "$dest"
    fi
  done

  [ ! -d "$SHELL_JSON" ] || [ -L "$SHELL_JSON" ] || die "$SHELL_JSON unexpectedly became a directory"
  rm -f -- "$SHELL_JSON"
  if [ -e "$PLUGIN_STATE_DIR/shell-json.present" ]; then
    cp -a -- "$PLUGIN_STATE_DIR/shell.json" "$SHELL_JSON"
  fi

  rm -rf -- "$PLUGIN_STATE_DIR"
  say "restored the exact pre-Netrunner plugin state"
  return 0
}

# --- shell.json -------------------------------------------------------------
# A user shell.json REPLACES the shipped defaults outright -- the shell does not
# deep-merge (see applyShellConfig in $OMARCHY_PATH/shell/shell.qml). So when no
# user file exists yet, seed it from the defaults before patching, or everything
# not mentioned here would vanish from the bar.
seed_shell_json() {
  mkdir -p "$CONFIG"
  if [ ! -s "$SHELL_JSON" ]; then
    say "no user shell.json yet, seeding from defaults"
    cp "$OMARCHY_PATH/config/omarchy/shell.json" "$SHELL_JSON"
  fi
}

patch_shell_json() {
  local program="$1"
  local tmp
  tmp="$(mktemp)"
  jq "$program" "$SHELL_JSON" > "$tmp" || { rm -f "$tmp"; die "failed to patch shell.json"; }
  mv "$tmp" "$SHELL_JSON"
}

install_plugins() {
  need jq
  mkdir -p "$CONFIG/plugins"
  snapshot_plugins
  for p in "${PLUGINS[@]}"; do
    rm -rf -- "$CONFIG/plugins/$p"
    cp -a -- "$EXTRAS/plugins/$p" "$CONFIG/plugins/$p"
    say "installed $p"
  done

  seed_shell_json
  backup "$SHELL_JSON"

  # netrunner.lock is a service: it is active purely by being listed in
  # .plugins. netrunner.menu takes the place of omarchy.menu in the bar, and
  # both stock plugins go into disabledPlugins so they do not run alongside.
  patch_shell_json '
    .plugins = ((.plugins // [])
      | if any(.id == "netrunner.lock") then . else . + [{"id": "netrunner.lock"}] end)
    | .disabledPlugins = (((.disabledPlugins // []) + ["omarchy.lock", "omarchy.menu"]) | unique)
    | .bar.layout.left = ((.bar.layout.left // [])
      | if   any(.id == "netrunner.menu") then .
        elif any(.id == "omarchy.menu")   then map(if .id == "omarchy.menu" then .id = "netrunner.menu" else . end)
        else [{"id": "netrunner.menu"}] + . end)
  '
  say "shell.json updated"
}

uninstall_plugins() {
  need jq
  if restore_plugins_snapshot; then
    return 0
  fi

  warn "no pre-install snapshot found; using the legacy best-effort cleanup"
  for p in "${PLUGINS[@]}"; do
    if [ -e "$CONFIG/plugins/$p" ]; then
      rm -rf "$CONFIG/plugins/$p"
      say "removed $p"
    fi
  done

  [ -s "$SHELL_JSON" ] || { warn "no shell.json to clean up"; return 0; }
  backup "$SHELL_JSON"
  patch_shell_json '
    .plugins = ((.plugins // []) | map(select(.id != "netrunner.lock")))
    | .disabledPlugins = ((.disabledPlugins // []) | map(select(. != "omarchy.lock" and . != "omarchy.menu")))
    | .bar.layout.left = ((.bar.layout.left // [])
      | map(if .id == "netrunner.menu" then .id = "omarchy.menu" else . end))
    | if (.disabledPlugins | length) == 0 then del(.disabledPlugins) else . end
  '
  say "shell.json restored to the stock lock screen and menu"
}

snapshot_sddm() {
  if sudo test -f "$SDDM_STATE_DIR/snapshot.complete"; then
    return 0
  fi
  if sudo test -e "$SDDM_STATE_DIR" || sudo test -L "$SDDM_STATE_DIR"; then
    die "incomplete SDDM snapshot at $SDDM_STATE_DIR; inspect or remove it and retry"
  fi

  sudo install -d -m 0700 "$SDDM_STATE_DIR"

  if sudo test -e "$SDDM_CONFIG" || sudo test -L "$SDDM_CONFIG"; then
    sudo cp -a -- "$SDDM_CONFIG" "$SDDM_STATE_DIR/10-theme.conf"
    sudo touch "$SDDM_STATE_DIR/config.present"
  else
    sudo touch "$SDDM_STATE_DIR/config.absent"
  fi

  if sudo test -e "$SDDM_THEME_DIR" || sudo test -L "$SDDM_THEME_DIR"; then
    sudo cp -a -- "$SDDM_THEME_DIR" "$SDDM_STATE_DIR/theme"
    sudo touch "$SDDM_STATE_DIR/theme.present"
  else
    sudo touch "$SDDM_STATE_DIR/theme.absent"
  fi

  printf '1\n' | sudo tee "$SDDM_STATE_DIR/snapshot.complete" >/dev/null
  say "saved the pre-Netrunner SDDM state"
}

install_sddm() {
  [ -d "$EXTRAS/sddm/netrunner" ] || die "extras/sddm/netrunner is missing"
  say "installing the SDDM greeter (sudo required)"
  snapshot_sddm
  sudo rm -rf -- "$SDDM_THEME_DIR"
  sudo install -d "$SDDM_THEME_DIR"
  sudo cp -a -- "$EXTRAS/sddm/netrunner/." "$SDDM_THEME_DIR/"
  sudo install -d "$SDDM_CONFIG_DIR"
  printf '[Theme]\nCurrent=netrunner\n' | sudo tee "$SDDM_CONFIG" >/dev/null
  say "SDDM greeter installed and selected (takes effect at the next login screen)"
}

uninstall_sddm() {
  say "removing the SDDM greeter (sudo required)"

  if sudo test -f "$SDDM_STATE_DIR/snapshot.complete"; then
    if sudo test -f "$SDDM_STATE_DIR/config.present"; then
      sudo test ! -e "$SDDM_STATE_DIR/config.absent" || die "invalid SDDM config snapshot"
      { sudo test -e "$SDDM_STATE_DIR/10-theme.conf" || sudo test -L "$SDDM_STATE_DIR/10-theme.conf"; } || die "missing SDDM config snapshot"
    else
      sudo test -f "$SDDM_STATE_DIR/config.absent" || die "invalid SDDM config snapshot"
    fi
    if sudo test -f "$SDDM_STATE_DIR/theme.present"; then
      sudo test ! -e "$SDDM_STATE_DIR/theme.absent" || die "invalid SDDM theme snapshot"
      { sudo test -e "$SDDM_STATE_DIR/theme" || sudo test -L "$SDDM_STATE_DIR/theme"; } || die "missing SDDM theme snapshot"
    else
      sudo test -f "$SDDM_STATE_DIR/theme.absent" || die "invalid SDDM theme snapshot"
    fi

    sudo rm -rf -- "$SDDM_THEME_DIR"
    sudo rm -f -- "$SDDM_CONFIG"
    if sudo test -f "$SDDM_STATE_DIR/config.present"; then
      sudo cp -a -- "$SDDM_STATE_DIR/10-theme.conf" "$SDDM_CONFIG"
    fi
    if sudo test -f "$SDDM_STATE_DIR/theme.present"; then
      sudo cp -a -- "$SDDM_STATE_DIR/theme" "$SDDM_THEME_DIR"
    fi
    sudo rm -rf -- "$SDDM_STATE_DIR"
    say "restored the exact pre-Netrunner SDDM state"
  else
    warn "no pre-install SDDM snapshot found; leaving $SDDM_CONFIG untouched"
    warn "select another greeter before removing that file manually"
    warn "the Netrunner greeter directory was also left in place"
  fi
}

restart_shell() {
  if command -v omarchy >/dev/null 2>&1; then
    say "restarting the shell"
    # A full restart, not a hot-reload: bar widget instances are not rebuilt by
    # the plugin reloader, so a swapped menu widget would otherwise not appear.
    omarchy restart shell
  else
    warn "omarchy not on PATH -- run 'omarchy restart shell' yourself"
  fi
}

do_plugins=0 do_sddm=0 uninstall=0
[ $# -gt 0 ] || { usage; exit 1; }
for arg in "$@"; do
  case "$arg" in
    --plugins)   do_plugins=1 ;;
    --sddm)      do_sddm=1 ;;
    --all)       do_plugins=1; do_sddm=1 ;;
    --uninstall) uninstall=1 ;;
    -h|--help)   usage; exit 0 ;;
    *)           usage; die "unknown option: $arg" ;;
  esac
done

if [ "$uninstall" = 1 ]; then
  # --uninstall on its own removes the plugins; --sddm widens it to the greeter.
  [ "$do_sddm" = 1 ] && uninstall_sddm
  uninstall_plugins
  restart_shell
  exit 0
fi

[ "$do_plugins" = 1 ] && { install_plugins; restart_shell; }
[ "$do_sddm" = 1 ] && install_sddm
exit 0
