# Testing installation results

## Automatic checks

From the repository root:

```bash
bash tests/lib/install.sh
bash tests/install/fzf.sh
```

These tests cover new installations, unchanged versions, updates and failures.
APT is simulated; Git repositories are created locally. They require neither
sudo nor network access and leave installed tools alone.

## Roll back a plugin revision in a temporary directory

Run this complete block from the repository root. It uses a disposable plugin
copy; the plugin loaded by your shell is unaffected.

```bash
bash <<'BASH'
set -e
source lib/ui.sh
source lib/install.sh

test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT
url=https://github.com/zsh-users/zsh-autosuggestions.git

# Two commits are needed to move back one revision.
git clone --quiet --depth=2 "$url" "$test_dir/plugin"
git -C "$test_dir/plugin" reset --keep HEAD~1

# Expect [✓] with the previous and current revisions.
sync_git_repo "$url" "$test_dir/plugin" zsh-autosuggestions

# Unless a new commit appears between calls, expect [✓] with "up to date".
sync_git_repo "$url" "$test_dir/plugin" zsh-autosuggestions
BASH
```

The block downloads a temporary copy, moves its branch back one commit, then
uses the installer's update function. It requires a network connection and
removes its temporary copy on exit. Normal Dotzelo clones have depth 1, so
`HEAD~1` is not always available in them.

## Downgrade an APT package

For Bat, inspect available and installed versions first:

```bash
apt-cache policy bat
apt-cache madison bat
```

If an older version is available, install its exact version string:

```bash
sudo apt-get install --allow-downgrades bat='OLDER_VERSION'
bash dotzelo.sh
```

Replace `OLDER_VERSION` with a version actually listed. This changes Bat on your
machine; rerunning Dotzelo also runs the other installation steps. Expect `[✓]`
with the old and new versions if APT subsequently selects a newer version.
If the repositories offer only one version, use the automatic tests or the
temporary Git scenario instead.
