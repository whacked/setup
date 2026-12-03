{ pkgs ? import <nixpkgs> {} }:

let
  sqlitefs = (pkgs.callPackage (import ./default.nix) {});
in pkgs.mkShell {
  buildInputs = [
    sqlitefs
  ];  # join lists with ++

  nativeBuildInputs = [
    ~/setup/bash/nix_shortcuts.sh
  ];

  shellHook = ''
    ls -l ${sqlitefs}
    echo hi
  '';  # join strings with +
}

