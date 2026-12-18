#!/bin/bash

# Run INSIDE the test container, right after dotzelo.sh: checks that a real
# install put its files where the README says, and nothing anywhere else.
#
# This is the invariant the whole XDG layout rests on, and the kind that
# breaks silently: a "$HOME/..." path slipped back into an install step
# still works perfectly well, it just undoes the tidying.

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
source "$DOTFILES_DIR/lib/paths.sh"

status=0

# Start zsh once: the completion cache is only written at first launch.
zsh -i -c true >/dev/null 2>&1

# Everything allowed to sit directly in $HOME: the single symlink Dotzelo
# installs, the personal git file it seeds, the zsh history it deliberately
# leaves in place, the XDG roots it writes under, and the base image's own
# shell files, which are none of our business.
allowed=(
  .zshenv .gitconfig .zsh_history
  .cache .config .local
  .bashrc .bash_logout .bash_history .profile .sudo_as_admin_successful
)

while IFS= read -r entry; do
  for ok in "${allowed[@]}"; do
    [ "$entry" = "$ok" ] && continue 2
  done
  echo "✖ unexpected entry in \$HOME: $entry" >&2
  status=1
done < <(find "$HOME" -maxdepth 1 -mindepth 1 -printf '%f\n' | sort)

# The state directory the XDG move was meant to get rid of.
if [ -e "$HOME/.dotfiles" ]; then
  echo "✖ ~/.dotfiles has reappeared" >&2
  status=1
fi

# And the other side of the invariant: the files really are where we claim.
for path in \
  "$HOME/.zshenv" \
  "$HOME/.gitconfig" \
  "$DOTZELO_GIT_CONFIG" \
  "$DOTZELO_CONFIG/zshrc.local" \
  "$DOTZELO_DATA/plugins.zsh" \
  "$DOTZELO_DATA/fzf/bin/fzf" \
  "$DOTZELO_CACHE/zcompdump" \
  "$DOTZELO_BIN/fzf" \
  "$DOTZELO_BIN/bat" \
  "$DOTZELO_FONTS"
do
  if [ ! -e "$path" ]; then
    echo "✖ missing: $path" >&2
    status=1
  fi
done

if [ "$status" -eq 0 ]; then
  echo 'File layout: OK, nothing outside the XDG directories'
fi
exit "$status"
