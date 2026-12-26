# Hosts

## Adding a new host

### On existing host

- Create a new branch in the `nix-config` repository

- Create a folder for the new host configuration, `hosts/<hostname>`

  - Copy a `configuration.nix` from an existing host and tweak as necessary,
    changing `hostName` at a minimum

- Create a folder for the new host home manager, `home/hosts/<hostname>`

  - Copy a directory from an existing host

- Add the NixOS configuration for the host to `flake.nix`

  ```shell
  <hostname> = nixpkgs.lib.nixosSystem {
  modules = [ ./hosts/<hostname>/configuration.nix ];
  specialArgs = { inherit inputs outputs; };
  };
  ```

- Add the Home Manager configuration for the user to `flake.nix`

  ```shell
  "<username>@<hostname>" = home-manager.lib.homeManagerConfiguration {
      pkgs = nixpkgs.legacyPackages.x86_64-linux;
      modules = [ ./home ./home/hosts/<hostname> ];
      extraSpecialArgs = { inherit inputs outputs; };
  };
  ```

- Update the lock file

  ```shell
  make lock
  ```

- Update the matrix in `.github/workflows/build-home-manager.yaml` to
  include the new host

- Update the matrix in `.github/workflows/build-nixos.yaml` to include the new host

- Commit the changes to a branch

### On new host

- (Preferred) Switch the host to using UEFI in the BIOS. It may be necessary to
  disable secure boot, if it is enabled.

- Install NixOS on the new host, using a bootable USB (select it under UEFI)

  - Dependent on the hardware, it may be necessary to try different USB options
    e.g. Ventoy, dd copied image, Balena Etcher copied image

- Login and temporarily install the required tools

  ```shell
  nix-shell -p git gnumake vim
  ```

- Clone this repository to `~/git/nix-config`

- Run `nixos-generate-config --show-hardware-config > ~/git/nix-config/hosts/<hostname>/hardware-configuration.nix`

- Build the changes and switch to them

  ```shell
  # Switch to the clone, if not already in it
  cd ~/git/nix-config

  # Temporarily change the host name
  sudo hostname <hostname>

  # Bootstrap Home Manager
  make bootstrap-hm

  # Build and switch
  make build
  make switch-hm
  sudo make switch-nixos
  ```

- Commit the changes to the branch

### Labels

- Optionally label the filesystem partitions, while still in the install session

  ```shell
  # See existing labels
  lsblk -f

  nix-shell -p dosfstools e2fsprogs

  # Label fat device (pkg dosfstools)
  sudo fatlabel /dev/<partition> "boot"

  # Label ext2/3/4 device (pkg e2fsprogs)
  sudo e2label /dev/<partition> "os"
  ```

- Update partition names in `~/git/nix-config/hosts/<hostname>/hardware-configuration.nix`
  to use the labels e.g.

  ```nix
    fileSystems."/" =
      {
        device = "/dev/disk/by-label/os";
        fsType = "ext4";
      };

    fileSystems."/boot/efi" =
      {
        device = "/dev/disk/by-label/boot";
        fsType = "vfat";
      };

  ```

- Build the changes and switch to them

  ```shell
  cd ~/git/nix-config
  sudo make switch-nixos
  ```

- Commit the changes to the branch

### Secrets

- If secrets are needed, run the following command and add it under a new host
  and update the secrets

  ```shell
  nix run nixpkgs#ssh-to-age -- -i /etc/ssh/ssh_host_ed25519_key.pub
  make update-secrets
  ```

- Commit the changes to the branch
