{
  pkgs,
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.system.services.virtualization;

  # libvirt seals its secrets-encryption-key with host+TPM2 by default,
  # which breaks whenever the TPM state changes. Use the host key only.
  virtSecretInitEncryption = pkgs.writeShellScript "virt-secret-init-encryption" ''
    export PATH=${lib.makeBinPath [pkgs.coreutils config.systemd.package]}
    dd if=/dev/random status=none bs=32 count=1 \
      | systemd-creds encrypt --with-key=host --name=secrets-encryption-key - \
          /var/lib/libvirt/secrets/secrets-encryption-key
  '';
in {
  options.features.system.services.virtualization = {
    enable = mkEnableOption "Enable virtualization";
    guiApps = mkOption {
      type = types.bool;
      default = true;
    };
  };

  config = mkIf cfg.enable {
    programs.dconf.enable = true;

    environment.systemPackages = optionals cfg.guiApps (with pkgs; [
      spice
      spice-gtk
      spice-protocol
      virtio-win
      win-spice
      virt-manager
      virt-viewer
      adwaita-icon-theme
    ]);

    virtualisation = {
      libvirtd = {
        enable = true;
        qemu.swtpm.enable = true;
      };
      spiceUSBRedirection.enable = true;
    };
    services.spice-vdagentd.enable = true;

    programs.virt-manager.enable = cfg.guiApps;
    users.groups.libvirtd.members = ["bata"];

    systemd.services.virt-secret-init-encryption.serviceConfig.ExecStart = [
      ""
      "${virtSecretInitEncryption}"
    ];
  };
}
