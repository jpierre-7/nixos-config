{ lib, pkgs, ... }:
let
  kwriteconfig = "${pkgs.kdePackages.kconfig}/bin/kwriteconfig6";
in
{
  # File manager (replaced Nautilus); niri floats it (config.kdl). Its
  # closure already has kio-extras (thumbnails, MTP, SFTP) and the Breeze
  # icons, which it falls back to outside Plasma. Drives come from udisks
  # (enabled with gvfs in desktop.nix), and mounting one asks for the
  # password through Soteria there.
  home.packages = [ pkgs.kdePackages.dolphin ];

  # KDE's app cache is built from the XDG applications.menu, which only
  # Plasma installs. Without one, Dolphin's "Open With" list is empty and
  # double-clicking a file finds no app. The one here just lists every
  # installed .desktop file.
  xdg.configFile."menus/applications.menu".source = ../../config/menus/applications.menu;

  # Folders open in Dolphin. Same reason as the browser entries in apps.nix:
  # mimeapps.list stays writable, so this sets one entry instead of owning
  # the file through xdg.mimeApps.
  home.activation.defaultFileManager = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.xdg-utils}/bin/xdg-mime default org.kde.dolphin.desktop inode/directory
  '';

  # kdeglobals stays writable too: Noctalia's kcolorscheme template
  # (noctalia.nix) merges its colors into it, and KDE apps save their own
  # choices there. So these set single keys instead of linking the file.
  # - UiSettings/ColorScheme: outside Plasma, Dolphin picks Breeze Dark or
  #   Breeze from the system's dark setting, and neither is installed, so it
  #   came up in Qt's default palette. This selects Noctalia's scheme
  #   (~/.local/share/color-schemes/noctalia.colors) instead.
  # - General/TerminalApplication: "Open Terminal" (Shift+F4) looks for
  #   Konsole, which isn't installed. Dolphin starts the terminal in the open
  #   folder, but a bare `wezterm` goes to ~ anyway, hence `--cwd .`. Plain F4
  #   is Dolphin's built-in terminal panel, which only works with Konsole.
  home.activation.kdeglobals = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${kwriteconfig} --file kdeglobals --group UiSettings --key ColorScheme noctalia
    run ${kwriteconfig} --file kdeglobals --group General --key TerminalApplication "wezterm start --cwd ."
  '';
}
