{
  config,
  inputs,
  pkgs,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.home.wm.hyprland;
  toLua = lib.generators.toLua {};

  oskToggle = pkgs.writeShellApplication {
    name = "osk-toggle";
    runtimeInputs = [pkgs.procps];
    text = ''
      if pgrep -x wvkbd-mobintl >/dev/null; then
        pkill --signal RTMIN -x wvkbd-mobintl
      fi
    '';
  };

  tabletModeDaemon = pkgs.writers.writePython3Bin "hyprland-tablet-mode" {
    libraries = [pkgs.python3Packages.evdev];
    doCheck = false;
  } (builtins.readFile ./tablet-mode.py);

  startCommands =
    [
      "systemctl --user start hyprpolkitagent"
      "wl-paste --watch cliphist store"
      "sudo xremap ~/.config/xremap/config.yml"
      "easyeffects --gapplication-service"
      "noctalia"
    ]
    ++ optional (cfg.virtKeyboard && !cfg.touch.enable) "wvkbd-mobintl --hidden"
    ++ optional cfg.touch.autoRotate "iio-hyprland"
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

    home.packages =
      optionals cfg.touch.autoRotate [pkgs.jq]
      ++ optional cfg.touch.enable oskToggle;

    systemd.user.services.hyprland-tablet-mode = mkIf (cfg.touch.enable && cfg.virtKeyboard) {
      Unit = {
        Description = "Surface tablet-mode detection and virtual keyboard manager";
        PartOf = ["hyprland-session.target"];
        After = ["hyprland-session.target"];
      };
      Service = {
        ExecStart = "${tabletModeDaemon}/bin/hyprland-tablet-mode";
        Environment = ["WVKBD=${pkgs.wvkbd}/bin/wvkbd-mobintl"];
        Restart = "always";
        RestartSec = 2;
      };
      Install.WantedBy = ["hyprland-session.target"];
    };

    wayland.windowManager.hyprland = {
      enable = true;
      package = null;
      portalPackage = null;
      configType = "lua";

      plugins = optionals cfg.touch.enable [
        inputs.hyprgrass.packages.${pkgs.stdenv.hostPlatform.system}.hyprgrass
      ];

      extraLuaFiles = mkIf cfg.touch.enable {
        touch = ./config-touch.lua;
      };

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
