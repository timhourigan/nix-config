{ config, lib, ... }:

let
  cfg = config.modules.packages.solaar;
in
{
  options = {
    modules.packages.solaar = {
      enable = lib.mkEnableOption "solaar" // {
        description = "Enable Solaar, a Linux device manager for Logitech devices";
        default = false;
      };
    };
  };

  config = lib.mkIf cfg.enable {
    # TODO - Consider adding `programs.solaar.userService.enable`, to start Solaar at login
    programs.solaar.enable = true;
  };
}
