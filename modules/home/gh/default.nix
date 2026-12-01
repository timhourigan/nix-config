{ config, lib, ... }:

let
  cfg = config.modules.home.gh;
in
{
  options = {
    modules.home.gh = {
      enable = lib.mkEnableOption "gh" // {
        description = "Enable gh";
        default = false;
      };
      extensions = lib.mkOption {
        type = lib.types.listOf lib.types.package;
        default = [ ];
        description = "gh extensions to install";
        example = lib.literalExpression "[ pkgs.gh-stack ]";
      };
    };
  };

  config = lib.mkIf cfg.enable {
    programs.gh = {
      enable = true;
      inherit (cfg) extensions;
      gitCredentialHelper = {
        enable = true;
      };
      settings = {
        editor = "vim";
      };
    };
  };
}
