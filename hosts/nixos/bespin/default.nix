{inputs, ...}: {
  imports = [
    ./disko-configuration.nix
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
  ];

  home-manager.users.bata = import ../../../users/bata/bespin.nix;

  features = {
    hardware = {
      time.enable = true;
      systemd.enable = true;
    };
    system = {
      services = {
        docker.enable = true;
        sshd.enable = true;
        tailscale = {
          enable = true;
          useRoutingFeatures = "server";
          advertiseExitNode = true;
          ssh = true;
          loginServer = "https://hs.sievers.ruhr";
        };
      };
    };
  };

  boot.loader.grub.enable = true;

  networking = {
    hostName = "bespin";
    firewall = {
      enable = true;
      allowedTCPPorts = [22 80 443];
      allowedUDPPorts = [80 443 3478];
    };
  };

  system.stateVersion = "27.05";
}
