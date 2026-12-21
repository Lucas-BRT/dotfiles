# Sourced by setup.sh. Uses run, scratch from the caller.
install_toly() (
  # Toly-launched agents can inherit paths for a different home.
  unset TOLY_HOST_HOME TOLY_HOST_CONFIG_FILE TOLY_HOST_STATE_FILE
  unset TOLY_HOST_TELEMETRY_FILE TOLY_HOST_PROFILES_DIR
  local target="$HOME/.local/bin/toly"
  if [[ -x $target ]]; then
    run "$target" update --channel preview
  else
    local installer=https://raw.githubusercontent.com/Lucas-BRT/toly/7ced0b5e1a523437d2d62fa8d458260647d13909/install.sh
    run curl -fsSL "$installer" -o "$scratch/install-toly.sh"
    run env TOLY_CHANNEL=preview TOLY_VERSION=preview TOLY_INSTALL_DIR="$HOME/.local/bin" bash "$scratch/install-toly.sh"
  fi
  run "$target" config set update-channel preview
)
