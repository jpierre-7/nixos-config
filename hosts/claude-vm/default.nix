# Claude dev VM: an Incus guest on the GMKtec where Claude Code runs with
# passwordless sudo and --dangerously-skip-permissions. Root inside the VM is
# not a boundary, so nothing here protects anything: the VM's network jail and
# snapshots live on the host (hosts/gmktec/default.nix), out of its reach, and
# its GitHub access is a bot account that can open PRs but not merge them
# (README, "Claude dev VM").
{
  lib,
  modulesPath,
  pkgs,
  ...
}:
{
  # Disk, bootloader, serial console and the incus-agent that `incus exec` uses.
  imports = [ (modulesPath + "/virtualisation/incus-virtual-machine.nix") ];
  nixpkgs.hostPlatform = "x86_64-linux";

  # The guest module boots with systemd-boot; the base's Limine is for real hardware.
  boot.loader.limine.enable = lib.mkForce false;

  # Kept off the tailnet: you reach it through the host (`incus exec`), and the
  # host firewall blocks it from tailnet addresses anyway.
  services.tailscale.enable = lib.mkForce false;

  # Claude runs as john and may do anything in here.
  security.sudo.wheelNeedsPassword = false;

  environment.systemPackages = with pkgs; [
    claude-code
    gh
    git
    tmux
  ];

  home-manager.users.john.programs.fish.shellAliases.claude = "claude --dangerously-skip-permissions";

  # First installed with 26.05. Never change on upgrades.
  system.stateVersion = "26.05";
}
