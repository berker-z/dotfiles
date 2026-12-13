{primaryUser, ...}: {
  home = {
    username = primaryUser;
    homeDirectory = "/home/${primaryUser}";
    stateVersion = "24.05";
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "*" = {
        ForwardAgent = false;
        # Each machine's own key (see remote-access.nix). On the workstations
        # it has a passphrase; the first use per login unlocks it into the
        # agent. wired runs no agent and its key has no passphrase.
        IdentityFile = "~/.ssh/id_ed25519";
        AddKeysToAgent = "yes";
        Compression = false;
        ServerAliveInterval = 0;
        ServerAliveCountMax = 3;
        HashKnownHosts = false;
        UserKnownHostsFile = "~/.ssh/known_hosts";
        ControlMaster = "no";
        ControlPath = "~/.ssh/master-%r@%n:%p";
        ControlPersist = "no";
      };

      # The Oracle Cloud VM, by its public IP. Its Tailscale address
      # (100.118.69.26) is the private route when the tailnet is up.
      oracle = {
        HostName = "129.159.24.126";
        User = "hermes";
        IdentitiesOnly = true;
        ServerAliveInterval = 30;
        ServerAliveCountMax = 3;
      };
    };
  };

  programs.yazi = {
    enable = true;
    enableFishIntegration = true;
    settings.manager.show_hidden = true;
  };

  programs.fastfetch = {
    enable = true;
    settings = {
      logo.source = "~/dotfiles/assets/ascii.txt";
      modules = [
        "title"
        "separator"
        "os"
        "packages"
        "kernel"
        "uptime"
        "shell"
        "display"
        "wmtheme"
        "theme"
        "de"
        "wm"
        "terminal"
        "terminalfont"
        "cpu"
        "disk"
        "break"
      ];
    };
  };

  programs.home-manager.enable = true;
}
