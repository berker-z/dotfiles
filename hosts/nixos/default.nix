{...}: {
  imports = [
    ./hardware-configuration.nix
    ../../profiles/system/base.nix
    ../../profiles/system/workstation.nix
    ../../profiles/system/agent-host.nix
    ../../modules/system/hermes-gateway.nix
    ../../modules/system/wireguard.nix
    ../../modules/system/android.nix
  ];
  boot.loader.grub = {
    yorhaTheme = {
      enable = true;
      resolution = "1080p";
    };
  };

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
