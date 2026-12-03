{ pkgs ? import <nixpkgs> {} }:

pkgs.buildGoPackage rec {
  pname = "asciitosvg";
  version="0.0.1";
  goPackagePath = "https://github.com/asciitosvg/asciitosvg";
  subPackages = [  ];
    # github.com/google/go-jsonnet v0.17.0 // indirect
    # github.com/imdario/mergo v0.3.12 // indirect
    # github.com/qri-io/jsonschema v0.2.1

  src = pkgs.fetchFromGitHub {
    owner = "asciitosvg";
    repo = "asciitosvg";
    rev = "master";
    sha256 = "1iz427aaz5b7av65kkvy9w1jz0h6p4kzqm9jf2nk7fgrkxqrcglx";
  };

  phases = ["configurePhase" "buildPhase"];

  # none of this works now
  # you cannot write the go.mod file into $src. so you write it _somehwere_
  # and go.mod cannot exist in $GOPATH/go.mod
  # here is go.mod from a succesful build:
  # 
  # module github.com/asciitosvg/asciitosvg
  # 
  # go 1.17
  # 
  # require github.com/maruel/ut v1.0.2
  # 
  # require (
  # 	github.com/kr/pretty v0.1.0 // indirect
  # 	github.com/kr/text v0.1.0 // indirect
  # 	github.com/pmezard/go-difflib v1.0.0 // indirect
  # )

  # working steps:
  # git clone https://github.com/asciitosvg/asciitosvg
  # cd asciitosvg
  # mkdir -p gopath
  # export GOPATH=$PWD/gopath
  # go mod init github.com/asciitosvg/asciitosvg
  # go mod tidy
  # go build -o ./a2s ./cmd/a2s/a2s.go

  configurePhase = ''
    echo CONFIGURE
    whoami
    whoami
    whoami
    whoami
    whoami
    whoami
    whoami
    pwd
    ls -l
    echo $src
    ls -l $src
    export GO111MODULE=on
    go mod init github.com/asciitosvg/asciitosvg
  '';

  buildPhase = ''
    echo BUILD
    pwd
    pwd
    pwd
    pwd
    mkdir -p gopath
    export GOPATH=$PWD/gopath
    export GOCACHE=$PWD/cache
    pushd $src
    ls -l ..
    whoami
    find .
    go build -o ./a2s ./cmd/a2s/a2s.go
    ls -lrt
    ls -l cmd/a2s
    popd
    cp -R $src/* ./asciitosvg
    cd asciitosvg
    export GO111MODULE=on
    go build
    # mv jsvg $out/bin/jsvg
    find .
  '';

  meta = with pkgs.lib; {
    description = ''asciitosvg'';
    platforms = with platforms; linux ++ darwin;
    downloadPage = "https://github.com/asciitosvg/asciitosvg";
    inherit version;
  };
}

