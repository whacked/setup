{ pkgs ? import <nixpkgs> {} }:

let
  asciitosvg = (import ./default.nix) {};
in pkgs.mkShell {
  buildInputs = [
    asciitosvg
  ];

  shellHook = ''
  '';
}
