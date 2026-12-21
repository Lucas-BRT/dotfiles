# Sourced by setup.sh. Uses root from the caller.
# Each directory in link_packages is a GNU Stow package mirroring $HOME.
link_packages=(zed)

ensure_stow() {
  if command -v stow >/dev/null 2>&1; then return 0; fi
  if ! command -v apt-get >/dev/null 2>&1; then
    printf '%s\n' 'GNU Stow is required; install stow and rerun.' >&2
    return 1
  fi
  printf '%s\n' 'Installing stow...'
  sudo apt-get update
  sudo apt-get install -y stow
}

link_matches() {
  local src=$1 dst=$2
  [[ -L $dst && $(readlink -f -- "$dst") == "$(readlink -f -- "$src")" ]]
}

link_configs() {
  local mode=$1 pkg src rel dst backup='' status=0 need_stow=0
  local config=${XDG_CONFIG_HOME:-$HOME/.config}

  if [[ $mode == install ]]; then
    ensure_stow || return 1
  fi

  for pkg in "${link_packages[@]}"; do
    need_stow=0
    while IFS= read -r -d '' src; do
      rel=${src#"$root/$pkg/"}
      dst="$HOME/$rel"
      if link_matches "$src" "$dst"; then
        continue
      fi
      need_stow=1
      case $mode in
        check) printf 'drift %s\n' "$dst"; status=1 ;;
        dry-run) printf 'would link %s\n' "$dst" ;;
        uninstall) ;;
        install)
          if [[ -e $dst || -L $dst ]]; then
            if [[ -z $backup ]]; then
              mkdir -p -- "$config/dotfiles/backups"
              backup=$(mktemp -d "$config/dotfiles/backups/links-XXXXXXXX")
              printf 'link backups saved under %s\n' "$backup"
            fi
            mkdir -p -- "$backup/${rel%/*}"
            mv -- "$dst" "$backup/$rel"
          fi
          mkdir -p -- "${dst%/*}"
          ;;
      esac
    done < <(find "$root/$pkg" -type f -print0)

    case $mode in
      install)
        if ((need_stow)); then
          stow --no-folding -R -d "$root" -t "$HOME" "$pkg"
          printf 'stowed %s\n' "$pkg"
        fi
        ;;
      uninstall)
        if command -v stow >/dev/null 2>&1; then
          stow --no-folding -D -d "$root" -t "$HOME" "$pkg"
        else
          while IFS= read -r -d '' src; do
            rel=${src#"$root/$pkg/"}
            dst="$HOME/$rel"
            if link_matches "$src" "$dst"; then rm -- "$dst"; fi
          done < <(find "$root/$pkg" -type f -print0)
        fi
        ;;
    esac
  done
  return "$status"
}
