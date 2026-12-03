{ pkgs ? import <nixpkgs> {} }:

pkgs.buildGoPackage rec {
  pname = "jsvg";
  version="0.0.1";
  goPackagePath = "github.com/whacked/jsvg";
  subPackages = [  ];
    # github.com/google/go-jsonnet v0.17.0 // indirect
    # github.com/imdario/mergo v0.3.12 // indirect
    # github.com/qri-io/jsonschema v0.2.1

  src = pkgs.fetchFromGitHub {
    owner = "whacked";
    repo = "jsvg";
    rev = "main";
    sha256 = "14wjmsg21pz0gdw93wv6bzvbivdjbkkc9ld57shs3fa2mbl1mwcn";
  };

  phases = ["installPhase"];

  # NOTE: this is currently stuck with this problem at build time:
  # go: github.com/google/go-jsonnet@v0.17.0: Get "https://proxy.golang.org/github.com/google/go-jsonnet/@v/v0.17.0.mod": dial tcp: lookup proxy.golang.org on [::1]:53: read udp [::1]:36417->[::1]:53: read: connection refused
  # builder for '/nix/store/j0sd92cjrc0ryh5h17k7fbnznzgss84h-jsvg-0.0.1.drv' failed with exit code 1
  # which likely is not resolvable because nix build will seal off internet at build time

  installPhase = ''
    echo $HTTPS_PROXY
    echo $HTTPS_PROXY
    echo $HTTPS_PROXY
    mkdir -p $out/bin jsvg cache
    export GOPATH=$PWD
    export GOCACHE=$PWD/cache
    cp -R $src/* ./jsvg
    cd jsvg
    export GO111MODULE=on
    go mod vendor
    go build
    mv jsvg $out/bin/jsvg
    find .
  '';

  meta = with pkgs.lib; {
    description = ''jsvg'';
    platforms = with platforms; linux ++ darwin;
    downloadPage = "https://github.com/whacked/jsvg";
    inherit version;
  };
}

