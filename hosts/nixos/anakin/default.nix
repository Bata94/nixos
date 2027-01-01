{pkgs, ...}: {
  imports = [
    ./hardware-configuration.nix
  ];

  home-manager.users.bata = import ../../../users/bata/anakin.nix;

  features = {
    hardware = {
      bluetooth.enable = true;
      intel-gpu.enable = true;
      kernel.enable = true;
      nvidia-gpu.enable = true;
      opengl.enable = true;
      power.enable = true;
      printing.enable = true;
      systemd.enable = true;
      time.enable = true;
    };
    system = {
      desktop = {
        wm.hyprland = {
          enable = true;
          autoLogin.enable = true;
        };
        gaming.enable = true;
      };
      services = {
        docker.enable = true;
        ollama.enable = true;
        sshd.enable = true;
        tailscale.enable = true;
        virtualization = {
          enable = true;
          guiApps = true;
        };
      };
    };
  };

  # Keep recent build outputs longer so the remote builds from grievous,
  # including the patched Surface kernel, stay cached between updates.
  nix.gc.options = "--delete-older-than 30d";

  services.fwupd.enable = true;

  environment.systemPackages = with pkgs; [
    libsmbios
    ffmpeg
    v4l-utils
  ];

  # Keychron F-Key setup
  boot.extraModprobeConfig = ''
    options hid_apple fnmode=0
  '';

  zramSwap.memoryPercent = 25;

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = [];

  services.sunshine = {
    enable = true;
    autoStart = true;
    capSysAdmin = true;
    openFirewall = true;
  };

  networking = {
    hostName = "anakin";
    networkmanager.enable = true;
    firewall = {
      enable = true;
      allowedTCPPorts = [22 4747];
      allowedUDPPorts = [4747];
    };
  };

  system.stateVersion = "27.05";
}
