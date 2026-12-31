{ fetchFromGitHub, ... }:
{
  version = "0.14.1-unstable-2026-12-30";

  konomitvSrc = fetchFromGitHub {
    owner = "tsukumijima";
    repo = "KonomiTV";
    rev = "8f1c7d345391034d442a731f643392cf977f2cfd";
    hash = "sha256-g7lV3XISoiL3OotZLVhi6Z+y6x3dmt3DRjGDFoDNimM=";
  };
}
