# Hosts that share their disk with Windows: GRUB lists it, and the hardware
# clock stays in local time, which is what Windows writes to it.
{...}: {
  boot.loader.grub.useOSProber = true;
  time.hardwareClockInLocalTime = true;
}
