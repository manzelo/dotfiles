#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
source "$DOTFILES_DIR/dotzelo.sh"


# Exercise main without sudo, network access or changes to the account.
dotzelo_banner() { :; }
require_ubuntu() { return 0; }
apt_index_signature() { printf 'unchanged\n'; }
sudo() {
  printf '%s\n' "$*" >> "$TEST_TMP_DIR/calls"
  return "$apt_update_status"
}
install_apt_package() {
  printf '%s\n' "$1" >> "$TEST_TMP_DIR/calls"
  if [ "$1" = "$failed_package" ]; then
    fail "$1" "simulated failure"
    return 1
  fi
  result UNCHANGED "$1" "up to date"
}
# shellcheck disable=SC2317,SC2329 # Called by install_prerequisites through bootstrap.
mkdir() { return 1; }

apt_update_status=1
failed_package=""
if main </dev/null > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 1 ]]
[[ $(cat "$TEST_TMP_DIR/calls") == 'apt-get update -qq --error-on=any' ]]
assert_output_contains "could not refresh the package index"
assert_output_contains 'Installation completed with'

for failed_package in curl git; do
  DOTZELO_ERRORS=()
  : > "$TEST_TMP_DIR/calls"
  apt_update_status=0
  if main </dev/null > "$TEST_OUTPUT"; then exit 1; fi
  [[ ${#DOTZELO_ERRORS[@]} == 1 ]]
  [[ $(tail -n 1 "$TEST_TMP_DIR/calls") == "$failed_package" ]]
  assert_output_contains "[x] $failed_package"
done

DOTZELO_ERRORS=()
failed_package=""
if main </dev/null > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 1 ]]
assert_output_contains 'could not create the directories'
assert_output_contains 'Installation completed with'

# A step returning failure without recording details must still block chsh.
DOTZELO_ERRORS=()
mkdir() { return 0; }
update_apt_index() { return 0; }
install_bat() { return 1; }
install_plugins() { :; }
install_fzf() { :; }
install_nerd_fonts() { :; }
install_symlinks() { :; }
set_default_shell() { touch "$TEST_TMP_DIR/shell-changed"; }
if main </dev/null > "$TEST_OUTPUT"; then exit 1; fi
[[ ! -e "$TEST_TMP_DIR/shell-changed" ]]
assert_output_contains 'step failed without further details'
assert_output_not_contains 'completed without errors'

# Broken required files must stop a fresh process before any system operation.
fixture="$TEST_TMP_DIR/broken repo"
command mkdir -p "$fixture" "$TEST_TMP_DIR/bin"
cp "$DOTFILES_DIR/dotzelo.sh" "$fixture/dotzelo.sh"
cp -a "$DOTFILES_DIR/lib" "$DOTFILES_DIR/install" "$fixture/"
export DOTZELO_TEST_CALLS="$TEST_TMP_DIR/unexpected-sudo"
cat > "$TEST_TMP_DIR/bin/sudo" <<'EOF'
#!/bin/bash
touch "$DOTZELO_TEST_CALLS"
exit 1
EOF
chmod +x "$TEST_TMP_DIR/bin/sudo"
for missing in lib/bootstrap.sh lib/ui.sh lib/link.sh install/plugins.sh; do
  rm "$fixture/$missing"
  if PATH="$TEST_TMP_DIR/bin:$PATH" bash "$fixture/dotzelo.sh" > "$TEST_OUTPUT" 2>&1; then exit 1; fi
  if [ "$missing" = lib/bootstrap.sh ]; then
    assert_output_contains 'bootstrap.sh'
  else
    assert_output_contains 'could not load required file'
  fi
  [[ ! -e "$DOTZELO_TEST_CALLS" ]]
  cp "$DOTFILES_DIR/$missing" "$fixture/$missing"
done
printf 'invalid() {\n' > "$fixture/install/plugins.sh"
if PATH="$TEST_TMP_DIR/bin:$PATH" bash "$fixture/dotzelo.sh" > "$TEST_OUTPUT" 2>&1; then exit 1; fi
assert_output_contains 'could not load required file'
[[ ! -e "$DOTZELO_TEST_CALLS" ]]
echo 'Prerequisite tests: OK'
