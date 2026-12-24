{ fetchFromGitHub, ... }:
{
  version = "0.14.1-unstable-2026-12-23";

  konomitvSrc = fetchFromGitHub {
    owner = "tsukumijima";
    repo = "KonomiTV";
    rev = "324813ad01f869c630ad84765ec17e448f4ee771";
    hash = "sha256-wWvLRPbdLGUd0w5IjdU6XiFl4gLFa1F04ScaHVtqkhI=";
  };
}
