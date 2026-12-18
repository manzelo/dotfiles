#!/bin/bash

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || return 1

# Load definitions only. The caller decides when installation starts.
load_definitions() {
    local required_file
    for required_file in \
        lib/ui.sh lib/system.sh lib/paths.sh lib/install.sh lib/link.sh \
        install/bat.sh install/plugins.sh install/fzf.sh \
        install/linux/font.sh install/windows/font.sh install/nerd-fonts.sh \
        install/symlinks.sh install/default-shell.sh; do
        # shellcheck disable=SC1090 # Explicit manifest of required definitions.
        if ! source "$DOTFILES_DIR/$required_file"; then
            printf '[x] %s - could not load required file\n' "$required_file" >&2
            return 1
        fi
    done
}

load_definitions
