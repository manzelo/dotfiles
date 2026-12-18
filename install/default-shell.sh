#!/bin/bash

set_default_shell() {
    local zsh_path user_name current_shell updated_shell

    if ! zsh_path=$(command -v zsh) || [ ! -x "$zsh_path" ]; then
        fail "Default shell" "Zsh executable not found"
        return 1
    fi
    # $USER may be unset in containers or non-login shells.
    if ! user_name=$(id -un) || [ -z "$user_name" ]; then
        fail "Default shell" "could not identify the current user"
        return 1
    fi
    if ! current_shell=$(account_shell "$user_name"); then
        fail "Default shell" "could not read the account shell ($user_name)"
        return 1
    fi

    if [ "$current_shell" = "$zsh_path" ]; then
        result UNCHANGED "Default shell" "already correct ($user_name)"
    else
        if ! sudo chsh -s "$zsh_path" "$user_name"; then
            fail "Default shell" "could not change the shell ($user_name)"
            return 1
        fi

        if ! updated_shell=$(account_shell "$user_name"); then
            fail "Default shell" "could not verify the account shell ($user_name)"
            return 1
        fi
        if [ "$updated_shell" = "$zsh_path" ]; then
            result UPDATED "Default shell" "$current_shell → $zsh_path ($user_name)"
        else
            fail "Default shell" "the shell for $user_name did not change"
            return 1
        fi
    fi
}
