# nix-shell -p php php74Packages.composer nix-prefetch-scripts
# composer require svanderburg/composer2nix
# vendor/bin/composer2nix


# nix-shell -E 'with import <nixpkgs> { }; callPackage ./default.nix { }'
# nix-build -E 'with import <nixpkgs> { }; callPackage ./default.nix { }'

{ lib, stdenv, fetchgit, git, php, cacert, curl }:

stdenv.mkDerivation rec {
  pname = "php-css2less";
  version="0.0.1";

  src = fetchgit {
    url="https://github.com/ortic/css2less";
    rev="34aaa7df1efe7cc8ef149d071dad1638b96d2750";
    sha256="0r4fd9392qla235l5lg5wzyjf48z4dl9i0zxvc86q0i8g7n2wsis";
  };

  buildInputs = [
    curl
    git
    php
    php.packages.composer
  ];
  impureEnvVars = lib.fetchers.proxyImpureEnvVars;

  buildPhase = ''
    curl -vvv https://example.com
    curl -vvv https://repo.packagist.org/packages.json

    # export SSL_CERT_FILE=${cacert}/etc/ssl/certs/ca-bundle.crt
    # php -v
    # mkdir -p $out/bin
    # composer require natxet/cssmin:3 nette/nette:3
    # composer require nette/nette:3
  '';

  installPhase = ''
    ls -l
    # cp bin/css2less $out/bin/
  '';

  meta = with lib; {
    description = ''css2less'';
    inherit version;
  };
}

