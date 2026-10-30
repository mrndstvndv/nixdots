{ lib, stdenv, fetchurl }:

let
  version = "0.1.14";

  # herdr-core publishes prebuilt binaries on releases.herdr.dev; GitHub only
  # carries tags. Hashes are the SHA-256s from that version's manifest.json.
  targets = {
    aarch64-darwin = { slug = "macos-aarch64"; hash = "sha256-ylJDKdLgYwIZVQBV3McfQqr9hfujVuDVQ9b1EkRIeXA="; };
    x86_64-darwin = { slug = "macos-x86_64"; hash = "sha256-jhbsQ6F2VvgOfX+YKSv3EMYMSu/1KUHMqY+yTzfzUCg="; };
    aarch64-linux = { slug = "linux-aarch64"; hash = "sha256-Gc72ouUvFMIsS28/2vGkYtLa/HjosD+rv61bBjR3o3A="; };
    x86_64-linux = { slug = "linux-x86_64"; hash = "sha256-6dur3q0M4M495RtvVMyVSe/tu0Gy+ESLaTKrDRRCND4="; };
  };

  target = targets.${stdenv.hostPlatform.system}
    or (throw "herdr-core ${version} has no build for ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation {
  pname = "herdr-core";
  inherit version;

  src = fetchurl {
    url = "https://releases.herdr.dev/core/${version}/herdr-core-${target.slug}.tar.gz";
    hash = target.hash;
  };

  # Prebuilt binary: nothing to build or patch, and stripping would invalidate
  # its macOS code signature.
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;
  dontFixup = true;

  # The archive holds `herdr-core` at the top level, not in a folder.
  unpackPhase = ''
    runHook preUnpack
    tar -xzf $src
    runHook postUnpack
  '';

  installPhase = ''
    runHook preInstall
    install -Dm755 herdr-core $out/bin/herdr-core
    ln -s herdr-core $out/bin/hc
    runHook postInstall
  '';

  meta = {
    description = "Terminals for coding agents (herdr-core, hc)";
    homepage = "https://herdr.dev/core";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    platforms = builtins.attrNames targets;
    mainProgram = "hc";
  };
}
