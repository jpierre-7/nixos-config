# Starting a game's mod list

A mod list deploys over the game's install dir. A game whose mods live elsewhere (in the
Proton prefix's Documents, or managed by a launcher of its own like tModLoader or Prism)
goes back to the user with where its mods go, before any file is written.

A blocker the game's profile names goes back to the user before any file is written.

**Workshop-managed games.** Where the game loads Workshop mods itself and co-op partners need
the same set, plain subscriptions can replace the mod list.
Tell the user the price: the mods update by themselves, with no pinned file, no update guard
and no selections. There is then no `.nix` file: `mod fetch workshop:<id>` subscribes each pick
with Steam running (where anonymous steamcmd is refused), mods to drop are unsubscribed by the user, and the notes and cheat sheet carry everything
else, load order included. Skip the steps below.

1. **Find the app id**: `grep -l '"name".*<Game>' ~/.local/share/Steam/steamapps/appmanifest_*.acf`.
2. **Find the roots**: the top-level folders of the install dir that mods unpack into (on
   Sons of the Forest: `version.dll`, `_Redloader`, `Mods`, `UserData`), from the game's modding
   wiki and its script extender's install notes. Done when every mod researched for the game
   lands under one of them.
3. **Write `modules/nixos/steam-mods/<game>.nix`** in the shape of
   `sons-of-the-forest.nix`: `appId`, `title`, `install` (its folder under `steamapps/common`), `build`
   (step 1's buildid, the verified build), `roots`, `settings` globs, `owned` save paths
   and `config` globs from the profile, the `selections` the user wants (sides and types
   each) and their `default`, and the mods. Add it to `lists` in that folder's `default.nix`, then return to SKILL.md step 3.
4. **Start its living notes and cheat sheet**, per [`notes.md`](notes.md). A game without a
   profile gets one in `games/`, in the shape of `sons-of-the-forest.md`.
