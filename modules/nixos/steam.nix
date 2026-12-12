{ pkgs, ... }:
{
  # Steam, through the NixOS module rather than a bare package: it adds the
  # 32-bit Mesa drivers (hardware.graphics.enable32Bit) and the udev rules for
  # Steam's controllers, which games and Big Picture need.
  programs.steam.enable = true;
  # GE-Proton ships Wine's Wayland driver (PROTON_ENABLE_WAYLAND=1); Proton
  # Experimental 11 doesn't, so through XWayland games see the 5120-wide
  # ultrawide as 2560 (README, "Ultrawide fixes"). Shows up in Steam's
  # Compatibility list as "GE-Proton".
  programs.steam.extraCompatPackages = [ pkgs.proton-ge-bin ];
}
