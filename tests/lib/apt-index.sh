#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
source "$DOTFILES_DIR/lib/ui.sh"
source "$DOTFILES_DIR/lib/install.sh"
mkdir -p "$TEST_TMP_DIR/lists/partial"

# Real signatures: contents count, while lock files and mtimes do not.
empty=$(apt_index_signature "$TEST_TMP_DIR/lists")
printf 'version 1\n' > "$TEST_TMP_DIR/lists/Packages"
before=$(apt_index_signature "$TEST_TMP_DIR/lists")
[[ "$empty" != "$before" ]]
printf 'locked\n' > "$TEST_TMP_DIR/lists/lock"
printf 'in progress\n' > "$TEST_TMP_DIR/lists/partial/download"
touch -d '2000-01-01' "$TEST_TMP_DIR/lists/Packages"
[[ $(apt_index_signature "$TEST_TMP_DIR/lists") == "$before" ]]
printf 'version 2\n' > "$TEST_TMP_DIR/lists/Packages"
[[ $(apt_index_signature "$TEST_TMP_DIR/lists") != "$before" ]]
rm "$TEST_TMP_DIR/lists/Packages"
[[ $(apt_index_signature "$TEST_TMP_DIR/lists") == "$empty" ]]

# Exercise update outcomes without touching the system index or using sudo.
index_state=old
snapshot_status=0
apt_status=0
update_mode=unchanged
apt_index_signature() { printf '%s\n' "$index_state"; return "$snapshot_status"; }
sudo() {
  printf '%s\n' "$*" > "$TEST_TMP_DIR/calls"
  [ "$apt_status" -eq 0 ] || return "$apt_status"
  case "$update_mode" in
    updated) index_state=new ;;
    unreadable) snapshot_status=1 ;;
  esac
}
update_apt_index > "$TEST_OUTPUT"
assert_output_contains '[✓] Package index - up to date'
[[ $(cat "$TEST_TMP_DIR/calls") == 'apt-get update -qq --error-on=any' ]]

update_mode=updated
update_apt_index > "$TEST_OUTPUT"
assert_output_contains '[✓] Package index - updated'

apt_status=1
if update_apt_index > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 1 ]]
assert_output_contains '[x] Package index'
assert_output_not_contains '[✓]'

apt_status=0
update_mode=unreadable
if update_apt_index > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 2 ]]
assert_output_contains "could not verify the package index"

rm "$TEST_TMP_DIR/calls"
if update_apt_index > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 3 ]]
[[ ! -e "$TEST_TMP_DIR/calls" ]]
echo "APT index tests: OK"
