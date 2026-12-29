{
  config,
  pkgs,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.home.wm.hyprland;
  toLua = lib.generators.toLua {};

  startCommands =
    [
      "systemctl --user start hyprpolkitagent"
      "wl-paste --watch cliphist store"
      "sudo xremap ~/.config/xremap/config.yml"
      "easyeffects --gapplication-service"
      "noctalia"
    ]
    ++ optional cfg.virtKeyboard "wvkbd-mobintl --hidden"
    ++ cfg.exec-once-services
    ++ cfg.exec-once-apps;

  startFunction = lib.generators.mkLuaInline (
    "function()\n"
    + concatMapStrings (cmd: "  hl.exec_cmd(${toLua cmd})\n") startCommands
    + "end"
  );
in {
  config = mkIf cfg.enable {
    home.pointerCursor = {
      enable = true;
      gtk.enable = true;
      package = pkgs.bibata-cursors;
      name = "Bibata-Modern-Classic";
      size = 16;
    };

    gtk = {
      enable = true;
      cursorTheme = {
        package = pkgs.bibata-cursors;
        name = "Bibata-Modern-Classic";
        size = 16;
      };

      theme = {
        package = pkgs.kdePackages.breeze-gtk;
        name = "Breeze-Dark";
      };

      iconTheme = {
        package = pkgs.kdePackages.breeze-icons;
        name = "Breeze-Dark";
      };

      font = {
        name = "FiraCode Nerd Font";
        size = 11;
      };
    };

    wayland.windowManager.hyprland = {
      enable = true;
      package = null;
      portalPackage = null;
      configType = "lua";

      systemd = {
        enable = true;
        variables = ["--all"];
      };
      xwayland.enable = true;

      settings = {
        monitor = cfg.monitors;

        env =
          [
            {
              _args = [
                "XCURSOR_SIZE"
                "16"
              ];
            }
            {
              _args = [
                "HYPRCURSOR_SIZE"
                "16"
              ];
            }
          ]
          ++ optionals cfg.nvidia_envs [
            {
              _args = [
                "AQ_DRM_DEVICES"
                "/dev/dri/card1:/dev/dri/card2"
              ];
            }
            {
              _args = [
                "LIBVA_DRIVER_NAME"
                "nvidia"
              ];
            }
            {
              _args = [
                "__GLX_VENDOR_LIBRARY_NAME"
                "nvidia"
              ];
            }
            {
              _args = [
                "NVD_BACKEND"
                "direct"
              ];
            }
          ];

        on = [
          {
            _args = [
              "hyprland.start"
              startFunction
            ];
          }
        ];
      };

      extraConfig = builtins.readFile ./config.lua;
    };
  };
}
