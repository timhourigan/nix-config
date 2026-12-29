{ lib, config, ... }:

# BirdNET-Go - Realtime bird song detection
#
# https://github.com/tphakala/birdnet-go

let
  cfg = config.modules.services.birdnet-go;
  stateDir = "/var/lib/birdnet-go";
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
      clipsDir = lib.mkOption {
        description = "Host directory for audio clips, such as separate storage, or null to keep them in the data directory";
        type = lib.types.nullOr lib.types.path;
        default = null;
      };
      uid = lib.mkOption {
        description = "UID the app runs as in the container, and owner of its host directories";
        type = lib.types.int;
        default = 1000;
      };
      gid = lib.mkOption {
        description = "GID the app runs as in the container, and group of its host directories";
        type = lib.types.int;
        default = 1000;
      };
    };
  };

  config = lib.mkIf cfg.enable {
    virtualisation.oci-containers = {
      inherit (cfg) backend;
      containers.birdnet-go = {
        autoStart = true;
        volumes = [
          "${stateDir}/config:/config"
          "${stateDir}/data:/data"
        ]
        ++ lib.optional (cfg.clipsDir != null) "${cfg.clipsDir}:/data/clips";
        environment = cfg.environment // {
          BIRDNET_UID = toString cfg.uid;
          BIRDNET_GID = toString cfg.gid;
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

    # Host directories owned by the app's UID/GID
    # Not `StateDirectory`, as systemd would reset ownership to the unit's user (root) on each start,
    # and the container entrypoint only partially restores it
    systemd.tmpfiles.settings."10-birdnet-go" = {
      "${stateDir}".d = {
        user = "root";
        group = "root";
        mode = "0755";
      };
      "${stateDir}/config".d = {
        user = toString cfg.uid;
        group = toString cfg.gid;
        mode = "0750";
      };
      "${stateDir}/data".d = {
        user = toString cfg.uid;
        group = toString cfg.gid;
        mode = "0750";
      };
    }
    // lib.optionalAttrs (cfg.clipsDir != null) {
      "${cfg.clipsDir}".d = {
        user = toString cfg.uid;
        group = toString cfg.gid;
        mode = "0750";
      };
    };

    systemd.services."${config.virtualisation.oci-containers.backend}-birdnet-go" = {
      wants = [ "nss-lookup.target" ];
      after = [ "nss-lookup.target" ];
      # Don't start until the clips directory's filesystem is mounted
      unitConfig.RequiresMountsFor = lib.mkIf (cfg.clipsDir != null) cfg.clipsDir;
      # Create the clips directory once mounted, as tmpfiles may run first at boot for a `nofail` mount
      preStart = lib.mkIf (cfg.clipsDir != null) (
        lib.mkBefore "${config.systemd.package}/bin/systemd-tmpfiles --create --prefix=${cfg.clipsDir}"
      );
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.port ];
  };
}
