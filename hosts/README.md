# Hosts

## Adding a new host

### On existing host

- Create a new branch in the `nix-config` repository, e.g. `feature/<hostname>`

- Create a folder for the new host configuration, `hosts/<hostname>`

  - Copy a `configuration.nix` from an existing host and tweak as necessary,
    changing `hostName` at a minimum

- Create a folder for the new host home manager, `home/hosts/<hostname>`

  - Copy a directory from an existing host

- Add the NixOS configuration for the host to `flake.nix`

  ```nix
  <hostname> = nixpkgs.lib.nixosSystem {
    modules = [ ./hosts/<hostname>/configuration.nix ];
    specialArgs = { inherit inputs outputs; };
  };
  ```

- Add the Home Manager configuration for the user to `flake.nix`

  ```nix
  "<username>@<hostname>" = home-manager.lib.homeManagerConfiguration {
    pkgs = nixpkgs.legacyPackages.x86_64-linux;
    modules = [
      ./home
      ./home/hosts/<hostname>
    ];
    extraSpecialArgs = { inherit inputs outputs; };
  };
  ```

- Update the matrix in `.github/workflows/build-nixos.yaml` to include the new host

- Update the matrix in `.github/workflows/build-home-manager.yaml` to include
  the new host, in both the `host` list and the `include` list, which sets the
  runner

  ```yaml
  - host: <hostname>
    runner: ubuntu-latest
  ```

- Add the new host to `NIXOS_TARGET_HOSTS` in the `Makefile`, used by the
  `build-nixos-all` target

- Optionally update the lock file, which updates all inputs and is not required
  for a new host

  ```shell
  make lock
  ```

- Commit the changes to the branch and push it

### On new host

- (Preferred) Switch the host to using UEFI in the BIOS

  - It may be necessary to disable secure boot, if it is enabled
  - Set the SATA operation to AHCI, if it is set to RAID, otherwise the disks
    may not be visible

- Install NixOS on the new host, using a bootable USB (select it under UEFI)

  - Dependent on the hardware, it may be necessary to try different USB options
    e.g. Ventoy, dd copied image, Balena Etcher copied image

  - Check the installer has booted using UEFI

    ```shell
    [ -d /sys/firmware/efi ] && echo UEFI || echo BIOS
    ```

- Label the filesystem partitions

  ```shell
  # See existing labels
  lsblk -f

  # Install the required tools
  nix-shell -p dosfstools e2fsprogs

  # Label fat device (pkg dosfstools)
  sudo fatlabel /dev/<partition> "boot"

  # Label ext2/3/4 device (pkg e2fsprogs)
  sudo e2label /dev/<partition> "os"

  # Label swap device (pkg util-linux)
  sudo swaplabel -L "swap" /dev/<partition>
  ```

- Clone this repository to `~/git/nix-config` and check out the branch

  ```shell
  nix-shell -p git gnumake vim

  git clone <repository> ~/git/nix-config
  cd ~/git/nix-config
  git switch feature/<hostname>
  ```

- Generate the hardware configuration and add it to git, as flakes ignore
  untracked files

  ```shell
  nixos-generate-config --show-hardware-config > hosts/<hostname>/hardware-configuration.nix
  git add hosts/<hostname>/hardware-configuration.nix
  ```

- Update `hosts/<hostname>/hardware-configuration.nix` to use the labels e.g.

  ```nix
  fileSystems."/" = {
    device = "/dev/disk/by-label/os";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/disk/by-label/boot";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  swapDevices = [ { device = "/dev/disk/by-label/swap"; } ];
  ```

- Build the changes and switch to them

  ```shell
  # Switch to the clone, if not already in it
  cd ~/git/nix-config

  # Temporarily change the host name
  sudo hostname <hostname>

  # Bootstrap Home Manager (builds and switches)
  make bootstrap-hm

  # Build and switch NixOS
  sudo make switch-nixos
  ```

- Commit the changes to the branch and push it, or transfer the edited
  files by USB or SSH, if the host does not have push access

### Secrets

All hosts need this, as `hosts/common` uses a secret for systemd failure
notifications.

- On the new host, get its public age key, generated from its SSH host key

  ```shell
  nix run nixpkgs#ssh-to-age -- -i /etc/ssh/ssh_host_ed25519_key.pub
  ```

- On the existing host with the user age key, add the new key to
  `.sops.yaml` under both `keys` and `creation_rules`, then re-encrypt
  the secrets for it

  ```shell
  make update-secrets
  ```

- On the existing host, commit the changes to the branch and push it

- On the new host, pull the changes and switch to them

  ```shell
  git pull
  sudo make switch-nixos
  ```
