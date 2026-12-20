{
  pkgs,
  ...
}: {
  imports = [
    ../../profiles/home/common.nix
    ../../profiles/home/agents.nix
  ];

  home.packages = with pkgs; [];

  # Copland's daemon, headless (no tray), started at boot thanks to linger in
  # default.nix. Off in Copland until turned on from /wired. Setup steps:
  # Copland's README, "Setting up a machine to run agents".
  services.copland = {
    enable = true;
    package = pkgs.copland;
    runtimes = with pkgs; [unstable.claude-code git gh];
  };

  # Store copies of the shared agent rules and skills, not links into the
  # checkout: an agent editing a skill here would leave the tree dirty and
  # stop flake-reconcile.
  agents.shared.live = false;
}
