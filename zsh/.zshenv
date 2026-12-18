# Read on every zsh invocation, before /etc/zsh/zshrc — keep this minimal.

# Point ZDOTDIR at the repo by resolving this file's own symlink, so no path
# to it is written down anywhere.
#   ${(%):-%N}  the path zsh is currently reading, here ~/.zshenv
#   :A          resolve the symlink to the real file in the repo
#   :h          keep its directory
ZDOTDIR="${${(%):-%N}:A:h}"

# Prevents /etc/zsh/zshrc (Ubuntu) from calling compinit before our .zshrc
# does: it would run with a bare fpath, producing an incomplete completion
# cache. This is the location /etc/zsh/zshrc itself recommends for the flag.
skip_global_compinit=1
