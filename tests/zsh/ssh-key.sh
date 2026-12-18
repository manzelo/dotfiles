#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
mkdir -p "$TEST_TMP_DIR/config/dotzelo"
touch "$TEST_TMP_DIR/key with spaces"

run_startup() {
  rm -f "$TEST_TMP_DIR/keychain-calls"
  printf '%s\n' 'GIT_AUTO_FETCH_ENABLED=false' "$@" > "$TEST_TMP_DIR/config/dotzelo/zshrc.local"
  DOTZELO_TEST_ROOT="$DOTFILES_DIR" DOTZELO_TEST_TMP="$TEST_TMP_DIR" \
    ZDOTDIR="$DOTFILES_DIR/zsh" zsh -f > "$TEST_OUTPUT" <<'ZSH'
setopt ERR_EXIT
unset DOTZELO_SSH_KEY SSH_AUTH_SOCK
keychain() {
  printf '%s\n' "$@" >> "$DOTZELO_TEST_TMP/keychain-calls"
  print 'export SSH_AUTH_SOCK=dotzelo-test-agent'
}
source "$DOTZELO_TEST_ROOT/zsh/.zshrc"
print -r -- "SSH_AUTH_SOCK=${SSH_AUTH_SOCK-}"
ZSH
}

# Missing, disabled or nonexistent selections must never invoke keychain.
for setting in '' 'DOTZELO_SSH_KEY=""' "DOTZELO_SSH_KEY=\"$TEST_TMP_DIR/missing\""; do
  run_startup "$setting"
  [[ ! -e "$TEST_TMP_DIR/keychain-calls" ]]
  [[ $(cat "$TEST_OUTPUT") == 'SSH_AUTH_SOCK=' ]]
done

# Honor the local choice exactly, including spaces, and apply the agent settings.
run_startup "DOTZELO_SSH_KEY=\"$TEST_TMP_DIR/key with spaces\""
[[ $(cat "$TEST_TMP_DIR/keychain-calls") == $'--eval\n--quiet\n--agents\nssh\n'"$TEST_TMP_DIR/key with spaces" ]]
assert_output_contains 'SSH_AUTH_SOCK=dotzelo-test-agent'

# Fresh local settings suggest the usual filename without loading anything.
zsh -f -c '
  source "$1/templates/zshrc.local"
  [[ "$DOTZELO_SSH_KEY" == "$HOME/.ssh/id_ed25519" ]]
' zsh "$DOTFILES_DIR"
echo 'Local SSH key tests: OK'
