#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test

# Run the install step in an isolated home, without touching personal files.
# The link() helper it relies on has its own tests in tests/lib/link.sh.
(
  source "$DOTFILES_DIR/lib/paths.sh"
  source "$DOTFILES_DIR/lib/link.sh"
  source "$DOTFILES_DIR/lib/install.sh"
  source "$DOTFILES_DIR/install/symlinks.sh"
  mkdir -p "$DOTZELO_CONFIG"
  subtitle() { :; }
  result() { :; }
  fail() { echo "$1" >&2; exit 1; }

  # A personal ~/.gitconfig must survive untouched: Dotzelo installs its own
  # config at git's XDG location precisely so it never has to replace this one.
  printf 'personal identity\n' > "$HOME/.gitconfig"

  install_symlinks
  [[ $(readlink "$HOME/.zshenv") == "$DOTFILES_DIR/zsh/.zshenv" ]]
  [[ $(readlink "$DOTZELO_GIT_CONFIG") == "$DOTFILES_DIR/git/config" ]]
  [[ $(cat "$HOME/.gitconfig") == 'personal identity' ]]
  cmp "$DOTFILES_DIR/templates/zshrc.local" "$DOTZELO_CONFIG/zshrc.local"

  # Second run: correct links are left alone and personal files survive.
  printf 'personal settings\n' > "$DOTZELO_CONFIG/zshrc.local"
  install_symlinks
  [[ $(cat "$DOTZELO_CONFIG/zshrc.local") == 'personal settings' ]]
  [[ $(cat "$HOME/.gitconfig") == 'personal identity' ]]

  # A missing ~/.gitconfig is created from the template. This is not a
  # convenience: without that file, "git config --global" would write into
  # the repo through the symlink at git's XDG location.
  rm "$HOME/.gitconfig"
  install_symlinks
  cmp "$DOTFILES_DIR/templates/gitconfig" "$HOME/.gitconfig"
)
echo 'Installed symlink tests: OK'
