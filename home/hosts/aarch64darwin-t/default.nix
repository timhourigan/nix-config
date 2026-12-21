{ config, lib, ... }:

{
  # macOS home directory
  home.homeDirectory = lib.mkForce "/Users/${config.home.username}";

  nixpkgs.overlays = [
    (_final: prev: {
      # `ffmpeg-full` fails to build on macOS
      # TODO: Remove when `ffmpeg-full` is cached for `aarch64-darwin`
      ffmpeg-full = prev.ffmpeg;
    })
  ];
}
