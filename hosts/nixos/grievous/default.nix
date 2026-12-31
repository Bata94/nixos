{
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
      desktop.wm.hyprland.enable = true;
      services = {
        docker.enable = true;
        sshd.enable = true;
        tailscale.enable = true;
      };
    };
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
