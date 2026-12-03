{ pkgs ? import <nixpkgs> {} }:

pkgs.buildGoModule rec {
  pname = "webrtc-cli";
  version="0.0.1";
  subPackages = [  ];
    # github.com/google/go-jsonnet v0.17.0 // indirect
    # github.com/imdario/mergo v0.3.12 // indirect
    # github.com/qri-io/jsonschema v0.2.1

  src = pkgs.fetchFromGitHub {
    owner = "gavv";
    repo = "webrtc-cli";
    rev = "master";
    sha256 = "0kwb36gnqjzwl0bk2wdsk85cjxasvbmxp8r0fyq9byk7r8pkbgkk";
  };

  vendorSha256 = null;
  runVend = true;
  phases = ["installPhase"];

  installPhase = ''
    mkdir -p $out/bin jsvg cache
    export GOPATH=$PWD
    export GOCACHE=$PWD/cache
    cp -R $src/* ./jsvg
    cd jsvg
    find .
    export GO111MODULE=on
    go mod vendor
    go build
    mv jsvg $out/bin/jsvg
    pwd
    find .
  '';

  meta = with pkgs.lib; {
    description = ''webrtc-cli'';
    platforms = with platforms; linux ++ darwin;
    downloadPage = "https://github.com/gavv/webrtc-cli";
    inherit version;
  };
}

