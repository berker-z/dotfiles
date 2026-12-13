---
name: app-teardown
description: Hands-on teardown of third-party Android apps on this NixOS machine — boot the headless emulator, sideload APKs from mirrors, drive the UI via adb (screenshots + input), and triage the failure modes (ANR under arm64 translation, Play Integrity hangs). Use when asked to analyze, try out, or capture screenshots of a mobile app.
---

# Android app teardown on this machine

Everything runs headless — no desktop window, no Hyprland involvement. You SEE via
`adb exec-out screencap -p > file.png` (then Read the PNG) and ACT via
`adb shell input tap/swipe/text/keyevent`.

## 0. Environment facts (verified 2026-08-19)

- SDK: `~/Android/Sdk` (emulator 36.x, platform-tools, cmdline-tools). Declaratively
  wired in dotfiles `modules/system/android.nix` (nixos host only): kvm group,
  ANDROID_HOME, fish PATH, nix-ld libs.
- AVD: `pixel6` — Android 14 (API 34), google_apis_playstore, **x86_64**,
  1080x2400 @ 420dpi. No Google account is signed in.
- KVM works, BUT `/dev/kvm` is hidden inside the Claude Code bash sandbox →
  **every emulator/adb command needs `dangerouslyDisableSandbox: true`** (or an
  allow rule; see `.claude/settings.local.json` permissions).
- The Bash tool's TMPDIR tricks don't apply to adb; write screenshots to a project
  folder (e.g. `app-teardown/shots/`) so the user keeps them.
- **The emulator exists on the desktop (`nixos`) only.** Not on the laptop or wired.
- **The Android user dir moved (2026-10-19)**: the AVD and adb keys live in
  `~/.android_rw/.android`; `~/.android` doesn't exist. Every emulator and adb
  command needs:
  ```bash
  export ANDROID_USER_HOME=$HOME/.android_rw/.android \
         ANDROID_AVD_HOME=$HOME/.android_rw/.android/avd \
         ADB_VENDOR_KEYS=$HOME/.android_rw/.android/adbkey
  ```
  If the emulator shows "unauthorized", regenerate the public key there:
  `adb pubkey adbkey > adbkey.pub`.
- The pixel6 AVD has a screen-lock PIN. Ask Berker for it, don't guess. While
  locked, user storage stays locked (`RUNNING_LOCKED`) and no app activity resolves.
- The emulator's /data is nearly full (~5.8G, 90%+); installs can fail with
  `INSUFFICIENT_STORAGE`. Uninstall old test apps first.
- The image is x86_64 + arm64 only. APKPure sometimes serves armeabi-v7a-only
  splits, which fail with `NO_MATCHING_ABIS`.

## 1. Boot

Two modes. **Headless** for agent-only driving (default, rock-solid). **Headed**
(visible window) for the two-man flow — when a human must do a step you can't
(Google/passkey/2FA login, reading an on-device secret).

### Headless (agent drives everything via adb)
```bash
export ANDROID_SDK_ROOT=$HOME/Android/Sdk ANDROID_HOME=$HOME/Android/Sdk
$HOME/Android/Sdk/emulator/emulator -avd pixel6 -no-window -gpu swiftshader_indirect \
  -no-audio -no-boot-anim -no-snapshot > $ANDROID_USER_HOME/emu-headless.log 2>&1 &
# run via Bash tool with run_in_background: true; the launcher shell exits, emulator survives
adb wait-for-device
# poll: adb shell getprop sys.boot_completed  → "1" (boots in ~3 min cold)
```

### Headed (window on the Hyprland desktop, for the two-man flow)
```bash
$HOME/Android/Sdk/emulator/emulator -avd pixel6 -gpu host \
  -no-audio -no-boot-anim > $ANDROID_USER_HOME/emu-headed.log 2>&1 &
```
- **`-gpu host` (hardware accel), NOT swiftshader** — software rendering makes the
  headed UI crawl. `-gpu host` needs `hw.gpu.enabled=yes` in config.ini (see §7).
- The **windowed `qemu-system-x86_64` binary needs more host libs than the headless
  renderer** — it's declared in dotfiles `modules/system/android.nix`
  (`programs.nix-ld.libraries`): dbus, libdrm, libbsd, libpng, nspr, nss, libx11,
  libxcb, libxext, libxi, libxrandr, libxcursor, libxkbfile, + the base set. If a
  new headed launch dies with `libXXX.so: cannot open shared object`, find the
  COMPLETE remaining set authoritatively (not by store-globbing, which false-misses):
  ```bash
  export LD_LIBRARY_PATH="$HOME/Android/Sdk/emulator/lib64:$HOME/Android/Sdk/emulator/lib64/qt/lib:$NIX_LD_LIBRARY_PATH"
  ldd $HOME/Android/Sdk/emulator/qemu/linux-x86_64/qemu-system-x86_64 | awk '/not found/{print $1}' | sort -u
  ```
  Map each `.so` → nixpkgs attr, add to android.nix, `nix build .#nixosConfigurations.nixos...toplevel` to validate, then rebuild (see the elevation skill). NO runtime LD_LIBRARY_PATH hacks — fix it in the dotfiles.
- **`hw.keyboard = no`** in the stock AVD → the host's physical keyboard does NOT
  type into the window (only mouse taps on the soft keyboard). Either set
  `hw.keyboard = yes` in config.ini + restart, or just `adb shell input text` —
  adb input bypasses window focus entirely and is usually the answer.

Set location before opening geo-aware apps: `adb emu geo fix <lng> <lat>`
(Istanbul: `28.9784 41.0082`). Note: longitude first.

Switching `-gpu` mode or the AVD hardware config invalidates the saved snapshot →
next boot is cold (~2-3 min) but userdata (installed apps, Google login) persists.

## 2. Get APKs (no Play login needed)

1. Find package ids via Play web search (no auth):
   `curl -s -A "$UA" "https://play.google.com/store/search?q=<name>&c=apps&hl=tr&gl=TR" | grep -oE '/store/apps/details\?id=[a-zA-Z0-9._]+' | sort -u`
   Verify each id's `<title>` on its details page before trusting it.
2. Download from APKPure's direct endpoint (works with a plain browser UA, no cookies):
   `https://d.apkpure.com/b/XAPK/<pkg>?version=latest` (fall back to `b/APK/`).
   ~40–135MB each. Some apps 404 there (e.g. com.mobilion.total.v2) — try apkcombo
   or skip.
3. XAPK = zip of base.apk + config splits. Extract and install:
   `adb install-multiple -r <base>.apk config.arm64_v8a.apk config.<density>.apk`
   - **Omit language splits** to get the app's default language (TR apps: base=TR,
     `config.en.apk` is the English overlay).
   - Turkish fuel apps ship **arm64-only** native libs; the x86_64 API-34 image
     runs them through Google's arm64→x86 binary translation. Works, with caveats
     (see §5).

## 3. Drive the UI

- Screenshot: `adb exec-out screencap -p > shot.png`, then Read the file.
  Screens are 1080x2400. When the Read display shows 900x2000, multiply displayed
  coords by 1.2.
- Tap/swipe/text: `adb shell input tap X Y`, `input swipe x1 y1 x2 y2 ms`,
  `input text 'str'`, `input keyevent KEYCODE_BACK`.
- Launch: `adb shell monkey -p <pkg> -c android.intent.category.LAUNCHER 1`
  (survives when `am start` needs the activity name). Force-stop:
  `adb shell am force-stop <pkg>`.
- Grant runtime perms without dialogs: `adb shell pm grant <pkg> android.permission.ACCESS_FINE_LOCATION`
  (repeat for COARSE). Note: "background location" (all-the-time) can only be
  granted in OS settings; apps that demand it deep-link there.
- Sleep 2–5s after taps, 10–20s after app launches (translation is slow).

## 4. Triage playbook

- **Blank/frozen splash, no crash**: check `adb logcat -d -t 300 | grep -iE '<pkg>|FATAL|AndroidRuntime'`.
  If the app is making network calls (Instana/Firebase beacons) but never
  progresses → likely Play Integrity / device attestation failing on the
  unsigned-in emulator. Document as a finding ("hard attestation dependency"),
  don't fight it. (Seen: Opet com.opet.)
- **"X keeps stopping" + logcat shows ANR + "Wrote stack traces to tombstoned"**:
  main-thread wedge during native init under arm64 translation. One retry with a
  60–90s untouched wait sometimes clears it (JIT cache warms). Heavy apps
  (>100MB, e.g. Shell 134MB) may never make it. (Seen: Shell com.shell.sitibv.retail.)
- **App relaunch loses state**: guest sessions may be memory-only (PO drops guest
  mode on force-stop → back to login gate). Capture everything in one run.
- **Accidental app escape** (Lens, Chrome, settings): KEYCODE_BACK twice, then
  monkey-relaunch the target package.

## 5. What worked / didn't (running log)

| App | Package | Status on emulator |
|---|---|---|
| Petrol Ofisi | tr.com.petrolofisi | ✅ full guest walkthrough OK (onboarding, survey, campaigns feed, station map, Pay&Go screens). Guest session NOT persisted across force-stop |
| Opet | com.opet | ❌ hangs on splash after perms; no crash; network beacons flow (Instana); suspected Play Integrity — document, don't fight |
| Shell | com.shell.sitibv.retail | ❌ ANR loop on init (134MB, heaviest); retry with 75s wait also died. Unrunnable under arm64 translation |
| Aytemiz | com.pharos.aytemiz | ✅ full guest walkthrough OK (vehicle+fuel personalization, live price ticker, campaigns, station map, payment surfaces). Lightest app, snappiest under translation |
| Club TotalEnergies | com.mobilion.total.v2 | ❌ no APK mirror found (apkpure 404) |

Extra gotchas learned:
- A crashed app's "keeps stopping" dialog can linger OVER the next app you launch —
  dismiss it (Close app) before interpreting the screenshot.
- Coach-mark overlays (Aytemiz) eat your first tap; close via their Kapat/skip.
- Apps re-ask notification permission on every cold start if declined — Allow once
  to stop the loop during a session.
- Emulator statusbar clock/battery are fake; ignore them in analysis.

## 7. AVD config tuning (performance)

The stock Pixel 6 AVD is **RAM-starved**: `hw.ramSize = 1536M`. Android 14 + Play
Services + translated arm64 apps don't fit → the guest thrashes swap (seen: 1.3 GB
swap in use, ~150 MB free) and the whole UI crawls. This reads as "the emulator is
slow" but it's memory, not CPU or GPU (host had 12 cores / 14 GB free / KVM engaged).

Fix — bump the guest and force it past the device-profile clamp:
```bash
# config.ini (persistent): edit $ANDROID_AVD_HOME/pixel6.avd/config.ini
hw.ramSize = 4096M     # (the emulator CLAMPS this back to 2048 via the Pixel 6
vm.heapSize = 512M     #  device profile — see below)
hw.cpu.ncore = 6
hw.gpu.enabled = yes
hw.gpu.mode = host
hw.keyboard = yes      # lets the host physical keyboard type into the window
```
**The config.ini `hw.ramSize` is silently clamped to 2048M** ("Increasing RAM size
to 2048MB" in the log — misleading; it's the device profile pinning it). The
**command-line `-memory` flag overrides the clamp** — this is the one that actually
works:
```bash
emulator -avd pixel6 -gpu host -memory 4096 -cores 6 -no-audio -no-boot-anim
```
Verify it took: `adb shell cat /proc/meminfo | grep -E 'MemTotal|SwapFree'` →
MemTotal ~4 GB and SwapFree == SwapTotal (no thrashing). Backup config.ini before
editing (`config.ini.bak`); GPU/RAM/keyboard changes each force a cold boot, but
userdata (installed apps, **Google login**) persists across all of them.

## 6. Capture discipline

- Screenshots → `<project>/app-teardown/shots/` with `<app>-NN-slug.png` names.
- Log every interstitial (permission asks, surveys, safety modals) — the friction
  stack IS analysis material.
- Onboarding carousels: screenshot every page before skipping.
