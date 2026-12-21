{ config, lib, ... }:

{
  # macOS home directory
  home.homeDirectory = lib.mkForce "/Users/${config.home.username}";

  nixpkgs.overlays = [
    (_final: prev: {
      # `whisper-cpp` depends on `llama-cpp`, which fails its tests on macOS
      # TODO: Remove when `llama-cpp` builds for `aarch64-darwin`
      ffmpeg-full = prev.ffmpeg-full.override { withWhisper = false; };
    })
  ];
}
