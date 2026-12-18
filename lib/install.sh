#!/bin/bash

# Record failed steps even if the command omitted fail().
run_step() {
    local label="$1" errors_before=${#DOTZELO_ERRORS[@]}
    shift
    title "$label"
    if "$@"; then return 0; fi
    if [ ${#DOTZELO_ERRORS[@]} -eq "$errors_before" ]; then
        fail "$label" "step failed without further details"
    fi
    return 1
}

# Prepare the tools and directories required by later steps.
install_prerequisites() {
    install_apt_package curl curl || return 1
    install_apt_package git git || return 1
    if ! mkdir -p "$DOTZELO_CONFIG" "$DOTZELO_DATA" "$DOTZELO_CACHE" "$DOTZELO_BIN"; then
        fail Dotzelo "could not create the directories"
        return 1
    fi
}

# Compare contents, ignoring locks, partial downloads and timestamps.
apt_index_signature() (
    set -o pipefail
    find "$1" -maxdepth 1 -type f ! -name lock -print0 |
        LC_ALL=C sort -z | xargs -0 -r sha256sum -- | sha256sum
)

update_apt_index() {
    local lists_dir=/var/lib/apt/lists before after
    if ! before=$(apt_index_signature "$lists_dir"); then
        fail "Package index" "could not read the package index"
        return 1
    fi
    if ! sudo apt-get update -qq --error-on=any; then
        fail "Package index" "could not refresh the package index"
        return 1
    fi
    if ! after=$(apt_index_signature "$lists_dir"); then
        fail "Package index" "could not verify the package index"
        return 1
    fi
    if [ "$before" = "$after" ]; then
        result UNCHANGED "Package index" "up to date"
    else
        result UPDATED "Package index" "updated"
    fi
}

# dpkg can also report removed packages with configuration files left behind.
installed_package_version() {
    local info
    info=$(dpkg-query -W -f='${Status}\t${Version}' -- "$1" 2>/dev/null) || return 1
    [[ "$info" == $'install ok installed\t'* ]] || return 1
    printf '%s\n' "${info#*$'\t'}"
}

# Install even when present, so available upgrades are applied.
install_apt_package() {
    local package="$1" binary="$2" before after
    before=$(installed_package_version "$package") || before=""
    if ! sudo apt-get install -y -qq "$package"; then
        fail "$package" "APT installation failed"
        return 1
    fi
    if ! after=$(installed_package_version "$package"); then
        fail "$package" "could not verify installation with dpkg"
        return 1
    fi
    if ! command -v "$binary" >/dev/null 2>&1; then
        fail "$package" "executable $binary not found"
        return 1
    fi
    version_result "$package" "$before" "$after"
}

# Seed personal settings once. Existing files are never replaced.
create_personal_config() {
    local source="$1" target="$2" detail="${3:-personal settings created}"
    local label="${target/#$HOME/\~}"
    if [ -f "$target" ]; then
        result UNCHANGED "$label" "personal settings preserved"
        return 0
    fi
    if [ -e "$target" ] || [ -L "$target" ]; then
        fail "$label" "expected a valid personal settings file"
        return 1
    fi
    if ! cp -- "$source" "$target"; then
        fail "$label" "could not create personal settings"
        return 1
    fi
    result NEW "$label" "$detail"
}

# Failed updates keep the local checkout; failed initial clones are errors.
sync_git_repo() {
    local url="$1" destination="$2" name="$3" before after
    if [ -d "$destination/.git" ]; then
        if ! before=$(git -C "$destination" rev-parse --verify HEAD); then
            fail "$name" "could not read the local revision"
            return 1
        fi
        if ! git -C "$destination" pull --quiet --ff-only; then
            warn "$name" "update failed; keeping the local version (${before:0:7})"
            return 0
        fi
        if ! after=$(git -C "$destination" rev-parse --verify HEAD); then
            fail "$name" "could not read the updated revision"
            return 1
        fi
        if [ "$before" = "$after" ]; then
            result UNCHANGED "$name" "up to date (${after:0:7})"
        else
            result UPDATED "$name" "${before:0:7} → ${after:0:7}"
        fi
    else
        if ! git clone --depth=1 --quiet "$url" "$destination"; then
            fail "$name" "download failed"
            return 1
        fi
        result NEW "$name" "repository downloaded"
    fi
}
