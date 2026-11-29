{ fetchFromGitHub, ... }:
{
  version = "0.14.1-unstable-2026-11-28";

  konomitvSrc = fetchFromGitHub {
    owner = "tsukumijima";
    repo = "KonomiTV";
    rev = "0a302598fd92169c5b43fa7a5eda53c145f8e16b";
    hash = "sha256-YCK9+7z4y05WJlBQwmdLdJrfXx18WHhBemKUgwFnd1M=";
  };
}
