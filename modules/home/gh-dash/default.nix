{ config, lib, ... }:

let
  cfg = config.modules.home.gh-dash;
in
{
  options = {
    modules.home.gh-dash = {
      enable = lib.mkEnableOption "gh-dash" // {
        description = "Enable gh-dash";
        default = false;
      };
      settings = lib.mkOption {
        description = "Configuration written to config.yml";
        type = lib.types.attrsOf lib.types.anything;
        default = { };
      };
    };
  };

  config = lib.mkIf cfg.enable {
    # gh-dash is a gh extension, so gh must be installed
    modules.home.gh.enable = true;

    programs.gh-dash = {
      enable = true;
      inherit (cfg) settings;
    };
  };
}
