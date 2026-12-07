{ fetchFromGitHub, ... }:
{
  version = "0.14.1-unstable-2026-12-06";

  konomitvSrc = fetchFromGitHub {
    owner = "tsukumijima";
    repo = "KonomiTV";
    rev = "9bff9a8f926f089a2280432670d5cb1e9b7769d3";
    hash = "sha256-PSvnynWef354DmlnCfirOkXCvQCO9AsokLSyvPNJEWk=";
  };
}
