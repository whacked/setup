{ pkgs ? import <nixpkgs> {} }:

let
  target = (pkgs.callPackage (import ./default.nix) {});
in pkgs.mkShell {
  buildInputs = [
    target
  ];  # join lists with ++

  nativeBuildInputs = [
    ~/setup/bash/nix_shortcuts.sh
  ];

  shellHook = ''
    ls -l ${target}
    echo hi
  '';  # join strings with +
}

