{
  config,
  pkgs,
  lib,
  primaryUser,
  ...
}: {
  environment.sessionVariables = {
    # Home Manager's ssh-agent (profiles/home/workstation.nix). A literal path:
    # PAM expands only $HOME and $USER, so $XDG_RUNTIME_DIR would not resolve.
    SSH_AUTH_SOCK = "/run/user/${toString config.users.users.${primaryUser}.uid}/ssh-agent";

    # `sudo -A` from an agent pops a password dialog on this screen, so the
    # password is typed by me and never passes through the agent (see the
    # elevation skill). Workstations only: on wired nothing sets this, so
    # `sudo -A` fails at once instead of waiting for a prompt nobody sees.
    SUDO_ASKPASS = "${pkgs.writeShellScript "agent-askpass" ''
      exec ${pkgs.zenity}/bin/zenity --password --title="sudo: an agent is asking for root"
    ''}";

    # session basics
    XDG_SESSION_TYPE = "wayland";
    XDG_CURRENT_DESKTOP = "Hyprland";
    XDG_SESSION_DESKTOP = "Hyprland";

    # editor
    EDITOR = "micro";
    VISUAL = "micro";
    SUDO_EDITOR = "micro";

    # portals & gtk
    GTK_USE_PORTAL = "1";

    # qt / wayland
    QT_QPA_PLATFORMTHEME = "kde";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";

    # cursors
    XCURSOR_THEME = "Bibata-Modern-Ice";
    XCURSOR_SIZE = "24";
    HYPRCURSOR_SIZE = "24";
    HYPRCURSOR_THEME = "Bibata-Modern-Ice"; # new

    # misc frameworks
    GDK_BACKEND = "wayland,x11,*";

    # electron/chromium flags
    NIXOS_OZONE_WL = "1";
  };
}
