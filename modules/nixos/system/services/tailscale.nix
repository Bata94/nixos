{
  pkgs,
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.system.services.tailscale;
in {
  options.features.system.services.tailscale = {
    enable = mkEnableOption "Enable tailscale";
    useRoutingFeatures = mkOption {
      type = types.str;
      default = "client";
    };
    authKeyFile = mkOption {
      type = types.str;
      default = config.sops.secrets.tailscale_auth_key.path;
    };
    loginServer = mkOption {
      type = types.nullOr types.str;
      default = null;
    };
    advertiseExitNode = mkOption {
      type = types.bool;
      default = false;
    };
    ssh = mkOption {
      type = types.bool;
      default = false;
    };
  };

  config = mkIf cfg.enable {
    sops.secrets.tailscale_auth_key = {};

    environment.systemPackages = [pkgs.tailscale];

    services.tailscale = {
      enable = true;
      inherit (cfg) useRoutingFeatures;
    };

    systemd.services.tailscale-autoconnect = {
      description = "Automatic connection to Tailscale";
      after = ["network-pre.target" "tailscale.service"];
      wants = ["network-pre.target" "tailscale.service"];
      wantedBy = ["multi-user.target"];
      serviceConfig.Type = "oneshot";
      script = ''
        set -e
        # wait for tailscaled to settle
        sleep 2

        status="$(${pkgs.tailscale}/bin/tailscale status -json | ${pkgs.jq}/bin/jq -r .BackendState)"
        if [ "$status" = "Running" ]; then
          exit 0
        fi

        ${pkgs.tailscale}/bin/tailscale up \
          --auth-key "$(cat ${escapeShellArg cfg.authKeyFile})" \
          --accept-dns \
          --accept-routes \
          ${optionalString (cfg.loginServer != null) "--login-server=${escapeShellArg cfg.loginServer}"} \
          ${optionalString cfg.advertiseExitNode "--advertise-exit-node"} \
          ${optionalString cfg.ssh "--ssh"}
      '';
    };
  };
}
