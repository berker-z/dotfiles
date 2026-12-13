{
  lib,
  pkgs,
  primaryUser,
  ...
}: let
  homeDirectory = "/home/${primaryUser}";
  flakeDirectory = "${homeDirectory}/dotfiles";

  reconcile = pkgs.writeShellApplication {
    name = "flake-reconcile";
    runtimeInputs = with pkgs; [
      coreutils
      git
      nix
      nixos-rebuild
      util-linux
    ];
    text = ''
      flake_dir=${lib.escapeShellArg flakeDirectory}
      deploy_stamp=/var/lib/flake-reconcile/deployed-revision
      host="$(< /proc/sys/kernel/hostname)"

      if [[ ! -d "$flake_dir/.git" ]]; then
        echo "flake checkout is missing: $flake_dir" >&2
        exit 1
      fi

      status="$(${pkgs.util-linux}/bin/runuser --user ${lib.escapeShellArg primaryUser} -- \
        ${pkgs.git}/bin/git -C "$flake_dir" status --porcelain --untracked-files=normal)"
      if [[ -n "$status" ]]; then
        echo "refusing local checkout drift in $flake_dir:" >&2
        printf '%s\n' "$status" >&2
        exit 1
      fi

      branch="$(${pkgs.util-linux}/bin/runuser --user ${lib.escapeShellArg primaryUser} -- \
        ${pkgs.git}/bin/git -C "$flake_dir" branch --show-current)"
      if [[ "$branch" != main ]]; then
        echo "refusing to deploy checkout branch '$branch'; expected 'main'" >&2
        exit 1
      fi

      echo "==> Fast-forwarding $flake_dir from origin/main"
      ${pkgs.util-linux}/bin/runuser --user ${lib.escapeShellArg primaryUser} -- \
        ${pkgs.git}/bin/git -C "$flake_dir" pull --ff-only origin main

      revision="$(${pkgs.util-linux}/bin/runuser --user ${lib.escapeShellArg primaryUser} -- \
        ${pkgs.git}/bin/git -C "$flake_dir" rev-parse HEAD)"
      deployed_revision=""
      if [[ -r "$deploy_stamp" ]]; then
        deployed_revision="$(<"$deploy_stamp")"
      fi

      if [[ "$revision" == "$deployed_revision" ]]; then
        echo "==> $revision is already deployed; nothing to do"
        exit 0
      fi

      echo "==> Switching $host to Git revision $revision"
      # Git trust is evaluated per OS user. Root should not treat the user's
      # checkout as its own repository; rebuild the already-validated clean
      # filesystem snapshot instead.
      ${pkgs.nixos-rebuild}/bin/nixos-rebuild switch --flake "path:$flake_dir#$host"
      printf '%s\n' "$revision" > "$deploy_stamp"
      echo "==> Successfully deployed $revision"
    '';
  };
in {
  systemd.services.flake-reconcile = {
    description = "Fast-forward and deploy the host's pinned NixOS flake";
    after = [
      "network-online.target"
      "nix-daemon.service"
    ];
    wants = ["network-online.target"];

    # This unit runs the switch. If the switch changes this unit, activation
    # would otherwise stop it mid-run (killing the deploy before it records
    # its revision) and start it again while the first switch is finishing.
    # The new definition takes effect on the next run, as for nixos-upgrade.
    restartIfChanged = false;

    environment = {
      HOME = "/root";
      NIX_CONFIG = "experimental-features = nix-command flakes";
    };

    serviceConfig = {
      Type = "oneshot";
      User = "root";
      WorkingDirectory = flakeDirectory;
      ExecStart = lib.getExe reconcile;
      StateDirectory = "flake-reconcile";
      # Builds on this host can take many minutes; allow ample headroom.
      TimeoutStartSec = "2h";
    };
  };

  # Deploying on demand needs no password, so an agent can do it headless
  # (`ssh wired sudo -n systemctl start flake-reconcile.service`). It only
  # deploys what is already pushed to main, the same as the daily timer.
  security.sudo.extraRules = [
    {
      users = [primaryUser];
      commands = [
        {
          command = "/run/current-system/sw/bin/systemctl start flake-reconcile.service";
          options = ["NOPASSWD"];
        }
      ];
    }
  ];

  systemd.timers.flake-reconcile = {
    description = "Daily reconciliation with the committed NixOS flake";
    wantedBy = ["timers.target"];
    timerConfig = {
      OnCalendar = "*-*-* 06:00:00";
      Persistent = true;
      AccuracySec = "1m";
      Unit = "flake-reconcile.service";
    };
  };
}
