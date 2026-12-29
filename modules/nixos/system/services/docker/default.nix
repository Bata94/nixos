{
  pkgs,
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.system.services.docker;
in {
  options.features.system.services.docker = {
    enable = mkEnableOption "Enable docker";
    autoStart = mkEnableOption "Enable AutoStart";
  };

  config = mkIf cfg.enable {
    virtualisation.docker = {
      enable = true;
      enableOnBoot = cfg.autoStart;
      storageDriver = "overlay2";
      autoPrune.enable = true;
      logDriver = "json-file";
      daemon.settings = {
        dns = ["192.168.1.1" "1.1.1.1"];
        features.cdi = true;
      };
    };

    systemd.services.docker = mkIf (!cfg.autoStart) {
      enable = true;
      wantedBy = mkForce [];
    };

    systemd.user.services.docker = mkIf (!cfg.autoStart) {
      enable = true;
      wantedBy = mkForce [];
    };

    users.users.bata.extraGroups = ["docker"];
    virtualisation.oci-containers.backend = "docker";

    environment.systemPackages = [pkgs.lazydocker];
  };
}
