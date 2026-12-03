# taken from exo, check that
with import <nixpkgs> { };
with pkgs.python3Packages;

let
  rstr = buildPythonPackage rec {
    name = "rstr";
    src = fetchFromGitHub {
      owner = "leapfrogonline";
      repo = "rstr";
      rev = "master";
      sha256 = "NAAIXmIupEpJXO3lv3MXV/N0jSUO8Pdwm8O0ZQ3xIjQ=";
    };
    buildInputs = [
      pkgs.python310Packages.pydantic
      pkgs.python310Packages.typer
    ];
  };
  jsf = buildPythonPackage rec {
    name = "jsf";
    src = fetchFromGitHub {
      owner = "ghandic";
      repo = "jsf";
      rev = "0.3.2";
      sha256 = "+7r2OCAPDP/+zTP8FfVBH+ybz6Ijt/fyQ75YSbswmfo=";
    };
    buildInputs = [
      rstr
      pkgs.python310Packages.pydantic
      pkgs.python310Packages.typer
      pkgs.python310Packages.faker
      pkgs.python310Packages.smart_open
      pkgs.python310Packages.jsonschema
    ];
  };
in pkgs.mkShell { buildInputs = [
  jsf
]; }
