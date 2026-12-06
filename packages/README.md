# Package manifests

`./setup.sh` installs the APT and Flatpak manifests on Pop!_OS 24.04 amd64.
Run `./setup.sh --dry-run` from the repository root to preview the commands.

- `apt/` groups packages by purpose. Setup adds i386 for Steam and the
  vendor repositories for Docker Engine and Tailscale when needed.
- Hydra is listed in the APT manifest. Setup installs the upstream 4.4.0
  release package with a SHA-256 check if Hydra is missing.
- `flatpaks.txt` lists desktop apps installed from the per-user Flathub remote.

Pop!_OS, COSMIC, drivers, and machine credentials are supplied through the
OS installer and account setup.
