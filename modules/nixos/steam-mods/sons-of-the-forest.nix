# Mod list for Sons of the Forest (format: README.md here); entries are what `mod fetch` prints, plus side, type, requires and where they land.
{
  appId = "1326470";
  title = "Sons of the Forest";
  install = "Sons Of The Forest";
  # The 2025-10-03 "Unity security update"; another installed buildid launches vanilla.
  build = "20228174";
  # RedLoader starts as a proxy version.dll, which Wine would take from its builtins.
  app.dllOverrides.version = "n,b";
  roots = [
    "version.dll"
    "doorstop_config.ini"
    "_Redloader"
    "Mods"
    "UserData"
  ];

  # Mod settings, kept when a stale writable dir is cleared and backed up.
  settings = [ "UserData/*.cfg" ];
  config = [
    "drive_c/users/steamuser/AppData/LocalLow/Endnight/SonsOfTheForest/SonsGameSettings.cfg"
  ];
  # Each selection keeps its own saves, so a world with Bring the Printer's structures is never opened without it.
  owned = [
    {
      "in" = "prefix";
      path = "drive_c/users/steamuser/AppData/LocalLow/Endnight/SonsOfTheForest/Saves";
      save = true;
    }
  ];

  default = "host";
  selections =
    let
      types = [
        "visual"
        "performance"
        "qol"
        "fix"
      ];
    in
    {
      # Hosting the modded world: the friends list plus the mods that run where the world does.
      host = {
        inherit types;
        sides = [
          "client"
          "shared"
          "server"
        ];
        playthrough = "friends";
      };
      solo = {
        inherit types;
        sides = [
          "client"
          "shared"
          "server"
        ];
        playthrough = "solo";
      };
      # Joining an unmodded world.
      online = {
        inherit types;
        sides = [ "client" ];
      };
      # Joining a friend who hosts with the same mods; the host also runs the server ones.
      friends = {
        inherit types;
        sides = [
          "client"
          "shared"
        ];
        playthrough = "friends";
      };
    };

  mods = {
    redloader = {
      name = "Redloader.zip";
      hash = "sha256-FCm+4v5qWxuCuwakR3YrCen68HcTiWb7/mXGhxI/1Os=";
      url = "https://github.com/ToniMacaroni/RedLoader/releases/download/0.8.6/Redloader.zip";
      page = "https://github.com/ToniMacaroni/RedLoader/releases/tag/0.8.6";
      side = "client";
      type = "library";
      test = {
        hash = "sha256-FCm+4v5qWxuCuwakR3YrCen68HcTiWb7/mXGhxI/1Os=";
        build = "20228174";
        played = true;
      };
    };
    # 2D bag with search and crafting on the inventory key; client-only per its author.
    quick-inventory = {
      name = "quick-inventory-1.0.8.zip";
      hash = "sha256-15bIuROPZqQEPvRDPtPT54+g4p14xbVGd3ovhJcliYE=";
      url = "https://sotf-mods.com/mods/shokocc/quick-inventory/download/1.0.8";
      page = "https://sotf-mods.com/mods/shokocc/quick-inventory";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      test = {
        hash = "sha256-15bIuROPZqQEPvRDPtPT54+g4p14xbVGd3ovhJcliYE=";
        build = "20228174";
        played = false;
      };
    };
    # Mouse wheel switches number-key items; client-only per its author.
    dynamic-hotbar = {
      name = "dynamic-hotbar-1.1.0.zip";
      hash = "sha256-h5FWUSrr3+wEMzdy5l2+YM5ApUZOsPSx91MqtRduUUE=";
      url = "https://sotf-mods.com/mods/shokocc/dynamic-hotbar/download/1.1.0";
      page = "https://sotf-mods.com/mods/shokocc/dynamic-hotbar";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      test = {
        hash = "sha256-h5FWUSrr3+wEMzdy5l2+YM5ApUZOsPSx91MqtRduUUE=";
        build = "20228174";
        played = false;
      };
    };
    # Skips the player's own eating, bag, crafting and first-pickup animations.
    anim-and-cutscene-control = {
      name = "anim-and-cutscene-control-1.0.0.zip";
      hash = "sha256-lum4eRfbtmgKFfucK/6rtr57DTYh+PXCaf05O87YrOI=";
      url = "https://sotf-mods.com/mods/tonimacaroni/animandcutscenecontrol/download/1.0.0";
      page = "https://sotf-mods.com/mods/tonimacaroni/animandcutscenecontrol";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      test = {
        hash = "sha256-lum4eRfbtmgKFfucK/6rtr57DTYh+PXCaf05O87YrOI=";
        build = "20228174";
        played = false;
      };
    };
    # Its switches are all off by default; this turns on every one but building.
    anim-and-cutscene-control-settings = {
      name = "AnimAndCutsceneControl.cfg";
      hash = "sha256-bA7Gp/pzAzcY9RIv8+M0fmDwPjzGGT1LDn5tQOIAJAs=";
      side = "client";
      type = "qol";
      requires = [ "anim-and-cutscene-control" ];
      to = "UserData";
    };
    # A pushed log sled loads the logs or stones it touches; asks the host to remove each one.
    log-sled-auto-pickup = {
      name = "log-sled-auto-pickup-1.0.0.zip";
      hash = "sha256-ASSdHaX4lqeMDArsKHfd1arqna+Hy1JEEEsIe9lafPk=";
      url = "https://sotf-mods.com/mods/smokyace/logsledautopickup/download/1.0.0";
      page = "https://sotf-mods.com/mods/smokyace/logsledautopickup";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      test = {
        hash = "sha256-ASSdHaX4lqeMDArsKHfd1arqna+Hy1JEEEsIe9lafPk=";
        build = "20228174";
        played = false;
      };
    };
    # Left Alt + wheel picks the snap point of a held log, stick or rock.
    snap-point-selector = {
      name = "snap-point-selector-1.0.0.zip";
      hash = "sha256-Tl9ETG7W6G4TpUaabACSmJsvAM0EIpYxAwxM3YIsTPE=";
      url = "https://sotf-mods.com/mods/bonne/snappointselectormod/download/1.0.0";
      page = "https://sotf-mods.com/mods/bonne/snappointselectormod";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      test = {
        hash = "sha256-Tl9ETG7W6G4TpUaabACSmJsvAM0EIpYxAwxM3YIsTPE=";
        build = "20228174";
        played = false;
      };
    };
    # Loaded and total ammo of the held weapon.
    ammo-ui = {
      name = "ammo-ui-1.1.2.zip";
      hash = "sha256-msfwtBf7txdoDzzpaJbG5rkXhNorhvONZ+oNlxQBkq8=";
      url = "https://sotf-mods.com/mods/imaxel/ammoui/download/1.1.2";
      page = "https://sotf-mods.com/mods/imaxel/ammoui";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      test = {
        hash = "sha256-msfwtBf7txdoDzzpaJbG5rkXhNorhvONZ+oNlxQBkq8=";
        build = "20228174";
        played = false;
      };
    };
    # Lifts the frame cap and idle waits of the loading screen only.
    optifine = {
      name = "optifine-1.1.0.zip";
      hash = "sha256-oy9rj300rz+ZGr8S7LmpaGaVwoofSNqarRwypTHtKsc=";
      url = "https://sotf-mods.com/mods/shokocc/optifine/download/1.1.0";
      page = "https://sotf-mods.com/mods/shokocc/optifine";
      side = "client";
      type = "performance";
      requires = [ "redloader" ];
      test = {
        hash = "sha256-oy9rj300rz+ZGr8S7LmpaGaVwoofSNqarRwypTHtKsc=";
        build = "20228174";
        played = false;
      };
    };
    # Keeps one player appearance across joins, F9 to change.
    character-select = {
      name = "character-select-1.1.1.zip";
      hash = "sha256-tvR85e1FDFmRagREwj8l3sZT0L4ZM9IK1zPvMLhogt0=";
      url = "https://sotf-mods.com/mods/justinoros/character-select/download/1.1.1";
      page = "https://sotf-mods.com/mods/justinoros/character-select";
      side = "client";
      type = "visual";
      requires = [ "redloader" ];
      test = {
        hash = "sha256-tvR85e1FDFmRagREwj8l3sZT0L4ZM9IK1zPvMLhogt0=";
        build = "20228174";
        played = false;
      };
    };
    # Leaves an item in the world when the bag is full of it; multiplayer unverified by its author.
    no-full-pickup = {
      name = "no-full-pickup-0.1.3.zip";
      hash = "sha256-6WW9ZZRZhyFe2VDscjaAimG+VnuaUXxCh+1BJB1MRLc=";
      url = "https://sotf-mods.com/mods/ibrahimmods/no-full-pickup/download/0.1.3";
      page = "https://sotf-mods.com/mods/ibrahimmods/no-full-pickup";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
    };
    # Colours damaged log structures by their health.
    structure-damage-viewer = {
      name = "structure-damage-viewer-1.0.2.zip";
      hash = "sha256-gXnFU0/bYpzQqIDrlhSsT1eBR1YRxP3YZENhe9gy80k=";
      url = "https://sotf-mods.com/mods/smokyace/structuredamageviewer/download/1.0.2";
      page = "https://sotf-mods.com/mods/smokyace/structuredamageviewer";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      playthrough = [
        "solo"
        "friends"
      ];
    };
    # Colours only with the repair tool in hand; the mod keeps its options in the loader's file, which adds its own defaults.
    structure-damage-viewer-settings = {
      name = "_Redloader.cfg";
      hash = "sha256-/gU09wILuNdWCsvQDn1HkB5SkDgsJA/TxZ90ZhNrw/g=";
      side = "client";
      type = "qol";
      requires = [ "structure-damage-viewer" ];
      playthrough = [
        "solo"
        "friends"
      ];
      to = "UserData";
    };
    # Knight V goes in the bag; reported gone after a reload with it still there.
    knight-v-carry = {
      name = "knight-v-carry-1.0.0.zip";
      hash = "sha256-xTudCwy51SJTpTWHqpMJ+4ahob2/hvaxqcnBcx3lC84=";
      url = "https://sotf-mods.com/mods/aedev/knightvcarry/download/1.0.0";
      page = "https://sotf-mods.com/mods/aedev/knightvcarry";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      playthrough = [
        "solo"
        "friends"
      ];
    };
    # Tree of 59 goals per world, on Y.
    progress-tree = {
      name = "progress-tree-1.0.0.zip";
      hash = "sha256-6xGzXA6ijIHUGrVHBFUDkof04zRdGq1V5gqPa52WdLg=";
      url = "https://sotf-mods.com/mods/edwingg/progress-tree/download/1.0.0";
      page = "https://sotf-mods.com/mods/edwingg/progress-tree";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      playthrough = [
        "solo"
        "friends"
      ];
    };
    # Location hints off: they spoil a first playthrough.
    progress-tree-settings = {
      name = "ProgressTree.cfg";
      hash = "sha256-B+fEubZ3Odi31IMT/Xeggt8nPTYMMz8bmQFoyREjIAg=";
      side = "client";
      type = "qol";
      requires = [ "progress-tree" ];
      playthrough = [
        "solo"
        "friends"
      ];
      to = "UserData";
    };
    # Santa hats on cannibals, on this screen only; root leaves out the archive's README.
    cannibal-christmas-hats = {
      name = "cannibal-christmas-hats-0.3.0.zip";
      hash = "sha256-6+G0eomehB2QLiJwXGLS7wyjXr+EylbXBl+rHAAKkEM=";
      url = "https://sotf-mods.com/mods/bruceironsteam/cannibal-christmas-hats/download/0.3.0";
      page = "https://sotf-mods.com/mods/bruceironsteam/cannibal-christmas-hats";
      side = "client";
      type = "visual";
      requires = [ "redloader" ];
      root = "Mods";
      to = "Mods";
    };
    # Health returns while fed, watered, warm and well, and fully on waking.
    immersive-health-regen = {
      name = "immersive-health-regen-1.0.1.zip";
      hash = "sha256-4EyPIdNdas5PAqSohWGhfD9Qv+bfuY86V7XAlb54B6E=";
      url = "https://sotf-mods.com/mods/corus/immersivehealthregen/download/1.0.1";
      page = "https://sotf-mods.com/mods/corus/immersivehealthregen";
      side = "client";
      type = "qol";
      requires = [ "redloader" ];
      playthrough = [ "solo" ];
    };
    # 1 health per 10 s, not per second, and none while sick or cold, both of which it allows by default.
    immersive-health-regen-settings = {
      name = "ImmersiveHealthRegen.cfg";
      hash = "sha256-56xyPmyBbzPwzBvLUYCDTI4Ltkdy7ZLhcmQEdENDnKU=";
      side = "client";
      type = "qol";
      requires = [ "immersive-health-regen" ];
      playthrough = [ "solo" ];
      to = "UserData";
    };
    # Health bars over visible enemies; a guest sees them only if the host has it.
    enemy-health-bars = {
      name = "enemy-health-bars-1.0.1.zip";
      hash = "sha256-I11tIzVjq/dSewLdK0ngWTPXEOyEMnWRIr9J7sDqY7w=";
      url = "https://sotf-mods.com/mods/edwingg/enemy-health-bars/download/1.0.1";
      page = "https://sotf-mods.com/mods/edwingg/enemy-health-bars";
      side = "shared";
      type = "qol";
      requires = [ "redloader" ];
    };
    # Bars only after someone hits the enemy.
    enemy-health-bars-settings = {
      name = "EnemyHealthBars.cfg";
      hash = "sha256-IFGw0sP3sJwqTFEkAMSCeNYzxPtKcsSdpL4hHjNl5x8=";
      side = "shared";
      type = "qol";
      requires = [ "enemy-health-bars" ];
      to = "UserData";
    };
    # Rebuild a bunker 3D printer at the base. Solo only: every player would need it, and one in the group can't install mods.
    bring-the-printer = {
      name = "bring-the-printer-1.4.12.zip";
      hash = "sha256-OEaGb1zZze+AYGQpC1iwd8LL4blu++eUHBOu5ENj0s8=";
      url = "https://sotf-mods.com/mods/shokocc/bring-the-printer/download/1.4.12";
      page = "https://sotf-mods.com/mods/shokocc/bring-the-printer";
      side = "shared";
      type = "content";
      requires = [ "redloader" ];
      playthrough = [ "solo" ];
      permanent = "the rebuilt printers, laptops and printer parts";
    };
    # Who went down, why and where.
    rescue-alert = {
      name = "rescue-alert-1.1.0.zip";
      hash = "sha256-cJ57KNCS8UEAtmKWvsXGmbEuprFhHXgoxX78JsYbj9s=";
      url = "https://sotf-mods.com/mods/edwingg/rescue-alert/download/1.1.0";
      page = "https://sotf-mods.com/mods/edwingg/rescue-alert";
      side = "shared";
      type = "qol";
      requires = [ "redloader" ];
      playthrough = [ "friends" ];
    };
    # No protection, stamina or food after a revive: those change the difficulty.
    rescue-alert-settings = {
      name = "RescueAlert.cfg";
      hash = "sha256-acoP+LJBfXNOU6YH3Vxti/vFuqDykxPULqAKQQe+/NM=";
      side = "shared";
      type = "qol";
      requires = [ "rescue-alert" ];
      playthrough = [ "friends" ];
      to = "UserData";
    };
    # New menus, 3D map and minimap. Solo only: a host sends its map packets to every guest, and one in the group can't install mods.
    modern-ui = {
      name = "modern-ui-2.1.0.zip";
      hash = "sha256-ky8sgf5jmHzYk7e4/G4JmngAc7wAr3oXhm+us8ZR+xs=";
      url = "https://sotf-mods.com/mods/shokocc/minimap/download/2.1.0";
      page = "https://sotf-mods.com/mods/shokocc/minimap";
      side = "shared";
      type = "qol";
      requires = [ "redloader" ];
      playthrough = [ "solo" ];
    };
    # The repair tool fixes blueprint-book structures too; counts only for the hits of the player whose machine runs the world.
    prefab-repair = {
      name = "prefab-repair-1.0.0.zip";
      hash = "sha256-64BOBz6x6HST2jtvQp3Bmq2VxfRdNN6oLmR76ZVD8l0=";
      url = "https://sotf-mods.com/mods/glad0s/prefabrepair/download/1.0.0";
      page = "https://sotf-mods.com/mods/glad0s/prefabrepair";
      side = "server";
      type = "qol";
      requires = [ "redloader" ];
    };
    # Blocks the burning effect on Kelvin.
    kelvin-fireproof = {
      name = "kelvin-fireproof-1.1.0.zip";
      hash = "sha256-14362vzWptgaRkKATJ40FNMBW7UeWa6QBc4/DQqor+Y=";
      url = "https://sotf-mods.com/mods/gasbandit/kelvin-fireproof/download/1.1.0";
      page = "https://sotf-mods.com/mods/gasbandit/kelvin-fireproof";
      side = "server";
      type = "qol";
      requires = [ "redloader" ];
    };
    # F5 saves to one slot of its own; a guest's world isn't saved by it.
    quicksave = {
      name = "quicksave-1.1.0.zip";
      hash = "sha256-i7jwVOfPvzjATozqA+LyiC6znFGwwCanfVdfm6iKz84=";
      url = "https://sotf-mods.com/mods/sknthelisper/quicksave/download/1.1.0";
      page = "https://sotf-mods.com/mods/sknthelisper/quicksave";
      side = "server";
      type = "qol";
      requires = [ "redloader" ];
      root = "mods";
      to = "Mods";
    };
  };
}
