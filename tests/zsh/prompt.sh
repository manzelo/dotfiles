#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test

DOTZELO_TEST_ROOT="$DOTFILES_DIR" DOTZELO_TEST_TMP="$TEST_TMP_DIR" zsh -f <<'ZSH'
setopt ERR_EXIT
source "$DOTZELO_TEST_ROOT/zsh/prompt.zsh"
cd "$DOTZELO_TEST_TMP"
_dz_git_info || true
[[ -z $_dz_git ]]

git init -q --initial-branch=main repo
cd repo
_dz_git_info
[[ $_dz_git == *'main ≢'* ]]
print base > 'tracked file'
print base > deleted
git add .
git commit -qm base

# Show each file state once, including names with spaces.
print changed > 'tracked file'
rm deleted
print added > added
git add added
print untracked > untracked
_dz_git_info
[[ $_dz_git == *' +1 -1 *1 ?1'* ]]
git reset -q --hard
git clean -qfd

# Valid Git names must be displayed literally, including prompt escape syntax.
git checkout -qb 'topic%F{red}'
_dz_git_info
[[ $_dz_git == *'topic%%F{red}'* ]]
[[ $(print -P -- "$_dz_git") == *'topic%F{red}'* ]]
print topic > 'tracked file'
git commit -qam topic
git checkout -q main
print main > 'tracked file'
git commit -qam main
if git merge --no-edit 'topic%F{red}' >/dev/null 2>&1; then
  print -u2 'Expected a merge conflict'
  exit 1
fi
_dz_git_info
[[ $_dz_git == *'merge topic%%F{red}'* && $_dz_git == *'!1'* ]]
[[ $(print -P -- "$_dz_git") == *'merge topic%F{red}'* ]]
git merge --abort

git checkout -q --detach
_dz_git_info
[[ $_dz_git == *"detached at $(git rev-parse --short=7 HEAD)"* ]]
[[ $_dz_git != *' ≢'* ]]

# Linked worktrees keep their operation metadata outside the working directory.
git worktree add -qb linked ../worktree
cd ../worktree
_dz_git_info
[[ $_dz_git == *'linked ≢'* ]]
ZSH
echo 'Git prompt tests: OK'
