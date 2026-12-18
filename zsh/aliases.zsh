alias ls='eza --icons=auto'
alias ll='eza -l --icons=auto --git'          # long format + git status
alias la='eza -la --icons=auto --git'         # + hidden files
alias lt='eza -la --icons=auto --git --sort=modified'  # sorted by date, newest last

alias ..='cd ..'
alias ...='cd ../..'

alias dc="docker compose"
alias upd="sudo apt update && sudo apt upgrade -y"
alias cleanup="sudo apt autoremove && sudo apt autoclean"
