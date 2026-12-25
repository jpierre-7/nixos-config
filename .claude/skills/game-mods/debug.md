# A crash, or mods that didn't load

1. **What launched?** `~/.local/share/mods/overlay/<game>/launch.log` names the selection of each
   launch, and `vanilla: <reason>` when the update guard, a paused selection or a missed pick took over. A vanilla
   launch ends here: explain the reason, and send a build mismatch to [`update.md`](update.md).
2. **Read the evidence**: the loader's log in the selection's writable dir, the game's crash
   dump, and the same log from the last good launch or the other selection for comparison.
   Paths are in the game's profile. Ask what the user was doing right before.
3. **Name a suspect**, with how sure you are. A dump that shows only the game's or the
   loader's code names no mod. Rank by what changed since the last good launch, then what
   hooks the code that failed, then native DLLs and replaced assets.
4. **Test one change at a time.** Prefer turning off the suspect's option over dropping the
   mod. The user launches; give them the one thing to do and what each outcome means. With no
   suspect, halve the mods: comment out half of the non-**permanent** ones for the test, never
   a permanent one, since the world would lose what it holds. Test on a new world when the
   crash allows it.
5. **Close it**: fix, update, hold (the mod list folder's `README.md`; for a permanent mod, pause its selection as in
   [`update.md`](update.md)) or accept, chosen with the user. Record the crash
   and its cause, or the leading suspect, under Compatibility in the living notes.
