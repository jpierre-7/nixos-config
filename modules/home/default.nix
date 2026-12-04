# Home Manager configuration shared by every host, headless ones included.
# Everything for the graphical session is in workstation.nix, which
# modules/nixos/workstation.nix adds.
{
  imports = [
    ./shell.nix
  ];
}
