# History shared across sessions, generously sized so zsh-autosuggestions
# has enough material to draw suggestions from.
HISTFILE=~/.zsh_history
HISTSIZE=50000                   # size kept in memory
SAVEHIST=50000                   # size persisted to disk

setopt SHARE_HISTORY             # share history live across open sessions
setopt HIST_IGNORE_ALL_DUPS      # a repeated command appears only once
setopt HIST_REDUCE_BLANKS        # normalize whitespace before saving
setopt HIST_VERIFY               # let a recalled command be reviewed before it runs
setopt EXTENDED_HISTORY          # add timestamp and duration to each entry
setopt HIST_IGNORE_SPACE         # a command prefixed with a space isn't recorded

# APPEND_HISTORY is already on by default, and SHARE_HISTORY covers
# immediate recording: nothing else needed here.
