{pkgs, ...}: {
  imports = [./desktop.nix];

  home.packages = with pkgs; [
    alejandra
    prismlauncher

    moonlight-qt
    atlas
    html-tidy
    postgresql

    thunderbird
    discord
    vesktop
    teams-for-linux
    webcamoid
    droidcam
    lan-mouse

    ulauncher
    libsForQt5.kcolorpicker

    onlyoffice-desktopeditors

    easyeffects
    movit
    mediainfo
    libmediainfo
    mediainfo-gui

    ytmdesktop

    sysbench
    insomnia
  ];

  dconf.settings = {
    "org/virt-manager/virt-manager/connections" = {
      autoconnect = ["qemu:///system"];
      uris = ["qemu:///system"];
    };
  };

  features.home = {
    apps = {
      browser = {
        chromium.enable = true;
        zen.enable = true;
      };
      editor.nixvim.enable = true;
      terminal.ghostty.enable = true;
      nextcloud-client.enable = true;
    };
    cli = {
      tui = {
        filebrowser = {
          yazi.enable = true;
          superfile.enable = true;
        };
        lazygit.enable = true;
        lazydocker.enable = true;
      };
      git.enable = true;
      sh.enable = true;
      zoxide.enable = true;
    };
    development = {
      android.enable = true;
      c.enable = true;
      flutter.enable = true;
      go.enable = true;
      java.enable = true;
      lua.enable = true;
      nodeJS.enable = true;
      python.enable = true;
      rust.enable = false;
    };
    wm = {
      dunst.enable = false;
      hyprland = {
        enable = true;
        virtKeyboard = false;
        nvidia_envs = true;
        exec-once-services = [];
        exec-once-apps = [];
        monitors = [
          {
            output = "DP-1";
            mode = "3440x1440@74.98Hz";
            position = "0x0";
            vrr = true;
            scale = "1";
          }
          {
            output = "HDMI-A-1";
            mode = "preferred";
            position = "760x1440";
            scale = "1";
          }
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
