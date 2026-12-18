#!/bin/bash

# Use Bash even when invoked with sh.
if [ -z "$BASH_VERSION" ]; then
  exec bash "$0" "$@"
fi

# shellcheck source=lib/bootstrap.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib/bootstrap.sh" || exit 1

install_dotzelo() {
  require_ubuntu || return 1

  run_step "🔄 Refreshing the package index" update_apt_index || return 1

  run_step "🔧 Installing prerequisites" install_prerequisites || return 1

  run_step "🦇 Installing Bat" install_bat
  run_step "🦎 Installing Eza" install_apt_package eza eza
  run_step "🐬 Installing git-delta" install_apt_package git-delta delta
  run_step "🐚 Installing Zsh" install_apt_package zsh zsh || return 1
  run_step "🔌 Installing Zsh plugins" install_plugins
  run_step "🔍 Installing fzf" install_fzf
  run_step "🔑 Installing Keychain" install_apt_package keychain keychain
  run_step "🖋️ Installing Nerd Fonts" install_nerd_fonts
  run_step "🔗 Creating symlinks" install_symlinks

  # Change the login shell only after a successful installation.
  if [ ${#DOTZELO_ERRORS[@]} -eq 0 ]; then
    run_step "🐚 Setting Zsh as the default shell" set_default_shell
  fi
}

main() {
  dotzelo_banner

  local status=0
  install_dotzelo || status=$?
  if [ "$status" -ne 0 ] && [ ${#DOTZELO_ERRORS[@]} -eq 0 ]; then
    fail Dotzelo "installation failed without further details"
  fi

  dotzelo_summary

  dotzelo_banner "end"

  if [ "$status" -ne 0 ] || [ ${#DOTZELO_ERRORS[@]} -gt 0 ]; then
    return 1
  fi

  # Avoid launching an interactive shell in CI.
  if [ -t 0 ]; then
    exec zsh
  fi
}

# Only run main when executed directly; tests source this file to load functions.
if [[ "${BASH_SOURCE[0]}" = "$0" ]]; then
  main "$@"
fi
