{
  config,
  lib,
  pkgs,
  ...
}: let
  mergePython = pkgs.python3.withPackages (ps: [ps.tomli-w]);
  codexForHerdr = pkgs.symlinkJoin {
    name = "codex-with-herdr-detection";
    paths = [pkgs.codex];
    nativeBuildInputs = [pkgs.makeWrapper];
    postBuild = ''
      wrapProgram "$out/bin/codex" --set HERDR_AGENT codex
    '';
  };
in {
  home.packages = [
    codexForHerdr
    pkgs.hyprhands
    pkgs.mcp-proxy
  ];

  # A writable file, not a link into the repo: Codex records trusted folders
  # and approved hooks in it, and those stay on the machine (the repo is
  # public, and a write there left the tree dirty, which stops wired's
  # flake-reconcile). Each activation rewrites it from codex/config.toml and
  # keeps only those entries, so any other setting changed in Codex lasts
  # until the next rebuild: change it in the repo instead.
  home.activation.codexConfig = lib.hm.dag.entryAfter ["linkGeneration"] ''
    run ${mergePython}/bin/python3 ${./codex-config-merge.py} \
      ${../../codex/config.toml} "$HOME/.codex/config.toml"
  '';

  # Herdr cannot infer Codex from the Nix package's `codex-raw` process name.
  # The wrapper above supplies its supported process hint, while these hooks
  # report the Codex session ID so Herdr can restore sessions it owns.
  home.file.".codex/hooks.json" = {
    text = builtins.toJSON {
      hooks.SessionStart = [
        {
          hooks = [
            {
              type = "command";
              command = "bash '${config.home.homeDirectory}/.codex/herdr-agent-state.sh' session";
              timeout = 10;
            }
            {
              type = "command";
              command = "${config.home.homeDirectory}/.local/bin/agents-drift-check";
              timeout = 10;
            }
          ];
        }
      ];
    };
    force = true;
  };

  home.file.".codex/herdr-agent-state.sh" = {
    text =
      builtins.replaceStrings
      ["@python3@"]
      ["${pkgs.python3}/bin/python3"]
      (builtins.readFile ./herdr/codex-agent-state.sh);
    executable = true;
    force = true;
  };

  # Keep the PixelLab API token outside Git and the Nix store. Codex invokes
  # this helper only when connecting to the declaratively configured MCP.
  home.file.".local/bin/pixellab-mcp-headers" = {
    text =
      builtins.replaceStrings
      ["@jq@"]
      ["${pkgs.jq}/bin/jq"]
      (builtins.readFile ./pixellab-mcp-headers.sh);
    executable = true;
    force = true;
  };
}
