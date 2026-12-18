#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
source "$DOTFILES_DIR/lib/ui.sh"
source "$DOTFILES_DIR/lib/system.sh"
source "$DOTFILES_DIR/lib/paths.sh"
mkdir -p "$TEST_TMP_DIR/fixture"
for fixture_style in Bold BoldItalic Italic Regular; do
  printf 'font\n' > "$TEST_TMP_DIR/fixture/JetBrainsMonoNerdFont-$fixture_style.ttf"
done
test_archive="$TEST_TMP_DIR/fonts.tar.xz"
tar -cJf "$test_archive" -C "$TEST_TMP_DIR/fixture" \
  JetBrainsMonoNerdFont-Bold.ttf JetBrainsMonoNerdFont-BoldItalic.ttf \
  JetBrainsMonoNerdFont-Italic.ttf JetBrainsMonoNerdFont-Regular.ttf
test_platform=linux test_checksum=valid test_backend_fail=false

# No network or system changes. Only the download source and OS calls are fake.
install_apt_package() { :; }
sync_git_repo() {
  local destination="$2" plugin_name="$3"
  mkdir -p "$destination"
  printf ':\n' > "$destination/$plugin_name.plugin.zsh"
}
curl() {
  if [ "$1" = -fsSI ]; then
    printf 'Location: https://example.invalid/releases/download/v1/JetBrainsMono.tar.xz\r\n'
    return 0
  fi
  while [ "$#" -gt 0 ]; do
    if [ "$1" = -o ]; then cp "$test_archive" "$2"; return; fi
    shift
  done
  if [ "$test_checksum" = valid ]; then
    printf '%s  JetBrainsMono.tar.xz\n' "$(sha256sum "$test_archive" | cut -d' ' -f1)"
  else
    printf 'invalid  JetBrainsMono.tar.xz\n'
  fi
}
is_wsl() { [ "$test_platform" = windows ]; }
run_ps1_result() { printf 'configured\n' > "$TEST_TMP_DIR/terminal"; }
check_font_inputs() {
  local font
  [[ "$#" == 4 ]]
  for font in "$@"; do [[ -f "$font" ]]; done
  printf '%s\n' "$@" > "$TEST_TMP_DIR/fonts"
  if [ "$test_backend_fail" = true ]; then
    fail 'Nerd Fonts' 'simulated failure'
    return 1
  fi
}

check_scope() {
  local variables_before="" variables_after="" values_before="" script="" old_trap="" font_path=""
  local name=keep dir=keep entry=keep candidate=keep repo=keep
  local FONT_FAMILY=keep NERD_FONTS_DIR=keep installed=keep font_dir=keep status=keep
  local ID=keep ID_LIKE=keep PRETTY_NAME=keep NAME=keep VERSION=keep
  values_before=$(declare -p name dir entry candidate repo FONT_FAMILY NERD_FONTS_DIR installed font_dir status ID ID_LIKE PRETTY_NAME NAME VERSION)
  variables_before=$(compgen -v | LC_ALL=C sort)

  require_ubuntu > "$TEST_OUTPUT" || :
  DOTZELO_ERRORS=()

  # Loading steps must not execute them or create shared variables.
  for script in "$DOTFILES_DIR"/install/*.sh "$DOTFILES_DIR"/install/*/*.sh; do
    # shellcheck disable=SC1090 # This test intentionally loads every step.
    source "$script"
  done
  [[ ! -e "$DOTZELO_DATA" ]]

  # Replace the OS boundaries after loading their real definitions.
  install_linux_fonts() { check_font_inputs "$@"; }
  install_windows_fonts() { check_font_inputs "$@"; }
  install_plugins > "$TEST_OUTPUT"
  [[ $(grep -c '^source' "$DOTZELO_DATA/plugins.zsh") == 4 ]]

  old_trap=$(trap -p EXIT)
  install_nerd_fonts > "$TEST_OUTPUT"
  [[ $(trap -p EXIT) == "$old_trap" ]]
  font_path=$(head -n 1 "$TEST_TMP_DIR/fonts")
  [[ ! -e "$font_path" && ! -d "$(dirname "$font_path")" ]]

  test_platform=windows
  install_nerd_fonts > "$TEST_OUTPUT"
  [[ -f "$TEST_TMP_DIR/terminal" ]]
  rm "$TEST_TMP_DIR/terminal"
  test_backend_fail=true
  if install_nerd_fonts > "$TEST_OUTPUT"; then exit 1; fi
  [[ ! -e "$TEST_TMP_DIR/terminal" && ${#DOTZELO_ERRORS[@]} == 1 ]]
  [[ $(trap -p EXIT) == "$old_trap" ]]
  rm "$TEST_TMP_DIR/fonts"
  test_checksum=invalid
  if install_nerd_fonts > "$TEST_OUTPUT"; then exit 1; fi
  [[ ! -e "$TEST_TMP_DIR/fonts" && ${#DOTZELO_ERRORS[@]} == 2 ]]
  [[ $(trap -p EXIT) == "$old_trap" ]]

  variables_after=$(compgen -v | LC_ALL=C sort)
  [[ "$variables_before" = "$variables_after" ]]
  [[ $(declare -p name dir entry candidate repo FONT_FAMILY NERD_FONTS_DIR installed font_dir status ID ID_LIKE PRETTY_NAME NAME VERSION) = "$values_before" ]]
}
check_scope
echo 'Installation scope and font cleanup: OK'
