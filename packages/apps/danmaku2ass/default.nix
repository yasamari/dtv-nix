{
  lib,
  stdenvNoCC,
  python3,
  fetchFromGitHub,
  makeWrapper,
  nix-update-script,
  ...
}:
stdenvNoCC.mkDerivation rec {
  pname = "danmaku2ass";
  version = "0-unstable-2026-12-13";

  src = fetchFromGitHub {
    owner = "m13253";
    repo = "danmaku2ass";
    rev = "0f028e135f3b83ae7ab52826b5b1c147ffd5f786";
    hash = "sha256-ffjkQjV42vcBDDrw9EUCDS7vlVA0pI6JtjAvK7n6jxI=";
  };

  nativeBuildInputs = [ makeWrapper ];

  # Only the script itself is packaged (locale .mo files are not built,
  # matching historical behavior).
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm644 danmaku2ass.py "$out/share/danmaku2ass/danmaku2ass.py"
    makeWrapper "${python3}/bin/python3" "$out/bin/danmaku2ass" \
      --add-flags "$out/share/danmaku2ass/danmaku2ass.py"

    runHook postInstall
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version=branch=master"
    ];
  };

  meta = with lib; {
    description = "Convert danmaku comments to ASS subtitles";
    homepage = "https://github.com/m13253/danmaku2ass";
    license = licenses.gpl3Only;
    maintainers = [ ];
    mainProgram = "danmaku2ass";
    platforms = platforms.linux;
  };
}
