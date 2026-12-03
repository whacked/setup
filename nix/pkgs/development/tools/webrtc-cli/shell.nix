{ pkgs ? import <nixpkgs> {} }:

let
  webrtc-cli = (import ./default.nix) {};
in pkgs.mkShell {
  buildInputs = [
    webrtc-cli
  ];

  shellHook = ''
  '';
}
