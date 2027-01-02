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
  wvkbd = pkgs.callPackage ./wvkbd.nix {};

  wvkbdCtl = pkgs.writers.writePython3Bin "wvkbdctl" {
    doCheck = false;
  } (builtins.readFile ./wvkbdctl.py);

  oskToggle = pkgs.writeShellApplication {
    name = "osk-toggle";
    runtimeInputs = [wvkbdCtl];
    text = ''
      exec wvkbdctl toggle
    '';
  };

  powerKey = pkgs.writeShellApplication {
    name = "hypr-power-key";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.jq
    ];
    text = ''
      monitors="$(hyprctl -j monitors)"
      if jq -e 'length > 0 and all(.dpmsStatus == false)' <<<"$monitors" >/dev/null; then
        noctalia msg dpms-on >/dev/null
      else
        noctalia msg session lock >/dev/null
        noctalia msg dpms-off >/dev/null
      fi
    '';
  };

  tabletModeDaemon = pkgs.writers.writePython3Bin "hyprland-tablet-mode" {
    libraries = [pkgs.python3Packages.evdev];
    doCheck = false;
  } (builtins.readFile ./tablet-mode.py);

  eyecandy = pkgs.writeShellApplication {
    name = "hypr-eyecandy";
    runtimeInputs = [
      pkgs.hyprland
      pkgs.systemd
    ];
    text = ''
      runtime_dir="''${XDG_RUNTIME_DIR:-}"
      if [ -z "$runtime_dir" ]; then
        echo "hypr-eyecandy: XDG_RUNTIME_DIR is not set" >&2
        exit 1
      fi

      mode_file="$runtime_dir/hypr-eyecandy-mode"
      enabled_file="$runtime_dir/hypr-eyecandy-enabled"
      profile_file="$runtime_dir/hypr-power-profile"

      read_mode() {
        local mode=auto
        if [ -r "$mode_file" ]; then
          IFS= read -r mode < "$mode_file" || true
        fi
        case "$mode" in
          auto|on|off) printf '%s\n' "$mode" ;;
          *) printf 'auto\n' ;;
        esac
      }

      update_profile() {
        local profile="''${NOCTALIA_POWER_PROFILE:-}"
        local raw
        if [ -z "$profile" ]; then
          if raw="$(busctl --system get-property \
            org.freedesktop.UPower.PowerProfiles \
            /org/freedesktop/UPower/PowerProfiles \
            org.freedesktop.UPower.PowerProfiles \
            ActiveProfile 2>/dev/null)"; then
            profile="''${raw#s \"}"
            profile="''${profile%\"}"
          fi
        fi
        if [ -z "$profile" ] && [ -r "$profile_file" ]; then
          IFS= read -r profile < "$profile_file" || true
        fi
        if [ -n "$profile" ]; then
          printf '%s\n' "$profile" > "$profile_file"
        fi
      }

      read_profile() {
        if [ -n "''${NOCTALIA_POWER_PROFILE:-}" ]; then
          printf '%s\n' "$NOCTALIA_POWER_PROFILE"
        elif [ -r "$profile_file" ]; then
          local profile=""
          IFS= read -r profile < "$profile_file" || true
          printf '%s\n' "$profile"
        fi
      }

      apply_state() {
        local mode profile effects=false inactive_opacity=1.0
        mode="$(read_mode)"
        profile="$(read_profile)"
        case "$mode" in
          on)
            effects=true
            ;;
          off)
            effects=false
            ;;
          auto)
            if [ "$profile" != "power-saver" ]; then
              effects=true
            fi
            ;;
        esac
        if [ "$effects" = true ]; then
          inactive_opacity=0.97
        fi
        printf '%s\n' "$effects" > "$enabled_file"
        hyprctl eval "hl.config({
          decoration = {
            shadow = { enabled = $effects },
            blur = { enabled = $effects },
            inactive_opacity = $inactive_opacity,
          },
          animations = { enabled = $effects },
        })" >/dev/null
        printf '%s\n' "$effects"
      }

      case "''${1:-apply}" in
        apply)
          update_profile
          apply_state >/dev/null
          ;;
        toggle)
          current="true"
          if [ -r "$enabled_file" ]; then
            IFS= read -r current < "$enabled_file" || true
          fi
          if [ "$current" = "true" ]; then
            printf 'off\n' > "$mode_file"
          else
            printf 'on\n' > "$mode_file"
          fi
          update_profile
          apply_state >/dev/null
          ;;
        auto)
          printf 'auto\n' > "$mode_file"
          update_profile
          apply_state >/dev/null
          ;;
        *)
          echo "usage: hypr-eyecandy [apply|toggle|auto]" >&2
          exit 2
          ;;
      esac
    '';
  };

  startCommands =
    [
      "systemctl --user start hyprpolkitagent"
      "wl-paste --watch cliphist store"
      "sudo xremap ~/.config/xremap/config.yml"
      "easyeffects --gapplication-service"
      "hypr-eyecandy apply"
      "noctalia"
    ]
    ++ optional (cfg.virtKeyboard && !cfg.touch.enable) "${wvkbd}/bin/wvkbd-de --hidden"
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
      ++ optional cfg.touch.enable oskToggle
      ++ optionals cfg.virtKeyboard [wvkbdCtl]
      ++ optionals cfg.powerKey [powerKey]
      ++ [eyecandy];

    programs.noctalia.settings.hooks = mkIf config.features.home.wm.noctalia.enable (
      {
        started = "${eyecandy}/bin/hypr-eyecandy apply";
        power_profile_changed = "${eyecandy}/bin/hypr-eyecandy apply";
      }
      // optionalAttrs (cfg.touch.enable && cfg.virtKeyboard) {
        session_locked = "${wvkbdCtl}/bin/wvkbdctl lock";
        session_unlocked = "${wvkbdCtl}/bin/wvkbdctl unlock";
      }
    );

    programs.noctalia.extraPackages = mkIf config.features.home.wm.noctalia.enable [eyecandy];

    systemd.user.services.hyprland-tablet-mode = mkIf (cfg.touch.enable && cfg.virtKeyboard) {
      Unit = {
        Description = "Surface tablet-mode detection and virtual keyboard manager";
        PartOf = ["hyprland-session.target"];
        After = ["hyprland-session.target"];
      };
      Service = {
        ExecStart = "${tabletModeDaemon}/bin/hyprland-tablet-mode";
        Environment = ["WVKBD=${wvkbd}/bin/wvkbd-de"];
        KillMode = "control-group";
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

      extraLuaFiles =
        optionalAttrs cfg.touch.enable {
          touch = ./config-touch.lua;
        }
        // optionalAttrs cfg.virtKeyboard {
          osk = ./config-osk.lua;
        }
        // optionalAttrs cfg.powerKey {
          power = ./config-power.lua;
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
