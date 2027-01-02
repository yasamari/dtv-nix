{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
  ...
}:
buildGoModule rec {
  pname = "akebi";
  version = "0-unstable-2027-01-01";

  src = fetchFromGitHub {
    owner = "tsukumijima";
    repo = "Akebi";
    rev = "529d16849f204705dac9b5ae3a9b25e08ed4f713";
    hash = "sha256-Nzpmg6LL26m88VEN7uzbHOJowDBEZ9fzLj3v2xJxH90=";
  };

  vendorHash = "sha256-i2gGGuALA1DPyytCC9mQyEO0NoSMsZw6h5I8cgpUqQI=";
  subPackages = [ "https-server" ];

  env.CGO_ENABLED = 0;

  postInstall = ''
    mv "$out/bin/https-server" "$out/bin/akebi-https-server"
  '';

  passthru.updateScript = nix-update-script {
    extraArgs = [
      "--flake"
      "--version=branch=main"
    ];
  };

  meta = with lib; {
    description = "Lightweight HTTPS reverse proxy used by KonomiTV";
    homepage = "https://github.com/tsukumijima/Akebi";
    license = licenses.mit;
    maintainers = [ ];
    mainProgram = "akebi-https-server";
    platforms = platforms.linux;
  };
}
