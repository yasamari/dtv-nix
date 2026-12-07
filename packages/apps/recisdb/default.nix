{
  lib,
  rustPlatform,
  fetchFromGitHub,
  fetchzip,
  writeText,
  cmake,
  pkg-config,
  pcsclite,
  udev,
  v4l-utils,
  nix-update-script,
  ...
}:
let
  # kazuki0824/cryptographies-reference was made private upstream. The exact
  # revision used by recisdb is still available in the Software Heritage archive.
  cryptographiesReference = fetchzip {
    name = "cryptographies-reference";
    url = "https://archive.softwareheritage.org/api/1/vault/flat/swh:1:dir:25c396cba41e0f85e7260c5cc25fbeb5f4ef7717/raw/";
    extension = "tar.gz";
    hash = "sha256-JnoAGUxaJPLW1lIKoce5Djly6rZXYw8Yck9nqr8iRP8=";
    curlOptsList = [
      "--user-agent"
      "dtv-nix (https://github.com/kazuki0824/recisdb-rs)"
    ];
  };

  # Replace the now-private git dependency with the archived copy above.
  cargoPatches = [
    (writeText "recisdb-cryptographies-reference.patch" (
      lib.replaceStrings [ "@cryptographiesReference@" ] [ "${cryptographiesReference}" ] (
        builtins.readFile ./cryptographies-reference.patch
      )
    ))
  ];
in
rustPlatform.buildRustPackage rec {
  pname = "recisdb";
  version = "1.3.2";

  src = fetchFromGitHub {
    owner = "kazuki0824";
    repo = "recisdb-rs";
    rev = version;
    fetchSubmodules = true;
    hash = "sha256-FMnr/sVvJQ5aQRX/DXqjmIAfA3Bd3U4cNUC0I/ahlmo=";
  };

  cargoHash = "sha256-kWRQpHwXvsA9uCuu7LFrIHIByxzvfx8PvX3IRyTqgh4=";

  inherit cargoPatches;

  buildAndTestSubdir = "recisdb-rs";
  cargoBuildFeatures = [ "dvb" ];

  nativeBuildInputs = [
    cmake
    pkg-config
    rustPlatform.bindgenHook
  ];

  buildInputs = [
    pcsclite
    udev
    v4l-utils
  ];

  doCheck = false;

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version=stable"
    ];
  };

  meta = with lib; {
    description = "Rust-based ISDB tuner reader and ARIB STD-B25 decoder";
    homepage = "https://github.com/kazuki0824/recisdb-rs";
    license = licenses.gpl3Only;
    maintainers = [ ];
    mainProgram = "recisdb";
    platforms = platforms.linux;
  };
}
