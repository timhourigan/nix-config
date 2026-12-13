{
  lib,
  config,
  pkgs,
  ...
}:

let
  cfg = config.modules.services.esphome;
in
{
  options = {
    modules.services.esphome = {
      enable = lib.mkEnableOption "Enable ESPHome" // {
        description = "Enable ESPHome Device Builder service";
        default = false;
      };
      package = lib.mkOption {
        type = lib.types.package;
        default = pkgs.esphome-device-builder;
        description = "Package to use";
      };
      port = lib.mkOption {
        description = "Port for web interface";
        type = lib.types.port;
        default = 6052;
      };
    };
  };

  config = lib.mkIf cfg.enable {
    services.esphome = {
      enable = true;
      inherit (cfg) package;
      # Listen on all interfaces, not just loopback
      address = "0.0.0.0";
      inherit (cfg) port;
    };

    # Not using `openFirewall`, as it also opens the remote build port (6055)
    networking.firewall.allowedTCPPorts = [ cfg.port ];
  };
}
