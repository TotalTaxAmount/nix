{ lib, stdenv, stdenvNoCC, fetchurl, unzip, autoPatchelfHook }:
let
  platform = {
    x86_64-linux = { arch = "amd64"; sha256 = "073084f7690fdaea756ff1eff8b669b25c3a6c17778f19ae0c47606973ed3f39"; };
    aarch64-linux = { arch = "arm64"; sha256 = "ed7222af2f9b924262a8c4e053688ad9e7a7c82fa9485d6d147261072b3b8d50"; };
  }.${stdenv.hostPlatform.system} or (throw "Unsupported Nomad host platform");
in stdenvNoCC.mkDerivation rec {
  pname = "nomad";
  version = "2.1.1";
  src = fetchurl {
    url = "https://releases.hashicorp.com/nomad/${version}/nomad_${version}_linux_${platform.arch}.zip";
    inherit (platform) sha256;
  };
  nativeBuildInputs = [ unzip autoPatchelfHook ];
  buildInputs = [ stdenv.cc.cc.lib ];
  sourceRoot = ".";
  dontBuild = true;
  dontStrip = true;
  installPhase = ''
    runHook preInstall
    install -Dm755 nomad "$out/bin/nomad"
    if [ -f LICENSE.txt ]; then
      install -Dm644 LICENSE.txt "$out/share/licenses/nomad/LICENSE.txt"
    fi
    runHook postInstall
  '';
  meta = {
    description = "HashiCorp Nomad official release binary";
    homepage = "https://developer.hashicorp.com/nomad";
    license = lib.licenses.bsl11;
    platforms = [ "x86_64-linux" "aarch64-linux" ];
    mainProgram = "nomad";
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
