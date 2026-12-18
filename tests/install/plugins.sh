#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
source "$DOTFILES_DIR/lib/ui.sh"
source "$DOTFILES_DIR/install/plugins.sh"
DOTZELO_DATA="$TEST_TMP_DIR/data with spaces"
loader="$DOTZELO_DATA/plugins.zsh"
mode=success

sync_git_repo() {
  local destination="$2" name="$3"
  if [ "$mode" = download-failure ] && [ "$name" = zsh-bat ]; then
    fail "$name" 'simulated download failure'
    return 1
  fi
  mkdir -p "$destination"
  if [ "$mode" = missing-entry ] && [ "$name" = zsh-bat ]; then
    rm -f "$destination/$name.plugin.zsh"
    # A differently named entry must not silently replace the declared one.
    printf ':\n' > "$destination/$name.zsh"
  else
    printf 'PLUGIN_LOAD_ORDER+=(%q)\n' "$name" > "$destination/$name.plugin.zsh"
  fi
}

install_plugins > "$TEST_OUTPUT"
[[ -f "$loader" ]]
order=$(ZDOTDIR="$TEST_TMP_DIR" zsh -f -c 'source "$1"; print -r -- "${(j:,:)PLUGIN_LOAD_ORDER}"' zsh "$loader")
[[ "$order" == zsh-completions,zsh-autosuggestions,zsh-bat,zsh-syntax-highlighting ]]
cp "$loader" "$TEST_TMP_DIR/previous-loader"

for mode in download-failure missing-entry; do
  DOTZELO_ERRORS=()
  if install_plugins > "$TEST_OUTPUT"; then exit 1; fi
  [[ ${#DOTZELO_ERRORS[@]} == 1 ]]
  cmp "$loader" "$TEST_TMP_DIR/previous-loader"
  assert_output_contains '[x] zsh-bat'
  [[ $(find "$DOTZELO_DATA" -maxdepth 1 -name 'plugins.zsh.*' | wc -l) == 0 ]]
done

# A failed first installation must not publish a partial loader either.
rm "$loader"
if install_plugins > "$TEST_OUTPUT"; then exit 1; fi
[[ ! -e "$loader" ]]

# A directory at the destination must produce an error, not receive the temp file.
mode=success
mkdir "$loader"
if install_plugins > "$TEST_OUTPUT" 2>&1; then exit 1; fi
assert_output_contains 'could not replace the plugin loader'
[[ -d "$loader" && $(find "$loader" -mindepth 1 | wc -l) == 0 ]]
[[ $(find "$DOTZELO_DATA" -maxdepth 1 -name 'plugins.zsh.*' | wc -l) == 0 ]]
echo 'Plugin loader tests: OK'
