{
  networking.networkmanager.enable = true;

  # systemd-resolved owns DNS instead of openresolv. Tailscale hands MagicDNS
  # to it per interface rather than rewriting /etc/resolv.conf, which lost the
  # router as upstream resolver on the desktop.
  services.resolved.enable = true;

  # nsncd answers user lookups and DNS lookups from one pool, 8 workers by
  # default. While DNS isn't answering right after login, the autostarted apps'
  # lookups hold all of them, and anything that looks up a user waits up to
  # 10 s: sudo did, so Starship's [sudo] check timed out in every herdr pane.
  systemd.services.nscd.environment.NSNCD_WORKER_COUNT = "64";

  # NixOS's own firewall replaces firewalld. Ports for the workstation apps
  # (Syncthing, Lan Mouse) are opened in workstation.nix.
  networking.firewall.enable = true;

  # Log in once with `sudo tailscale up`. "client" loosens reverse-path
  # filtering so exit nodes and subnet routes work. --ssh turns on Tailscale
  # SSH: `ssh john@desktop` from the tailnet, no sshd or open port needed.
  services.tailscale = {
    enable = true;
    useRoutingFeatures = "client";
    extraSetFlags = [ "--ssh" ];
  };
}
