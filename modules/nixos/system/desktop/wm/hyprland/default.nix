{
  inputs,
  pkgs,
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.system.desktop.wm.hyprland;
in {
  options.features.system.desktop.wm.hyprland.enable = mkEnableOption "Enable Hyprland";

  config = mkIf cfg.enable {
    features.system.desktop.wm = {
      defaultFonts.enable = true;
      dbus.enable = true;
      audio.enable = true;
      keyring.enable = false;
      thunar.enable = true;
    };

    console.keyMap = "de";
    services.xserver = {
      enable = true;
      xkb = {
        layout = "de";
        variant = "";
        options = "";
      };
      excludePackages = with pkgs; [
        lightdm
        xterm
      ];
    };

    programs.hyprland = {
      enable = true;
      package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
      portalPackage =
        inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.xdg-desktop-portal-hyprland;
    };

    environment.systemPackages = with pkgs; [
      killall
      hyprpolkitagent
      zenity
      libva-utils
      gsettings-desktop-schemas
      grim
      slurp
      hyprpicker
      grimblast
      qt5.qtwayland
      qt6.qtwayland
      pavucontrol
      pamixer
      waypipe
      wf-recorder
      wl-mirror
      wl-clipboard
      hyprland-protocols
      hyprpaper
      hypridle
    ];
  };
}
