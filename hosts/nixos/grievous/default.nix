{
  config,
  inputs,
  pkgs,
  ...
}: {
  imports = [
    ./disko-configuration.nix
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
    inputs.nixos-hardware.nixosModules.microsoft-surface-pro-intel
  ];

  home-manager.users.bata = import ../../../users/bata/grievous.nix;

  # Let the Nix daemon authenticate to the remote builder as bata.
  sops.secrets.bata_ssh_key = {
    owner = "root";
    group = "root";
    mode = "0400";
  };

  nix = {
    distributedBuilds = true;
    buildMachines = [
      {
        hostName = "anakin.headscale.sievers.ruhr";
        protocol = "ssh-ng";
        sshUser = "bata";
        sshKey = config.sops.secrets.bata_ssh_key.path;
        system = "x86_64-linux";
        maxJobs = 4;
        speedFactor = 4;
        supportedFeatures = [
          "nixos-test"
          "benchmark"
          "big-parallel"
          "kvm"
        ];
        publicHostKey = "c3NoLWVkMjU1MTkgQUFBQUMzTnphQzFsWkRJMU5URTVBQUFBSUE5a05YMlVJeVBhcnBoWnB5Rmo3OWpQV1o3bk93UjNsTVVkTmRjMkJqV0Ugcm9vdEBuaXhvcwo=";
      }
    ];
    settings.builders-use-substitutes = true;
  };

  features = {
    hardware = {
      bluetooth.enable = true;
      intel-gpu.enable = true;
      iptsd.enable = true;
      opengl.enable = true;
      printing.enable = true;
      power.enable = true;
      surface.enable = true;
      systemd.enable = true;
      time.enable = true;
    };
    system = {
      desktop.wm.hyprland = {
        enable = true;
        autoLogin.enable = true;
      };
      services = {
        docker.enable = true;
        sshd.enable = true;
        tailscale.enable = true;
      };
    };
  };

  # The Hyprland module handles short power presses; long presses still power off.
  services.logind.settings.Login = {
    HandlePowerKey = "ignore";
    HandlePowerKeyLongPress = "poweroff";
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  environment.systemPackages = [pkgs.sbctl];

  networking = {
    hostName = "grievous";
    networkmanager.enable = true;
    firewall = {
      enable = true;
      allowedTCPPorts = [22];
      allowedUDPPorts = [];
    };
  };

  system.stateVersion = "27.05";
}
