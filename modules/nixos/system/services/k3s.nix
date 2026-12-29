{
  pkgs,
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.system.services.k3s;
in {
  options.features.system.services.k3s = {
    enable = mkEnableOption "Enable k3s";
    role = mkOption {
      type = types.enum ["server" "agent"];
      default = "server";
    };
    clusterInit = mkOption {
      type = types.bool;
      default = false;
    };
    serverAddr = mkOption {
      type = types.nullOr types.str;
      default = null;
    };
    token = mkOption {
      type = types.nullOr types.str;
      default = null;
    };
  };

  config = mkIf cfg.enable {
    services.k3s =
      {
        enable = true;
        inherit (cfg) role clusterInit;
      }
      // optionalAttrs (cfg.serverAddr != null) {inherit (cfg) serverAddr;}
      // optionalAttrs (cfg.token != null) {inherit (cfg) token;};

    environment.systemPackages = with pkgs; [
      (wrapHelm kubernetes-helm {
        plugins = with pkgs.kubernetes-helmPlugins; [
          helm-secrets
          helm-diff
          helm-s3
          helm-git
        ];
      })
    ];
  };
}
