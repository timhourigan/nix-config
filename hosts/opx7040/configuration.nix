{ config, outputs, ... }:

{
  imports = [
    ../../modules
    ../common
    ./backups.nix
    ./hardware-configuration.nix
  ];

  nixpkgs = {
    overlays = [
      # Allow unstable packages at unstable.<package>
      outputs.overlays.unstable-packages
    ];
    config = {
      allowUnfree = true;
    };
  };

  # Bootloader
  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
  };

  # Filesystem support
  boot.supportedFilesystems = [ "ntfs" ];

  # Networking
  networking = {
    hostName = "opx7040";
    networkmanager.enable = true;
  };

  # Modules
  modules = {
    desktops.xfce.enable = true;
    secrets.sops-nix.enable = true;
    services = {
      avahi.enable = true;
      birdnet-go = {
        enable = true;
        image = config.custom.images.birdnetGo;
        clipsDir = "/mnt/data/birdnet-go/clips";
      };
      glances.enable = true;
      podman = {
        enable = true;
        autoPrune = true;
      };
      ssh.enable = true;
    };
    system = {
      autoUpgrade = {
        enable = true;
        flake = "github:timhourigan/nix-config";
      };
      gc.enable = true;
      optimise.enable = true;
    };
  };

  # Reverse Proxy
  networking.firewall.allowedTCPPorts = [ 80 ];
  services.caddy = {
    enable = true;
    virtualHosts = {
      # BirdNET-Go, for any hostname
      ":80" = {
        extraConfig = ''
          reverse_proxy :${toString config.modules.services.birdnet-go.port}
        '';
      };
    };
  };

  # Compressed RAM swap, used before disk swap
  zramSwap.enable = true;

  # Secrets
  sops = {
    secrets = { };
  };

  # Release version of first install
  system.stateVersion = "26.11";
}
