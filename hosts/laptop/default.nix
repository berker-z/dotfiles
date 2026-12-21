{
  lib,
  config,
  pkgs,
  primaryUser,
  ...
}: {
  imports = [
    ./hardware-configuration.nix
    ../../profiles/system/base.nix
    ../../profiles/system/workstation.nix
    ../../profiles/system/dual-boot.nix
    ../../profiles/system/gaming.nix
    ../../profiles/system/agent-host.nix
  ];

  boot.loader.grub = {
    yorhaTheme = {
      enable = true;
      resolution = "1080p";
    };
  };

  networking.hostName = "laptop";

  # This machine is prone to PipeWire/WirePlumber getting wedged after
  # Bluetooth headset resume/reconnects. Keep Bluetooth headphones as normal
  # A2DP sinks unless a profile is chosen manually, and do not let Pulse's
  # hotplug helpers steal the default sink when HDMI/Bluetooth endpoints appear.
  services.pipewire = {
    extraConfig."pipewire-pulse"."pulse.modules" = lib.mkForce [];
    wireplumber.extraConfig."10-laptop-audio-policy" = {
      "wireplumber.settings" = {
        "bluetooth.autoswitch-to-headset-profile" = false;
      };
    };
  };

  # Hybrid graphics: make AMD the primary display GPU, keep NVIDIA for offload.
  services.xserver.videoDrivers = ["amdgpu" "nvidia"];

  hardware.graphics.enable = true;

  # Ensure amdgpu initializes early so boot isn't a coin flip.
  boot.initrd.kernelModules = ["amdgpu"];
  boot.kernelModules = ["amdgpu"];

  # Hyprland 0.54 uses Aquamarine's AQ_DRM_DEVICES for GPU selection. The
  # stable by-path names contain colons, so expose a colon-free symlink for
  # the AMD iGPU and make the compositor pin to that from hyp2.lua.
  #
  # Only the power button wakes the laptop from suspend: no wake from the USB
  # controllers (mouse receiver, keyboard, anything plugged in), the lid or the
  # charger. The RTC alarm stays enabled for timed wakeups.
  services.udev.extraRules = ''
    KERNEL=="card*", KERNELS=="0000:04:00.0", SUBSYSTEM=="drm", SUBSYSTEMS=="pci", SYMLINK+="dri/amd-igpu"
    ACTION=="add", SUBSYSTEM=="pci", DRIVER=="xhci_hcd", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="platform", DRIVER=="acpi-button", KERNEL=="PNP0C0D:*", ATTR{power/wakeup}="disabled"
    ACTION=="add", SUBSYSTEM=="power_supply", KERNEL=="AC*", ATTR{power/wakeup}="disabled"
  '';

  hardware.nvidia = {
    modesetting.enable = true;
    open = false;

    powerManagement.enable = true;
    # powerManagement.finegrained = true;

    nvidiaSettings = true;

    # Prefer stable on laptops unless you're chasing a specific beta fix.
    package = config.boot.kernelPackages.nvidiaPackages.stable;

    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;

      # From your lspci:
      # NVIDIA 01:00.0 -> PCI:1:0:0
      # AMD    04:00.0 -> PCI:4:0:0
      nvidiaBusId = "PCI:1:0:0";
      amdgpuBusId = "PCI:4:0:0";
    };
  };

  # power-profiles-daemon owns platform_profile and EPP (cornice talks to it
  # over D-Bus); asusd keeps the per-profile fan curves and the rest of the
  # hardware. This is upstream asusctl's "external daemon" setup: asusd must
  # stop switching profiles on AC/battery and stop rewriting EPP, or the two
  # race. Set over D-Bus because asusd owns and rewrites asusd.ron itself.
  # nixos-hardware's generic laptop module enables TLP; it conflicts with ppd.
  services.power-profiles-daemon.enable = true;
  services.tlp.enable = false;

  # ppd is only D-Bus activated otherwise; start it at boot so its saved
  # profile is restored before anyone logs in.
  systemd.services.power-profiles-daemon.wantedBy = ["multi-user.target"];

  systemd.services.asusd.serviceConfig.ExecStartPost = map (prop: "-${pkgs.systemd}/bin/busctl --system set-property xyz.ljones.Asusd /xyz/ljones xyz.ljones.Platform ${prop} b false") [
    "ChangePlatformProfileOnAc"
    "ChangePlatformProfileOnBattery"
    "PlatformProfileLinkedEpp"
  ];

  # Re-apply ASUS Aura keyboard power state after boot. Without this, asusd can
  # report a non-off brightness while the physical keyboard LEDs stay dark.
  systemd.services.asus-kbd-backlight-restore = {
    description = "Restore ASUS keyboard backlight at boot";
    wantedBy = ["multi-user.target"];
    wants = ["asusd.service"];
    after = ["multi-user.target" "asusd.service"];
    serviceConfig = {
      Type = "oneshot";
      ExecStartPre = "/run/current-system/sw/bin/sleep 10";
      ExecStart = "/run/current-system/sw/bin/bash /home/${primaryUser}/dotfiles/scripts/asus-kbd-backlight.sh restore";
    };
  };

  environment.sessionVariables = {
    GSK_RENDERER = "ngl";
  };
  systemd.services.nvidia-powerd.enable = false;
}
