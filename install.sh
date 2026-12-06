#!/usr/bin/env bash
set -euo pipefail

main() (
  local work
  work=$(mktemp -d)
  trap 'rm -rf -- "$work"' EXIT

  curl -fsSL --retry 3 \
    https://codeload.github.com/Lucas-BRT/dotfiles/tar.gz/refs/heads/main \
    -o "$work/dotfiles.tar.gz"
  tar -xzf "$work/dotfiles.tar.gz" --strip-components=1 -C "$work"
  bash "$work/setup.sh" "$@"
)

main "$@"
