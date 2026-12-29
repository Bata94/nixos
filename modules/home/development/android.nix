{
  pkgs,
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.home.development.android;
in {
  options.features.home.development.android.enable = mkEnableOption "Enable Android";

  config = mkIf cfg.enable {
    home = {
      packages = with pkgs; [
        # Android
        android-tools
        # android-udev-rules
        android-studio
        google-chrome
      ];
      sessionVariables = {
        ANDROID_HOME = "${config.home.homeDirectory}/Android/Sdk";
        ANDROID_SDK_ROOT = "${config.home.homeDirectory}/Android/Sdk";
        CHROME_EXECUTABLE = lib.getExe' pkgs.google-chrome "google-chrome-stable";
      };
      sessionPath = [
        "${config.home.homeDirectory}/Android/Sdk/emulator"
        "${config.home.homeDirectory}/Android/Sdk/platform-tools"
      ];
    };
  };
}
