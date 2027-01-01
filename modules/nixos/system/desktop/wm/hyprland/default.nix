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
  options.features.system.desktop.wm.hyprland = {
    enable = mkEnableOption "Enable Hyprland";
    autoLogin = {
      enable = mkEnableOption "Automatically log in on tty1 and start Hyprland";
      user = mkOption {
        type = types.str;
        default = "bata";
        description = "User to log in automatically.";
      };
    };
  };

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
      displayManager.lightdm.enable = false;
      excludePackages = with pkgs; [
        xterm
      ];
    };

    services.getty = mkIf cfg.autoLogin.enable {
      autologinUser = cfg.autoLogin.user;
      autologinOnce = true;
    };

    programs.zsh.loginShellInit = mkIf cfg.autoLogin.enable ''
      if [ -z "''${WAYLAND_DISPLAY:-}" ] && [ -z "''${DISPLAY:-}" ] \
        && [ "$(tty)" = "/dev/tty1" ]; then
        exec start-hyprland
      fi
    '';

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
