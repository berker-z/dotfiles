{
  config,
  pkgs,
  ...
}: let
  codexConfigPath = "${config.home.homeDirectory}/dotfiles/codex/config.toml";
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

  home.file.".codex/config.toml" = {
    source = config.lib.file.mkOutOfStoreSymlink codexConfigPath;
    force = true;
  };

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
