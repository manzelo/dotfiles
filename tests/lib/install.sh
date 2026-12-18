#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
source "$DOTFILES_DIR/lib/ui.sh"
source "$DOTFILES_DIR/lib/install.sh"


# Stub APT/dpkg; Git is exercised with local repositories, without network.
sudo() {
  [ "$apt_status" -eq 0 ] || return "$apt_status"
  dpkg_info="$apt_after"
}
dpkg-query() {
  [ -n "$dpkg_info" ] || return 1
  printf '%s' "$dpkg_info"
}
fake_binary() { return 0; }

apt_status=0
dpkg_info=""
apt_after=$'install ok installed\t1.0'
install_apt_package example fake_binary > "$TEST_OUTPUT"
assert_output_contains '[+] example' '1.0'

install_apt_package example fake_binary > "$TEST_OUTPUT"
assert_output_contains '[✓] example' 'up to date (1.0)'

apt_after=$'install ok installed\t2.0'
install_apt_package example fake_binary > "$TEST_OUTPUT"
assert_output_contains '[✓] example' '1.0 → 2.0'

# A removed package with configuration files left is a new installation.
dpkg_info=$'deinstall ok config-files\t1.0'
install_apt_package example fake_binary > "$TEST_OUTPUT"
assert_output_contains '[+] example'

apt_status=1
if install_apt_package example fake_binary > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 1 ]]
assert_output_contains '[x] example'

apt_status=0
if install_apt_package example dotzelo_nonexistent_binary > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 2 ]]

# A successful APT command alone is not proof the package is installed.
apt_after=""
if install_apt_package example fake_binary > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 3 ]]

upstream="$TEST_TMP_DIR/upstream"
checkout="$TEST_TMP_DIR/repo space"
git init --quiet --initial-branch=main "$upstream"
printf 'first\n' > "$upstream/file"
git -C "$upstream" add file
git -C "$upstream" commit --quiet -m first

sync_git_repo "file://$upstream" "$checkout" example > "$TEST_OUTPUT"
assert_output_contains '[+] example'
before=$(git -C "$checkout" rev-parse HEAD)

sync_git_repo "file://$upstream" "$checkout" example > "$TEST_OUTPUT"
assert_output_contains '[✓] example' 'up to date'

printf 'second\n' >> "$upstream/file"
git -C "$upstream" commit --quiet -am second
after=$(git -C "$upstream" rev-parse HEAD)
sync_git_repo "file://$upstream" "$checkout" example > "$TEST_OUTPUT"
assert_output_contains '[✓] example' "${before:0:7} → ${after:0:7}"
[[ $(git -C "$checkout" rev-parse HEAD) == "$after" ]]

# Failed updates preserve the checkout but must not claim it is up to date.
git -C "$checkout" remote set-url origin "$TEST_TMP_DIR/nonexistent"
sync_git_repo "file://$upstream" "$checkout" example > "$TEST_OUTPUT" 2>&1
assert_output_contains '[!] example' 'keeping the local version'
[[ $(git -C "$checkout" rev-parse HEAD) == "$after" ]]
[[ ${#DOTZELO_WARNINGS[@]} == 1 ]]
[[ ${#DOTZELO_ERRORS[@]} == 3 ]]
DOTZELO_ERRORS=()
dotzelo_summary > "$TEST_OUTPUT"
assert_output_contains 'completed with warnings' 'keeping the local version'
assert_output_not_contains 'without errors'

if sync_git_repo "$TEST_TMP_DIR/nonexistent" "$TEST_TMP_DIR/missing clone" example > "$TEST_OUTPUT" 2>&1; then
  exit 1
fi
[[ ${#DOTZELO_ERRORS[@]} == 1 ]]

# An existing but unusable checkout is an error, not a retained installation.
mkdir -p "$TEST_TMP_DIR/invalid/.git"
if sync_git_repo "file://$upstream" "$TEST_TMP_DIR/invalid" example > "$TEST_OUTPUT" 2>&1; then
  exit 1
fi
[[ ${#DOTZELO_ERRORS[@]} == 2 ]]

# Personal settings use real files: creation, preservation and copy failures.
DOTZELO_ERRORS=()
personal="$TEST_TMP_DIR/personal config"
create_personal_config "$DOTFILES_DIR/templates/gitconfig" "$personal" > "$TEST_OUTPUT"
assert_output_contains '[+]' 'personal settings created'
cmp "$DOTFILES_DIR/templates/gitconfig" "$personal"
printf 'personal settings\n' > "$personal"
create_personal_config "$DOTFILES_DIR/templates/gitconfig" "$personal" > "$TEST_OUTPUT"
[[ $(cat "$personal") == 'personal settings' ]]
assert_output_contains '[✓]' 'personal settings preserved'

ln -s "$TEST_TMP_DIR/nonexistent" "$TEST_TMP_DIR/broken config"
if create_personal_config "$DOTFILES_DIR/templates/gitconfig" "$TEST_TMP_DIR/broken config" > "$TEST_OUTPUT"; then exit 1; fi
[[ -L "$TEST_TMP_DIR/broken config" ]]
[[ ! -e "$TEST_TMP_DIR/nonexistent" ]]
mkdir "$TEST_TMP_DIR/config directory"
if create_personal_config "$DOTFILES_DIR/templates/gitconfig" "$TEST_TMP_DIR/config directory" > "$TEST_OUTPUT"; then exit 1; fi
[[ ! -e "$TEST_TMP_DIR/config directory/gitconfig" ]]
if create_personal_config "$DOTFILES_DIR/templates/gitconfig" "$TEST_TMP_DIR/missing parent/config" > "$TEST_OUTPUT" 2>&1; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 3 ]]
assert_output_contains '[x]' 'could not create personal settings'
echo "Installation helper tests: OK"
