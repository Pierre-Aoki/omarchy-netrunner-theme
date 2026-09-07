#!/usr/bin/env bash
# Netrunner extras installer.
#
# The theme itself needs nothing from this script: `omarchy theme set netrunner`
# is enough. This installs the parts a theme directory cannot carry -- the lock
# screen, the SUPER+SPACE menu, the notification service, the SDDM greeter, and
# the starship, tmux and Yazi dressing.
set -euo pipefail

EXTRAS="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OMARCHY_PATH="${OMARCHY_PATH:-/usr/share/omarchy}"
CONFIG="$HOME/.config/omarchy"
SHELL_JSON="$CONFIG/shell.json"
PLUGINS=(netrunner.lock netrunner.menu netrunner.notifications)

say()  { printf '\033[1m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[33m==>\033[0m %s\n' "$*" >&2; }
die()  { printf '\033[31m==>\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<EOF
Usage: extras/install.sh [--plugins] [--starship] [--tmux] [--yazi] [--sddm]
                        [--all] [--uninstall]

  --plugins    Lock screen, menu, notifications (Quickshell plugins, no root)
  --starship   Shell prompt, regenerated on every theme switch
  --tmux       tmux status bar (drops a file in, adds one source-file line)
  --yazi       Yazi flavor, regenerated on every theme switch
  --sddm       SDDM greeter theme (needs sudo, writes outside \$HOME)
  --all        Everything above
  --uninstall  Undo. On its own it removes the plugins and restores the stock
               lock screen, menu and notifications; add --starship, --tmux,
               --yazi or --sddm to also undo those.

--starship, --tmux and --yazi are not Netrunner-specific: all three follow
whatever Omarchy theme is active, so they keep working after
\`omarchy theme set <other>\`.

Nothing is installed without one of these flags.
EOF
}

need() { command -v "$1" >/dev/null 2>&1 || die "missing required command: $1"; }

backup() {
  # The repo has no version control on the target side; keep the displaced copy.
  local path="$1"
  [ -e "$path" ] || return 0
  # Re-running the installer must not stack identical copies: if one of the
  # existing backups already matches, the file has not changed since and there
  # is nothing new to preserve.
  local existing
  for existing in "$path".bak.*; do
    [ -e "$existing" ] || continue
    cmp -s "$path" "$existing" && return 0
  done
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

  # netrunner.lock and netrunner.notifications are services: they are active
  # purely by being listed in .plugins. netrunner.menu takes the place of
  # omarchy.menu in the bar, and every stock counterpart goes into
  # disabledPlugins so the two do not run alongside -- two notification
  # daemons would both claim the org.freedesktop.Notifications bus name, and
  # only one of them would win.
  patch_shell_json '
    .plugins = ((.plugins // [])
      | reduce ["netrunner.lock", "netrunner.notifications"][] as $id
          (.; if any(.id == $id) then . else . + [{"id": $id}] end))
    | .disabledPlugins = (((.disabledPlugins // [])
        + ["omarchy.lock", "omarchy.menu", "omarchy.notifications"]) | unique)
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
    .plugins = ((.plugins // [])
      | map(select(.id != "netrunner.lock" and .id != "netrunner.notifications")))
    | .disabledPlugins = ((.disabledPlugins // [])
      | map(select(. != "omarchy.lock" and . != "omarchy.menu" and . != "omarchy.notifications")))
    | .bar.layout.left = ((.bar.layout.left // [])
      | map(if .id == "netrunner.menu" then .id = "omarchy.menu" else . end))
    | if (.disabledPlugins | length) == 0 then del(.disabledPlugins) else . end
  '
  say "shell.json restored to the stock lock screen, menu and notifications"
}

# --- tmux -------------------------------------------------------------------
# The theme file is dropped in beside the user's own config and pulled in with
# a single source-file line, rather than replacing tmux.conf: it sets colours
# and formats only, and has no business overwriting anyone's prefix or key
# bindings.
TMUX_DIR="$HOME/.config/tmux"
TMUX_CONF="$TMUX_DIR/tmux.conf"
TMUX_THEME="$TMUX_DIR/netrunner.tmux.conf"
TMUX_SOURCE_LINE='source-file ~/.config/tmux/netrunner.tmux.conf'

install_tmux() {
  mkdir -p "$TMUX_DIR"
  backup "$TMUX_THEME"
  cp -a "$EXTRAS/tmux/netrunner.tmux.conf" "$TMUX_THEME"
  say "installed $TMUX_THEME"

  if [ -e "$TMUX_CONF" ] && grep -qF 'netrunner.tmux.conf' "$TMUX_CONF"; then
    say "tmux.conf already sources it"
  else
    backup "$TMUX_CONF"
    # Appended, so it wins over anything the user set earlier in the file.
    printf '\n# Netrunner theme\n%s\n' "$TMUX_SOURCE_LINE" >> "$TMUX_CONF"
    say "added the source-file line to $TMUX_CONF"
  fi

  # Reload only if a server is already up; `tmux source-file` with no server
  # running would start one and leave it behind. The reload is a convenience,
  # never a condition: a config that errors on the way in must not abort an
  # install that has already put every file in place.
  if command -v tmux >/dev/null 2>&1 && tmux has-session 2>/dev/null; then
    if tmux source-file "$TMUX_CONF" 2>/dev/null; then
      say "reloaded the running tmux"
    else
      warn "could not reload the running tmux -- it applies at your next one"
    fi
  else
    say "no tmux server running -- it applies at your next tmux"
  fi
}

uninstall_tmux() {
  if [ -e "$TMUX_CONF" ] && grep -qF 'netrunner.tmux.conf' "$TMUX_CONF"; then
    backup "$TMUX_CONF"
    # Drop the source-file line and the comment directly above it.
    sed -i '/^# Netrunner theme$/d; \#netrunner\.tmux\.conf#d' "$TMUX_CONF"
    say "removed the source-file line from $TMUX_CONF"
  fi
  [ -e "$TMUX_THEME" ] && { rm -f "$TMUX_THEME"; say "removed $TMUX_THEME"; }
  return 0
}

# --- yazi -------------------------------------------------------------------
# Nothing here is a colour. The hook regenerates the flavor from the *active*
# theme's colors.toml on every `omarchy theme set`, so Yazi is never pinned to
# one palette -- Netrunner included.
YAZI_DIR="$HOME/.config/yazi"
YAZI_HOOK="$CONFIG/hooks/theme-set.d/yazi-flavor.hook"

install_yazi() {
  mkdir -p "$CONFIG/hooks/theme-set.d" "$YAZI_DIR"
  backup "$YAZI_HOOK"
  cp -a "$EXTRAS/yazi/yazi-flavor.hook" "$YAZI_HOOK"
  chmod +x "$YAZI_HOOK"
  say "installed $YAZI_HOOK"

  backup "$YAZI_DIR/theme.toml"
  cp -a "$EXTRAS/yazi/theme.toml" "$YAZI_DIR/theme.toml"
  say "installed $YAZI_DIR/theme.toml"

  # Generate once now, so the flavor exists before the next theme switch.
  #
  # The hook's own exit code is not the test. It returns 0 when the active
  # theme has no colors.toml -- on purpose, so that a theme switch is never
  # broken by a theme it cannot read -- which would have this report a flavor
  # it never wrote. Check for the file instead.
  "$YAZI_HOOK" || true
  if [ -s "$HOME/.config/yazi/flavors/omarchy.yazi/flavor.toml" ]; then
    say "flavor generated"
  else
    warn "no flavor written yet -- it will be generated at your next 'omarchy theme set'"
  fi
}

uninstall_yazi() {
  [ -e "$YAZI_HOOK" ] && { rm -f "$YAZI_HOOK"; say "removed $YAZI_HOOK"; }
  if [ -d "$YAZI_DIR/flavors/omarchy.yazi" ]; then
    rm -rf "$YAZI_DIR/flavors/omarchy.yazi"
    say "removed the generated flavor"
  fi
  if [ -e "$YAZI_DIR/theme.toml" ] && grep -q 'omarchy' "$YAZI_DIR/theme.toml"; then
    backup "$YAZI_DIR/theme.toml"
    rm -f "$YAZI_DIR/theme.toml"
    say "removed $YAZI_DIR/theme.toml (a copy is kept beside it)"
  fi
  return 0
}

# --- starship ---------------------------------------------------------------
# Same shape as the Yazi hook: nothing in the template is a colour. Omarchy
# renders every ~/.config/omarchy/themed/*.tpl into the current theme directory
# on `omarchy theme set`, resolving each role against the *active* theme, so the
# prompt follows a switch to another theme instead of staying crimson.
THEMED_DIR="$CONFIG/themed"
STARSHIP_TPL="$THEMED_DIR/starship.toml.tpl"
STARSHIP_GENERATED="$HOME/.local/state/omarchy/current/theme/starship.toml"
BASHRC="$HOME/.bashrc"
STARSHIP_BEGIN="# Netrunner starship prompt -- begin"
STARSHIP_END="# Netrunner starship prompt -- end"

# Rendering only happens on the way through `omarchy theme set`. Re-applying the
# theme already in use is the supported way to force it, and is idempotent.
rerender_templates() {
  command -v omarchy >/dev/null 2>&1 || {
    warn "omarchy not on PATH -- run 'omarchy theme set <your theme>' to render the template"
    return 0
  }
  local current
  current="$(omarchy theme current 2>/dev/null || true)"
  [ -n "$current" ] || {
    warn "could not read the current theme -- run 'omarchy theme set <your theme>' to render the template"
    return 0
  }
  say "re-applying $current to render the template"
  omarchy theme set "$current" || warn "theme re-apply failed -- run it yourself to render the template"
}

install_starship() {
  command -v starship >/dev/null 2>&1 ||
    warn "starship is not on PATH -- installing anyway, the prompt shows up once it is"

  mkdir -p "$THEMED_DIR"
  backup "$STARSHIP_TPL"
  cp -a "$EXTRAS/starship/starship.toml.tpl" "$STARSHIP_TPL"
  say "installed $STARSHIP_TPL"

  if [ -e "$BASHRC" ] && grep -qF "$STARSHIP_BEGIN" "$BASHRC"; then
    say ".bashrc already points STARSHIP_CONFIG at the generated file"
  else
    backup "$BASHRC"
    # Appended, not inserted ahead of Omarchy's rc. `starship init bash` never
    # reads the config -- only `starship prompt` does, once per prompt, in a
    # fresh process -- so the export works wherever it lands, and appending
    # keeps this out of the block .bashrc tells you not to touch.
    cat >>"$BASHRC" <<EOF

$STARSHIP_BEGIN
# The prompt is generated from the active theme's colors.toml into the path
# below. Guarded: with the file missing, starship falls back to
# ~/.config/starship.toml instead of leaving you with a bare prompt.
_netrunner_starship="\$HOME/.local/state/omarchy/current/theme/starship.toml"
[ -r "\$_netrunner_starship" ] && export STARSHIP_CONFIG="\$_netrunner_starship"
unset _netrunner_starship
$STARSHIP_END
EOF
    say "added the STARSHIP_CONFIG block to $BASHRC"
  fi

  rerender_templates

  # The guard in .bashrc is silent by design, so a template that never rendered
  # would just leave the old prompt in place with nothing to explain it. Check
  # for the generated file rather than trusting the re-apply.
  if [ -s "$STARSHIP_GENERATED" ]; then
    say "prompt generated -- open a new terminal to see it"
  else
    warn "no prompt generated yet -- it appears at your next 'omarchy theme set'"
  fi
}

uninstall_starship() {
  if [ -e "$BASHRC" ] && grep -qF "$STARSHIP_BEGIN" "$BASHRC"; then
    backup "$BASHRC"
    # Marker-delimited, so the whole block goes and nothing around it does.
    # The blank line the installer put in front of the block goes with it,
    # otherwise an install/uninstall cycle stacks one empty line each time.
    # A blank line is held back until the next line says whether to keep it.
    local tmp
    tmp="$(mktemp)"
    awk -v b="$STARSHIP_BEGIN" -v e="$STARSHIP_END" '
      $0 == b { blank = 0; skip = 1; next }
      skip    { if ($0 == e) skip = 0; next }
      /^$/    { if (blank) print ""; blank = 1; next }
      { if (blank) { print ""; blank = 0 } print }
      END { if (blank) print "" }
    ' "$BASHRC" >"$tmp" || { rm -f "$tmp"; die "failed to edit $BASHRC"; }
    mv "$tmp" "$BASHRC"
    say "removed the STARSHIP_CONFIG block from $BASHRC"
  fi
  [ -e "$STARSHIP_TPL" ] && { rm -f "$STARSHIP_TPL"; say "removed $STARSHIP_TPL"; }
  # Drop the rendered copy too. Left in place it is harmless, but the fallback
  # to ~/.config/starship.toml would not take effect until the next theme set.
  [ -e "$STARSHIP_GENERATED" ] && { rm -f "$STARSHIP_GENERATED"; say "removed the generated prompt"; }
  return 0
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

do_plugins=0 do_starship=0 do_tmux=0 do_yazi=0 do_sddm=0 uninstall=0
[ $# -gt 0 ] || { usage; exit 1; }
for arg in "$@"; do
  case "$arg" in
    --plugins)   do_plugins=1 ;;
    --starship)  do_starship=1 ;;
    --tmux)      do_tmux=1 ;;
    --yazi)      do_yazi=1 ;;
    --sddm)      do_sddm=1 ;;
    --all)       do_plugins=1; do_starship=1; do_tmux=1; do_yazi=1; do_sddm=1 ;;
    --uninstall) uninstall=1 ;;
    -h|--help)   usage; exit 0 ;;
    *)           usage; die "unknown option: $arg" ;;
  esac
done

if [ "$uninstall" = 1 ]; then
  # --uninstall on its own removes the plugins. Naming any target narrows it to
  # the ones named, so `--uninstall --tmux` leaves the shell alone.
  targeted=$(( do_plugins + do_starship + do_tmux + do_yazi + do_sddm ))
  [ "$do_sddm" = 1 ] && uninstall_sddm
  [ "$do_starship" = 1 ] && uninstall_starship
  [ "$do_tmux" = 1 ] && uninstall_tmux
  [ "$do_yazi" = 1 ] && uninstall_yazi
  if [ "$targeted" = 0 ] || [ "$do_plugins" = 1 ]; then
    uninstall_plugins
    restart_shell
  fi
  exit 0
fi

[ "$do_plugins" = 1 ] && { install_plugins; restart_shell; }
[ "$do_starship" = 1 ] && install_starship
[ "$do_tmux" = 1 ] && install_tmux
[ "$do_yazi" = 1 ] && install_yazi
[ "$do_sddm" = 1 ] && install_sddm
exit 0
