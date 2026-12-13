{
  lib,
  pkgs,
  ...
}: {
  imports = [
    ../../profiles/home/common.nix
    ../../profiles/home/agents.nix
  ];

  home.packages = with pkgs; [];

  # Store copies of the shared agent rules and skills, not links into the
  # checkout: an agent editing a skill here would leave the tree dirty and
  # stop flake-reconcile, for the same reason as the Codex config below.
  agents.shared.live = false;

  # Elsewhere ~/.codex/config.toml links into the dotfiles checkout so Codex
  # can record trusted projects. Here that checkout is what flake-reconcile
  # deploys, and it refuses to deploy a dirty tree, so a single Codex write
  # stopped every deploy. Give Codex a writable copy of the committed config
  # instead, refreshed on each activation; its own additions last until the
  # next deploy.
  home.file.".codex/config.toml".enable = false;
  home.activation.codexConfig = lib.hm.dag.entryAfter ["linkGeneration"] ''
    run rm -f "$HOME/.codex/config.toml"
    run install -Dm600 ${../../codex/config.toml} "$HOME/.codex/config.toml"
  '';
}
