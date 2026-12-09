{
  config,
  lib,
  pkgs,
  primaryUser,
  ...
}: {
  imports = [
    ../../packages/graphical.nix
    ../../modules/system/display-manager.nix
    ../../modules/system/session-environment.nix
  ];

  services.hardware.openrgb.enable = true;
  hardware.i2c.enable = true;
  boot.kernelModules = ["i2c-dev"];

  security.pam.services.hyprlock = {};
  programs.dconf.enable = true;
  programs.fish.shellAliases = {
    mergio = "bash ~/dotfiles/scripts/mergio.sh";
    pushio = "bash ~/dotfiles/scripts/pushio.sh";
    updateio = "bash ~/dotfiles/scripts/updateio.sh";
    cod = "bash ~/dotfiles/scripts/codio.sh";
    rsh = "nix develop ~/dotfiles#rusticed --command fish";
    garbagio = "bash ~/dotfiles/scripts/garbagio.sh";
    cleanio = "bash ~/dotfiles/scripts/clean-rust-projects.sh";
  };
  services.gnome = {
    evolution-data-server.enable = false;
    gnome-keyring.enable = true;
    gnome-online-accounts.enable = false;
  };

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    jack.enable = false;
    wireplumber.enable = true;
    extraConfig."pipewire-pulse"."pulse.modules" = [
      {name = "module-switch-on-port-available";}
      {name = "module-switch-on-connect";}
    ];
  };

  # cornice reads the laptop battery through UPower; the item hides itself
  # on hosts that have no battery, so this is harmless on the desktop.
  services.upower.enable = true;

  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
    systemd.setPath.enable = false;
  };

  programs.nautilus-open-any-terminal = {
    enable = true;
    terminal = "kitty";
  };

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings.General = {
      Experimental = true;
      Enable = "Source,Sink,Media,Socket";
    };
  };

  services.gvfs.enable = true;
  services.blueman.enable = true;

  fonts.packages = with pkgs; [
    et-book
    font-awesome
    liberation_ttf
    noto-fonts-color-emoji
    nerd-fonts.symbols-only
    nerd-fonts.iosevka
  ];

  # programs.hyprland already registers xdg-desktop-portal-hyprland. GTK is
  # the general fallback backend; KDE's portal backs Qt apps' dialogs.
  xdg.portal = {
    enable = true;
    extraPortals = [
      pkgs.xdg-desktop-portal-gtk
      pkgs.kdePackages.xdg-desktop-portal-kde
    ];
  };

  fonts.fontconfig = {
    enable = true;
    antialias = true;
    subpixel = {
      lcdfilter = "default";
      rgba = "rgb";
    };
    defaultFonts = {
      monospace = [
        "Iosevka Nerd Font"
        "Noto Color Emoji"
        "Font Awesome"
      ];
      sansSerif = [
        "Liberation Sans"
        "Noto Color Emoji"
        "Font Awesome"
      ];
      serif = [
        "Liberation Serif"
        "Noto Color Emoji"
        "Font Awesome"
      ];
    };
  };

  fonts.fontDir = {
    enable = true;
    decompressFonts = true;
  };

  hardware.graphics.enable32Bit = true;
  programs.gamemode.enable = true;
  users.users.${primaryUser}.extraGroups = ["gamemode"];
  programs.steam.enable = true;
}
