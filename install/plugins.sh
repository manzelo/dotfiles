#!/bin/bash

install_plugins() {
    local repo name dir entry temporary_loader status=0

    # Keep downloaded plugins and their generated loader outside the repository.

    # Order matters: it's carried over as-is into the generated file.
    local -a plugins=(
      zsh-users/zsh-completions          # extra completions, must load first
      zsh-users/zsh-autosuggestions      # greyed-out suggestion from history
      fdellwing/zsh-bat                  # colorized cat and man via bat
      zsh-users/zsh-syntax-highlighting  # colors the command line, must load last
    )
    local plugins_dir="$DOTZELO_DATA/plugins"
    local loader="$DOTZELO_DATA/plugins.zsh"

    if ! mkdir -p "$plugins_dir" || ! temporary_loader=$(mktemp "$loader.XXXXXX"); then
        fail "Zsh plugins" "could not prepare the plugin loader"
        return 1
    fi

    for repo in "${plugins[@]}"; do
        name="${repo##*/}"
        dir="$plugins_dir/$name"

        if ! sync_git_repo "https://github.com/$repo" "$dir" "$name"; then
            status=1
            continue
        fi

        entry="$dir/$name.plugin.zsh"
        if [ ! -f "$entry" ] || [ ! -r "$entry" ]; then
            fail "$name" "plugin entry point missing or unreadable"
            status=1
            continue
        fi

        if ! printf 'fpath+=( %q )\nsource %q\n' "$dir" "$entry" >> "$temporary_loader"; then
            fail "Zsh plugins" "could not write the plugin loader"
            status=1
            break
        fi
    done

    # Keep the existing loader until every entry and the generated syntax are valid.
    if [ "$status" -eq 0 ]; then
        if ! zsh -n "$temporary_loader"; then
            fail "Zsh plugins" "invalid plugin loader syntax"
            status=1
        elif ! mv -fT -- "$temporary_loader" "$loader"; then
            fail "Zsh plugins" "could not replace the plugin loader"
            status=1
        fi
    fi
    if ! rm -f -- "$temporary_loader"; then
        fail "Zsh plugins" "could not remove the temporary loader"
        status=1
    fi
    return "$status"
}
