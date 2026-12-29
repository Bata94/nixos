{inputs, ...}: {
  imports = [
    ./base.nix
    ./sops.nix
    ./users/bata.nix
    ./hardware
    ./system

    inputs.home-manager.nixosModules.home-manager
    inputs.sops-nix.nixosModules.sops
  ];
}
