# The one 1 TB NVMe: the ESP, an ext4 root for NixOS, and the rest as the ZFS
# pool `tank` that Incus keeps its VMs on (tank/incus), so VM snapshots are
# ZFS snapshots. `disko --mode destroy,format,mount` applies it at install
# (README, "GMKtec server").
#
# shortcut: host and VMs share one disk, so a disk failure loses both; when a
# second NVMe goes in the free M.2 slot, move tank there (zfs send) and add it
# here as its own disk.
{
  disko.devices = {
    disk.main = {
      type = "disk";
      # The only NVMe while the second slot is empty. Check with `lsblk` before
      # formatting once a second drive is in.
      device = "/dev/nvme0n1";
      content = {
        type = "gpt";
        partitions = {
          ESP = {
            size = "1G";
            type = "EF00";
            content = {
              type = "filesystem";
              format = "vfat";
              mountpoint = "/boot";
              mountOptions = [ "umask=0077" ];
            };
          };
          root = {
            size = "128G";
            content = {
              type = "filesystem";
              format = "ext4";
              mountpoint = "/";
            };
          };
          tank = {
            size = "100%";
            content = {
              type = "zfs";
              pool = "tank";
            };
          };
        };
      };
    };
    zpool.tank = {
      type = "zpool";
      options.ashift = "12";
      rootFsOptions = {
        compression = "zstd";
        mountpoint = "none";
      };
      # Incus wants an empty dataset and creates its own under it.
      datasets.incus = {
        type = "zfs_fs";
        options.mountpoint = "none";
      };
    };
  };
}
