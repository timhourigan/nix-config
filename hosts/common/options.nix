{ lib, ... }:

{
  options = {
    custom = {
      defaultUser = lib.mkOption {
        type = lib.types.str;
        default = "timh";
        description = "Default user";
      };
      internalDomain = lib.mkOption {
        type = lib.types.str;
        default = "rc.home";
        description = "Internal domain";
      };
      images = {
        pihole = lib.mkOption {
          type = lib.types.str;
          # renovate: datasource=docker
          default = "docker.io/pihole/pihole:2026.11.0";
          description = "Pi-hole container image";
        };
        # https://github.com/home-assistant/core/releases
        homeAssistant = lib.mkOption {
          type = lib.types.str;
          # renovate: datasource=docker
          default = "ghcr.io/home-assistant/home-assistant:2026.12.2";
          description = "Home Assistant container image";
        };
        nebulaSync = lib.mkOption {
          type = lib.types.str;
          # renovate: datasource=docker
          default = "ghcr.io/lovelaze/nebula-sync:v0.11.3";
          description = "Nebula-Sync container image";
        };
      };
    };
  };
}
