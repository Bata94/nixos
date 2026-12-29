{inputs, ...}: {
  imports = [
    ./disko-configuration.nix
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
    inputs.nixos-hardware.nixosModules.common-cpu-intel
    inputs.nixos-hardware.nixosModules.common-pc
  ];

  home-manager.users.bata = import ../../../users/bata/naboo.nix;

  features = {
    hardware = {
      time.enable = true;
      systemd.enable = true;
    };
    system = {
      services = {
        docker.enable = true;
        sshd.enable = true;
        tailscale.enable = true;
      };
    };
  };

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  networking = {
    hostName = "naboo";
    firewall = {
      enable = true;
      allowedTCPPorts = [22 11000];
      allowedUDPPorts = [11000];
    };
  };

  system.stateVersion = "27.05";
}
