# Cyberpunk 2077

Researched against patch 2.51 (exe 3.0.88.65183). RED4ext, redscript 0.5.32, ArchiveXL, TweakXL,
Codeware, Mod Settings and five QoL mods ran here on it with clean logs (2026-12-25, GE-Proton11-1),
without `TZ=UTC`. True First Person Camera and its DigitalVixen libraries ran
for two hours the same day.

## App id and roots

- Installed as a non-Steam shortcut: `appId` is the shortcut's id `2935926241`, and `exe` makes the
  build guard compare the `.exe`'s sha256. The store's app id is `1091500`, for patch news only.
- Install `~/.local/share/Steam/steamapps/common/Cyberpunk 2077`; prefix `compatdata/2935926241`.
- Roots: `bin/x64/winmm.dll`, `bin/x64/plugins`, `red4ext`, `engine`, `r6`, `archive/pc/mod`.

## Loader and its launch

- RED4ext, a proxy `winmm.dll` (`dllOverrides.winmm = "n,b"`), loads the native plugins. redscript
  compiles every `.reds` at launch: one mod with a script error stops all script mods.
- CET is the other loader (`version.dll`, needs its own override). Left out: open 2.51 crash reports,
  CyberEngineTweaks #1098, #1106, #1108.
- The prefix needs `d3dcompiler_47` and `vcrun2022`. protontricks fails here (no
  `appcache/appinfo.vdf`), so run winetricks inside `steam-run`, with `WINEPREFIX` on the prefix and
  `WINE`/`WINESERVER` from GE-Proton's `files/bin`.
- If the game dies at start with redscript in, try `app.env.TZ = "UTC"` (redscript #228).

## Test the scripts before a launch

`scc.exe` from the redscript archive is the compiler the game uses. In a scratch folder outside `/tmp`
(`steam-run` hides it) put `r6/scripts`, a copy of the game's `r6/cache/final.redscripts` and
`engine/tools`, then under GE-Proton's wine:
`scc.exe -compile <r6\\scripts> -compilePathsFile <list of the plugins' .reds>`; read
`r6/logs/redscript_rCURRENT.log`. `redscript-cli.exe` is stricter: its "case might fall through" and
"use of a temporary value" errors don't stop the game.

## Where settings live

- In the selection's upper: `red4ext/plugins/mod_settings/user.ini` (Mod Settings), `r6/storages/`
  (Redscript Config Framework and the DigitalVixen mods).
- Logs there: `red4ext/logs/`, `r6/logs/redscript_rCURRENT.log`.
- Prefix: `Saved Games/CD Projekt Red/Cyberpunk 2077` (saves, one copy per selection) and
  `AppData/Local/CD Projekt Red/Cyberpunk 2077/UserSettings.json` (game settings, shared).

## Sides

Single player: every mod is `client`.

## Sources

Nexus domain `cyberpunk2077`. The frameworks publish on GitHub too. No Steam Workshop. In-game
mod.io mods are reported to break CET and redscript ones.
