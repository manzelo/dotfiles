#!/bin/bash

# shellcheck disable=SC2034 # Used by the test scripts sourcing this helper.
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Keep fixtures and user configuration inside one disposable directory.
setup_test() {
  TEST_TMP_DIR=$(mktemp -d)
  TEST_OUTPUT="$TEST_TMP_DIR/output"
  trap 'rm -rf -- "$TEST_TMP_DIR"' EXIT
  export HOME="$TEST_TMP_DIR/home space"
  export XDG_CONFIG_HOME="$TEST_TMP_DIR/config" XDG_DATA_HOME="$TEST_TMP_DIR/data" XDG_CACHE_HOME="$TEST_TMP_DIR/cache"
  export ZDOTDIR="$HOME" GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
  export GIT_AUTHOR_NAME=Test GIT_AUTHOR_EMAIL=test@example.invalid
  export GIT_COMMITTER_NAME=Test GIT_COMMITTER_EMAIL=test@example.invalid
  mkdir -p "$HOME"
}

assert_output_contains() {
  local actual expected
  actual=$(cat "$TEST_OUTPUT") || return 1
  for expected in "$@"; do
    if [[ "$actual" != *"$expected"* ]]; then
      printf '%s:%s: expected text missing : %s\n%s\n' \
        "${BASH_SOURCE[1]}" "${BASH_LINENO[0]}" "$expected" "$actual" >&2
      return 1
    fi
  done
}

assert_output_not_contains() {
  local actual
  actual=$(cat "$TEST_OUTPUT") || return 1
  if [[ "$actual" == *"$1"* ]]; then
    printf '%s:%s: unexpected text : %s\n%s\n' \
      "${BASH_SOURCE[1]}" "${BASH_LINENO[0]}" "$1" "$actual" >&2
    return 1
  fi
}
