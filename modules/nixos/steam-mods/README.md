# Mod lists

One file per game (such as `sons-of-the-forest.nix`), registered in `lists` in
`default.nix`. The format and most of the code come from
[HefKer/nixos-config](https://github.com/HefKer/nixos-config#mod-deploy).

## How a launch works

Think of a sheet of tracing paper over a map. The game folder is the map, and it
never changes. The mods are drawn on the paper. The game sees both at once; take
the paper away and the plain map is back.

```
writable dir   what the game and mods write while running   ~/.local/share/mods/overlay/<game>/<selection>/upper
mod files      the selection's mods, unpacked by Nix        .../<selection>/layer
game folder    Steam's install, only read                   steamapps/common/<Game>
```

`steam-config-nix` points the game's launch options at `launch.sh`, which builds
that stack with `bwrap --overlay`, then starts the game. Files are not copied into
the install dir, because Steam rewrites files there on updates, and a vanilla
launch would still carry the mods.

A **selection** is a named filter over the list. Steam's Play button runs
`default`. The launcher entries (`mods-pick <game> <selection> --launch`) set it
for one launch, and the choice lapses after 5 minutes. `vanilla` is always there.

The game launches **vanilla**, with a notification, when the installed build isn't
the list's `build`, when the selection is paused, or when there is no Proton
prefix yet. `mods-pick <game> <selection> --ignore-build --launch` runs the mods
anyway. `~/.local/share/mods/overlay/<game>/launch.log` says what happened.

## Game keys

| Key | Meaning |
|---|---|
| `appId`, `title`, `install` | Steam's id, the name shown, the folder in `steamapps/common` |
| `build` | the `buildid` the list was checked on; with `exe`, that file's sha256 |
| `exe` | for a game added as a non-Steam shortcut: its `.exe` in the install folder. `appId` is then the shortcut's id (its folder in `steamapps/compatdata`), and `title` its name |
| `roots` | top-level folders and files a mod may write; anything else fails the build |
| `selections`, `default` | each names its `sides`, `types` and at most one `playthrough` |
| `settings` | globs of mod settings in the install dir, kept when a new `build` clears the writable dir, and backed up |
| `config` | globs under the prefix's `pfx/` that every selection shares; only backed up |
| `owned` | `{ in; path; file; save; }`: paths (`in` is `prefix` or `home`) each selection gets its own copy of, seeded once from vanilla's |
| `state` | function from a selection's mods to loader files written at every launch, inside an `owned` path |
| `paused` | `<selection> = "why";` launches that selection vanilla |
| `app` | more `steam-config-nix` settings for the game, e.g. `dllOverrides` |

Saves of an `owned` path split from vanilla's at the first launch, and Steam Cloud
doesn't sync them: the local backup is their only other copy.

## Mod keys

`mod fetch` prints `name`, `hash`, `url` and `page`. Add:

| Key | Meaning |
|---|---|
| `side` | `client` (only you), `shared` (every player), `server` (whoever hosts) |
| `type` | `visual`, `performance`, `qol`, `fix`, `content`, or `library`, which only comes in through `requires` |
| `requires` | list keys it needs; they come along, and a missing one fails |
| `playthrough` | list of playthroughs it belongs to; only selections naming one get it |
| `root`, `to` | the archive folder to take, and where it lands in the install dir |
| `overrides` | list keys whose copy of a clashing file this one replaces |
| `settings` | extra globs for its own settings files |
| `hold` | `{ hash; why; }`: leaves this file out, and what needs it, until `hash` changes |
| `permanent` | what a world loses without it; a hold that would drop it fails |
| `test` | `{ hash; build; played; }`: launched clean on that file and build; `played` if seen working in game |

An entry without a `url` builds only on a machine whose archive holds the file
(`mod fetch`, or `mod restore` from a copied archive).
