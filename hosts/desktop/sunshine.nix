# Sunshine: streams this desktop to Moonlight on the laptop (hosts/laptop), over
# the tailnet only. Setup by hand and use from away are in the README.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Sunshine's other ports are fixed offsets from this one.
  port = config.services.sunshine.settings.port;
  videoPort = port + 9;

  niri = lib.getExe config.programs.niri.package;
  # The G9. Its normal mode has to match niri-outputs.kdl.
  output = "DP-3";
  normalMode = "5120x1440@240.000";

  # xwayland-satellite 0.8.3 keeps the 16:9 mode list after the G9 goes back, so
  # X apps (Proton games) top out at 2560 wide. niri starts a fresh one on the
  # next X client; this closes every X app, Steam included.
  restoreMode = pkgs.writeShellScript "sunshine-restore-mode" ''
    ${niri} msg output ${output} mode ${normalMode}
    ${pkgs.procps}/bin/pkill -f '^xwayland-satellite '
  '';

  # Two things on this machine get in the way of a stream, and Sunshine has no
  # hook for "client connected" (an app's prep-cmd doesn't run on a reconnect,
  # and its undo waits until the app is quit, not until the stream ends). So this
  # watches the video port, which Sunshine binds only while a client streams.
  #
  # - Idle: a controller isn't input to niri, so ten minutes of playing with one
  #   started the screensaver and then locked the session. Noctalia holds its
  #   idle timers (modules/home/noctalia.nix) while logind has an idle inhibitor.
  # - Lan Mouse: the streamed cursor would cross the bottom edge to the laptop,
  #   which sends it back here through Moonlight. The edge goes off, and is
  #   checked each round because lock-sync and Mod+M turn it back on. Afterwards
  #   a restarted lock-sync sets it from the laptop's next lock state
  #   (modules/home/lan-mouse.nix).
  stream-guard = pkgs.writeShellApplication {
    name = "sunshine-stream-guard";
    runtimeInputs = with pkgs; [
      coreutils
      gnugrep
      iproute2
      lan-mouse
      systemd
    ];
    text = ''
      inhibitor=
      while true; do
        if [[ -n $(ss -Huln 'sport = :${toString videoPort}') ]]; then
          if [[ -z $inhibitor ]]; then
            systemd-inhibit --what=idle --who=Sunshine --why="Streaming to Moonlight" sleep infinity &
            inhibitor=$!
            echo "stream started"
          fi
          if lan-mouse cli list | grep -q 'active: true'; then
            lan-mouse cli deactivate 0 || true
          fi
        elif [[ -n $inhibitor ]]; then
          kill "$inhibitor" || true
          wait "$inhibitor" || true
          inhibitor=
          systemctl --user restart lan-mouse-lock-sync.service || true
          echo "stream ended"
        fi
        sleep 2
      done
    '';
  };
in
{
  services.sunshine = {
    enable = true;
    # Opens the ports on every interface; they're opened on tailscale0 below.
    openFirewall = false;
    # Setting anything here makes the web UI read-only for settings and apps. It
    # still does the login and pairing, whose state is in ~/.config/sunshine.
    settings = {
      # niri's wlr-screencopy. It needs no CAP_SYS_ADMIN (KMS capture does),
      # shows the lock screen, and works with the monitors off. Named so a
      # failure doesn't fall back to the portal, whose prompt nobody is there
      # to answer.
      capture = "wlr";
      output_name = output;
      # The web UI answers this machine only. Its port stays closed as well.
      origin_web_ui_allowed = "pc";
      # Never ask the router to forward ports.
      upnp = "disabled";
    };
    applications.apps = [
      {
        name = "Desktop";
        image-path = "desktop.png";
      }
      {
        # The 32:9 picture is a thin band on the laptop's screen, so this one
        # puts the G9 in a 16:9 mode until the app is quit.
        name = "Desktop 16:9";
        image-path = "desktop.png";
        prep-cmd = [
          {
            do = "${niri} msg output ${output} mode 2560x1440";
            undo = "${restoreMode}";
          }
        ];
      }
    ];
  };

  # Only the tailnet, like Lan Mouse in modules/nixos/workstation.nix. The web UI
  # (port + 1) is left out: pairing happens at this machine or over an SSH tunnel.
  networking.firewall.interfaces.tailscale0 = {
    allowedTCPPorts = [
      (port - 5) # HTTPS: app list, launch
      port # HTTP: pairing
      (port + 21) # RTSP: stream setup
    ];
    allowedUDPPorts = [
      videoPort
      (port + 10) # control and input
      (port + 11) # audio
    ];
  };

  # The Sunshine module turns mDNS publishing on, which would announce this
  # machine on the LAN, where its ports are closed. Printer discovery
  # (modules/nixos/printing.nix) doesn't need it.
  services.avahi.publish.enable = false;

  # For virtual DualSense/DualShock controllers. The package ships this as a
  # modules-load.d file, which NixOS doesn't read.
  boot.kernelModules = [ "uhid" ];

  home-manager.users.john.systemd.user.services.sunshine-stream-guard = {
    Unit = {
      Description = "Hold off the idle lock and Lan Mouse's edge while Sunshine streams";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.getExe stream-guard;
      Restart = "always";
      RestartSec = 2;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
