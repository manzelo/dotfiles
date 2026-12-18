#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
mkdir -p "$TEST_TMP_DIR/completions/trusted" "$TEST_TMP_DIR/completions/insecure"
printf '#compdef dotzelo-trusted\n' > "$TEST_TMP_DIR/completions/trusted/_dotzelo_trusted"
printf '#compdef dotzelo-insecure\n' > "$TEST_TMP_DIR/completions/insecure/_dotzelo_insecure"
chmod o+w "$TEST_TMP_DIR/completions/insecure"

# An insecure directory must not prompt or prevent trusted completions loading.
if ! DOTZELO_TEST_ROOT="$DOTFILES_DIR" DOTZELO_TEST_TMP="$TEST_TMP_DIR" \
  zsh -f > "$TEST_OUTPUT" 2>&1 <<'ZSH'
setopt ERR_EXIT
DOTZELO_CACHE="$XDG_CACHE_HOME/dotzelo"
mkdir -p "$DOTZELO_CACHE"
fpath=("$DOTZELO_TEST_TMP/completions/trusted" "$DOTZELO_TEST_TMP/completions/insecure" $fpath)
source "$DOTZELO_TEST_ROOT/zsh/completion.zsh"
[[ ${_comps[dotzelo-trusted]-} == _dotzelo_trusted ]]
[[ -z ${_comps[dotzelo-insecure]-} ]]
[[ -f "$DOTZELO_CACHE/zcompdump" ]]
ZSH
then
  cat "$TEST_OUTPUT" >&2
  exit 1
fi
assert_output_not_contains 'initialization aborted'
assert_output_not_contains "can't open terminal"
echo 'Completion tests: OK'
