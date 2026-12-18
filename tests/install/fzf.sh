#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
source "$DOTFILES_DIR/lib/ui.sh"
source "$DOTFILES_DIR/install/fzf.sh"
source "$DOTFILES_DIR/lib/link.sh"

DOTZELO_DATA="$TEST_TMP_DIR/data space"
DOTZELO_BIN="$TEST_TMP_DIR/bin"
mkdir -p "$DOTZELO_DATA/fzf" "$DOTZELO_BIN"
before=keep after=keep fzf_dir=keep FZF_DIR=keep

# Only replace the download/installer: exercise binary checks and real links.
sync_git_repo() { :; }
export FZF_TEST_INSTALL_STATUS=0 FZF_TEST_BINARY_STATUS=0
export FZF_TEST_NEW_VERSION=1.0
export FZF_TEST_BINARY_SOURCE="$TEST_TMP_DIR/binary"
cat > "$FZF_TEST_BINARY_SOURCE" <<'EOF'
#!/bin/bash
[ "$FZF_TEST_BINARY_STATUS" -eq 0 ] || exit 1
cat "$(dirname "$(readlink -f "$0")")/version"
EOF
chmod +x "$FZF_TEST_BINARY_SOURCE"
cat > "$DOTZELO_DATA/fzf/install" <<'EOF'
#!/bin/bash
set -e
[ "$FZF_TEST_INSTALL_STATUS" -eq 0 ] || exit 1
bin_dir="$(dirname "$0")/bin"
mkdir -p "$bin_dir"
cp "$FZF_TEST_BINARY_SOURCE" "$bin_dir/fzf"
printf '%s\n' "$FZF_TEST_NEW_VERSION" > "$bin_dir/version"
EOF
chmod +x "$DOTZELO_DATA/fzf/install"

install_fzf > "$TEST_OUTPUT"
assert_output_contains '[+] fzf' '1.0'
[[ $(readlink "$DOTZELO_BIN/fzf") == "$DOTZELO_DATA/fzf/bin/fzf" ]]

install_fzf > "$TEST_OUTPUT"
assert_output_contains '[✓] fzf' 'up to date (1.0)' 'already correct'

FZF_TEST_NEW_VERSION=2.0
install_fzf > "$TEST_OUTPUT"
assert_output_contains '[✓] fzf' '1.0 → 2.0'

# An old executable must not hide a failed installation.
FZF_TEST_INSTALL_STATUS=1
if install_fzf > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 1 ]]
assert_output_contains '[x] fzf'
assert_output_not_contains '[✓]'
[[ $("$DOTZELO_BIN/fzf" --version) == 2.0 ]]

FZF_TEST_INSTALL_STATUS=0
FZF_TEST_BINARY_STATUS=1
if install_fzf > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 2 ]]
assert_output_contains 'could not read the local version'
[[ "$before:$after:$fzf_dir:$FZF_DIR" == keep:keep:keep:keep ]]
echo 'fzf tests: OK'
