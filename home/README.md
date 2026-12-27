# Home Manager

Standalone Home Manager configuration, for NixOS, non-NixOS Linux and macOS.

## Layout

- `default.nix` - Configuration shared by all hosts, including the modules
  enabled everywhere. Linux-only modules use `pkgs.stdenv.hostPlatform.isLinux`
- `packages.nix` - Packages shared by all hosts, split by platform
- `hosts/<hostname>/` - Per-host packages, module toggles and overrides
- `configs/` - Program configuration files, imported by hosts as needed

The `*-t` hosts (`aarch64darwin-t`, `aarch64linux-t`, `amd64linux-t`) are test
configurations, built in CI to cover other platforms.

## Modules

Home Manager modules are in `modules/home/`, and are enabled per host e.g.

```nix
modules.home = {
  vscode.enable = true;
};
```

They are also exported as `homeManagerModules.default`, for use by other flakes.

## Usage

See `make help`, e.g. `make build-hm`, `make build-hm-diff` and `make switch-hm`.
Use `make bootstrap-hm` on hosts without Home Manager installed.

## References

- [Home Manager Manual](https://nix-community.github.io/home-manager/)
- [Configuration Options](https://nix-community.github.io/home-manager/options.html)
