# ─── dotzelo prompt — native zsh, zero dependencies ──────────────────────
# [time] user ➜ path git(branch  operation  ⇡ahead ⇣behind  !conflicts +added -deleted *modified ?untracked)

autoload -Uz add-zsh-hook
setopt PROMPT_SUBST

# dotzelo theme palette
_dz_color_time='%F{#AAAAAA}'
_dz_color_user='%F{#E36464}'
_dz_color_arrow='%F{#62ED8B}'
_dz_color_path='%F{#56B6C2}'
_dz_color_branch='%F{#D4AAFC}'
_dz_color_brackets='%F{#DDB15F}'
_dz_color_warning='%F{#DCB977}'
_dz_color_reset='%f'

_dz_git=''

# Resolve a SHA to a branch name, falling back to the short SHA.
_dz_branch_name() {
  local branch_name
  branch_name=$(git name-rev --name-only --refs='refs/heads/*' "$1" 2>/dev/null)
  [[ -z $branch_name || $branch_name == undefined ]] && branch_name=${1[1,7]}
  print -r -- "$branch_name"
}

_dz_git_info() {
  emulate -L zsh
  _dz_git=''

  local git_dir
  git_dir=$(git rev-parse --git-dir 2>/dev/null) || return

  local git_status
  git_status=$(git status --porcelain=v2 --branch 2>/dev/null) || return

  local branch='' commit_id='' upstream='' line file_status branch_counts
  local -i ahead=0 behind=0 added=0 deleted=0 modified=0 untracked=0 conflicts=0

  while IFS= read -r line; do
    case $line in
      '# branch.oid '*)  commit_id=${line#\# branch.oid } ;;
      '# branch.head '*) branch=${line#\# branch.head } ;;
      '# branch.upstream '*) upstream=${line#\# branch.upstream } ;;
      '# branch.ab '*)
        # The branch header reports counts as +ahead -behind.
        branch_counts=${line#\# branch.ab +}
        ahead=${branch_counts%% *}
        behind=${line##*-}
        ;;
      'u '*) (( conflicts++ )) ;;
      [12]' '*)
        # XY contains the index and worktree statuses.
        file_status=${line#? }
        file_status=${file_status%% *}
        [[ $file_status == A? || $file_status == ?A ]] && (( added++ ))
        [[ $file_status == D? || $file_status == ?D ]] && (( deleted++ ))
        [[ $file_status == M? || $file_status == ?M ]] && (( modified++ ))
        ;;
      '? '*) (( untracked++ )) ;;
    esac
  done <<< "$git_status"

  # Label: branch name, or detached HEAD with its short SHA
  local branch_label
  [[ $branch == '(detached)' ]] && branch_label="detached at ${commit_id[1,7]}" || branch_label=$branch

  # Detect operations from Git metadata; rebases temporarily detach HEAD.
  local operation='' rebase_dir=''
  # Git uses one of two mutually exclusive rebase directories.
  if   [[ -d $git_dir/rebase-merge ]]; then rebase_dir=$git_dir/rebase-merge
  elif [[ -d $git_dir/rebase-apply ]]; then rebase_dir=$git_dir/rebase-apply
  fi

  if [[ -n $rebase_dir ]]; then
    operation='rebase'
    # HEAD is detached during a rebase: show the real branch name instead
    [[ -f $rebase_dir/head-name ]] && branch_label=${$(<$rebase_dir/head-name)#refs/heads/}
    [[ -f $rebase_dir/onto ]]      && operation+=" onto $(_dz_branch_name "$(<$rebase_dir/onto)")"
    if   [[ -f $rebase_dir/msgnum ]]; then operation+=" ($(<$rebase_dir/msgnum)/$(<$rebase_dir/end))"
    elif [[ -f $rebase_dir/next ]];   then operation+=" ($(<$rebase_dir/next)/$(<$rebase_dir/last))"
    fi
  elif [[ -f $git_dir/MERGE_HEAD ]]; then
    operation="merge $(_dz_branch_name "$(<$git_dir/MERGE_HEAD)")"
  elif [[ -f $git_dir/CHERRY_PICK_HEAD ]]; then operation='cherry-pick'
  elif [[ -f $git_dir/REVERT_HEAD ]];      then operation='revert'
  elif [[ -f $git_dir/BISECT_LOG ]];       then operation='bisect'
  fi

  # Git names can contain percent signs, which zsh treats as prompt escapes.
  branch_label=${branch_label//\%/%%}
  operation=${operation//\%/%%}
  local segment="${_dz_color_brackets}git(${_dz_color_branch}${branch_label}"
  [[ -n $operation ]] && segment+=" ${_dz_color_warning}${operation}${_dz_color_branch}"
  # ≢ marks a branch without an upstream; push.autoSetupRemote can create one.
  [[ -z $upstream && $branch != '(detached)' ]] && segment+=" ≢"
  (( ahead ))     && segment+=" ⇡${ahead}"
  (( behind ))    && segment+=" ⇣${behind}"
  (( conflicts )) && segment+=" ${_dz_color_warning}!${conflicts}${_dz_color_branch}"
  (( added ))     && segment+=" +${added}"
  (( deleted ))   && segment+=" -${deleted}"
  (( modified ))  && segment+=" *${modified}"
  (( untracked )) && segment+=" ?${untracked}"
  _dz_git="${segment}${_dz_color_brackets})${_dz_color_reset}"
}
add-zsh-hook precmd _dz_git_info

PROMPT='${_dz_color_time}[%D{%H:%M:%S}]${_dz_color_reset} '
PROMPT+='${_dz_color_user}%n${_dz_color_reset} '
PROMPT+='${_dz_color_arrow}➜${_dz_color_reset} '
PROMPT+='${_dz_color_path}%~${_dz_color_reset}${_dz_git:+ }${_dz_git}'
# %(?..X) displays X only when the previous command failed.
PROMPT+='%(?.. ${_dz_color_warning}${_dz_color_reset}) '
