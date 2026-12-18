#!/bin/bash

# Shared formatting and final installation summaries.

BOLD="\e[1m"
RESET="\e[0m"
YELLOW="\e[33m"
SALMON="\e[38;2;227;100;100m"
BLUE="\e[38;2;74;145;158m"

# Number installation steps as they run.
DOTZELO_STEP=0

heading() {
  printf '\n%b%s%b\n' "${BOLD}${BLUE}" "$1" "$RESET"
}

title() {
  DOTZELO_STEP=$((DOTZELO_STEP + 1))
  heading "[${DOTZELO_STEP}] $1"
}

subtitle() {
  printf '%b--- %s%b\n' "$YELLOW" "$1" "$RESET"
}

# Keep failures and warnings for the final summary.
DOTZELO_ERRORS=()
DOTZELO_WARNINGS=()

# Include backups in the final summary so they are easy to find.
DOTZELO_BACKUPS=()

# Final outcomes share one format; callers determine what actually changed.
result() {
  local color="$YELLOW" symbol="$1"
  case "$1" in
    NEW) symbol='+' ;;
    UPDATED|UNCHANGED) symbol='✓' ;;
    ERROR) symbol=x; color="$SALMON" ;;
    WARNING) symbol='!' ;;
  esac
  printf '%b  [%s] %s%s%b\n' "$color" "$symbol" "$2" "${3:+ - $3}" "$RESET"
}

# Keep technical font filenames out of user-facing messages.
font_label() {
  local filename="${1##*/}" style
  case "$filename" in
    JetBrainsMonoNerdFont-*.ttf)
      style=${filename#JetBrainsMonoNerdFont-}
      style=${style%.ttf}
      printf 'JetBrains Mono %s\n' "${style/BoldItalic/Bold Italic}"
      ;;
    *) printf '%s\n' "$filename" ;;
  esac
}

# APT and fzf collect versions differently, but describe changes identically.
version_result() {
  local name="$1" before="$2" after="$3"
  if [ -z "$before" ]; then
    result NEW "$name" "installed ($after)"
  elif [ "$before" = "$after" ]; then
    result UNCHANGED "$name" "up to date ($after)"
  else
    result UPDATED "$name" "$before → $after"
  fi
}

# Report and record problems; callers decide whether to stop.
fail() {
  DOTZELO_ERRORS+=("$1${2:+ : $2}")
  result ERROR "$1" "${2:-}"
}

warn() {
  DOTZELO_WARNINGS+=("$1${2:+ : $2}")
  result WARNING "$1" "${2:-}"
}

# Summary shown right before the closing banner.
dotzelo_summary() {
  if [ ${#DOTZELO_ERRORS[@]} -eq 0 ] && [ ${#DOTZELO_WARNINGS[@]} -eq 0 ]; then
    heading "✅ Installation completed without errors"
  elif [ ${#DOTZELO_ERRORS[@]} -eq 0 ]; then
    heading "⚠️ Installation completed with warnings"
  else
    local s=""
    [ ${#DOTZELO_ERRORS[@]} -gt 1 ] && s="s"
    heading "⚠️  Installation completed with ${#DOTZELO_ERRORS[@]} issue${s}"
    local e
    for e in "${DOTZELO_ERRORS[@]}"; do
      printf '%b      • %s%b\n' "$SALMON" "$e" "$RESET"
    done
  fi

  if [ ${#DOTZELO_WARNINGS[@]} -gt 0 ]; then
    subtitle "${#DOTZELO_WARNINGS[@]} warning(s):"
    local warning
    for warning in "${DOTZELO_WARNINGS[@]}"; do
      printf '%b      • %s%b\n' "$YELLOW" "$warning" "$RESET"
    done
  fi

  if [ ${#DOTZELO_BACKUPS[@]} -gt 0 ]; then
    local s=""
    [ ${#DOTZELO_BACKUPS[@]} -gt 1 ] && s="s"
    heading "🗄️  ${#DOTZELO_BACKUPS[@]} previous setting${s} backed up"
    subtitle "Previous contents are backed up next to the original files:"
    local b
    for b in "${DOTZELO_BACKUPS[@]}"; do
      printf '%b      • %s%b\n' "$YELLOW" "$b" "$RESET"
    done
  fi
}

dotzelo_banner() {
  local suffix="${1:-}"
  local text="${suffix:+/}D O T Z E L O"
  # Keep the animals in place when the closing banner adds its slash.
  local width=21
  local left=$(( (width - ${#text}) / 2 ))
  local right=$(( width - left - ${#text} ))

  printf '\n        🦉%b    ✧    %b🦄\n' "$BLUE" "$RESET"
  printf '%b     ✦                 ·%b\n' "$BLUE" "$RESET"
  printf '  🦊%*s%b%s%b%*s🐱\n' "$left" '' "${BOLD}${SALMON}" "$text" "$RESET" "$right" ''
  printf '%b     ·                 ✦%b\n' "$BLUE" "$RESET"
  printf '        🐸%b    ✧    %b🐻\n' "$BLUE" "$RESET"
  if [ -n "$suffix" ]; then
    printf '\n'
  fi
}
