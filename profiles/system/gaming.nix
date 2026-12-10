# Steam, Lutris (Battle.net and WoW through Proton) and what they need from
# the system: 32-bit graphics drivers and gamemode.
{
  pkgs,
  primaryUser,
  ...
}: {
  hardware.graphics.enable32Bit = true;

  programs.steam.enable = true;

  programs.gamemode.enable = true;
  users.users.${primaryUser}.extraGroups = ["gamemode"];

  environment.systemPackages = with pkgs; [
    lutris
    wowup-cf
  ];
}
