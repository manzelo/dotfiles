#!/bin/bash

install_symlinks() {
    local status=0

    # .zshenv resolves this link and sets ZDOTDIR to the repository.
    link "$DOTFILES_DIR/zsh/.zshenv" "$HOME/.zshenv" || status=1

    link "$DOTFILES_DIR/git/config" "$DOTZELO_GIT_CONFIG" || status=1

    create_personal_config "$DOTFILES_DIR/templates/zshrc.local" "$DOTZELO_CONFIG/zshrc.local" || status=1

    # Without ~/.gitconfig, git config --global would write into the repository.
    create_personal_config "$DOTFILES_DIR/templates/gitconfig" "$HOME/.gitconfig" \
      "personal settings created; set your name and email" || status=1
    return "$status"
}
