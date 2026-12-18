#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
source "$DOTFILES_DIR/lib/link.sh"


mkdir -p "$TEST_TMP_DIR/repo" "$TEST_TMP_DIR/other repo"
printf 'from repo\n'  > "$TEST_TMP_DIR/repo/config"
printf 'from other\n' > "$TEST_TMP_DIR/other repo/config"
src="$TEST_TMP_DIR/repo/config"

subtitle() { :; }
fail() { :; }
result() { last_status="$1"; }

# --- a fresh target, under a parent that doesn't exist yet -----------------
target="$HOME/sub dir/config"
link "$src" "$target"
[[ "$last_status" == NEW ]]
[[ $(readlink "$target") == "$src" ]]
[[ ! -e "$target.dotzelo-backup" ]]

# --- a correct link is left alone: no churn, no spurious backup ------------
link "$src" "$target"
[[ "$last_status" == UNCHANGED ]]
[[ ! -e "$target.dotzelo-backup" ]]

# --- a file already holding the same content: nothing to preserve ----------
target="$HOME/sub dir/config"
rm "$target"
printf 'from repo\n' > "$target"
link "$src" "$target"
[[ "$last_status" == 'UPDATED' ]]
[[ $(readlink "$target") == "$src" ]]
[[ ! -e "$target.dotzelo-backup" ]]

# --- a real file in the way is renamed in place ----------------------------
rm "$target"
printf 'mine\n' > "$target"
link "$src" "$target"
[[ $(readlink "$target") == "$src" ]]
[[ $(cat "$target.dotzelo-backup") == 'mine' ]]

# --- a dead link is dropped rather than backed up -------------------------
# This is the moved-repo case, and it has to work every time: backing the
# dead link up would make the second repair collide with the first backup.
for _ in 1 2; do
  ln -sfn /nonexistent/moved-repo/config "$target"
  link "$src" "$target"
  [[ $(readlink "$target") == "$src" ]]
  [[ $(cat "$target.dotzelo-backup") == 'mine' ]]
done

# --- a second collision gets its own, numbered backup ----------------------
# The first backup must stay untouched, but the target must still end up
# linked — never left broken just because that backup slot was taken.
rm "$target"
printf 'second\n' > "$target"
link "$src" "$target"
[[ $(readlink "$target") == "$src" ]]
[[ $(cat "$target.dotzelo-backup") == 'mine' ]]
[[ $(cat "$target.dotzelo-backup.2") == 'second' ]]

# --- a directory in the way: "mv" handles it differently from a file ------
dir_target="$HOME/as a dir"
mkdir "$dir_target"
printf 'keep me\n' > "$dir_target/content"
link "$src" "$dir_target"
[[ $(readlink "$dir_target") == "$src" ]]
[[ $(cat "$dir_target.dotzelo-backup/content") == 'keep me' ]]

# --- a live link pointing somewhere else is preserved, like a real file ----
# It may well be the user's own; its target is the only thing worth keeping.
live_target="$HOME/already linked"
ln -s "$TEST_TMP_DIR/other repo/config" "$live_target"
link "$src" "$live_target"
[[ $(readlink "$live_target") == "$src" ]]
[[ $(cat "$live_target.dotzelo-backup") == 'from other' ]]

# Missing sources must not replace an existing configuration with a dead link.
if link "$TEST_TMP_DIR/missing source" "$target"; then exit 1; fi
[[ $(readlink "$target") == "$src" ]]

echo 'link() helper tests: OK'
