{ fetchFromGitHub, ... }:
{
  version = "0.14.1-unstable-2026-12-22";

  konomitvSrc = fetchFromGitHub {
    owner = "tsukumijima";
    repo = "KonomiTV";
    rev = "d383b7f0552bee24fa3381057e007ad9d2634590";
    hash = "sha256-eaKNgjhtkgLssKVxbK7V+Cgr6r5Cp7qLuzWZVN27uY8=";
  };
}
