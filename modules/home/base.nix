{
  pkgs,
  config,
  lib,
  ...
}: {
  nixpkgs = {
    config = {
      allowUnfree = true;
      allowUnfreePredicate = _: true;
    };
  };

  nix = {
    package = lib.mkDefault pkgs.nix;
    settings = {
      experimental-features = ["nix-command" "flakes"];
      warn-dirty = false;
    };
  };

  programs.home-manager.enable = true;

  home = {
    username = lib.mkDefault "bata";
    homeDirectory = lib.mkDefault "/home/${config.home.username}";
    stateVersion = "27.05";
    packages = [pkgs.opencode];

    sessionVariables = {
      EDITOR = "nvim";
    };
  };

  xdg.enable = true;
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    music = null;
    videos = null;
    pictures = null;
    templates = null;
    download = "${config.home.homeDirectory}/Downloads";
    documents = null;
    desktop = null;
    publicShare = null;
  };
}
