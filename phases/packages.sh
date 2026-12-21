# Sourced by setup.sh. Uses run, scratch, dry_run from the caller.
install_packages() {
  local -a apt_packages flatpaks
  mapfile -t apt_packages < <(awk 'NF && $1 !~ /^#/ && $1 != "hydralauncher" {print $1}' "$root"/packages/apt/*/*.txt)
  mapfile -t flatpaks < <(awk 'NF && $1 !~ /^#/ {print $1}' "$root/packages/flatpaks.txt")

  run sudo dpkg --add-architecture i386
  run sudo apt-get -o APT::Update::Error-Mode=any update
  run sudo apt-get install -y ca-certificates curl flatpak git jq
  if ((dry_run)) || ! apt-cache policy docker-ce | grep -F 'https://download.docker.com/linux/ubuntu' >/dev/null; then
    run curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o "$scratch/docker.asc"
    run sudo install -D -m 0644 "$scratch/docker.asc" /etc/apt/keyrings/docker.asc
    if ((!dry_run)); then
      printf '%s\n' 'deb [arch=amd64 signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu noble stable' > "$scratch/docker.list"
    fi
    run sudo install -D -m 0644 "$scratch/docker.list" /etc/apt/sources.list.d/docker.list
  fi
  if ((dry_run)) || ! apt-cache policy tailscale | grep -F 'https://pkgs.tailscale.com/stable/ubuntu' >/dev/null; then
    local tailscale_base=https://pkgs.tailscale.com/stable/ubuntu
    run curl -fsSL "$tailscale_base/noble.noarmor.gpg" -o "$scratch/tailscale.gpg"
    run curl -fsSL "$tailscale_base/noble.tailscale-keyring.list" -o "$scratch/tailscale.list"
    run sudo install -D -m 0644 "$scratch/tailscale.gpg" /usr/share/keyrings/tailscale-archive-keyring.gpg
    run sudo install -D -m 0644 "$scratch/tailscale.list" /etc/apt/sources.list.d/tailscale.list
  fi
  run sudo apt-get -o APT::Update::Error-Mode=any update
  run sudo apt-get install -y "${apt_packages[@]}"

  if ((dry_run)) || [[ $(dpkg-query -W -f='${db:Status-Status}' hydralauncher 2>/dev/null || true) != installed ]]; then
    local hydra="$scratch/hydralauncher_4.4.0_amd64.deb"
    run curl -fsSL https://github.com/hydralauncher/hydra/releases/download/v4.4.0/hydralauncher_4.4.0_amd64.deb -o "$hydra"
    if ((!dry_run)); then
      printf '%s  %s\n' 7d27db73e8390afd05b59c2c10da56082b2287ce7a95f68c655861a500c75df6 "$hydra" | sha256sum -c -
    fi
    run sudo apt-get install -y "$hydra"
  fi

  run flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
  run flatpak install --user --noninteractive -y flathub "${flatpaks[@]}"
}
