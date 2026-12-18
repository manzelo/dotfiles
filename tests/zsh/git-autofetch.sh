#!/bin/bash
set -e

# shellcheck source=tests/support.sh
source "$(dirname "${BASH_SOURCE[0]}")/../support.sh"
setup_test
mkdir -p "$TEST_TMP_DIR/bin" "$TEST_TMP_DIR/home"
export DOTZELO_TEST_REAL_GIT
DOTZELO_TEST_REAL_GIT=$(command -v git)
cat > "$TEST_TMP_DIR/bin/git" <<'BASH'
#!/bin/bash
if [[ " $* " == *' fetch '* ]]; then
  printf '%s\n' "$PWD" >> "$DOTZELO_TEST_CALLS"
  while [ -e "$PWD/.fetch-block" ]; do sleep 0.02; done
  if [ -e "$PWD/.fetch-fail" ]; then
    printf 'simulated authentication failure\n' >&2
    exit 1
  fi
fi
exec "$DOTZELO_TEST_REAL_GIT" "$@"
BASH
chmod +x "$TEST_TMP_DIR/bin/git"

DOTZELO_TEST_ROOT="$DOTFILES_DIR" DOTZELO_TEST_TMP="$TEST_TMP_DIR" \
  ZDOTDIR="$TEST_TMP_DIR/home" timeout 30 zsh -f <<'ZSH'
setopt ERR_EXIT
export PATH="$DOTZELO_TEST_TMP/bin:$PATH"
export DOTZELO_TEST_CALLS="$DOTZELO_TEST_TMP/calls"
git init -q --bare "$DOTZELO_TEST_TMP/origin"
for name in 'repo A' 'repo [B]'; do
  git clone -q "$DOTZELO_TEST_TMP/origin" "$DOTZELO_TEST_TMP/$name" 2>/dev/null
done
repo_a="$DOTZELO_TEST_TMP/repo A"
repo_b="$DOTZELO_TEST_TMP/repo [B]"
print base > "$repo_a/file"
git -C "$repo_a" add file
git -C "$repo_a" commit -qm base

source "$DOTZELO_TEST_ROOT/zsh/git_autofetch.zsh"
DOTZELO_CACHE="$DOTZELO_TEST_TMP/cache"
key_for() {
  local git_dir key
  git_dir=$(git -C "$1" rev-parse --path-format=absolute --git-common-dir)
  key=$(print -rn -- "$git_dir" | sha256sum)
  print -r -- "$DOTZELO_CACHE/git-autofetch.d/${key%% *}"
}
wait_for_state() {
  local key="$1" expected="$2" probe attempt
  for attempt in {1..150}; do
    if [[ -f "$key.state" && $(<"$key.state") == *" $expected" ]] &&
        zsystem flock -t 0 -f probe "$key.lock"; then
      zsystem flock -u "$probe"
      return 0
    fi
    sleep 0.02
  done
  print -u2 -- "Timed out waiting for $expected"
  return 1
}
fetch_count() { wc -l < "$DOTZELO_TEST_CALLS"; }
key_a=$(key_for "$repo_a")
key_b=$(key_for "$repo_b")

# Another repository must remain independent while A is fetching.
touch "$repo_a/.fetch-block"
cd "$repo_a"
for attempt in {1..150}; do
  [[ -f "$DOTZELO_TEST_CALLS" ]] && break
  sleep 0.02
done
[[ $(fetch_count) == 1 ]]
if zsystem flock -t 0 -f probe "$key_a.lock" 2>/dev/null; then
  zsystem flock -u "$probe"
  print -u2 'The active fetch did not hold its repository lock'
  exit 1
fi
cd "$repo_b"
wait_for_state "$key_b" success
[[ $(fetch_count) == 2 ]]

# Simulate another terminal entering the same repository during A's fetch.
DOTZELO_CACHE="$DOTZELO_CACHE" zsh -f -c '
  source "$1/zsh/git_autofetch.zsh"
  cd "$2"
' zsh "$DOTZELO_TEST_ROOT" "$repo_a"
rm "$repo_a/.fetch-block"
wait_for_state "$key_a" success
[[ $(fetch_count) == 2 ]]
cd "$repo_a"
sleep 0.1
[[ $(fetch_count) == 2 ]]

# Linked worktrees must share the same cooldown and lock.
git -C "$repo_a" worktree add -qb linked "$DOTZELO_TEST_TMP/worktree"
cd "$DOTZELO_TEST_TMP/worktree"
sleep 0.1
[[ $(fetch_count) == 2 ]]

# A failed fetch retries after one minute, not thirty.
print -r -- "$((EPOCHSECONDS - 1801)) success" > "$key_a.state"
touch "$repo_a/.fetch-fail"
cd "$repo_a"
wait_for_state "$key_a" failure
[[ $(fetch_count) == 3 && -s "$key_a.error" ]]
[[ $(stat -c %a "$key_a.error") == 600 ]]
auto_git_fetch_on_cd
sleep 0.1
[[ $(fetch_count) == 3 ]]
print -r -- "$((EPOCHSECONDS - 61)) failure" > "$key_a.state"
rm "$repo_a/.fetch-fail"
auto_git_fetch_on_cd
wait_for_state "$key_a" success
[[ $(fetch_count) == 4 && ! -e "$key_a.error" ]]

print 'invalid cache contents' > "$key_a.state"
auto_git_fetch_on_cd
wait_for_state "$key_a" success
[[ $(fetch_count) == 5 ]]

# Disabled or invalid settings must not perform background I/O.
GIT_AUTO_FETCH_ENABLED=false
rm -rf "$DOTZELO_CACHE/git-autofetch.d"
auto_git_fetch_on_cd
sleep 0.1
[[ ! -e "$DOTZELO_CACHE/git-autofetch.d" ]]
GIT_AUTO_FETCH_ENABLED=true
GIT_AUTO_FETCH_INTERVAL=invalid
auto_git_fetch_on_cd
sleep 0.1
[[ ! -e "$DOTZELO_CACHE/git-autofetch.d" ]]
GIT_AUTO_FETCH_INTERVAL=30
cd "$DOTZELO_TEST_TMP"
sleep 0.1
[[ ! -e "$DOTZELO_CACHE/git-autofetch.d" ]]

# Real .zshrc startup must honor overrides before checking the initial directory.
mkdir -p "$DOTZELO_TEST_TMP/startup" "$DOTZELO_TEST_TMP/config/dotzelo"
ln -s "$DOTZELO_TEST_ROOT/zsh/.zshenv" "$DOTZELO_TEST_TMP/startup/.zshenv"
print 'GIT_AUTO_FETCH_ENABLED=false' > "$DOTZELO_TEST_TMP/config/dotzelo/zshrc.local"
export DOTZELO_TEST_ROOT
startup() {
  HOME="$DOTZELO_TEST_TMP/home" ZDOTDIR="$DOTZELO_TEST_TMP/startup" \
    XDG_CONFIG_HOME="$DOTZELO_TEST_TMP/config" XDG_DATA_HOME="$DOTZELO_TEST_TMP/data" \
    XDG_CACHE_HOME="$DOTZELO_TEST_TMP/startup-cache" zsh -i -c true </dev/null
}
GIT_AUTO_FETCH_ENABLED=false
cd "$repo_a"
startup
sleep 0.1
[[ $(fetch_count) == 5 && ! -e "$DOTZELO_TEST_TMP/startup-cache/dotzelo/git-autofetch.d" ]]
print 'GIT_AUTO_FETCH_ENABLED=true' > "$DOTZELO_TEST_TMP/config/dotzelo/zshrc.local"
startup
DOTZELO_CACHE="$DOTZELO_TEST_TMP/startup-cache/dotzelo"
key_a=$(key_for "$repo_a")
wait_for_state "$key_a" success
[[ $(fetch_count) == 6 ]]
ZSH
echo 'Automatic Git fetch tests: OK'
