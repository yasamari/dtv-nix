{ fetchFromGitHub, ... }:
{
  version = "0.14.1-unstable-2027-01-01";

  konomitvSrc = fetchFromGitHub {
    owner = "tsukumijima";
    repo = "KonomiTV";
    rev = "7fedb18d5c800a64d74743446ca036d52fa6e46d";
    hash = "sha256-IjNP5T3Izi3DIezYbVIfKmnRRSAxH5bMI6Tm+Op6DTk=";
  };
}
