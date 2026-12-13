{primaryUser, ...}: {
  services.tailscale = {
    enable = true;
    openFirewall = true;
    extraSetFlags = ["--operator=${primaryUser}"];
    # Lets these hosts use an exit node (otto-hermes): loosens the kernel's
    # reverse-path filter, which otherwise drops the replies that come back
    # through the tunnel.
    useRoutingFeatures = "client";
  };

  services.openssh = {
    enable = true;
    openFirewall = false;
    settings = {
      AllowUsers = [primaryUser];
      KbdInteractiveAuthentication = false;
      PasswordAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  # One key per machine, generated on it and never copied; every host trusts
  # all of them. A new machine is one new line here (and on GitHub).
  users.users.${primaryUser}.openssh.authorizedKeys.keys = [
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIGaNaidjljN8F0V/vyJ0bolVJv8NMv1Js+BkqsKeopnD berkerz@nixos"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHPbUiCVCey9bZo16tGntEY8EmTpCGW40QshIiC1x+Gg berkerz@laptop"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIx1AoPZBfzHlGRW3Gos6b4bwdqlbkosxDHp++k7ZMpD berkerz@wired"
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJ3bTL25e2RZu0O/HjoYTv1qJvj/Yx1+Wqwo2oGAYDMJ moshi"
  ];

  # Treat the encrypted tailnet as the private LAN. This also covers SSH and
  # Mosh without exposing either service on a physical or public interface.
  networking.firewall.trustedInterfaces = ["tailscale0"];
}
