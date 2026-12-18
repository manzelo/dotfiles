#!/bin/bash

# Paths to the downloaded fonts are explicit arguments; counters stay local.
install_linux_fonts() {
    local src name dest detail font_state installed=0 status=0

    if ! mkdir -p "$DOTZELO_FONTS"; then
        fail "Nerd Fonts" "could not create the fonts directory"
        return 1
    fi
    if ! command -v fc-cache >/dev/null 2>&1; then
        install_apt_package fontconfig fc-cache || return 1
    fi

    for src in "$@"; do
        name=$(font_label "$src")
        dest="$DOTZELO_FONTS/${src##*/}"
        if [ -f "$dest" ] && cmp -s "$src" "$dest"; then
            result UNCHANGED "$name" "up to date"
            continue
        fi
        font_state=NEW
        detail=installed
        if [ -e "$dest" ]; then
            font_state=UPDATED
            detail="font updated"
        fi
        if cp -T -- "$src" "$dest"; then
            result "$font_state" "$name" "$detail"
            installed=$((installed + 1))
        else
            fail "$name" "could not copy to $DOTZELO_FONTS"
            status=1
        fi
    done

    # The dependency was checked above; rebuild only when fonts changed.
    if [ "$installed" -gt 0 ] && ! fc-cache -f "$DOTZELO_FONTS" >/dev/null 2>&1; then
        fail "Font cache" "could not rebuild the cache"
        status=1
    fi
    return "$status"
}
