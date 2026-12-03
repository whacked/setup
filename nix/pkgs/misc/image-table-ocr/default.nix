# for nix-shell
with import <nixpkgs> {};

# nix-store --delete /nix/store/*table*ocr*

# in order to debug this I need to load this file from another...
# >>> { pkgs ? import <nixpkgs> {} }:
# >>> 
# >>> let
# >>>   myp = (pkgs.callPackage (import ~/setup/nix/pkgs/misc/image-table-ocr/default.nix) {});
# >>> in pkgs.mkShell {
# >>>   name = "test";
# >>> 
# >>>   buildInputs = [
# >>>     myp
# >>>   ]
# >>>   ;
# >>> 
# >>>   nativeBuildInputs = [
# >>>   ];
# >>> 
# >>>   shellHook =
# >>>     ''
# >>>       echo hiasdf
# >>>     '';
# >>> }

# currently failing on 'cmake: command not found'

# ref https://stackoverflow.com/q/59594317

# { lib, fetchPypi, buildPythonPackage }:

let
  opencv_python = python39.pkgs.buildPythonPackage rec {
    pname = "opencv-python";
    version = "4.5.4.60";
    src = pkgs.python39.pkgs.fetchPypi {
      inherit pname version;
      sha256 = "0pk5qpqrhgy78k34pr1ynp4005g5v0acl5hqr3v6dgz1iy55a2gn";
    };

    # patchPhase = ''ls -l;cmake --version'';

    nativeBuildInputs = [
      pkgs.cmake  # cmake needs to be here to be detected at install phase
      pkgs.coreutils
      pkgs.which
      pkgs.pkg-config
      pkgs.opencv
    ];

    buildInputs = [
      pkgs.python39Packages.opencv4
      pkgs.python39Packages.scikit-build
      pkgs.python39Packages.pip
    ];

    propagatedBuildInputs = [
      pkgs.cmake
    ];
  };
in python39.pkgs.buildPythonPackage rec {
  pname = "table_ocr";
  version="0.2.5";

  src = python39.pkgs.fetchPypi {
    inherit version;
    inherit pname;
    sha256="1p3kiyw9nmjg451cyi4vr2ncy23hpahr56acxp57jx0jq57gvp09";
  };

  buildInputs = [
    makeWrapper
    opencv_python
    pkgs.python39Packages.pytesseract
    pkgs.python39Packages.requests
    pkgs.python39Packages.numpy
  ];

  installPhase = ''
    mv setup.py setup.py.orig
    cat setup.py.orig | sed 's|~=4.2|>=4.2|' > setup.py
    cat setup.py
    ls 
  '';

  meta = with lib; {
    description = ''table_ocr'';
    homepage = "https://github.com/eihli/image-table-ocr";
    inherit version;
  };
}

