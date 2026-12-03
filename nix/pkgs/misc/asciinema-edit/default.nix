# to nix-shell this file:
# 1. run the builder
# nix-build -E 'with import <nixpkgs> { }; callPackage ./default.nix { }'
# 2. enter nix-shell
# nix-shell -E 'with import <nixpkgs> { }; callPackage ./default.nix { }'
# 3. look for `result`

{ pkgs ? import <nixpkgs> {} }:

pkgs.stdenv.mkDerivation rec {
  pname = "asciinema-edit";
  version="0.0.6";

  src = builtins.fetchurl (if pkgs.stdenv.isLinux then {
    url="https://github.com/cirocosta/asciinema-edit/releases/download/${version}/${pname}_${version}_linux_amd64.tar.gz";
    sha256="1fg61h35imnmyiri5vzkdpz09y4nfvwjvmykf8adimww4sk1gaqp";
  } else {
    # fail
  });

  dontUnpack = true;
  installPhase = ''
    tar xvf ${src}
    find .
    mkdir -p $out/bin
    mv asciinema-edit $out/bin/
  '';

  meta = with pkgs.lib; {
    description = ''asciinema-edit'';
    platforms = with platforms; linux;
    downloadPage = "https://github.com/cirocosta/asciinema-edit";
    inherit version;
  };
}

