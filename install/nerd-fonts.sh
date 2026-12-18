#!/bin/bash

install_nerd_fonts() {
    local family=JetBrainsMono style latest_url redirect tag checksums_url expected
    local font_dir previous_exit_trap status=1
    local -a styles=(Bold BoldItalic Italic Regular) names=() files=()

    install_apt_package xz-utils xz || return 1
    latest_url="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/${family}.tar.xz"
    if ! font_dir=$(mktemp -d); then
        fail "Nerd Fonts" "could not create the temporary directory"
        return 1
    fi

    # Guard interrupted installs; restore the caller's EXIT trap on return.
    previous_exit_trap=$(trap -p EXIT)
    trap 'rm -rf -- "$font_dir"' EXIT
    for style in "${styles[@]}"; do
        names+=("${family}NerdFont-${style}.ttf")
        files+=("$font_dir/${family}NerdFont-${style}.ttf")
    done

    # Resolve once so the archive and checksum belong to the same release.
    redirect=$(curl -fsSI --retry 3 "$latest_url" 2>/dev/null | grep -i '^location:' | tr -d '\r' | sed 's/^[Ll]ocation: *//')
    tag=$(echo "$redirect" | sed -E 's#.*/releases/download/([^/]+)/.*#\1#')
    checksums_url="https://github.com/ryanoasis/nerd-fonts/releases/download/${tag}/SHA-256.txt"

    if [ -z "$redirect" ]; then
        fail "Nerd Fonts" "could not reach GitHub"
    elif ! curl -fsSL --retry 3 -o "$font_dir/f.tar.xz" "$redirect" 2>/dev/null; then
        fail "Nerd Fonts" "download failed"
    elif ! expected=$(curl -fsSL --retry 3 "$checksums_url" 2>/dev/null | awk -v f="${family}.tar.xz" '$2 == f {print $1; exit}') || [ -z "$expected" ]; then
        fail "Nerd Fonts" "could not retrieve checksums"
    elif [ "$(sha256sum "$font_dir/f.tar.xz" | cut -d' ' -f1)" != "$expected" ]; then
        fail "Nerd Fonts" "checksum mismatch; archive rejected"
    elif ! tar -xJf "$font_dir/f.tar.xz" -C "$font_dir" "${names[@]}" 2>/dev/null; then
        fail "Nerd Fonts" "extraction failed"
    elif is_wsl; then
        if install_windows_fonts "${files[@]}"; then
            run_ps1_result "Windows Terminal" "$DOTFILES_DIR/install/windows/font_terminal.ps1" && status=0
        fi
    else
        install_linux_fonts "${files[@]}" && status=0
    fi

    if ! rm -rf -- "$font_dir"; then
        fail "Nerd Fonts" "could not clean up the temporary directory"
        status=1
    fi
    trap - EXIT
    if [ -n "$previous_exit_trap" ]; then
        eval "$previous_exit_trap"
    fi
    return "$status"
}
