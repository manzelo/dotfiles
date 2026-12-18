#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
source "$DOTFILES_DIR/lib/ui.sh"
source "$DOTFILES_DIR/lib/system.sh"
source "$DOTFILES_DIR/install/default-shell.sh"
zsh_path=keep user_name=keep current_shell=keep
mkdir -p "$TEST_TMP_DIR/bin"
touch "$TEST_TMP_DIR/bin/zsh"
chmod +x "$TEST_TMP_DIR/bin/zsh"
export PATH="$TEST_TMP_DIR/bin:$PATH"

# Never run chsh or modify an account: simulate the passwd entry and sudo.
getent() { printf 'test:x:1000:1000::/home/test:%s\n' "$test_shell"; }
sudo() {
  printf 'called\n' >> "$TEST_TMP_DIR/sudo"
  [ "$chsh_status" -eq 0 ] || return "$chsh_status"
  if [ "$apply_change" = true ]; then test_shell="$TEST_TMP_DIR/bin/zsh"; fi
}
test_shell="$TEST_TMP_DIR/bin/zsh"
chsh_status=0
apply_change=true
set_default_shell > "$TEST_OUTPUT"
assert_output_contains '[✓] Default shell - already correct'
[[ ! -e "$TEST_TMP_DIR/sudo" ]]

test_shell=/bin/bash
set_default_shell > "$TEST_OUTPUT"
assert_output_contains '[✓] Default shell - /bin/bash → '
[[ "$test_shell" == "$TEST_TMP_DIR/bin/zsh" ]]

test_shell=/bin/bash
chsh_status=1
if set_default_shell > "$TEST_OUTPUT"; then exit 1; fi
assert_output_contains '[x] Default shell - could not change the shell'

chsh_status=0
apply_change=false
if set_default_shell > "$TEST_OUTPUT"; then exit 1; fi
assert_output_contains "[x] Default shell - the shell for"
[[ "$zsh_path:$user_name:$current_shell" == keep:keep:keep ]]

# Prerequisite lookup failures must never reach chsh or claim success.
rm "$TEST_TMP_DIR/sudo"
for lookup_failure in zsh user account malformed; do
  (
    # shellcheck disable=SC2317,SC2329 # Stubs are called inside the sourced function.
    case "$lookup_failure" in
      zsh) command() { return 1; } ;;
      user) id() { return 1; } ;;
      account) getent() { return 1; } ;;
      malformed) getent() { printf 'invalid\n'; } ;;
    esac
    if set_default_shell > "$TEST_OUTPUT"; then exit 1; fi
    assert_output_contains '[x] Default shell'
    assert_output_not_contains '[✓]'
    [[ ! -e "$TEST_TMP_DIR/sudo" ]]
  )
done

# A successful chsh does not imply the verification lookup succeeded.
test_shell=/bin/bash
apply_change=true
sudo() { getent() { return 1; }; }
if set_default_shell > "$TEST_OUTPUT"; then exit 1; fi
assert_output_contains 'could not verify the account shell'
echo 'Default shell tests: OK'
