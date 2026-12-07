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
        # The Claude dev VM's own bridge, jailed by the vm-isolation table below.
        {
          name = "claudebr0";
          type = "bridge";
          config = {
            "ipv4.address" = "10.10.20.1/24";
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
        # The Claude dev VM (hosts/claude-vm): 4 vCPU, 12 GB, 100 GB, starts with
        # the host, and hourly ZFS snapshots kept 2 days, to roll back whatever
        # the agent breaks. The NixOS images aren't signed for Secure Boot.
        {
          name = "claude-vm";
          config = {
            "limits.cpu" = "4";
            # 8 GiB swapped under parallel rustc builds (nix flake check compiles
            # pinned packages no cache has)
            "limits.memory" = "12GiB";
            "boot.autostart" = "true";
            "security.secureboot" = "false";
            "snapshots.schedule" = "@hourly";
            "snapshots.expiry" = "2d";
          };
          devices = {
            eth0 = {
              name = "eth0";
              network = "claudebr0";
              type = "nic";
            };
            root = {
              path = "/";
              pool = "default";
              size = "100GiB";
              type = "disk";
            };
          };
        }
      ];
    };
  };
  # The Incus module only supports nftables.
  networking.nftables.enable = true;
  networking.firewall.interfaces =
    let
      # DHCP and DNS from Incus's dnsmasq to the guests; every other port on the
      # host stays closed to them.
      guestBridge = {
        allowedTCPPorts = [ 53 ];
        allowedUDPPorts = [
          53
          67
        ];
      };
    in
    {
      incusbr0 = guestBridge;
      claudebr0 = guestBridge;
      tailscale0.allowedTCPPorts = [ 8443 ];
    };

  # The Claude dev VM gets the internet and nothing else: no LAN (the router,
  # the desktop and laptop), no tailnet, no other VM bridge, no link-local.
  # Its own bridge isn't forwarded, so the 10/8 rule doesn't cut it off from
  # the host's DNS. A drop here wins over Incus's own accepts in its table.
  networking.nftables.tables.vm-isolation = {
    family = "inet";
    content = ''
      chain forward {
        type filter hook forward priority filter - 1; policy accept;
        iifname "claudebr0" ip daddr { 10.0.0.0/8, 172.16.0.0/12, 192.168.0.0/16, 100.64.0.0/10, 169.254.0.0/16 } drop
      }
      # Traffic for the host's other addresses (10.10.10.1 on incusbr0, the
      # LAN and tailnet IPs) is input, not forward, and the firewall's
      # per-interface DNS opening would let it through. Only the bridge's own
      # address, plus DHCP broadcasts, may be reached.
      chain input {
        type filter hook input priority filter - 1; policy accept;
        iifname "claudebr0" ip daddr != { 10.10.20.1, 255.255.255.255 } drop
      }
    '';
  };

  # Manage Incus without sudo. incus-admin is root-equivalent on this host.
  users.users.john.extraGroups = [ "incus-admin" ];

  # To clone this repo here and rebuild in place (`nup`).
  programs.git.enable = true;

  # First installed with 26.05. Never change on upgrades.
  system.stateVersion = "26.05";
}
