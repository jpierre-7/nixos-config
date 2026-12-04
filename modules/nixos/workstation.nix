# A machine you sit at: the niri session, audio, Steam, the keymap and the
# secrets the apps read, plus the Home Manager side in modules/home/workstation.nix.
# Desktop and laptop import it from hosts/<host>/default.nix; a headless host
# gets only modules/nixos/default.nix and modules/home/default.nix.
{
  imports = [
    ./audio.nix
    ./bluetooth.nix
    ./desktop.nix
    ./external-drives.nix
    ./fonts.nix
    ./greeter.nix
    ./kanata.nix
    ./printing.nix
    ./steam.nix
    ./secrets.nix
  ];

  home-manager.users.john.imports = [ ../home/workstation.nix ];

  # Syncthing runs as a Home Manager user service, which can't open ports, so
  # its sync and local-discovery ports are opened here.
  networking.firewall = {
    allowedTCPPorts = [ 22000 ];
    allowedUDPPorts = [
      22000
      21027
    ];
  };

  # Lan Mouse (modules/home/lan-mouse.nix) is a HM user service too. Only the
  # tailnet may reach it: its sender doesn't verify the receiver's certificate,
  # so WireGuard is what authenticates the peer.
  networking.firewall.interfaces.tailscale0 = {
    allowedUDPPorts = [
      4242
      4244 # lock state, so the other machine turns its edge off
    ];
    allowedTCPPorts = [ 4243 ]; # lan-clip, the clipboard half
  };
}
