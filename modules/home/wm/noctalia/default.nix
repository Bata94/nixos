{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
with lib;
let
  cfg = config.features.home.wm.noctalia;
in {
  imports = [
    inputs.noctalia.homeModules.default
  ];

  options.features.home.wm.noctalia.enable = mkEnableOption "Enable Noctalia";

  config = mkIf cfg.enable {
    programs.noctalia = {
      enable = true;
      extraPackages = with pkgs; [
        jq
        procps
        xdg-utils
        tailscale
      ];

      customPalettes = {
        TokyoNight = builtins.fromJSON (builtins.readFile ./palettes/TokyoNight.json);
      };

      settings = {
        bar.default = {
          center = ["workspaces"];
          end = [
            "media"
            "tray"
            "notifications"
            "clipboard"
            "network"
            "bluetooth"
            "volume"
            "control-center"
            "session"
          ];
          margin_edge = 0;
          margin_ends = 0;
          position = "left";
          radius = 0;
          start = [
            "launcher"
            "clock"
            "group:g1"
          ];
          thickness = 28;
          capsule_group = [
            {
              fill = "surface_container";
              id = "g1";
              members = [
                "cpu"
                "temp"
                "ram"
              ];
              opacity = 1.0;
              padding = 6.0;
            }
          ];
        };

        calendar = {
          enabled = true;
          account.personal_google = {
            name = "Google";
            type = "google";
          };
        };

        control_center.shortcuts =
          [
            {type = "wifi";}
            {type = "caffeine";}
            {type = "nightlight";}
            {type = "notification";}
            {type = "bata/eyecandy:toggle";}
          ]
          ++ optional config.features.home.wm.hyprland.touch.autoRotate {
            type = "nikolaj-zwergius/iio_lock:toggle";
          };

        desktop_widgets = {
          schema_version = 2;
          widget_order = ["desktop-widget-0000000000000001"];
          grid = {
            cell_size = 16;
            major_interval = 4;
            visible = true;
          };
          widget."desktop-widget-0000000000000001" = {
            box_height = 176.0;
            box_width = 272.0;
            cx = 182.0;
            cy = 107.0;
            output = "DP-1";
            placement_height = 1440.0;
            placement_width = 3440.0;
            rotation = 0.0;
            type = "noctalia/timer:timer";
            settings.duration = 420;
          };
        };

        location.address = "Mülheim an der Ruhr, Deutschland";

        notification = {
          position = "bottom_right";
        };

        plugins = {
          auto_update = "none";
          enabled =
            [
              "davemhammer/tailscale"
              "bata/eyecandy"
            ]
            ++ optional config.features.home.wm.hyprland.touch.autoRotate "nikolaj-zwergius/iio_lock";
          source = [
            {
              name = "local";
              kind = "path";
              location = "${./plugins}";
              enabled = true;
            }
            {
              name = "nix-community";
              kind = "path";
              location = "${inputs.noctalia-plugins-community}";
              enabled = true;
            }
          ];
        };

        plugin_settings."davemhammer/tailscale" = {
          refresh_interval = 5;
          ssh_user = "bata";
        };

        theme = {
          mode = "dark";
          source = "builtin";
          builtin = "Rosé Pine";
        };

        wallpaper = {
          enabled = true;
          directory = "${config.xdg.configHome}/hypr/wallpapers";
        };

        widget.cpu.show_label = false;
        widget.ram.show_label = false;
        widget.sysmon = {
          show_value = false;
          stat = "gpu_usage";
        };
        widget.temp.show_label = false;
      };
    };
  };
}
