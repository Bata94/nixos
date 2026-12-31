{
  config,
  lib,
  pkgs,
  ...
}:
with lib;
let
  cfg = config.features.hardware.surface;
in {
  options.features.hardware.surface.enable = mkEnableOption "Enable Microsoft Surface tablet support";

  config = mkIf cfg.enable {
    # Provides iio-sensor-proxy + iio-hyprland for automatic rotation.
    programs.iio-hyprland.enable = true;
    programs.iio-hyprland.package = pkgs.iio-hyprland.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          # The upstream default branch omits the separator between the two
          # hl.* calls, so rotating back to "normal" orientation fails to parse.
          substituteInPlace main.c \
            --replace-fail 'transform = %d }) "' 'transform = %d }); "'
        '';
    });

    # iio-hyprland shells out to jq to find the Hyprland monitor id.
    environment.systemPackages = [pkgs.jq];

    # Keep the patched Surface kernel (image and modules) as GC roots.
    # NixOS garbage collection should never be able to remove the kernel that
    # is currently in use and force a long local rebuild on the tablet.
    system.activationScripts.surfaceKernelGcRoot = ''
      mkdir -p /nix/var/nix/gcroots
      ln -sfn ${config.boot.kernelPackages.kernel} /nix/var/nix/gcroots/surface-kernel
      ln -sfn ${config.boot.kernelPackages.kernel.modules} /nix/var/nix/gcroots/surface-kernel-modules
    '';
  };
}
