{pkgs, ...}: {
  imports = [
    ./hardware-configuration.nix
    ../../profiles/system/base.nix
    ../../profiles/system/workstation.nix
    ../../profiles/system/dual-boot.nix
    ../../profiles/system/gaming.nix
    ../../profiles/system/agent-host.nix
    ../../modules/system/hermes-gateway.nix
    ../../modules/system/android.nix
  ];
  boot.loader.grub = {
    yorhaTheme = {
      enable = true;
      resolution = "1080p";
    };
  };

  # The RGB controllers OpenRGB drives sit on the SMBus (i2c).
  services.hardware.openrgb.enable = true;
  hardware.i2c.enable = true;
  boot.kernelModules = ["i2c-dev"];
  environment.systemPackages = [pkgs.openrgb-with-all-plugins];

  # The DeepCool cooler's display shows the CPU temperature.
  services.hardware.deepcool-digital-linux = {
    enable = true;
    extraArgs = [
      "--mode"
      "cpu_temp"
    ];
  };

  networking.hostName = "nixos";
}
