{
  config,
  lib,
  ...
}: let
  cfg = config.agents.shared;
  checkout = "${config.home.homeDirectory}/dotfiles/agents";
  source = ../../agents;

  # Every directory under agents/skills is a skill, in the SKILL.md format
  # Claude Code and Codex share.
  skills =
    builtins.attrNames (lib.filterAttrs (_: type: type == "directory")
      (builtins.readDir (source + "/skills")));

  # Live: a link into the checkout, so an edit (by me or an agent) is an edit
  # to the repo. Otherwise a read-only store copy.
  link = path:
    if cfg.live
    then config.lib.file.mkOutOfStoreSymlink "${checkout}/${path}"
    else source + "/${path}";

  skillsUnder = dir:
    lib.listToAttrs (map (name:
      lib.nameValuePair "${dir}/${name}" {
        source = link "skills/${name}";
        force = true;
      })
    skills);
in {
  options.agents.shared.live = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = ''
      Link the shared agent rules and skills into the dotfiles checkout
      instead of copying them into the store. Off on hosts whose checkout must
      stay clean, like wired, which refuses to deploy a dirty tree.
    '';
  };

  # One rule file for every agent: Claude Code reads CLAUDE.md, Codex AGENTS.md.
  # Skills go to Claude's folder and to ~/.agents/skills, which Codex reads.
  config.home.file =
    {
      ".claude/CLAUDE.md" = {
        source = link "global.md";
        force = true;
      };
      ".codex/AGENTS.md" = {
        source = link "global.md";
        force = true;
      };
    }
    // skillsUnder ".claude/skills"
    // skillsUnder ".agents/skills"
    // {
      # Run by Claude's and Codex's SessionStart hooks (claude-code.nix,
      # codex.nix); quiet unless the setup above has drifted.
      ".local/bin/agents-drift-check" = {
        source = ./drift-check.sh;
        executable = true;
        force = true;
      };
    };
}
