# Researching a mod at its source

All of it is keyless. Reach for `mod search`, `mod info` and `mod outdated` first; `mod` without
arguments prints their usage. The description `mod info` prints is usually where the supported
patch and the real requirements are written.
How `mod fetch` downloads is in `pkgs/mod/mod.sh`. An entry fetched from its `url` by Nix alone has no
archive record, so `mod outdated` says "not in the archive" until `mod fetch <url>` adds it.

## Nexus Mods

Web pages and their tabs 403 to scripted fetches; `mod info` reads the API instead. Its
requirements are only the Nexus ones the author ticked: read the description for the off-site
ones (RED4ext, CET, a GitHub-only library). The file to fetch is the newest `MAIN` of the
variant wanted; `OLD_VERSION`, `ARCHIVED` and `REMOVED` are history.

No Nexus API key is set up here (README, "Steam game mods"), so ask for a hand download. With a
key, fetch with `mod fetch nexus:<domain>/<modId>/<fileId>`; without Premium it is refused: give
the user the files-tab URL (`https://www.nexusmods.com/<domain>/mods/<m>?tab=files`) and ask
for the `nxm://` link from the file's Mod Manager Download button, which `mod fetch` takes as
its source, or for a hand download's path, fetched as `mod fetch <path> --from <files-tab URL>`.

## GitHub

`mod info` prints the last releases' assets and the README, which states requirements and
supported patches; `gh release view <tag> --repo <o>/<r>` gives a release's notes.
`gh search issues --repo <o>/<r> "<patch>"` and the open issues sorted by newest find breakage
since the pinned patch. Fetch the release asset's `github.com/…/releases/download/…` URL,
never a `/releases/latest/` one.

## Thunderstore

Requirements read `namespace-name-version`. Fetch the versioned download URL `mod info` lists.

## Steam Workshop

Items carry no version, only an update time. Fetch with `mod fetch workshop:<id>`. For a game
anonymous steamcmd can't reach (Palworld), it has the running Steam client subscribe the
user's account to the item and download it, so Steam must be open and signed in; fetch only
items the user has agreed to add. It never subscribes to an item's dependencies: it prints
those a Palworld package's `Info.json` lists, which can miss some, so read the required
items in `mod info` too, and map each to a list key (`UE4SSExperimentalPW` is `ue4ss`) or a
new entry.

## Everything else

Web search (Reddit, the game's modding wiki or Discord-mirrored FAQs) is corroboration:
tag what it alone supports **unverified**, with its link.
