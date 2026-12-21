#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
export HOME
HOME=$(mktemp -d)
trap 'rm -rf -- "$HOME"' EXIT
export XDG_CONFIG_HOME="$HOME/config space \"quoted\""
unset GIT_CONFIG_GLOBAL GIT_CONFIG_SYSTEM

setup() { "$root/setup.sh" "$@"; }

setup --dry-run > "$HOME/preview"
grep -q 'apt-get install' "$HOME/preview"
grep -q 'flatpak install --user' "$HOME/preview"
grep -q 'TOLY_CHANNEL=preview' "$HOME/preview"
grep -q 'config set update-channel preview' "$HOME/preview"
grep -q 'would run mise exec node -- mise install' "$HOME/preview"
if setup --check; then exit 1; fi
[[ ! -e $XDG_CONFIG_HOME && ! -e $HOME/.bashrc ]]

printf '[alias]\n\tlocal = status\n' > "$HOME/.gitconfig"
chmod 600 "$HOME/.gitconfig"
printf '# >>> dotfiles >>>\nsource old\n# <<< dotfiles <<<\n# keep\n' > "$HOME/.bashrc"
setup --config-only
[[ $(git config --global --includes --get init.defaultBranch) == main ]]
[[ $(stat -c %a "$HOME/.gitconfig") == 600 ]]
[[ $(setup --config-only) == '' ]]
setup --check
grep -q 'mise activate bash' "$HOME/.bashrc"
[[ $(readlink -f "$HOME/.config/zed/settings.json") == "$(readlink -f "$root/zed/.config/zed/settings.json")" ]]
rm -- "$HOME/.config/zed/keymap.json"
printf 'local\n' > "$HOME/.config/zed/keymap.json"
if setup --check > /dev/null; then exit 1; fi
setup --config-only > /dev/null
[[ -L $HOME/.config/zed/keymap.json ]]
find "$XDG_CONFIG_HOME/dotfiles/backups" -path '*links-*' -name keymap.json | grep -q .

mkdir -p "$HOME/bin"
cat > "$HOME/bin/mise" <<'MISE'
#!/bin/sh
[ "$1" = exec ] && [ "$2" = node ] && [ "$3" = -- ] &&
  [ "$4" = "$0" ] && [ "$5" = install ] &&
  grep -q '^node = "24\.22\.2"$' "$MISE_GLOBAL_CONFIG_FILE" || exit 9
exit 7
MISE
chmod +x "$HOME/bin/mise"
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/toly" <<'TOLY'
#!/bin/sh
printf '%s\n' "$*" >> "$HOME/toly-test.log"
TOLY
chmod +x "$HOME/.local/bin/toly"
export PATH="$HOME/bin:$PATH"
status=0
setup --user-only || status=$?
[[ $status == 7 ]]
grep -Fxq 'update --channel preview' "$HOME/toly-test.log"
grep -Fxq 'config set update-channel preview' "$HOME/toly-test.log"

setup --uninstall
[[ $(cat "$HOME/.bashrc") == '# keep' ]]
[[ $(git config --global --get alias.local) == status ]]
[[ -f $XDG_CONFIG_HOME/mise/config.toml ]]
printf '# <<< dotfiles <<<\n# >>> dotfiles >>>\n' > "$HOME/.gitconfig"
if setup --config-only; then exit 1; fi

# Exercise the curl entry point with a local archive instead of GitHub.
mkdir -p "$HOME/bootstrap/dotfiles-main"
printf '#!/bin/bash\nprintf "bootstrap: %%s\\n" "$*"\n' > "$HOME/bootstrap/dotfiles-main/setup.sh"
tar -czf "$HOME/bootstrap.tar.gz" -C "$HOME/bootstrap" dotfiles-main
cat > "$HOME/bin/curl" <<'CURL'
#!/usr/bin/env bash
set -euo pipefail
[[ "$*" == *https://codeload.github.com/Lucas-BRT/dotfiles/tar.gz/refs/heads/main* ]]
cp "$HOME/bootstrap.tar.gz" "${!#}"
CURL
chmod +x "$HOME/bin/curl"
[[ $(bash "$root/install.sh" --user-only --dry-run) == 'bootstrap: --user-only --dry-run' ]]

printf '%s\n' 'Setup smoke test passed.'
