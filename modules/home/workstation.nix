# Home Manager side of modules/nixos/workstation.nix: the niri session, its
# apps, the editor and dev tools, on the desktop and laptop only.
{
  imports = [
    ./airpods.nix
    ./apps.nix
    ./backlog.nix
    ./bind-palette.nix
    ./claude.nix
    ./dev.nix
    ./dolphin.nix
    ./game-focus-watcher.nix
    ./herdr.nix
    ./kanata-keymap.nix
    ./lan-mouse.nix
    ./neovim.nix
    ./niri.nix
    ./noctalia.nix
    ./qutebrowser.nix
    ./call-overlay.nix
    ./repeat.nix
    ./screensaver.nix
    ./soundboard.nix
    ./syncthing.nix
    ./terminal.nix
    ./vicinae.nix
  ];
}
