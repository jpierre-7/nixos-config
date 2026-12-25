---
name: game-mods
description: Add, recommend, tune, fix or re-check mods for a Steam game in this repo's declared mod lists. Use when the user asks to add a mod to a game or what to mod in one, names something in a modded game that annoys them, asks about a mod's keys or settings, reports a modded game crashing, or a game update landed.
---

A game's **mod list** is `modules/nixos/steam-mods/<game>.nix`, registered in
that folder's `default.nix`; its `README.md` has the schema and how selections deploy.
The work ends when the mods the user kept are tested in game, or handed back with the rebuild
and the test as the only steps left.

**Read first, on every branch:** [`preferences.md`](preferences.md); the game's profile in
[`games/`](games/), for its loader, sides and quirks; and its **living notes**,
`~/.local/share/mods/notes/<game>-research.md`, which hold every mod already judged and why.
A mod judged there is re-opened only when its `Revisit when` has happened. What goes in the
notes, the cheat sheet and the profile, and the labels a mod carries: [`notes.md`](notes.md).

Branches:

- **Add** ("add X to Y"): steps 1–6.
- **Annoyance** ("X bugs me", "stop Y happening", "too many Z on screen"): step 1, then
  [`annoyance.md`](annoyance.md).
- **Recommend** ("let's mod Y", "what should I mod in Y"): step 1, then
  [`recommend.md`](recommend.md), then steps 3–6 for the picks the user keeps.
- **After a game update**: step 1, then [`update.md`](update.md).
- **Crash, or mods that didn't load**: [`debug.md`](debug.md), without step 1.
- A game with no mod list yet: [`new-game.md`](new-game.md) before step 3.

1. **Pin the game build.** Read `buildid` and `LastUpdated` from
   `steamapps/appmanifest_<appId>.acf` in the game's library (`~/.local/share/Steam`), then name the patch from the game's announcements:
   `curl -s "https://api.steampowered.com/ISteamNews/GetNewsForApp/v2/?appid=<appId>&count=10&feeds=steam_community_announcements" | jq -r '.appnews.newsitems[] | "\(.date|todate) \(.title)"'`,
   the newest patch post dated before `LastUpdated`. SteamDB refuses scripted fetches.
   Then, for a game with a mod list, run `mod outdated <list>` and offer an update only where
   it fixes something the user has met or supports the installed patch; nothing updates
   without their OK. Done when you can write "patch P, build B, installed D" and have the
   entries with a newer file.
2. **Research each mod** at its primary sources, per [`sources.md`](sources.md). Done when
   every mod, and every mod it requires down to the libraries, has:
   - its current name, page, and the file to fetch with its version;
   - the game patch it claims to support, set against step 1's patch;
   - any report since that patch of breakage, a replacement, or abandonment (description,
     changelog, issues);
   - its `side` and `type`, and its requirements mapped to list keys or new entries;
   - each fact tagged **verified** (read at the source) or **unverified** (a search snippet,
     or a source that refused you). Nexus's web pages 403, so a Nexus mod's posts and bugs
     tabs stay unverified unless the user reads them.

   A mod that predates the patch with reports of breakage goes back to the user with the
   evidence before anything is fetched.

   Then **check it against the list**, for every selection it would join:
   - **job**: another mod, or the game itself since a patch, already does it;
   - **keys**: its default binds against the cheat sheet's and the game's own;
   - **code**: the game functions it hooks and the assets it replaces, against the other
     mods' (search the unpacked files; for a native DLL, its source or page);
   - **stated conflicts**: on its page, and on the pages of the mods it touches;
   - **removal**: what a world loses when the mod goes. A mod that costs something is **permanent**.

   Rebind a key clash yourself. Any other conflict, and every permanent mod, goes to the user
   before the fetch, with what would be lost. Done when each of the five has an answer per mod.
3. **Fetch** each new file with `mod fetch` (`mod` without arguments prints its usage),
   preferring GitHub or Thunderstore when the author publishes there too: those entries carry
   a URL Nix can fetch on its own. Done when `mod fetch` printed an entry for every new mod.
4. **Add the entries** to the mod list, keyed by the mod's name in kebab-case: the printed
   entry plus `side`, `type`, `requires` (sorted list keys), `root` when the archive nests the
   game's layout under a folder, `to` when its files land below the install root (a flat
   archive), `settings` globs for files it writes its options to, and `playthrough` (a list)
   for a mod that belongs to one, and `permanent` for a mod step 2 found so. A FOMOD installer isn't run: each option picked with the
   user is its own entry on the same file, with its own `root` and `to`, requiring the core one. Done when
   `git add` on the list, then `nix flake check`, passes, and the game's mod tree builds:

   ```
   nix build --no-link '.#nixosConfigurations.desktop.config.programs.steam.config.apps."<appId>".wrapper.package'
   ```

   That builds the game's launch wrapper and with it every selection's tree. `nix flake check`
   only evaluates; the build is where a file outside the game's roots, or two mods shipping
   different copies of one file, fails. A mod outside its roots gets a `root` and `to`; a
   clash goes back to the user, naming both mods and the file, to settle with `overrides`.
5. **Settle its settings.** Read every option the mod has in its shipped config, set the ones
   `preferences.md` or the cheat sheet decides, and write its card in the cheat sheet
   ([`notes.md`](notes.md)). Done when each mod has a card and the user is asked at most three
   choices per mod, each with your pick.
6. **Hand back**: the diff, committed only when the user asks; the rebuild for the user to run, and whether Steam or the game has to be
   closed for it; which launcher entry to start; and per mod its card, its label, its
   unverified facts and which `selections` deploy it (its `side`, `type` and `playthrough`
   against each). Install in small batches, riskiest mods (native DLLs, replaced assets,
   permanent ones) apart from the rest, so a crash names few suspects.

   Then **the test**: ask the user to load a world and try a short list, one line per mod with
   what should happen. When they report back, first confirm from
   `~/.local/share/mods/overlay/<game>/launch.log` that the selection launched and not vanilla, read
   the loader's log for errors, and update each entry's `test`, the notes and the profile. A preference their
   verdict revealed becomes a proposed line for `preferences.md`, applied once approved.
