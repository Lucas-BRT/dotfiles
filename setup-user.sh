# Sourced by setup.sh.
configure_user() (
  set -euo pipefail
  local mode=${1:-install}
  if (($# > 1)); then
    usage >&2
    return 2
  fi

  local config=${XDG_CONFIG_HOME:-$HOME/.config}
  [[ $config == /* ]] || { printf '%s\n' 'XDG_CONFIG_HOME must be absolute' >&2; return 1; }
  local git_config="$config/dotfiles/git/config"
  local include_path=$git_config
  if [[ $include_path == *$'\n'* || $include_path == *$'\r'* ]]; then
    printf '%s\n' 'The configuration path must fit on one line.' >&2
    return 1
  fi
  include_path=${include_path//\\/\\\\}
  include_path=${include_path//\"/\\\"}
  include_path=${include_path//$'\t'/\\t}

  local activation='if [[ ${MISE_SHELL:-} != bash ]]; then
  if command -v mise >/dev/null 2>&1; then
    eval "$(mise activate bash)"
  elif [[ -x "$HOME/.local/bin/mise" ]]; then
    eval "$("$HOME/.local/bin/mise" activate bash)"
  fi
fi'

  local -a targets sources blocks
  if [[ $mode == --uninstall ]]; then
    targets=("$HOME/.gitconfig" "$HOME/.bashrc" "$HOME/.ssh/config")
    sources=("" "" "")
    blocks=("" "" "")
  else
    targets=("$git_config" "$config/git/ignore" "$config/mise/config.toml" "$HOME/.gitconfig" "$HOME/.bashrc")
    sources=("$root/git/config" "$root/git/ignore" "$root/mise/config.toml" "" "")
    blocks=("" "" "" $'[include]\n\tpath = "'"$include_path"'"' "$activation")
  fi

  local lock
  if [[ $mode != --dry-run && $mode != --check ]]; then
    exec {lock}<"$HOME"
    flock -x "$lock"
  fi

  render_block() {
    local file=$1 body=$2 label=$3
    local begin="# >>> $label >>>" end="# <<< $label <<<"
    if [[ -f $file ]]; then
      # GNU sed preserves the final newline state outside the managed range.
      if grep -qFx -e "$begin" -e "$begin"$'\r' -- "$file"; then
        sed -n -e "/^$begin\r\?$/q" -e p -- "$file"
        [[ -z $body ]] || printf '%s\n' "$begin" "$body" "$end"
        sed -n "1,/^$end\r\?$/d; p" -- "$file"
        return 0
      fi
      cat -- "$file"
      if [[ -n $body && -s $file && -n $(tail -c 1 -- "$file") ]]; then
        printf '\n'
      fi
    fi
    [[ -z $body ]] || printf '%s\n' "$begin" "$body" "$end"
  }

  validate_block() {
    local file=$1 label=$2
    [[ -f $file ]] || return 0
    awk -v begin="# >>> $label >>>" -v end="# <<< $label <<<" '
      { sub(/\r$/, "") }
      $0 == begin { if (state != 0) exit 1; state = 1 }
      $0 == end { if (state != 1) exit 1; state = 2 }
      END { if (state == 1) exit 1 }
    ' "$file" || { printf 'Invalid managed markers in %s\n' "$file" >&2; return 1; }
  }

  render() {
    local i=$1
    if [[ -n ${sources[i]} ]]; then
      cat -- "${sources[i]}"
    elif [[ ${targets[i]} == "$HOME/.bashrc" ]]; then
      if [[ $mode == --uninstall ]]; then
        if [[ -f ${targets[i]} ]]; then
          sed -e '/^# >>> dotfiles >>>\r\?$/,/^# <<< dotfiles <<<\r\?$/d' \
              -e '/^# >>> dotfiles mise >>>\r\?$/,/^# <<< dotfiles mise <<<\r\?$/d' -- "${targets[i]}"
        fi
      else
        render_block "${targets[i]}" "${blocks[i]}" 'dotfiles mise'
      fi
    else
      render_block "${targets[i]}" "${blocks[i]}" dotfiles
    fi
  }

  local i path
  local -a changes=()
  for i in "${!targets[@]}"; do
    path=${targets[i]}
    if [[ -L $path || ( -e $path && ! -f $path ) ]]; then
      printf 'Expected a regular file: %s\n' "$path" >&2
      return 1
    fi
    if [[ -n ${sources[i]} ]]; then
      [[ -r ${sources[i]} && -f ${sources[i]} ]] || { printf 'Missing source: %s\n' "${sources[i]}" >&2; return 1; }
    elif [[ $path == "$HOME/.bashrc" ]]; then
      validate_block "$path" 'dotfiles mise'
      if [[ $mode == --uninstall ]]; then validate_block "$path" dotfiles; fi
    else
      validate_block "$path" dotfiles
    fi
    if [[ -f $path ]] && cmp -s -- "$path" <(render "$i"); then continue; fi
    if [[ $mode == --uninstall && ! -e $path ]]; then continue; fi
    changes+=("$i")
  done

  case $mode in
    --dry-run|--check)
      local message='would update'
      if [[ $mode == --check ]]; then message=drift; fi
      for i in "${changes[@]}"; do printf '%s %s\n' "$message" "${targets[i]}"; done
      if [[ $mode == --dry-run ]]; then printf '%s\n' 'would run mise exec node -- mise install'; fi
      if [[ $mode == --check && ${#changes[@]} -gt 0 ]]; then return 1; fi
      return 0
      ;;
  esac

  local backup_dir='' backup_path staged=''
  trap 'if [[ -n $staged ]]; then rm -f -- "$staged"; fi' EXIT
  for i in "${changes[@]}"; do
    path=${targets[i]}
    [[ -f $path ]] || continue
    if [[ -z $backup_dir ]]; then
      mkdir -p -- "$config/dotfiles/backups"
      backup_dir=$(mktemp -d "$config/dotfiles/backups/run-XXXXXXXX")
      printf 'backups saved under %s\n' "$backup_dir"
    fi
    backup_path="$backup_dir/${path#/}"
    mkdir -p -- "${backup_path%/*}"
    cp -p -- "$path" "$backup_path"
  done
  for i in "${changes[@]}"; do
    path=${targets[i]}
    mkdir -p -- "${path%/*}"
    staged=$(mktemp "${path%/*}/.dotfiles-XXXXXXXX")
    render "$i" >"$staged"
    if [[ -f $path ]]; then chmod --reference="$path" "$staged"; else chmod 0644 "$staged"; fi
    mv -fT -- "$staged" "$path"
    staged=''
    printf 'updated %s\n' "$path"
  done

  if [[ $mode == install ]]; then
    local mise
    mise=$(command -v mise || printf '%s\n' "$HOME/.local/bin/mise")
    if [[ $mise != /* ]]; then mise="$PWD/$mise"; fi
    printf '%s\n' 'installing mise tools'
    # OpenCode's npm postinstall invokes Node even when mise uses aube.
    (cd / && MISE_GLOBAL_CONFIG_FILE="$config/mise/config.toml" "$mise" exec node -- "$mise" install)
  fi
)
