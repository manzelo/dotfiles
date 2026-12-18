#!/bin/bash

install_fzf() {
    local fzf_dir="$DOTZELO_DATA/fzf" before="" after

    # Ubuntu's older fzf package keeps shell integration in /usr/share/doc,
    # which minimal images strip out. Use the upstream installer.
    sync_git_repo https://github.com/junegunn/fzf.git "$fzf_dir" "fzf (sources)" || return 1

    if [ -x "$fzf_dir/bin/fzf" ]; then
        if ! before=$("$fzf_dir/bin/fzf" --version); then
            fail fzf "could not read the local version"
            return 1
        fi
    fi

    if ! "$fzf_dir/install" --bin --key-bindings --completion --no-update-rc >/dev/null; then
        fail fzf "binary installation failed"
        return 1
    fi

    if [ ! -x "$fzf_dir/bin/fzf" ]; then
        fail fzf "installed executable not found"
        return 1
    fi

    if ! after=$("$fzf_dir/bin/fzf" --version); then
        fail fzf "could not read the installed version"
        return 1
    fi
    version_result fzf "$before" "$after"
    link "$fzf_dir/bin/fzf" "$DOTZELO_BIN/fzf"
}
