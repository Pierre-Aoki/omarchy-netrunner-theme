#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALLER="$ROOT/extras/install.sh"
TEST_DIR="$(mktemp -d)"
trap 'rm -rf "$TEST_DIR"' EXIT

fail() {
  printf 'FAIL: %s\n' "$*" >&2
  exit 1
}

assert_exists() {
  [ -e "$1" ] || [ -L "$1" ] || fail "expected $1 to exist"
}

assert_absent() {
  [ ! -e "$1" ] && [ ! -L "$1" ] || fail "expected $1 to be absent"
}

FAKE_BIN="$TEST_DIR/bin"
FAKE_OMARCHY="$TEST_DIR/omarchy"
mkdir -p "$FAKE_BIN" "$FAKE_OMARCHY/config/omarchy"
printf '#!/usr/bin/env bash\nexit 0\n' > "$FAKE_BIN/omarchy"
chmod +x "$FAKE_BIN/omarchy"
printf '#!/usr/bin/env bash\nexec "$@"\n' > "$FAKE_BIN/sudo"
chmod +x "$FAKE_BIN/sudo"
printf '%s\n' '{"plugins":[],"disabledPlugins":[],"bar":{"layout":{"left":[]}}}' \
  > "$FAKE_OMARCHY/config/omarchy/shell.json"

export PATH="$FAKE_BIN:/usr/bin:/bin"
export OMARCHY_PATH="$FAKE_OMARCHY"

test_existing_state_round_trip() {
  local home="$TEST_DIR/existing-home"
  local config="$home/.config/omarchy"
  mkdir -p "$config/plugins/netrunner.lock" "$config/plugins/netrunner.menu"
  printf 'original lock\n' > "$config/plugins/netrunner.lock/original"
  printf 'original menu\n' > "$config/plugins/netrunner.menu/original"
  printf '%s\n' \
    '{"plugins":[{"id":"custom.service"}],"disabledPlugins":["omarchy.menu"],"bar":{"layout":{"left":[{"id":"custom.menu"}]}}}' \
    > "$config/shell.json"
  cp -a "$config/shell.json" "$TEST_DIR/original-shell.json"

  HOME="$home" "$INSTALLER" --plugins
  assert_exists "$config/.netrunner-extras-state/version"
  assert_exists "$config/plugins/netrunner.lock/Service.qml"
  assert_exists "$config/plugins/netrunner.menu/Menu.qml"

  # A reinstall must keep the first snapshot, not snapshot Netrunner itself.
  HOME="$home" "$INSTALLER" --plugins
  HOME="$home" "$INSTALLER" --uninstall

  cmp -s "$TEST_DIR/original-shell.json" "$config/shell.json" || fail "shell.json was not restored byte-for-byte"
  assert_exists "$config/plugins/netrunner.lock/original"
  assert_exists "$config/plugins/netrunner.menu/original"
  assert_absent "$config/.netrunner-extras-state"
}

test_absent_state_round_trip() {
  local home="$TEST_DIR/absent-home"
  local config="$home/.config/omarchy"

  HOME="$home" "$INSTALLER" --plugins
  assert_exists "$config/shell.json"
  assert_exists "$config/plugins/netrunner.lock"
  assert_exists "$config/plugins/netrunner.menu"

  HOME="$home" "$INSTALLER" --uninstall
  assert_absent "$config/shell.json"
  assert_absent "$config/plugins/netrunner.lock"
  assert_absent "$config/plugins/netrunner.menu"
  assert_absent "$config/.netrunner-extras-state"
}

test_full_sddm_round_trip() {
  local home="$TEST_DIR/sddm-home"
  local rootfs="$TEST_DIR/rootfs"
  local installer="$TEST_DIR/install-under-test.sh"
  local themes="$rootfs/usr/share/sddm/themes"
  local config_dir="$rootfs/etc/sddm.conf.d"
  local state_dir="$rootfs/var/lib/omarchy-netrunner-theme"
  mkdir -p "$themes/netrunner" "$config_dir"
  printf 'original greeter\n' > "$themes/netrunner/original"
  printf '[Theme]\nCurrent=omarchy\n' > "$config_dir/10-theme.conf"

  sed \
    -e "s#^SDDM_THEME_DIR=.*#SDDM_THEME_DIR=\"$themes/netrunner\"#" \
    -e "s#^SDDM_CONFIG_DIR=.*#SDDM_CONFIG_DIR=\"$config_dir\"#" \
    -e "s#^SDDM_STATE_DIR=.*#SDDM_STATE_DIR=\"$state_dir\"#" \
    "$INSTALLER" > "$installer"
  chmod +x "$installer"

  # The copied installer resolves extras beside itself, so mirror only the
  # payload it needs into the temporary test root.
  cp -a "$ROOT/extras/plugins" "$ROOT/extras/sddm" "$TEST_DIR/"

  HOME="$home" "$installer" --all
  grep -qx 'Current=netrunner' "$config_dir/10-theme.conf" || fail "Netrunner SDDM config was not selected"
  assert_exists "$themes/netrunner/Main.qml"
  assert_exists "$state_dir/snapshot.complete"

  # --sddm widens uninstall; it must not accidentally skip plugin rollback.
  HOME="$home" "$installer" --uninstall --sddm
  grep -qx 'Current=omarchy' "$config_dir/10-theme.conf" || fail "original SDDM config was not restored"
  assert_exists "$themes/netrunner/original"
  assert_absent "$state_dir"
  assert_absent "$home/.config/omarchy/shell.json"
  assert_absent "$home/.config/omarchy/plugins/netrunner.lock"
  assert_absent "$home/.config/omarchy/plugins/netrunner.menu"
}

test_existing_state_round_trip
test_absent_state_round_trip
test_full_sddm_round_trip
printf 'PASS: extras plugin install/uninstall round trips\n'
