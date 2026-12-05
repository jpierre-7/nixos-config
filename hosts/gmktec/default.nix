# GMKtec M5 Plus: a headless Incus host for VMs, reached over the tailnet only
# (planned in the README, "GMKtec server"). No workstation.nix, so no niri,
# audio, Steam, kanata or secrets; just the base in modules/.
{ inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
    ./disko.nix
  ];

  # ZFS for the VM pool (disko.nix). ZFS refuses to import a pool on a host
  # whose ID differs from the one that created it, so the ID is fixed here.
  boot.supportedFilesystems = [ "zfs" ];
  networking.hostId = "cbd06106";
  # Root is ext4, so nothing needs a forced import; false is the 26.11 default.
  boot.zfs.forceImportRoot = false;
  # NixOS imports only pools that fileSystems mounts, and Incus mounts its own
  # datasets, so without this tank stayed unimported and the preseed failed.
  boot.zfs.extraPools = [ "tank" ];
  # The Incus module doesn't order itself after the pool import.
  systemd.services.incus = {
    wants = [ "zfs-import.target" ];
    after = [ "zfs-import.target" ];
  };
  services.zfs = {
    autoScrub.enable = true;
    trim.enable = true;
  };

  # Incus with its web UI. The first `nixos-rebuild` applies the preseed: the
  # ZFS storage pool, a NAT bridge for the guests, and a default profile that
  # uses both. Isolated networks for the Claude and honeypot VMs come later,
  # per VM.
  virtualisation.incus = {
    enable = true;
    ui.enable = true;
    preseed = {
      # Listens on every interface; the firewall below opens it on the tailnet only.
      config."core.https_address" = ":8443";
      storage_pools = [
        {
          name = "default";
          driver = "zfs";
          config.source = "tank/incus";
        }
      ];
      networks = [
        {
          name = "incusbr0";
          type = "bridge";
          config = {
            "ipv4.address" = "10.10.10.1/24";
            "ipv4.nat" = "true";
            "ipv6.address" = "none";
          };
        }
      ];
      profiles = [
        {
          name = "default";
          devices = {
            eth0 = {
              name = "eth0";
              network = "incusbr0";
              type = "nic";
            };
            root = {
              path = "/";
              pool = "default";
              type = "disk";
            };
          };
        }
      ];
    };
  };
  # The Incus module only supports nftables.
  networking.nftables.enable = true;
  networking.firewall.interfaces = {
    # DHCP and DNS from Incus's dnsmasq to the guests.
    incusbr0 = {
      allowedTCPPorts = [ 53 ];
      allowedUDPPorts = [
        53
        67
      ];
    };
    tailscale0.allowedTCPPorts = [ 8443 ];
  };

  # Manage Incus without sudo. incus-admin is root-equivalent on this host.
  users.users.john.extraGroups = [ "incus-admin" ];

  # To clone this repo here and rebuild in place (`nup`).
  programs.git.enable = true;

  # First installed with 26.05. Never change on upgrades.
  system.stateVersion = "26.05";
}
