{ pkgs, ... }:
let
  vim = (pkgs.vim-full.override {
    python3 = pkgs.python3; # remove for remote
  });
  gitwatchSrc = pkgs.fetchFromGitHub {
    owner = "gitwatch";
    repo = "gitwatch";
    rev = "master";  # or a specific commit or tag
    hash = "sha256-O8Qk2fGBAT7NGJYd+PIGOaiDQAnexsDm1y+KFHabQEM=";  # Replace with the correct SHA256
  };

  gitwatch = import "${gitwatchSrc}/gitwatch.nix" {
    runCommandNoCC = pkgs.runCommandNoCC;
    lib = pkgs.lib;
    makeWrapper = pkgs.makeWrapper;
    git = pkgs.git;
    openssh = pkgs.openssh;
    inotify-tools = pkgs.inotify-tools;
  };
in
with pkgs; [
    ansible
    ansifilter
    atuin
    autoconf
    automake
    bashInteractive
    blesh
    bashplotlib
    bat
    # bazaarTools  # deprecated
    binutils
    broot
    bzip2
    chafa
    coreutils
    # croc  # no longer easy to use, back to wormhole
    crudini  # ini file CRUD
    curlie
    dua
    dust  # supersedes dua?
    delta
    # difftastic  # supersede by delta
    direnv
    dnsutils
    dos2unix
    emacs
    expect
    fd
    fdupes
    ffmpeg
    file
    findutils
    fzf
    git
    git-lfs
    # gitAndTools.diff-so-fancy
    # gitAndTools.gitui
    glances
    gnumake
    grc
    hashdeep
    htop
    httpie
    icdiff
    imagemagick
    jiq
    jq
    jsonnet
    just
    keychain
    lazygit
    libtool
    lsd
    magic-wormhole
    mc
    mercurial
    moreutils
    mosh
    navi
    # ncdu  # use dua for now; zig failing on macos
    netcat
    nettools
    nix-index
    nmap
    # nnn  # supercede with lf
    neovim
    # oh-my-zsh  # handoff to home-manager?
    # pdfdiff  # now marked insecure
    pigz
    procs
    qsv  # data wrangler, but 108MB
    # ranger  # supercede with yazi
    rclone
    ripgrep
    rlwrap
    rq
    rsync
    skim
    sqlite
    squashfsTools
    subversion
    tcpdump
    termtosvg
    tig
    tldr
    tmux
    tmux-xpanes
    tokei
    tree
    ttyplot
    unzip
    vim
    watchexec
    websocat
    wget
    which
    # wuzz  # broken at 2023-02-06 14:00:33+08:00
    xan  # consider using this instead of qsv? xan is 14MB
    yazi
    yq-go
    zellij
    zoxide
    # zsh  # handoff to system/home-manager?
    zstd
] ++ (
  if stdenv.isLinux then [
    atop
    btop
    gitwatch
    glibcLocales
    iotop
    iputils
    kpcli
    lm_sensors
    nfs-utils
    pdftk
    psmisc  # provides killall
    pulseaudio  # provides pactl
    sysstat  # provides sar
    util-linux  # provides cal
    # vifm  # supercede with lf
    xdotool
  ] else [

  ]
)

