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

backup_plugin() {
  # Plugin backups MUST be hidden. PluginRegistry.rescan() globs
  # ~/.config/omarchy/plugins/*/ and registers every directory holding a
  # manifest.json, so a plain `netrunner.lock.bak.<epoch>` beside the original
  # would register a second plugin under the same id. A leading dot keeps it
  # out of the glob -- the same convention `omarchy plugin clone` uses.
  local id="$1"
  local src="$CONFIG/plugins/$id"
  [ -e "$src" ] || return 0
  local dest="$CONFIG/plugins/.$id.bak.$(date +%s)"
  cp -a "$src" "$dest"
  say "backed up $id -> $dest"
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
  for p in "${PLUGINS[@]}"; do
    backup_plugin "$p"
    rm -rf "$CONFIG/plugins/$p"
    cp -a "$EXTRAS/plugins/$p" "$CONFIG/plugins/$p"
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

install_sddm() {
  [ -d "$EXTRAS/sddm/netrunner" ] || die "extras/sddm/netrunner is missing"
  say "installing the SDDM greeter (sudo required)"
  sudo install -d /usr/share/sddm/themes/netrunner
  sudo cp -a "$EXTRAS/sddm/netrunner/." /usr/share/sddm/themes/netrunner/
  sudo install -d /etc/sddm.conf.d
  printf '[Theme]\nCurrent=netrunner\n' | sudo tee /etc/sddm.conf.d/10-theme.conf >/dev/null
  say "SDDM greeter installed and selected (takes effect at the next login screen)"
}

uninstall_sddm() {
  say "removing the SDDM greeter (sudo required)"
  sudo rm -rf /usr/share/sddm/themes/netrunner
  sudo rm -f /etc/sddm.conf.d/10-theme.conf
  say "SDDM reverted to its default greeter"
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
  if [ "$do_sddm" = 0 ] || [ "$do_plugins" = 1 ]; then
    uninstall_plugins
    restart_shell
  fi
  exit 0
fi

[ "$do_plugins" = 1 ] && { install_plugins; restart_shell; }
[ "$do_sddm" = 1 ] && install_sddm
exit 0
