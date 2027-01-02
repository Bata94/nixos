{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.features.home.wm.hyprland;
  wvkbd = pkgs.callPackage ./wvkbd.nix {};
in {
  options.features.home.wm.hyprland = {
    enable = mkEnableOption "Enable Hyprland";
    virtKeyboard = mkOption {
      type = types.bool;
      default = false;
    };
    touch = {
      enable = mkEnableOption "Enable touchscreen gestures and tablet-mode handling";
      autoRotate = mkEnableOption "Automatically rotate the display with iio-hyprland";
    };
    nvidia_envs = mkOption {
      type = types.bool;
      default = false;
    };
    powerKey = mkEnableOption "Handle the hardware power key through Hyprland and Noctalia";
    exec-once-services = mkOption {
      type = types.listOf types.str;
      default = [];
    };
    exec-once-apps = mkOption {
      type = types.listOf types.str;
      default = [];
    };
    monitors = mkOption {
      type = types.listOf (types.attrsOf types.anything);
      default = [];
      description = "Hyprland monitor specifications passed to hl.monitor().";
      example = literalExpression ''
        [
          {
            output = "DP-1";
            mode = "3440x1440@74.98Hz";
            position = "0x0";
            vrr = true;
            scale = "1";
          }
        ]
      '';
    };
  };

  imports = [
    ./hyprland.nix
    ./hyprpaper.nix
  ];

  config = mkIf cfg.enable {
    home.file.".config/xremap/config.yml".text = ''
      modmap:
        - name: global
          remap:
            CapsLock: Esc
            # CTRL-L: CapsLock
    '';
    home.packages = with pkgs;
      [
        killall

        wireplumber

        hyprpolkitagent
        hyprpwcenter

        xremap
        zenity
        libva-utils
        gsettings-desktop-schemas
        grim
        slurp
        qt5.qtwayland
        qt6.qtwayland
        pavucontrol
        pamixer
        waypipe
        wf-recorder
        wl-mirror
        wl-clipboard
        cliphist
        hyprland-protocols
        hyprland-guiutils
        hyprpicker
        hyprpaper
        hypridle
        easyeffects
        xdg-utils
        xdg-desktop-portal-hyprland
      ]
      ++ optionals cfg.virtKeyboard [wvkbd];
  };
}
