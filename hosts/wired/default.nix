{primaryUser, ...}: {
  # User services (Copland's daemon) start at boot, with nobody logged in.
  users.users.${primaryUser}.linger = true;

  imports = [
    ./hardware-configuration.nix
    ../../profiles/system/base.nix
    ../../profiles/system/agent-host.nix
    ../../packages/server.nix
    ../../modules/system/hermes-gateway.nix
    ../../modules/system/herdr-server.nix
    ../../modules/system/flake-reconcile.nix
  ];

  networking = {
    hostName = "wired";

    # Keep key-only SSH available on the home LAN as a recovery path before
    # Tailscale enrollment and whenever the tailnet is unavailable.
    firewall.allowedTCPPorts = [22];
  };

  services.avahi = {
    enable = true;
    settings.publish = {
      disable-publishing = false;
      publish-addresses = true;
    };
  };
}
