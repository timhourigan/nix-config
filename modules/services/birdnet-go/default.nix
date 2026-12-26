{ lib, config, ... }:

# BirdNET-Go - Realtime bird song detection
#
# https://github.com/tphakala/birdnet-go

let
  cfg = config.modules.services.birdnet-go;
in
{
  options = {
    modules.services.birdnet-go = {
      enable = lib.mkEnableOption "Enable BirdNET-Go" // {
        description = "Enable BirdNET-Go service";
        default = false;
      };
      port = lib.mkOption {
        description = "Port for web interface";
        type = lib.types.port;
        default = 8080;
      };
      openFirewall = lib.mkOption {
        description = "Open the web interface port in the firewall";
        type = lib.types.bool;
        default = false;
      };
      audioDevice = lib.mkOption {
        description = "Sound device to pass to the container, or null for RTSP-only sources";
        type = lib.types.nullOr lib.types.str;
        default = "/dev/snd";
      };
      backend = lib.mkOption {
        description = "Container backend";
        type = lib.types.str;
        default = "podman";
      };
      environment = lib.mkOption {
        description = "Environment variables";
        type = lib.types.attrsOf lib.types.str;
        default = {
          TZ = "Europe/Dublin";
        };
      };
      environmentFiles = lib.mkOption {
        description = "Environment files";
        type = lib.types.listOf lib.types.path;
        default = [ ];
      };
      extraOptions = lib.mkOption {
        description = "Extra options";
        type = lib.types.listOf lib.types.str;
        default = [ ];
      };
      image = lib.mkOption {
        description = "Container image";
        type = lib.types.str;
        default = "ghcr.io/tphakala/birdnet-go:latest";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation.oci-containers = {
      inherit (cfg) backend;
      containers.birdnet-go = {
        autoStart = true;
        volumes = [
          "/var/lib/birdnet-go/config:/config"
          "/var/lib/birdnet-go/data:/data"
        ];
        environment = cfg.environment // {
          BIRDNET_WEBSERVER_PORT = toString cfg.port;
        };
        inherit (cfg) environmentFiles;
        inherit (cfg) image;
        extraOptions = [
          "--network=host"
          "--security-opt=no-new-privileges"
          "--cap-drop=NET_RAW"
          # Used by the app to determine the local subnet for auth bypass
          "--add-host=host.docker.internal:host-gateway"
        ]
        ++ lib.optional (cfg.audioDevice != null) "--device=${cfg.audioDevice}"
        ++ cfg.extraOptions;
      };
    };

    systemd.services."${config.virtualisation.oci-containers.backend}-birdnet-go" = {
      # Results in the creation of /var/lib/birdnet-go
      # The container entrypoint sets ownership of /config and /data to BIRDNET_UID/GID
      serviceConfig = {
        StateDirectory = [
          "birdnet-go"
          "birdnet-go/config"
          "birdnet-go/data"
        ];
      };
      wants = [ "nss-lookup.target" ];
      after = [ "nss-lookup.target" ];
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];
  };
}
