# to nix-shell this file:
# 1. run the builder
# nix-build -E 'with import <nixpkgs> { }; callPackage ./default.nix { }'
# 2. enter nix-shell
# nix-shell -E 'with import <nixpkgs> { }; callPackage ./default.nix { }'
# 3. look for `result`

{ pkgs ? import <nixpkgs> {} }:

pkgs.stdenv.mkDerivation rec {
  pname = "svgasm";
  version="0.0.1";

  buildInputs = [
    pkgs.gnumake
  ];  # join lists with ++

  src = pkgs.fetchFromGitHub {
    owner = "tomkwok";
    repo = "svgasm";
    rev = "master";
    sha256 = "15q4qfwgdpgdrb07zv617bxi347pkmczxsf0q892dmksmn7fjfvg";
  };

  phases = ["installPhase"];

  installPhase = ''
    echo installing
    cd $src
    make
    ls -l $out
  '';

  meta = with pkgs.lib; {
    description = ''svgasm'';
    downloadPage = "https://github.com/tomkwok/svgasm";
    inherit version;
  };
}

