{
  config,
  pkgs,
  ...
}: {
  imports = [
    ../themes
    ../wlogout
    ../fuzzel
  ];

  # The bar (github:berker-z/cornice): installs `cornice`, links its shell as
  # the Quickshell config "cornice" and appends its Hyprland fragment (start
  # with the session, Super+Alt surface binds). Super+R (the launcher's global
  # shortcut) and the laptop's Fn+F5 stay in the Hyprland configs here.
  programs.cornice.enable = true;
}
