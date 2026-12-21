# Sourced by setup.sh. Uses run, scratch from the caller.
bootstrap_mise() {
  if ! command -v mise >/dev/null && [[ ! -x $HOME/.local/bin/mise ]]; then
    run curl -fsSL https://mise.run -o "$scratch/install-mise.sh"
    run env MISE_VERSION=v2026.10.11 MISE_INSTALL_PATH="$HOME/.local/bin/mise" sh "$scratch/install-mise.sh"
  fi
}
