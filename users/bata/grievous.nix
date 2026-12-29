{pkgs, ...}: {
  imports = [./desktop.nix];

  home.packages = with pkgs; [
    spotify-player
    euro-office-desktopeditors
    moonlight-qt
    gimp
  ];

  features.home = {
    apps = {
      editor.nixvim.enable = true;
      terminal.ghostty.enable = true;
      browser = {
        chromium.enable = true;
        zen.enable = true;
      };
    };
    cli = {
      tui = {
        filebrowser.yazi.enable = true;
        lazygit.enable = true;
        lazydocker.enable = false;
      };
      git.enable = true;
      sh.enable = true;
      zoxide.enable = true;
    };
    wm = {
      dunst.enable = false;
      hyprland = {
        enable = true;
        tablet = true;
        virtKeyboard = true;
      };
    };
  };
}
