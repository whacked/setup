with import <nixpkgs> {};

let
  python39Packages_gitfuse = pkgs.python3Packages.buildPythonPackage rec {
    pname = "gitfuse";
    version = "0.9";

    src = pkgs.fetchFromGitHub {
	  owner = "davesque";
	  repo = "${pname}";
	  rev = "master";
	  # rev = "${version}";
	  sha256 = "1zkcwx7krxsh7j9kiaml6qixcvpr9sc3icr7681i57xk6j35svnd";
    };

    propagatedBuildInputs = with pkgs.python3Packages; [ setproctitle ];
    buildInputs = [
      pkgs.python39Packages.fusepy
      pkgs.python39Packages.configargparse
      pkgs.python39Packages.pygit2
    ];
  };

  # python39Packages_gitfuse = pkgs.python39.pkgs.buildPythonPackage rec {
  #   pname = "gitfuse";
  #   version = "0.9";
  #   src = pkgs.python39.pkgs.fetchPypi {
  #     inherit pname version;
  #     sha256 = "08vgcnz8j9ni3lwl8lbmnxmk9p3bp8ir8llakj9ckr1w1ljvlv7p";
  #   };

  #   buildInputs = [
  #     pkgs.python39Packages.fusepy
  #     pkgs.python39Packages.configargparse
  #     pkgs.python39Packages.pygit2
  #   ];
  # };

in stdenv.mkDerivation rec {
  name = "gitfuse";
  env = buildEnv {
    name = name;
    paths = buildInputs;
  };
  nativeBuildInputs = [
    ~/setup/bash/nix_shortcuts.sh
  ];
  # buildInputs = with pkgs.python3Packages; [ numpy toolz vpn-slice ];
  buildInputs = [
    python39Packages_gitfuse
  ];  # join lists with ++
  shellHook = ''
  '';  # join strings with +
}
