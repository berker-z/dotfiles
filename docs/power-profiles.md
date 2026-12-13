# Laptop power profiles + fan curves (ASUS ROG, NixOS)

## Who owns what

- **power-profiles-daemon** owns the profile: `/sys/firmware/acpi/platform_profile`
  and the amd-pstate EPP. Cornice's bar item (click to cycle) uses Quickshell's
  `PowerProfiles` service, which talks to ppd over D-Bus. `powerprofilesctl`
  works too.
- **asusd** keeps the hardware: per-profile fan curves, LEDs, charge limit.
  It applies the matching fan curve whenever platform_profile changes.
- **Fn+F5** arrives as `KEY_PROG4` (`XF86Launch4`) from the N-KEY keyboard; the
  kernel does not act on it. `hosts/laptop/hyp2.lua` binds it to
  `cornice profile`, which runs the exact same cycle as clicking the bar item.

This is upstream asusctl's documented "external daemon manages profiles" setup.
For it to work, asusd must not switch profiles or EPP itself. The `asusd` unit
has an `ExecStartPost` in `hosts/laptop/default.nix` that turns these off over
D-Bus on every start: `ChangePlatformProfileOnAc`, `ChangePlatformProfileOnBattery`
and `PlatformProfileLinkedEpp`. Don't hand-edit `asusd.ron`, because asusd
rewrites it. TLP stays disabled because it conflicts with ppd.

ppd remembers the last profile across reboots.

| Bar label | ppd profile   | platform_profile |
|-----------|---------------|------------------|
| Quiet     | power-saver   | quiet            |
| Balanced  | balanced      | balanced         |
| Turbo     | performance   | performance      |

## Fan curves (one-time, stored by asusd)

asusd stores a curve for each profile in `/etc/asusd/fan_curves.ron` and writes
it to the EC whenever the profile changes. Set the curves once; nothing needs
to re-apply them. Quiet keeps the BIOS curve (custom curves disabled).

Balanced (quiet until 66c):

```sh
asusctl fan-curve --mod-profile Balanced --fan cpu --data 45c:0,50c:15,53c:18,57c:28,61c:40,70c:70,82c:100,98c:142
asusctl fan-curve --mod-profile Balanced --fan gpu --data 45c:0,50c:20,53c:24,57c:34,61c:48,66c:80,70c:110,98c:147
asusctl fan-curve --mod-profile Balanced --enable-fan-curves true
```

Performance (quiet until 45c):

```sh
asusctl fan-curve --mod-profile Performance --fan cpu --data 45c:0,48c:18,52c:22,56c:32,60c:45,64c:80,68c:120,98c:163
asusctl fan-curve --mod-profile Performance --fan gpu --data 45c:0,48c:20,52c:26,56c:36,60c:52,64c:90,68c:130,98c:175
asusctl fan-curve --mod-profile Performance --enable-fan-curves true
```

To go back to BIOS curves for a profile:
`asusctl fan-curve --mod-profile <Profile> --enable-fan-curves false`.

## CPU boost

The old 3.2 GHz `scaling_max_freq` cap is gone. 3.2 GHz is the 5800HS base
clock, so the cap only switched boost off. Power-saver sets EPP to `power`,
which already holds boost back. If Quiet is still too loud, the clean fix is a
Nix-store service that watches ppd's `ActiveProfile` and writes
`/sys/devices/system/cpu/cpufreq/boost`. Don't bring back a script that runs
from the home directory with a sudo rule.
