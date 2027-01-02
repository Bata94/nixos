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
        virtKeyboard = true;
        powerKey = true;
        touch = {
          enable = true;
          autoRotate = true;
        };
        monitors = [
          # Key the internal panel by output name (not EDID description) so
          # iio-hyprland updates this rule and preserves mode/scale/position.
          {
            output = "eDP-1";
            mode = "preferred";
            position = "auto-right";
            scale = "2";
          }
          # {
          #   output = "desc:LG Display 0x0555";
          #   mode = "preferred";
          #   position = "auto";
          #   scale = "1.5";
          # }
          {
            output = "";
            mode = "preferred";
            position = "auto";
            scale = "auto";
          }
        ];
      };
      noctalia.enable = true;
    };
  };
}
