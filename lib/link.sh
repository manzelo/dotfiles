#!/bin/bash

# Back up conflicts beside the original file before creating a symlink.
link() {
  local source="$1" target="$2" status=NEW
  local backup="$target.dotzelo-backup" label="${target/#$HOME/\~}"
  if [ ! -e "$source" ]; then
    fail "$target" "symlink source not found: $source"
    return 1
  fi
  if [ -L "$target" ] && [ "$(readlink "$target")" = "$source" ]; then
    result UNCHANGED "$label" "already correct"
    return 0
  fi
  if [ -e "$target" ] || [ -L "$target" ]; then
    status=UPDATED
  fi
  if ! mkdir -p "$(dirname -- "$target")"; then
    fail "$target" "could not create the parent directory"
    return 1
  fi
  if [ -L "$target" ] && [ ! -e "$target" ]; then
    # Broken links can be recreated without a backup.
    if ! rm -f -- "$target"; then
      fail "$target" "could not remove the broken symlink"
      return 1
    fi
  elif [ -f "$target" ] && cmp -s -- "$source" "$target"; then
    # Identical contents need no backup.
    if ! rm -f -- "$target"; then
      fail "$target" "could not replace the identical file"
      return 1
    fi
  elif [ -e "$target" ] || [ -L "$target" ]; then
    # Number backups to preserve earlier copies across repeat installs.
    local n=1
    while [ -e "$backup" ] || [ -L "$backup" ]; do
      n=$((n + 1))
      backup="$target.dotzelo-backup.$n"
    done
    if ! mv -- "$target" "$backup"; then
      fail "$target" "backup failed"
      return 1
    fi
    DOTZELO_BACKUPS+=("$label → ${backup/#$HOME/\~}")
    subtitle "$(printf '%-30s → %s' "$label" "${backup/#$HOME/\~} (backup)")"
  fi
  if ! ln -s -- "$source" "$target"; then
    fail "$target" "could not create the symlink"
    return 1
  fi
  result "$status" "$label" "symlink → ${source/#$DOTFILES_DIR\//}"
}
