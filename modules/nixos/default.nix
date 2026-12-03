# System configuration shared by every host, headless ones included. The
# graphical session and the apps around it are in workstation.nix, which a
# host imports from its own default.nix.
{
  imports = [
    ./boot.nix
    ./locale.nix
    ./networking.nix
    ./nix-ld.nix
    ./nix.nix
    ./users.nix
  ];
}
