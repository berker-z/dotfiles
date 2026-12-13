# Home side of profiles/system/gaming.nix: launcher entries for games run
# through Lutris.
{
  xdg.desktopEntries.battlenet = {
    name = "Battle.net";
    comment = "Launch Battle.net through Lutris";
    exec = "env LUTRIS_SKIP_INIT=1 lutris lutris:rungame/battlenet";
    terminal = false;
    icon = "lutris_battlenet";
    categories = ["Game"];
  };
}
