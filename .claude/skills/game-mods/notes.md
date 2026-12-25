# Where modding knowledge lives

| What | Where | Read by |
|---|---|---|
| Taste, across games | `preferences.md` | agents |
| Facts about the game: paths, loader, sides, quirks | `games/<game>.md` | agents |
| Every mod judged, and why | **living notes**, `~/.local/share/mods/notes/<game>-research.md` | agents |
| Keys and settings of what is installed | **cheat sheet**, `~/.local/share/mods/notes/<game>-keys.md` | the user |

One file each per game: new findings are merged into it, replacing what they supersede. Notes
and cheat sheet live outside the repo; the skill's own files are public, so personal facts stay out
of them.

## Labels

What was tested is the entry's `test = { hash; build; played; }` in the mod list, `hash` and
`build` copied from the entry and the list. `mod labels <list> [selection]` prints it:

- **tested here** (`played = true`): the user saw it work in game on this build.
- **loads, not played** (`played = false`): it launched with a clean log on this build, and no
  more. A pak writes no log line, so for one this means the session ran without a crash.
- **untested**: no mark, or one a new file or a bumped `build` cleared.

What its author says goes in the living notes, for a candidate and an entry alike:

- **claims this patch**: its author says so.
- **predates it**: released before the patch, with no word since.

**permanent** is the entry's `permanent = "<what a world loses>"`: removing the mod costs a
world that. Eval fails on a hold that would drop it, its own or one on a mod it `requires`.
A library that mostly serves permanent mods (SLib, PalSchema) is marked too. The author's removal steps go in the
living notes.

## Living notes

Head: the build and date the facts were last checked on. Then:

- **Installed**: per mod, its source id, job, the author's claim, removal steps when
  permanent, conflicts and open concerns.
- **Considered**: one line per mod not installed: source id, job, verdict (`later`, `held`,
  `rejected`), reason, and `Revisit when: <event>` where an event would change it.
- **Game facts**: mechanics and settings that answer an annoyance without a mod.
- **Compatibility**: clashes, shared hooks and assets, crash history.

Facts keep their **verified** or **unverified** tag and a link when the source id doesn't lead
there.

## Cheat sheet

The user opens it mid-game, from the launcher's `<title>: mod keys` entry, in an 80-column
window: keep table cells short. First **Keys**, one table per selection: key, what it does, mod.
Then a card per mod, a few lines: what it does for the player, how to use it, the settings
changed and why, where they live, and any caution. Last, where the logs are.

A question about a key or option is answered from here; when it can't be, read the mod's files
and add the answer.

## Profile

After each test, correct what it proved or disproved, with the build. A profile that still
calls something unconfirmed after a clean test costs every later agent the same check.
