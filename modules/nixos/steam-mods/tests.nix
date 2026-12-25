# Checks select.nix against a small made-up list: requirements come along, holds
# drop a mod and what needs it, and a list that would break a world won't build.
{ lib, runCommand }:
let
  select = import ./select.nix { inherit lib; };
  mod =
    attrs:
    {
      hash = "h";
      side = "client";
      type = "qol";
    }
    // attrs;
  mods = {
    loader = mod { type = "library"; };
    unused = mod { type = "library"; };
    ui = mod { requires = [ "loader" ]; };
    world = mod {
      side = "server";
      type = "content";
    };
  };
  run =
    args:
    select (
      {
        game = "test";
        name = "sel";
        build = "1";
        paused = false;
        inherit mods;
        selection = {
          sides = [ "client" ];
          types = [ "qol" ];
        };
      }
      // args
    );
  keys = args: lib.sort lib.lessThan (map (m: m.key) (run args).mods);
  fails = args: !(builtins.tryEval (builtins.deepSeq (run args).mods true)).success;
  hold = hash: {
    inherit hash;
    why = "broken";
  };
  held = ui: {
    mods = mods // {
      ui = mods.ui // ui;
    };
  };
  results = {
    requirements-come-along =
      keys { } == [
        "loader"
        "ui"
      ];
    hold-drops-the-mod =
      keys (held {
        hold = hold "h";
      }) == [ ];
    held-library-drops-its-dependents =
      keys {
        mods = mods // {
          loader = mods.loader // {
            hold = hold "h";
          };
        };
      } == [ ];
    stale-hold-lapses-with-a-warning =
      let
        args = held { hold = hold "old"; };
      in
      keys args == [
        "loader"
        "ui"
      ]
      && lib.length (run args).warnings == 1;
    missing-requirement-fails = fails (held {
      requires = [ "gone" ];
    });
    holding-a-permanent-mod-fails = fails (held {
      hold = hold "h";
      permanent = "items";
    });
    paused-keeps-the-permanent-mod =
      keys (
        held {
          hold = hold "h";
          permanent = "items";
        }
        // {
          paused = true;
        }
      ) == [
        "loader"
        "ui"
      ];
    wrong-side-requirement-fails = fails (held {
      requires = [ "world" ];
    });
  };
  failed = lib.attrNames (lib.filterAttrs (_: ok: !ok) results);
in
assert lib.assertMsg (failed == [ ]) "steam-mods: failed ${toString failed}";
runCommand "steam-mods-check" { } "touch $out"
