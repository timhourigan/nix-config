# nix-config

Opinionated NixOS and standalone Home Manager configuration for personal
machines and home servers. The Home Manager configuration also runs on
non-NixOS Linux and macOS.

## Layout

- `hosts/<hostname>/` - NixOS configuration per host
- `hosts/common/` - NixOS configuration shared by all hosts
- `home/` - Home Manager configuration, with per-host overrides in `home/hosts/`
- `modules/` - Reusable NixOS and Home Manager modules
- `overlays/` - Package overlays e.g. `pkgs.unstable`, `pkgs.pinned`
- `secrets/` - sops-nix encrypted secrets

## Usage

The `make` targets use the current host and user. See `make help` for all targets.

```shell
make build-nixos   # Build NixOS configuration
make switch-nixos  # Switch NixOS configuration (requires sudo)
make build-hm      # Build Home Manager configuration
make switch-hm     # Switch Home Manager configuration
make bootstrap-hm  # First Home Manager switch, on hosts without it installed
```

Without `make`:

```shell
nixos-rebuild switch --flake .#<hostname>
home-manager switch --flake .#<username>@<hostname>
```

## Updates

Renovate opens PRs for flake inputs, a weekly `flake.lock` refresh and container
image tags. To update manually:

```shell
make lock           # Update flake.lock
make update-claude  # Update the Claude Code manifest
```

## Development

```shell
nix develop  # Installs the pre-commit hooks
make hooks   # Run the hooks against all files
make format  # Format source
make test    # nix flake check
```

CI builds every NixOS and Home Manager configuration on each PR and pushes the
results to the personal Cachix cache.

## Further Reading

- [Adding a new host](hosts/README.md)
- [Secrets](secrets/README.md)
- [Home Manager](home/README.md)
