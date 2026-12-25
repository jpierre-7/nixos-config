# Sons of the Forest

Researched against the 2025-10-03 "Unity security update", build 20228174. The 19-mod
`host` selection loaded and ran here on that build (2026-12-24). Friends joining it, with or without
mods, hasn't been confirmed.

## App id and roots

- App id `1326470`; install `~/.local/share/Steam/steamapps/common/Sons Of The Forest`; prefix
  `~/.local/share/Steam/steamapps/compatdata/1326470`. Unity 2022.2.16, IL2CPP.
- Roots: `version.dll`, `doorstop_config.ini`, `_Redloader`, `Mods`, `UserData`.
- An archive usually holds `Mods/<Mod>.dll` and `Mods/<Mod>/manifest.json`. One without the `Mods`
  folder (Drag Blueprints) needs `to = "Mods"`.

## Loader and its launch

- RedLoader 0.8.6 (`ToniMacaroni/RedLoader`), under Proton with `dllOverrides.version = "n,b"`.
  Never add BepInEx beside it.
- A selection's first launch downloads Unity libraries from `unity.bepinex.dev` and generates
  `_Redloader/Game`: slow, and it needs the network. So does the first after a game update.
- It works here under Proton. Reports elsewhere are mixed (RedLoader issue #39). To tell a loader
  problem from a mod's, build a selection with one small mod.

## Where settings live

- Install dir, so the selection's upper: `UserData/*.cfg` (TOML, `[Category]` then `key = value`),
  the loader's own in `UserData/_Redloader.cfg`. In game: the Mods tab of the main or pause menu.
- Log: `_Redloader/Latest.log` in the selection's upper.
- Prefix `drive_c/users/steamuser/AppData/LocalLow/Endnight/SonsOfTheForest/`: `Saves/<steamid>/`
  (`MultiplayerClient` is a guest's character), `SonsGameSettings.cfg`, `Player.log`.
- `Saves/<steamid>/Multiplayer` holds worlds hosted from this PC, and is what the user plays.
- Each selection owns its `Saves` folder, since Bring the Printer writes its structures into worlds.
  One world joined from two selections has two characters.
- A mod made with `CreateCategory` instead of `CreateFileCategory` keeps its options in `_Redloader.cfg`.

## Sides

- `client`: UI, controls, the player's own animations. RedLoader's source has no check of the other
  players' mods.
- `server`: runs where the world does, the host in peer-to-peer. A client copy only changes what
  that player sees: PrefabRepair raises a local health number.
- `shared`: anything the site marks `requiresAllPlayers`.
- "Works in multiplayer" on a page often means hosting. Look in the decompiled DLL
  (`ilspycmd` from nixpkgs) for `BoltNetwork` and Bolt events: a mod that changes the world with
  neither isn't safe for a guest.

## Sources

- `sotf-mods.com` is the main one. `https://api.sotf-mods.com/api/mods?page=N&limit=100` lists every
  mod with `modSide`, `requiresAllPlayers` and `lastReleasedAt`.
  Fetch with `mod fetch https://sotf-mods.com/mods/<author>/<mod>/download/<version> --name <mod>-<version>.zip`,
  then cut `page` back to the mod's page. `mod info` and `mod outdated` don't read this site:
  compare versions through the API.
- Nexus domain `sonsoftheforest`. No Steam Workshop.

## Quirks

- A clean `Latest.log` still holds four interop lines: `Baselib_ErrorState` unsupported, `Failed to
  restore 2 fields`, `674 methods`, and `1094 failed` in the unstrip statistics. Expect one `Loaded
  mod` line per mod, some with a blank name.
- Prefab Repair logs one `HarmonyException` on `ApplyGoldPlating` at startup; it stops that mod's
  gold-plating hook only.
- Log Sled Auto Pickup logs a `NullReferenceException` in `PostfixDisconnectPlayer` twice when a
  session ends (seen here).
- Modern UI is marked `requiresAllPlayers`, but its page says only the shared map needs that, and its
  DLL has no join check. The host does broadcast its map packets to every client, a player without
  mods included: untested, so the first suspect if such a player drops.
- Anim and Cutscene Control ships with every skip off; the list's settings file turns on all but
  building. It applies its eating and bag-opening skips only once its settings panel
  has been closed in that session; crafting and first-look skips apply on spawn.
