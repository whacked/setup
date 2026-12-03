# Bootstrap user-config — for first nixos-rebuild switch before repo is cloned.
# After nixos-rebuild succeeds (git will then be available), clone the repo:
#   git clone https://github.com/whacked/setup.git ~/setup
# Then update setupPath below to "/home/natto/setup" and rebuild again.

{
  username      = "natto";
  homeDirectory = "/home/natto";

  # Points to /etc/nixos/nix/ which is where we SCP the nix modules on first deploy.
  # Change to "/home/natto/setup" after cloning the repo.
  setupPath = "/etc/nixos";

  locale   = "en_US.UTF-8";
  timeZone = "Asia/Taipei";

  git = {
    userName  = "whacked";
    userEmail = "whacked@users.noreply.github.com";
  };

  tailscaleEnabled = true;
  wireguardEnabled = false;

  includePackages = {
    dev              = true;
    cloud            = true;
    gui              = false;
    desktop          = false;
    work             = false;
    containerization = false;
    electron         = false;
  };

  includePackages = [
    "nix/dev.nix"             # Go, Python, Node, Rust, R, etc.
    "nix/cloud.nix"           # AWS CLI, doctl, etc.
    # "nix/gui.nix"           # xmonad, rofi, fonts, etc.
    # "nix/desktop.nix"       # GNOME apps, veracrypt, wezterm, etc.
    # "nix/work.nix"          # anki, calibre, chromium, inkscape, etc.
    # "nix/containerization.nix"  # podman, buildah, skopeo, etc.
    # "nix/unfree.nix"        # vscode, google-chrome, jetbrains IDEs, etc.
  ];
}
