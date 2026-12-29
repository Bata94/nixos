{
  pkgs,
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.hardware.nvidia-gpu;
in {
  options.features.hardware.nvidia-gpu.enable = mkEnableOption "Enable nvidia-gpu";

  config = mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      nvtop
      autoAddDriverRunpath
      nvidia-vaapi-driver
      egl-wayland
      nvidia-container-toolkit
    ];

    services.xserver.videoDrivers = ["modesetting" "nvidia"];
    boot.kernelParams = [
      "nvidia-drm.fbdev=1"
      "nvidia.NVreg_PreserveVideoMemoryAllocations=1"
    ];
    boot.blacklistedKernelModules = ["nouveau"];
    boot.extraModprobeConfig = ''
      blacklist nouveau
      options nvidia-drm modeset=1
    '';

    hardware.nvidia = {
      modesetting.enable = true;
      nvidiaPersistenced = false;
      powerManagement.enable = true;
      dynamicBoost.enable = true;
      open = true;
      nvidiaSettings = true;
    };
  };
}
