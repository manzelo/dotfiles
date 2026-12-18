#!/bin/bash

install_bat() {
    local batcat_path

    install_apt_package bat batcat || return 1

    batcat_path="$(command -v batcat)"

    # Ubuntu ships the binary as "batcat"; expose it under the usual "bat" name in ~/.local/bin.
    link "$batcat_path" "$DOTZELO_BIN/bat"
}
