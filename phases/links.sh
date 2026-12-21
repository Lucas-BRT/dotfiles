# Sourced by setup.sh. Uses root from the caller.
# Each directory in link_packages is a stow-compatible package: its files mirror $HOME.
link_packages=(zed)

link_configs() {
  local mode=$1 pkg src rel dst backup='' status=0
  local config=${XDG_CONFIG_HOME:-$HOME/.config}
  for pkg in "${link_packages[@]}"; do
    while IFS= read -r -d '' src; do
      rel=${src#"$root/$pkg/"}
      dst="$HOME/$rel"
      if [[ -L $dst && $(readlink -- "$dst") == "$src" ]]; then
        if [[ $mode == uninstall ]]; then
          rm -- "$dst"
          printf 'unlinked %s\n' "$dst"
        fi
        continue
      fi
      case $mode in
        check) printf 'drift %s\n' "$dst"; status=1 ;;
        dry-run) printf 'would link %s\n' "$dst" ;;
        uninstall) ;;
        install)
          mkdir -p -- "${dst%/*}"
          if [[ -e $dst || -L $dst ]]; then
            if [[ -z $backup ]]; then
              mkdir -p -- "$config/dotfiles/backups"
              backup=$(mktemp -d "$config/dotfiles/backups/links-XXXXXXXX")
              printf 'link backups saved under %s\n' "$backup"
            fi
            mkdir -p -- "$backup/${rel%/*}"
            mv -- "$dst" "$backup/$rel"
          fi
          ln -s -- "$src" "$dst"
          printf 'linked %s\n' "$dst"
          ;;
      esac
    done < <(find "$root/$pkg" -type f -print0)
  done
  return "$status"
}
