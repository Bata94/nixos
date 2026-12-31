{
  pkgs,
  config,
  lib,
  ...
}:
with lib;
let
  cfg = config.features.hardware.power;
in {
  options.features.hardware.power.enable = mkEnableOption "Enable power settings";

  config = mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      acpi
      powertop

      dmidecode

      lm_sensors
      brightnessctl
    ];

    services = {
      thermald.enable = true;
      upower.enable = true;

      tlp = {
        enable = true;
        # Expose the PowerProfiles D-Bus interface used by Noctalia through TLP
        # instead of power-profiles-daemon, so the TLP settings below stay active.
        pd.enable = true;
        settings = {
          # TLP selects settings by active profile: performance uses _ON_AC,
          # balanced uses _ON_BAT, and power-saver uses _ON_SAV (falling back
          # to _ON_BAT when no _ON_SAV value is set).
          TLP_PROFILE_AC = "BAL";
          TLP_PROFILE_BAT = "SAV";

          # Enable PCIE ASPM (power-saver)
          PCIE_ASPM_ON_AC = "default";
          PCIE_ASPM_ON_BAT = "default";
          PCIE_ASPM_ON_SAV = "powersave";

          # Integrated Audio Power Saving
          SOUND_CARD_RUNTIME_PM_ON_BAT = "on";
          SOUND_CARD_RUNTIME_PM_ON_AC = "on";

          # Crucial for Intel systems: Runtime Power Management for PCI devices
          RUNTIME_PM_ON_BAT = "auto";
          RUNTIME_PM_ON_AC = "on";

          # USB Autosuspend
          USB_AUTOSUSPEND = 1;

          # Cap the GPU only in power-saver mode
          INTEL_GPU_MIN_FREQ_ON_SAV = 350;
          INTEL_GPU_MAX_FREQ_ON_SAV = 800;
          INTEL_GPU_BOOST_FREQ_ON_SAV = 800;

          CPU_SCALING_GOVERNOR_ON_AC = "performance";
          CPU_SCALING_GOVERNOR_ON_BAT = "performance";
          CPU_SCALING_GOVERNOR_ON_SAV = "powersave";

          CPU_ENERGY_PERF_POLICY_ON_AC = "performance";
          CPU_ENERGY_PERF_POLICY_ON_BAT = "performance";
          CPU_ENERGY_PERF_POLICY_ON_SAV = "power";

          PLATFORM_PROFILE_ON_AC = "balanced"; # "performance"
          PLATFORM_PROFILE_ON_BAT = "balanced";
          PLATFORM_PROFILE_ON_SAV = "quiet";

          CPU_BOOST_ON_AC = 1;
          CPU_BOOST_ON_BAT = 1;
          CPU_BOOST_ON_SAV = 0;
          CPU_HWP_DYN_BOOST_ON_AC = 1;
          CPU_HWP_DYN_BOOST_ON_BAT = 1;
          CPU_HWP_DYN_BOOST_ON_SAV = 0;

          CPU_MIN_PERF_ON_AC = 0;
          CPU_MAX_PERF_ON_AC = 100;
          CPU_MIN_PERF_ON_BAT = 0;
          CPU_MAX_PERF_ON_BAT = 100;
          CPU_MIN_PERF_ON_SAV = 0;
          CPU_MAX_PERF_ON_SAV = 35;

          NMI_WATCHDOG = 0;

          DEVICES_TO_DISABLE_ON_BAT_NOT_IN_USE = "bluetooth";
          DEVICES_TO_ENABLE_ON_AC = "bluetooth";

          WIFI_PWR_ON_BAT = "on";

          #Optional helps save long term battery health
          # START_CHARGE_THRESH_BAT0 = 40; # 40 and below it starts to charge
          # STOP_CHARGE_THRESH_BAT0 = 80; # 80 and above it stops charging
        };
      };
    };

    # powerManagement = {
    #   enable = true;
    #   powertop.enable = true;
    #   cpuFreqGovernor = "schedutil";
    # };

    boot = {
      kernelModules = ["acpi_call" "ec_sys"];
      extraModulePackages = with config.boot.kernelPackages; [
        acpi_call
      ];
    };
  };
}
