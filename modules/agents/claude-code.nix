{
  config,
  lib,
  pkgs,
  ...
}: let
  # MCP servers every machine gets, declared here instead of with
  # `claude mcp add` (which writes into ~/.claude.json, a file Claude rewrites
  # constantly and Nix cannot own). Claude Code 2.1.157+ loads "personal
  # plugins" from ~/.claude/skills/<dir>, and a plugin may carry an .mcp.json;
  # this is the same mechanism Home Manager's own claude-code module uses.
  #
  # Tools from a plugin are named mcp__plugin_<manifest name>_<server>__<tool>,
  # so with the manifest named "dotfiles" these are mcp__plugin_dotfiles_*;
  # the permission rules below use those names. Codex gets the same servers
  # from codex/config.toml.
  mcpPlugin = pkgs.runCommand "claude-code-dotfiles-mcp" {} ''
    install -Dm644 ${pkgs.writeText "plugin.json" (builtins.toJSON {name = "dotfiles";})} \
      $out/.claude-plugin/plugin.json
    install -Dm644 ${pkgs.writeText "mcp.json" (builtins.toJSON {
      mcpServers = {
        # Desktop driving. Spawned per session, so it inherits the graphical
        # session's WAYLAND_DISPLAY and HYPRLAND_INSTANCE_SIGNATURE.
        hyprhands = {
          type = "stdio";
          command = "${pkgs.hyprhands}/bin/hyprhands";
          args = ["mcp"];
        };
        # Signs in with OAuth on first use (/mcp); the token stays in
        # ~/.claude/.credentials.json, never in the store.
        copland = {
          type = "http";
          url = "https://copland.berkerz.dev/mcp";
        };
      };
    })} $out/.mcp.json
  '';
in {
  # Claude Code configuration for NixOS
  # Includes chrome integration, terminal setup, and status line

  # Linked as one directory, not recursively: Claude only discovers a plugin's
  # parts through a readdir that skips symlinked files.
  home.file.".claude/skills/dotfiles-mcp".source = mcpPlugin;

  # Fix chrome native host for NixOS
  # The default script uses hardcoded store paths that break on updates
  home.file.".claude/chrome/chrome-native-host" = {
    text = ''
      #!/usr/bin/env bash
      # Chrome native host wrapper script
      # NixOS-friendly version using PATH
      exec claude --chrome-native-host
    '';
    executable = true;
  };

  # Status line script
  home.file.".claude/statusline.sh" = {
    text = ''
      #!/usr/bin/env bash
      # Claude Code status line script
      # Displays model, directory, and context usage

      input=$(cat)

      MODEL=$(echo "$input" | ${pkgs.jq}/bin/jq -r '.model.display_name // "unknown"')
      DIR=$(echo "$input" | ${pkgs.jq}/bin/jq -r '.workspace.current_dir // "~"' | xargs basename)
      CONTEXT=$(echo "$input" | ${pkgs.jq}/bin/jq -r '.context_window.used_percentage // 0')

      echo "[$MODEL] 📁 $DIR | 🧠 $CONTEXT%"
    '';
    executable = true;
  };

  # Herdr's installer cannot overwrite settings.json because Home Manager
  # correctly exposes it as an immutable store symlink. Manage both halves of
  # the integration here instead.
  home.file.".claude/hooks/herdr-agent-state.sh" = {
    text =
      builtins.replaceStrings
      ["@python3@"]
      ["${pkgs.python3}/bin/python3"]
      (builtins.readFile ./herdr/claude-agent-state.sh);
    executable = true;
    force = true;
  };

  # Claude Code settings
  home.file.".claude/settings.json".text = builtins.toJSON {
    hooks.SessionStart = [
      {
        matcher = "*";
        hooks = [
          {
            type = "command";
            command = "bash '${config.home.homeDirectory}/.claude/hooks/herdr-agent-state.sh' session";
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

    statusLine = {
      type = "command";
      command = "${config.home.homeDirectory}/.claude/statusline.sh";
      padding = 0;
    };

    # OS-enforced sandbox (bubblewrap + seccomp on Linux).
    # This is what actually removes the permission prompts: commands that run
    # inside the sandbox are auto-approved, because the kernel — not a prompt —
    # is enforcing what they can touch.
    sandbox = {
      enabled = true;

      # Sandboxed commands run without prompting. Commands that cannot be
      # sandboxed fall back to the normal permission flow below.
      autoAllowBashIfSandboxed = true;

      # Degrade loudly rather than silently running unsandboxed.
      failIfUnavailable = false;

      filesystem = {
        # Writes are limited to the working directory + session tmpdir by
        # default. These are the caches build tools legitimately write to.
        allowWrite = [
          "${config.home.homeDirectory}/.cargo"
          "${config.home.homeDirectory}/.npm"
          "${config.home.homeDirectory}/.cache"
        ];

        # Secrets stay unreadable to sandboxed commands regardless of allowlists.
        denyRead = [
          "${config.home.homeDirectory}/.ssh"
          "${config.home.homeDirectory}/.gnupg"
          "${config.home.homeDirectory}/.aws"
          "${config.home.homeDirectory}/.claude/.credentials.json"
        ];
      };

      network = {
        # Unrestricted egress: no domain prompts, ever. Verified that a bare
        # "*" matches all hosts (undocumented, but tested against this version).
        # Note this is the layer that would otherwise stop a compromised
        # process from exfiltrating whatever it can read.
        allowedDomains = ["*"];

        # The nix daemon is reached over a Unix socket, which the sandbox
        # blocks by default — so every nix command that isn't a pure eval
        # (build, develop, store, flake fetch) dies with
        #   error: cannot create Unix domain socket: Operation not permitted
        #
        # allowUnixSockets = [...] does NOT fix this on Linux. Per the CLI's
        # own schema it is "macOS only ... Ignored on Linux (seccomp cannot
        # filter by path)" — seccomp screens syscalls, not sockaddrs, so
        # socket(AF_UNIX) is either allowed or denied wholesale. The
        # path-scoped form silently did nothing here.
        #
        # Tradeoff: this is all-or-nothing on Linux, so it also exposes every
        # other Unix socket on the box to sandboxed commands — notably the
        # docker socket (a full sandbox escape) and ssh-agent (usable for
        # signing even though ~/.ssh stays unreadable below). Accepted because
        # the alternative is agents routinely reaching for
        # dangerouslyDisableSandbox, which drops *all* confinement rather
        # than just this.
        allowAllUnixSockets = true;

        # Let dev servers bind localhost ports.
        allowLocalBinding = true;
      };

      # Strip secrets from the environment of sandboxed commands.
      credentials = {
        envVars = [
          {
            name = "ANTHROPIC_API_KEY";
            mode = "deny";
          }
          {
            name = "GITHUB_TOKEN";
            mode = "deny";
          }
          {
            name = "NPM_TOKEN";
            mode = "deny";
          }
        ];
      };

      # These cannot work inside the sandbox, so they run outside it, under the
      # permission rules below (which allow them).
      excludedCommands = [
        "nixos-rebuild"
        "sudo"
        "docker"
        "systemctl"
      ];
    };

    permissions = {
      # The sandbox above is the real boundary for Bash. These rules cover
      # Claude's own tools, plus the cases that escape the sandbox.

      allow = [
        # Read anything, anywhere. //** is an absolute filesystem-root glob,
        # so this covers reads outside the working directory too.
        "Read(//**)"
        "Grep"
        "Glob"

        # Write/edit freely inside the working directory, anywhere under home
        # (a dotfiles session touching ~/Projects/<x> used to prompt on every
        # edit), and in /tmp, where session scratchpads live. Everything else
        # (/etc, the store) is either Nix-managed or root-owned anyway.
        # Note Edit(...) also governs Write, NotebookEdit and MultiEdit; path
        # rules on Write are never consulted.
        "Edit(./**)"
        "Edit(~/**)"
        "Edit(//tmp/**)"

        # Bash is unrestricted; the sandbox decides what it can actually touch.
        "Bash"

        # Running OUTSIDE the sandbox, without a prompt. This used to sit in
        # `ask` and was by far the biggest source of interruptions: anything
        # touching /dev/kvm (the Android emulator, adb), any long-running
        # server that has to share the host network namespace, and any write
        # to a denyWrite path all need it, so a single task could stack up a
        # dozen prompts. The trade is real: an unsandboxed command can reach
        # the whole filesystem.
        "Bash(dangerouslyDisableSandbox:true)"

        # Internet: no approval for any of this.
        "WebFetch"
        "WebSearch"
        "mcp__claude-in-chrome__*"

        # The MCP servers declared above (see mcpPlugin). Desktop driving is a
        # stream of screenshots and clicks, and copland is our own tracker;
        # prompting on each call makes either useless.
        "mcp__plugin_dotfiles_hyprhands__*"
        "mcp__plugin_dotfiles_copland__*"
        # The same server added by hand (`claude mcp add copland`), as older
        # setups have it: Claude keeps that entry and hides the plugin's
        # duplicate, so its tools keep this name.
        "mcp__copland__*"

        # Mutfak (Multiplayer's task manager), which reaches Claude as the
        # "Multilayer" claude.ai connector on every machine signed into the
        # account. Fully allowed by choice, writes included, even though they
        # are visible to the agency team.
        "mcp__claude_ai_Multilayer__*"

        # Anthropic's API docs plugin: read-only lookups.
        "mcp__plugin_claude-platform_docs__*"

        # claude.ai connectors, read side only. Anything that sends, creates,
        # edits, deletes or shares still prompts by falling through to the
        # default. Gmail's tools are not listed: its connector was never
        # signed in here, so their names are unknown.
        "mcp__claude_ai_Google_Calendar__list_calendars"
        "mcp__claude_ai_Google_Calendar__list_events"
        "mcp__claude_ai_Google_Calendar__get_event"
        "mcp__claude_ai_Google_Calendar__search_events"
        "mcp__claude_ai_Google_Calendar__suggest_time"
        "mcp__claude_ai_Google_Drive__search_files"
        "mcp__claude_ai_Google_Drive__list_recent_files"
        "mcp__claude_ai_Google_Drive__read_file_content"
        "mcp__claude_ai_Google_Drive__download_file_content"
        "mcp__claude_ai_Google_Drive__get_file_metadata"
        "mcp__claude_ai_Google_Drive__get_file_permissions"
        "mcp__claude_ai_Google_Drive__list_file_revisions"
        "mcp__claude_ai_Google_Drive__list_shared_drives"
        "mcp__claude_ai_Google_Drive__get_shared_drive_metadata"
        "mcp__claude_ai_Claude_Docs__guide"
        "mcp__claude_ai_Claude_Docs__read"
        "mcp__claude_ai_Claude_Docs__query"
        "mcp__claude-artifacts__guide"
        "mcp__claude-artifacts__get_artifact"
        "mcp__claude-artifacts__read_artifact"
        "mcp__claude-artifacts__read_shared_artifact"
        "mcp__claude-artifacts__list_artifacts"
        "mcp__claude-artifacts__list_files"
        "mcp__claude-artifacts__read_file"
        "mcp__claude-artifacts__read_comments"
        "mcp__claude-artifacts__read_all_comments"
        "mcp__claude-artifacts__list_types"
        "mcp__claude-artifacts__describe_type"
        "mcp__claude-artifacts__describe_capabilities"
      ];

      ask = [
        # The one prompt left on purpose: outward-facing and hard to walk
        # back. rm, mv and sudo used to prompt too; they were dropped to cut
        # approval noise. sudo still has its own gate (the zenity askpass
        # password prompt), and repos keep deletions recoverable through git.
        "Bash(git push:*)"
      ];

      deny = [
        # Imperative Nix package management, rejected outright rather than
        # prompted. Everything on this machine is declared in this repo; a
        # package installed this way is invisible to it, survives no rebuild,
        # and quietly diverges the system from what the flake says it is.
        # The right move is always to edit a .nix file here instead.
        "Bash(nix profile:*)"
        "Bash(nix-env:*)"
        "Bash(nix-channel:*)"
      ];

      defaultMode = "default";
    };
  };

  # Kitty terminal: enable shift+enter for multiline input
  programs.kitty.settings = {
    "map shift+enter" = "send_text all \\x1b[13;2u";
  };
}
