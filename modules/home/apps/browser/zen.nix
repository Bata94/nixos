{
  inputs,
  pkgs,
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.home.apps.browser.zen;
in {
  imports = [inputs.zen-browser.homeModules.twilight];

  options.features.home.apps.browser.zen.enable = mkEnableOption "Enable Zen Browser";

  config = mkIf cfg.enable {
    programs.zen-browser = {
      enable = true;
      nativeMessagingHosts = [pkgs.firefoxpwa];
      policies = {
        AutofillAddressEnabled = false;
        AutofillCreditCardEnabled = false;
        DisableAppUpdate = true;
        DisableFeedbackCommands = true;
        DisableFirefoxStudies = true;
        DisablePocket = true;
        DisableTelemetry = true;
        DontCheckDefaultBrowser = true;
        NoDefaultBookmarks = true;
        OfferToSaveLogins = false;
      };
    };
  };
}
