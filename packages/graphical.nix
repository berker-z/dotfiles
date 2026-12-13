{
  config,
  lib,
  pkgs,
  inputs,
  primaryUser,
  ...
}: {
  environment.systemPackages = with pkgs; [
    # --- Core System & Utils ---
    git
    gh # Restored
    curl
    wget
    fzf
    ripgrep
    tldr # tlrc
    nix-prefetch
    nix-prefetch-git
    lm_sensors

    unzip
    zip
    ntfs3g # Kept per user request
    libnotify
    xdg-utils
    ncdu
    asusctl

    # --- Networking & DNS ---
    networkmanagerapplet
    whois
    dnsutils
    tailscale
    mosh
    bluetuith # Restored

    # --- Audio & Video ---
    pavucontrol
    alsa-utils
    wiremix
    ffmpeg-full
    gst_all_1.gst-libav
    # Pulls in deno; was disabled while deno's rusty-v8 failed to build, now
    # substituted from the binary cache again.
    unstable.yt-dlp

    # --- Development ---
    # Languages & Compilers
    nodejs
    unstable.bun
    gcc
    clang
    cmake
    pkg-config
    openssl
    jdk
    # Rust
    (rust-bin.stable.latest.default.override {extensions = ["rust-src"];})
    rust-analyzer
    sqlite

    # Language Servers & Formatters
    typescript
    typescript-language-server
    eslint
    bash-language-server
    prettier
    lua-language-server
    nixfmt
    alejandra
    nixd
    stylua
    # API / Proto tooling
    protobuf
    grpcurl
    unstable.supabase-cli
    # Global for ad-hoc work and auth profiles (`wrangler auth`, one login per
    # Cloudflare account, bound to folders); projects still deploy with the
    # wrangler pinned in their own lockfile.
    unstable.wrangler

    # Throwaway VMs for testing release packages on other distros
    # (`quickget ubuntu 24.04`, then `quickemu --vm ubuntu-24.04.conf`).
    # Unstable: quickget's list of distro download URLs goes stale quickly.
    unstable.quickemu

    # Editors & Tools
    micro

    unstable.zed-editor
    unstable.claude-code
    hermes-agent-full
    hermes-agent-desktop

    # --- GUI Applications ---
    # Browsers
    unstable.google-chrome
    inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default

    # Communication

    # Productivity
    obsidian
    zenity
    mousepad # Restored
    nautilus

    # Graphics & Media
    aseprite
    gimp
    idescriptor
    imv
    qrencode

    # --- Hyprland & Wayland Ecosystem ---
    hyprpolkitagent
    egl-wayland
    grim
    slurp
    wtype
    wlrctl
    wl-clipboard
    cliphist # Replaces clipman
    satty

    # --- Theming (Qt/GTK) ---
    qt5.qtwayland
    kdePackages.breeze
    kdePackages.breeze-icons
    kdePackages.plasma-integration
    kdePackages.qqc2-desktop-style
    utterly-nord-plasma

    # --- Misc / Other ---
    dex
    btop
    gcalcli
    sops
    age
  ];

  home-manager.users.${primaryUser}.home.packages = with pkgs;
    [
      # --- Core UI ---
      kitty
      wlogout

      # --- Hypr Ecosystem ---
      hyprlock
      hypridle
      hyprpaper
      hyprshot
      hyprpicker

      hyprland-qt-support

      # --- Everyday Tools ---
      slack
      playerctl
      spotify
      foliate
      unstable.vivaldi
      unstable.vivaldi-ffmpeg-codecs
      vlc
      deluge
      appflowy
      telegram-desktop
      loupe
      kdePackages.kde-cli-tools
      kdePackages.kded
      kdePackages.kio
      kdePackages.kio-extras
      kdePackages.kservice
      kdePackages.ffmpegthumbs
      libreoffice
      gnome-clocks
      kdePackages.kolourpaint
      inputs.herdr.packages.${pkgs.stdenv.hostPlatform.system}.default
    ];
}
