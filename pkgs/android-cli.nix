{ lib, stdenvNoCC, fetchurl }:
let
  sources = {
    aarch64-darwin = {
      url = "https://dl.google.com/android/cli/latest/darwin_arm64/android";
      hash = "sha256-cAsAY0y/FLDIZ3LfNAAMtNTzc3rbFVtQR1tqmPZWUdU=";
    };

    x86_64-linux = {
      url = "https://dl.google.com/android/cli/latest/linux_x86_64/android";
      hash = "sha256-nx8W1w+3t2CSB1AWGlHSuR+Cr2STsEuMBsbK2TjXvT0=";
    };
  };

  hostSystem = stdenvNoCC.hostPlatform.system;
  source = sources.${hostSystem} or (throw "android-cli is unsupported on ${hostSystem}");
in
stdenvNoCC.mkDerivation {
  pname = "android-cli";
  version = "unstable-2026-12-12";

  src = fetchurl source;
  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 "$src" "$out/bin/android"
    runHook postInstall
  '';

  meta = with lib; {
    description = "Google Android CLI binary";
    homepage = "https://developer.android.com/";
    license = licenses.unfree;
    mainProgram = "android";
    platforms = builtins.attrNames sources;
    sourceProvenance = [ sourceTypes.binaryNativeCode ];
  };
}
