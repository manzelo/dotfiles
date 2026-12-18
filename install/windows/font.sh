#!/bin/bash

install_windows_fonts() {
    local src name windows_source status=0
    for src in "$@"; do
        name=$(font_label "$src")
        # PowerShell reads the file directly from WSL via its UNC path.
        if ! windows_source=$(wslpath -w "$src"); then
            fail "$name" "could not convert the Windows path"
            status=1
            continue
        fi
        run_ps1_result "$name" "$DOTFILES_DIR/install/windows/font.ps1" "$windows_source" || status=1
    done
    return "$status"
}
