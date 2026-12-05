---
name: steam-add-game
description: Install a Windows PC game from an archive (.zip, .rar, .7z) or an extracted folder into the Steam library on this NixOS machine, add its .exe to Steam as a non-Steam game, and set it to run with Proton. Use when the user points at a game archive or game folder and asks to unzip, install, set up, or add it to Steam, or runs /steam-add-game <path>.
---

Steam root: `~/.local/share/Steam`. Games go in `~/.local/share/Steam/steamapps/common/`.
Proton includes Wine. Do not install Wine.
Never run the game's .exe, .bat, or setup files: archives from third-party sites can contain malware.

`7z` below means `nix shell nixpkgs#_7zz -c 7zz`.
`$SCRATCH` below is your session scratchpad folder.
`py` below means `nix shell --impure --expr 'with import <nixpkgs> {}; python3.withPackages (p: [p.vdf])' -c python3 -I`.

If the user gives an extracted folder, set `S` to it and skip to step 4.

## 1. Read the archive

```sh
7z l -slt ARCHIVE | grep -E '^(Method|Encrypted)' | sort | uniq -c
7z l -ba -slt ARCHIVE | awk -F' = ' '/^Path/{p=$2} /^Attributes/{if($2!~/D/)print p}' | sort > $SCRATCH/arch.txt
```

- Use 7-Zip only. The file extension can be wrong (a `.rar` can be a zip), and 7-Zip detects the real format.
  Do not use `unar` (it cannot read zstd zips) or `bsdtar` (it stops at the first bad file but still writes the rest, so the output looks complete when it is not).
- `Encrypted = +`: ask the user for the password.
- Check free space: `df -h ~/.local/share/Steam`. The unpacked game can be about 1.4x the archive size.

## 2. Extract

Extract into a new staging folder on the same disk as Steam, so the move in step 5 is instant. Run it in the background (a 30 GB archive takes about 10 minutes).

```sh
S=~/.local/share/Steam/steamapps/common/.staging-NAME
mkdir "$S" && 7z x -y -bd -o"$S" ARCHIVE
```

## 3. Verify

Do both checks. Do not report success until both pass:

- The 7-Zip output ends with `Everything is Ok` (7-Zip checks the CRC of each file).
- File count matches the archive list: `(cd "$S" && find . -type f | sed 's|^\./||' | sort) | comm -23 $SCRATCH/arch.txt - ` prints nothing.

## 4. Security scan

Spawn a `general-purpose` Agent in the foreground. Its prompt is the full text of `security-scan.md` in this skill's folder, then `TARGET: <path of $S>` and, when there is one, `ARCHIVE: <path>`.

The report's first line is the verdict:

- `VERDICT: CLEAN`: go on to step 5.
- `VERDICT: SUSPICIOUS` or `VERDICT: MALICIOUS`: stop here. Keep the staging folder and the archive, add nothing to Steam, show the user the findings, and ask what to do.

## 5. Find the game folder and exe

- `find "$S" -iname '*.exe'`. The game folder is the folder that holds the main exe.
  If the main exe sits at the top of `$S`, the game folder is `$S` itself: rename it to the game name instead of moving a subfolder.
- Not the main exe: anything under `_CommonRedist`/`redist`, `*Compat*`, `setup*`, `unins*`, `*crash*`, `DXSETUP`, `vc_redist*`. If more than one exe remains, ask the user which one.
- Move the game folder to `~/.local/share/Steam/steamapps/common/<GameFolder>`. Stop if that path already exists.
- List what remains in staging (usually a readme, a `.url`, a `.bat`), then delete the staging folder.

## 6. Delete the archive

Only after steps 3 and 4 passed: `rm -v ARCHIVE`.

## 7. Add to Steam with Proton

Steam rewrites its config files on exit, so close it before you edit them:

```sh
pgrep -x steam >/dev/null && steam -shutdown; for i in $(seq 30); do pgrep -x steam >/dev/null || break; sleep 2; done
py ~/.claude/skills/steam-add-game/scripts/add_to_steam.py EXE --name "GAME NAME"
setsid nohup steam -silent >/dev/null 2>&1 < /dev/null &
```

- Use `pgrep -x`. `pgrep -f steam` also matches your own shell command.
- The script adds the shortcut and maps its appid to `proton_experimental` (change with `--tool`; see `steamapps/common/Proton*` for installed versions). If more than one Steam user exists, it asks for `--user`.
- Running it again with the same `--name` updates the path and keeps the appid. The appid also names the Proton prefix (`steamapps/compatdata/<appid>`), so keeping it keeps saves and settings.

## 8. Confirm Steam kept the changes

After Steam is up again (`pgrep -x steamwebhelper`, then wait about 10 s):

```sh
strings ~/.local/share/Steam/userdata/*/config/shortcuts.vdf | grep -i EXE_NAME
grep -A2 '"APPID"' ~/.local/share/Steam/config/config.vdf
```

## 9. Add to Lutris

The Lutris entry starts the game through its Steam shortcut, so Steam's Proton prefix and saves stay the only ones:

```sh
python3 -I ~/.claude/skills/steam-add-game/scripts/add_to_lutris.py --name "GAME NAME" --appid APPID --dir GAME_FOLDER
lutris -l -o -j | grep -A3 '"slug": "SLUG"'
```

- `APPID` is the number `add_to_steam.py` printed in step 7.
- `SLUG` is what the script prints after `ok`. Search by slug: Lutris's JSON escapes ™ and ® in names.
- If `pga.db` is missing, ask the user to open Lutris once, then run the script again.
- Lutris reads its database at start, so an open Lutris shows the game after a restart.

## When Play shows "Microsoft Visual C++ 2015-2022 Redistributable (x64)" is required

Steam runs a game's redist installers only for its own games, never for non-Steam shortcuts. The game's launcher checks the registry for the runtime, so install it into the prefix. This downloads Microsoft's installer through winetricks, so nothing from the game download runs:

```sh
nix shell nixpkgs#protontricks -c protontricks APPID -q vcrun2022
grep -A2 'VC\\\\Runtimes\\\\x64\]' ~/.local/share/Steam/steamapps/compatdata/APPID/pfx/system.reg
```

- `-q` goes after the appid: it is a winetricks flag.
- protontricks needs the prefix, and Steam makes the prefix on the first Play. So this runs after the user has clicked Play once.

## Report

Lead with: the game is in the Steam library and in Lutris, set to Proton, and the user clicks Play. Then the scan verdict and any crack components it named, the folder path, file count verified, archive deleted, and anything left over. Say that you did not launch the game. If the game folder has `_CommonRedist/vcredist`, say that the first Play may ask for the Visual C++ runtime and that you can fix it in one command.
