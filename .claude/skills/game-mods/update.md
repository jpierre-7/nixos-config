# Re-checking a mod list after a game update

1. **List what the game runs.** `mod labels <list>` prints each selection's mods with their
   test and which are **permanent** ([`notes.md`](notes.md)). The list's entries name each archived file, and
   `~/.local/share/mods/archive/<sha256>/record.json` holds its source ids (`source`, `game`, `mod`,
   `file`, `page`).
2. **Check each mod against the new patch.** Run `mod outdated <list>`, unless
   SKILL.md's step 1 just did: look at `mod info` for each `check` (a variant, or a
   successor), and at the page of each entry it couldn't compare. Then find, per [`sources.md`](sources.md), whether the
   author or the issues say the archived version works on the new patch. Frameworks first (on
   Sons of the Forest: RedLoader), since a broken one
   breaks every mod that `requires` it.
   Done when every entry is **works**, **update** (newer file named), **broken** (no fix yet,
   with the report) or **unknown** (nothing said since the patch).
3. **Report** that table, broken and unknown first, and offer per mod: update it (SKILL.md
   steps 3–6 for the newer file), or hold it with a
   `hold = { hash = <its current hash>; why = "<report link>"; }`, which drops it and its
   dependents until a newer file changes the hash.

   A hold removes the mod from the world, so eval refuses one that would drop a **permanent**
   mod. While that mod is broken, pause each selection that deploys it with the list's
   `paused.<selection> = "<mod and report link>";`, which launches it vanilla on vanilla's own
   saves. A hold then still drops the mod from the other selections. It stays paused until the user chooses between waiting and the author's removal
   steps, after which the entry and the pause are deleted.
4. **Load test.** Have the user start each selection with
   `mods-pick <game> <selection> --ignore-build --launch` as far as the main menu, then read
   the logs as in [`debug.md`](debug.md). An unknown mod stays on when it loads clean and
   nobody reports breakage. With a permanent mod in the
   selection, copy its `owned` dir aside before a world is opened.
5. **Bump `build`** to the installed `buildid` once every entry is works, update, held or
   loads clean (updates and holds applied), leaving out what only paused selections deploy.
   The bump clears every `test`: write a new one, with the new `build` and `played = false`,
   on each entry step 4 saw load clean. Until the bump the update guard launches the game vanilla;
   `--ignore-build` runs the mods once anyway. The rebuild clears each selection's stale
   writable dir at its next launch, keeping its settings.
