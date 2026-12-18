#!/bin/bash

# Read XDG overrides without changing paths for other applications.
# Variables are consumed by the scripts sourcing this file.
# shellcheck disable=SC2034

# What the user edits: machine-specific settings the repo never overwrites.
DOTZELO_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/dotzelo"

# Downloaded and generated files: zsh plugins, their loader, fzf.
DOTZELO_DATA="${XDG_DATA_HOME:-$HOME/.local/share}/dotzelo"

# Anything that can be deleted and rebuilt on the next shell launch.
DOTZELO_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/dotzelo"

# Locally installed executables, added to PATH by zsh/.zshrc.
DOTZELO_BIN="$HOME/.local/bin"

# Standard fontconfig and Git paths. Git reads this before personal ~/.gitconfig.
DOTZELO_FONTS="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"
DOTZELO_GIT_CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/git/config"
