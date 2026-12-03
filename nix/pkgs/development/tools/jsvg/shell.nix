{ pkgs ? import <nixpkgs> {} }:

let
  jsvg = (import ./default.nix) {};
in pkgs.mkShell {
  buildInputs = [
    jsvg
  ];

  shellHook = ''
  '';
}
