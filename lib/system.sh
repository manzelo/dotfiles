#!/bin/bash

# Check Windows interoperability: Docker containers can also report a WSL kernel.
is_wsl() {
  command -v powershell.exe >/dev/null 2>&1
}

# Package versions are tested against Ubuntu repositories.
require_ubuntu() {
  local -a release=()
  if [ -r /etc/os-release ]; then
    # Isolate all variables assigned by os-release.
    mapfile -t release < <(
      # shellcheck disable=SC1091
      . /etc/os-release || exit 1
      printf '%s\n' "${ID:-}" "${ID_LIKE:-}" "${PRETTY_NAME:-unknown}"
    )
  fi

  case "${release[0]:-} ${release[1]:-}" in
    *ubuntu*) return 0 ;;
  esac

  fail "${release[2]:-unknown}" "unsupported distribution"
  subtitle "Dotzelo supports Ubuntu (apt). Nothing was installed."
  return 1
}

# Read and validate a passwd entry without hiding getent failures in a pipeline.
account_shell() {
  local entry shell_path
  entry=$(getent passwd "$1") || return 1
  shell_path=${entry##*:}
  [[ "$entry" == *:* && "$entry" != *$'\n'* && "$shell_path" == /* ]] || return 1
  printf '%s\n' "$shell_path"
}

# Run a PowerShell script from WSL, converting its path to Windows format.
run_ps1() {
  local script="$1"; shift
  local windows_script
  windows_script=$(wslpath -w "$script") || return 1
  powershell.exe -ExecutionPolicy Bypass -NoProfile -File "$windows_script" "$@"
}

# PowerShell reports status + tab + detail. Bash owns display and the summary.
run_ps1_result() {
  local name="$1" script="$2" reply status detail
  shift 2
  if ! reply=$(run_ps1 "$script" "$@"); then
    reply=${reply//$'\r'/}
    fail "$name" "${reply:-PowerShell execution failed}"
    return 1
  fi
  reply=${reply//$'\r'/}
  IFS=$'\t' read -r status detail <<< "$reply"
  case "$status" in
    new|updated|unchanged) result "${status^^}" "$name" "$detail" ;;
    warning) warn "$name" "$detail" ;;
    *) fail "$name" "unexpected PowerShell response: $reply"; return 1 ;;
  esac
}

