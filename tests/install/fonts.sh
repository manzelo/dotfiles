#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
source "$DOTFILES_DIR/lib/ui.sh"
source "$DOTFILES_DIR/lib/system.sh"
source "$DOTFILES_DIR/install/linux/font.sh"
installed=keep status=keep src=keep name=keep dest=keep detail=keep

# Exercise the Windows/Bash boundary without invoking Windows or its registry.
run_ps1() { printf '%s' "$ps_reply"; return "$ps_status"; }
ps_status=0
ps_reply=$'unchanged\talready correct\r\n'
run_ps1_result 'Windows Terminal' unused.ps1 > "$TEST_OUTPUT"
assert_output_contains '[✓] Windows Terminal - already correct'
ps_reply=$'new\tinstalled'
run_ps1_result 'Regular.ttf' unused.ps1 > "$TEST_OUTPUT"
assert_output_contains '[+] Regular.ttf - installed'
ps_reply=$'updated\tfont updated'
run_ps1_result 'Regular.ttf' unused.ps1 > "$TEST_OUTPUT"
assert_output_contains '[✓] Regular.ttf - font updated'
ps_reply=$'warning\tsettings.json not found'
run_ps1_result 'Windows Terminal' unused.ps1 > "$TEST_OUTPUT"
[[ ${#DOTZELO_WARNINGS[@]} == 1 ]]
assert_output_contains '[!] Windows Terminal'
ps_status=1
ps_reply='access denied'
if run_ps1_result 'Regular.ttf' unused.ps1 > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 1 ]]
assert_output_contains '[x] Regular.ttf - access denied'
ps_status=0
ps_reply='unexpected'
if run_ps1_result 'Regular.ttf' unused.ps1 > "$TEST_OUTPUT"; then exit 1; fi
[[ ${#DOTZELO_ERRORS[@]} == 2 ]]

# Native font installation: real file operations, a stub for fc-cache.
font_download_dir="$TEST_TMP_DIR/download"
DOTZELO_FONTS="$TEST_TMP_DIR/installed"
mkdir -p "$font_download_dir"
printf 'font v1\n' > "$font_download_dir/JetBrainsMonoNerdFont-Regular.ttf"
cache_status=0
fc-cache() { printf 'rebuilt\n' >> "$TEST_TMP_DIR/cache"; return "$cache_status"; }
install_linux_fonts "$font_download_dir/JetBrainsMonoNerdFont-Regular.ttf" > "$TEST_OUTPUT"
assert_output_contains '[+] JetBrains Mono Regular - installed'
cmp "$font_download_dir/JetBrainsMonoNerdFont-Regular.ttf" "$DOTZELO_FONTS/JetBrainsMonoNerdFont-Regular.ttf"
[[ $(wc -l < "$TEST_TMP_DIR/cache") == 1 ]]
install_linux_fonts "$font_download_dir/JetBrainsMonoNerdFont-Regular.ttf" > "$TEST_OUTPUT"
assert_output_contains '[✓] JetBrains Mono Regular - up to date'
[[ $(wc -l < "$TEST_TMP_DIR/cache") == 1 ]]
printf 'font v2\n' > "$font_download_dir/JetBrainsMonoNerdFont-Regular.ttf"
install_linux_fonts "$font_download_dir/JetBrainsMonoNerdFont-Regular.ttf" > "$TEST_OUTPUT"
assert_output_contains '[✓] JetBrains Mono Regular - font updated'
[[ $(wc -l < "$TEST_TMP_DIR/cache") == 2 ]]
cache_status=1
printf 'font v3\n' > "$font_download_dir/JetBrainsMonoNerdFont-Regular.ttf"
if install_linux_fonts "$font_download_dir/JetBrainsMonoNerdFont-Regular.ttf" > "$TEST_OUTPUT"; then exit 1; fi
assert_output_contains '[x] Font cache - could not rebuild the cache'

# A directory named like a font must not receive the download or report success.
rm "$DOTZELO_FONTS/JetBrainsMonoNerdFont-Regular.ttf"
mkdir "$DOTZELO_FONTS/JetBrainsMonoNerdFont-Regular.ttf"
if install_linux_fonts "$font_download_dir/JetBrainsMonoNerdFont-Regular.ttf" > "$TEST_OUTPUT" 2>&1; then exit 1; fi
assert_output_contains '[x] JetBrains Mono Regular - could not copy'
assert_output_not_contains '[+]'
[[ $(find "$DOTZELO_FONTS" -type f | wc -l) == 0 ]]
[[ $(wc -l < "$TEST_TMP_DIR/cache") == 3 ]]
[[ "$installed:$status:$src:$name:$dest:$detail" == keep:keep:keep:keep:keep:keep ]]
echo 'Font status tests: OK'
