{
  lib,
  appimageTools,
  fetchurl,
}:

# BirdNET-Analyzer, from its AppImage
#
# Runs the GUI, or the CLI with `birdnet-analyzer analyze`
#
# https://github.com/birdnet-team/BirdNET-Analyzer

let
  pname = "birdnet-analyzer";
  version = "3.0.0";
  src = fetchurl {
    url = "https://github.com/birdnet-team/BirdNET-Analyzer/releases/download/v${version}/BirdNET-Analyzer-${version}-linux_x86_64.AppImage";
    hash = "sha256-aatkYSsoVQsp8wo+/v0kvGuS8ItfLtelLOBNx/jWtHk=";
  };
  contents = appimageTools.extractType2 { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm444 ${contents}/usr/share/applications/${pname}.desktop -t $out/share/applications
    substituteInPlace $out/share/applications/${pname}.desktop \
      --replace-fail "Exec=birdnet-analyzer-gui" "Exec=${pname}"
    cp -r ${contents}/usr/share/icons $out/share
  '';

  meta = {
    description = "Identify bird sounds in audio recordings with BirdNET";
    homepage = "https://github.com/birdnet-team/BirdNET-Analyzer";
    # Code is MIT, models are CC BY-NC-SA 4.0
    license = with lib.licenses; [
      mit
      cc-by-nc-sa-40
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = [ "x86_64-linux" ];
    mainProgram = pname;
  };
}
