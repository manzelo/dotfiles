# Local settings are loaded later and can override these defaults.
GIT_AUTO_FETCH_ENABLED=true
GIT_AUTO_FETCH_INTERVAL=30

zmodload zsh/datetime zsh/system
autoload -Uz add-zsh-hook

_dz_git_fetch() {
  emulate -L zsh
  umask 077
  local git_dir cache_dir cache_key last=0 outcome=success
  local interval=$((GIT_AUTO_FETCH_INTERVAL * 60))

  # Worktrees share remotes and therefore share the same fetch state.
  git_dir=$(git rev-parse --path-format=absolute --git-common-dir 2>/dev/null) || return
  cache_dir="$DOTZELO_CACHE/git-autofetch.d"
  mkdir -p "$cache_dir" || return
  cache_key=$(print -rn -- "$git_dir" | sha256sum) || return
  cache_key="$cache_dir/${cache_key%% *}"

  # Keep the lock file separate: closing a state file must not release the lock.
  : >> "$cache_key.lock" || return
  zsystem flock -t 0 "$cache_key.lock" || return
  if [[ -r "$cache_key.state" ]]; then
    read -r last outcome < "$cache_key.state"
  fi
  [[ $last == <-> && ( $outcome == success || $outcome == failure ) ]] || last=0
  (( last > EPOCHSECONDS )) && last=0
  [[ $outcome == failure ]] && interval=60
  (( EPOCHSECONDS - last < interval )) && return

  # Authentication must never interrupt an interactive terminal.
  export GIT_TERMINAL_PROMPT=0 GIT_ASKPASS=/bin/false SSH_ASKPASS=/bin/false
  export GIT_SSH_COMMAND="${GIT_SSH_COMMAND:-$(git config core.sshCommand || print ssh)} -o BatchMode=yes -o ConnectTimeout=10"
  if git -c credential.interactive=false fetch --quiet 2> "$cache_key.error"; then
    outcome=success
    rm -f -- "$cache_key.error"
  else
    outcome=failure
  fi
  print -r -- "$EPOCHSECONDS $outcome" > "$cache_key.state"
  # The background process releases the lock on exit, including interruption.
}

auto_git_fetch_on_cd() {
  emulate -L zsh
  [[ $GIT_AUTO_FETCH_ENABLED == true ]] || return 0
  [[ $GIT_AUTO_FETCH_INTERVAL == <-> ]] || return 0
  (( GIT_AUTO_FETCH_INTERVAL > 0 )) || return 0

  # Resolve Git state and perform all I/O away from the prompt.
  ( _dz_git_fetch ) </dev/null &>/dev/null &!
}

add-zsh-hook chpwd auto_git_fetch_on_cd
