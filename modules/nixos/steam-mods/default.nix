# Steam game mods as Nix: each game's mod list, one tree of files per mod
# selection, laid over the untouched install dir with a bwrap overlay at launch.
# README.md here has the list format and the reasons. Adapted from
# HefKer/nixos-config.
{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.steamMods;
  home = config.users.users.john.home;

  lists = {
    cyberpunk-2077 = import ./cyberpunk-2077.nix;
    sons-of-the-forest = import ./sons-of-the-forest.nix;
  };

  select = import ./select.nix { inherit lib; };
  tree = pkgs.callPackage ./tree.nix {
    file = pkgs.callPackage ../../../pkgs/mod/file.nix { };
  };

  script =
    name: file:
    pkgs.writeShellApplication {
      inherit name;
      runtimeInputs = with pkgs; [
        bubblewrap
        coreutils
        findutils
        gnugrep
        gnutar
        jq
        libnotify
        zstd
      ];
      text = builtins.readFile file;
    };
  launch = script "mods-launch" ./launch.sh;
  backup = script "mods-backup" ./backup.sh;
  # Rendered at a fixed 80 columns, which the niri rule for app-id mods-keys fits: the pty still has its initial size here, so its width can't be asked for.
  showKeys = pkgs.writeShellApplication {
    name = "mods-keys";
    runtimeInputs = with pkgs; [
      glow
      less
    ];
    text = ''
      if [ ! -e "$1" ]; then
        printf '\n  No mod cheat sheet for this game yet, this file is missing:\n  %s\n\n  Any key closes.' "$1"
        read -rsn1
        exit 0
      fi
      sheet=$(CLICOLOR_FORCE=1 glow -s dark -w 80 "$1")
      LESS="" less -R -Ps'q closes, / searches' <<<"$sheet"
    '';
  };

  # The keys a mod list must set; with the optional ones in build's defaults, any other key fails eval instead of being ignored.
  required = [
    "appId"
    "title"
    "install"
    "build"
    "roots"
    "default"
    "selections"
    "mods"
  ];

  build =
    game: list:
    let
      defaults = {
        settings = [ ];
        owned = [ ];
        # Selections launched vanilla, each with the reason, while the others keep their mods.
        paused = { };
        state = _: [ ];
        # Game config: globs under the prefix's pfx/ for the game's own settings, shared by every selection and only backed up.
        config = [ ];
        # steam-config-nix settings the mods need, e.g. a loader's DLL override.
        app = { };
        # The game's .exe in the install dir, for a game added to Steam as a non-Steam shortcut: appId is then the shortcut's id.
        exe = null;
      };
      l = defaults // list;
      unknown = lib.subtractLists (required ++ lib.attrNames defaults) (lib.attrNames list);
      picked = lib.mapAttrs (
        name: selection:
        select {
          inherit game name selection;
          inherit (l) build mods;
          paused = l.paused ? ${name};
        }
      ) l.selections;
      json = pkgs.writeText "mods-${game}.json" (
        builtins.toJSON {
          inherit game;
          inherit (l)
            appId
            config
            title
            build
            exe
            default
            paused
            ;
          inherit (cfg) library;
          install = "${cfg.library}/common/${l.install}";
          base = "${cfg.dir}/overlay/${game}";
          prefix = "${cfg.library}/compatdata/${l.appId}";
          selections = lib.mapAttrs (
            name: p:
            tree {
              inherit game name;
              inherit (l) roots;
              inherit (p) mods;
            }
          ) picked;
          # Mod settings: the game's globs plus each entry's, relative to the install dir.
          settings = lib.unique (l.settings ++ lib.concatMap (m: m.settings or [ ]) (lib.attrValues l.mods));
          owned = map (
            o:
            {
              file = false;
              save = false;
            }
            // o
          ) l.owned;
          # Loader state each selection renders at launch: { in; path; text; } from its mods.
          state = lib.mapAttrs (
            _: p:
            map (s: {
              inherit (s) "in" path;
              source = pkgs.writeText "mods-${game}-state" s.text;
            }) (l.state p.mods)
          ) picked;
        }
      );
      entries = map (sel: {
        inherit sel;
        label = if sel == "vanilla" then "${l.title} (vanilla)" else "${l.title} (mods: ${sel})";
      }) (lib.attrNames l.selections ++ [ "vanilla" ]);
    in
    assert lib.assertMsg (unknown == [ ]) "mods.${game}: unknown keys ${toString unknown}";
    assert lib.assertMsg (
      l.selections ? ${l.default}
    ) "mods.${game}: default ${l.default} isn't a selection";
    assert lib.assertMsg (
      !l.selections ? vanilla
    ) "mods.${game}: vanilla is the launch without mods, not a selection name";
    assert lib.assertMsg (lib.all (s: l.selections ? ${s} && l.paused.${s} != "") (
      lib.attrNames l.paused
    )) "mods.${game}: paused gives a selection the reason it waits";
    assert lib.assertMsg (lib.all (
      o:
      lib.elem o."in" [
        "prefix"
        "home"
      ]
    ) l.owned) "mods.${game}: an owned path is in prefix or home";
    assert lib.assertMsg (lib.all
      (
        p:
        lib.all (s: lib.any (o: o."in" == s."in" && lib.hasPrefix "${o.path}/" "${s.path}/") l.owned) (
          l.state p.mods
        )
      )
      (lib.attrValues picked)
    ) "mods.${game}: rendered loader state lies outside every owned path, so no launch would see it";
    {
      inherit json;
      warnings = lib.unique (lib.concatMap (p: p.warnings) (lib.attrValues picked));
      app =
        let
          settings = l.app // {
            preHook = ''
              wrappers=(${lib.getExe launch} ${json} "''${wrappers[@]}")
            '';
          };
        in
        if l.exe == null then
          { apps.${l.appId} = settings; }
        else
          {
            # The id Steam gave the shortcut, so the patcher edits that one and the prefix and its saves stay.
            nonSteamApps.${l.title} = settings // {
              id = lib.toInt l.appId;
              target = "${cfg.library}/common/${l.install}/${l.exe}";
            };
          };
      desktop =
        map (
          e:
          pkgs.makeDesktopItem {
            name = "mods-${game}-${e.sel}";
            desktopName = e.label;
            exec = "mods-pick ${game} ${e.sel} --launch";
            icon = "steam_icon_${l.appId}";
            categories = [ "Game" ];
          }
        ) entries
        ++ [
          (pkgs.makeDesktopItem {
            name = "mods-keys-${game}";
            desktopName = "${l.title}: mod keys";
            exec = "wezterm start --always-new-process --class mods-keys -- ${lib.getExe showKeys} ${cfg.dir}/notes/${game}-keys.md";
            icon = "steam_icon_${l.appId}";
            categories = [ "Game" ];
          })
        ];
      pick = {
        # What steam://rungameid takes: a shortcut's is a longer number made from its id.
        appId =
          if l.exe == null then l.appId else config.programs.steam.config.nonSteamApps.${l.title}.steamRunId;
        selections = lib.attrNames l.selections;
      };
    };

  built = lib.mapAttrs build lists;

  # mods-pick GAME SELECTION [--ignore-build] [--launch]: the game's next launch within 5 minutes uses SELECTION; --launch first closes Steam if the patcher waits on it.
  pickCmd = pkgs.writeShellApplication {
    name = "mods-pick";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.procps
      pkgs.systemd
    ];
    text = ''
      games=${lib.escapeShellArg (builtins.toJSON (lib.mapAttrs (_: b: b.pick) built))}
      usage() { echo "usage: mods-pick GAME SELECTION|vanilla [--ignore-build] [--launch]; games and selections: $(jq -r 'to_entries[] | "\(.key): \(.value.selections | join(" "))"' <<<"$games" | paste -sd ';')" >&2; exit 2; }
      [ $# -ge 2 ] || usage
      game=$1 sel=$2 ignore="" launch=""
      shift 2
      for a; do
        case $a in
        --ignore-build) ignore="ignore-build" ;;
        --launch) launch=1 ;;
        *) usage ;;
        esac
      done
      app=$(jq -r --arg g "$game" --arg s "$sel" '.[$g] | select(. != null and ($s == "vanilla" or (.selections | index($s)))) | .appId' <<<"$games")
      [ -n "$app" ] || usage
      d=''${XDG_RUNTIME_DIR:-/run/user/$(id -u)}/mods
      mkdir -p "$d"
      printf '%s\n%s\n' "$sel" "$ignore" >"$d/$game.pick"
      echo "next launch of $game within 5 minutes: $sel''${ignore:+, build not checked}"
      [ -n "$launch" ] || exit 0
      # A rebuild that changed Steam's config leaves the patcher waiting for Steam to exit, so close Steam and let it write first, unless a game is running.
      patcher="steam-config-patcher@$(id -un).service"
      if [ "$(systemctl show -P ActiveState "$patcher")" = active ] && ! pgrep -u "$(id -u)" -f 'reaper.*SteamLaunch' >/dev/null; then
        echo "closing Steam so the patcher can apply the rebuild's config"
        steam -shutdown >/dev/null 2>&1 || true
        for _ in $(seq 120); do
          [ "$(systemctl show -P ActiveState "$patcher")" = active ] || break
          sleep 1
        done
      fi
      exec steam "steam://rungameid/$app"
    '';
  };
in
{
  imports = [ inputs.steam-config-nix.nixosModules.default ];

  options.steamMods = {
    dir = lib.mkOption {
      type = lib.types.str;
      default = "${home}/.local/share/mods";
      description = "Where `mod fetch` keeps its archive (archive/) and the Nix store roots for it (roots/), each modded game's overlay dirs (overlay/), settings and saves backups (backup/), and the notes and cheat sheets (notes/).";
    };
    library = lib.mkOption {
      type = lib.types.str;
      default = "${home}/.local/share/Steam/steamapps";
      description = "The Steam library's steamapps dir holding the modded games.";
    };
  };

  config = {
    # Writes the modded games' launch options into Steam's own config. Steam
    # rewrites those files when it exits, so the patcher waits for it to close.
    programs.steam.config = lib.mkMerge (
      [ { enable = true; } ] ++ lib.mapAttrsToList (_: b: b.app) built
    );
    warnings = lib.concatMap (b: b.warnings) (lib.attrValues built);
    environment.systemPackages = [
      pickCmd
      (pkgs.callPackage ../../../pkgs/mod {
        inherit (cfg) dir;
        # Only Nexus downloads need it, and it doesn't exist yet. To add it:
        # README, "Steam game mods".
        keyFile = "/run/agenix/nexus-api-key";
        # The checkout, so `mod outdated` sees an entry before the rebuild that deploys it.
        lists = "${home}/nixos-config/modules/nixos/steam-mods";
        nix = config.nix.package;
      })
    ]
    ++ lib.concatMap (b: b.desktop) (lib.attrValues built);

    systemd.user.services.mods-backup = {
      description = "Back up modded games' mod settings, saves and game config";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${lib.getExe backup} ${cfg.dir}/backup ${
          lib.concatMapStringsSep " " (b: "${b.json}") (lib.attrValues built)
        }";
      };
    };
    systemd.user.timers.mods-backup = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnCalendar = "daily";
        Persistent = true;
      };
    };
  };
}
