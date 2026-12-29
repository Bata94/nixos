{
  config,
  inputs,
  pkgs,
  ...
}: {
  users = {
    groups = {
      plugdev = {};
      libvirtd = {};
      kvm = {};
      libvirt-qemu = {};
      qemu-libvirtd = {};
      libvirt-guests = {};
      libvirt = {};
      adb = {};
      bata.gid = 1000;
    };

    users.bata = {
      hashedPasswordFile = config.sops.secrets.bata_pw.path;
      isNormalUser = true;
      description = "Bastian Sievers";
      uid = 1000;
      extraGroups = [
        "wheel"
        "video"
        "podman"
        "docker"
        "adb"
        "plugdev"
        "networkmanager"
        "flatpak"
        "audio"
        "input"
        "kvm"
        "libvirt"
        "libvirt-qemu"
        "qemu-libvirtd"
        "libvirt-guests"
        "libvirtd"
        "surface-control"
      ];
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN+WfV3PWmp9PHJKcFWlECuhZ1AScCk691D7Z6En6Fg0 bastian.sievers@gmail.com"
      ];
      packages = [inputs.home-manager.packages.${pkgs.stdenv.hostPlatform.system}.default];
    };
  };

  security.sudo.extraRules = [
    {
      users = ["bata"];
      commands = [
        {
          command = "ALL";
          options = ["NOPASSWD"];
        }
      ];
    }
  ];
}
