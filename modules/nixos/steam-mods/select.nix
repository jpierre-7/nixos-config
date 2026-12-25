# The mods one mod selection deploys from a game's mod list; throws on a bad entry or selection.
{ lib }:
{
  game,
  mods,
  name,
  selection,
  # The list's verified build, which a test mark has to name to count.
  build,
  paused,
}:
let
  sideNames = [
    "client"
    "shared"
    "server"
  ];
  types = [
    "visual"
    "performance"
    "qol"
    "fix"
    "content"
    "library"
  ];

  prefix = "mods.${game}:";
  bad = msg: throw "${prefix} ${msg}";

  entries = lib.mapAttrs (
    key: m:
    let
      e = {
        inherit key;
        requires = [ ];
        overrides = [ ];
        settings = [ ];
        hold = null;
        permanent = null;
        test = null;
        playthrough = [ ];
        root = null;
        to = "";
      }
      // m;
      named =
        field:
        lib.foldl' (
          acc: r: if mods ? ${r} then acc else bad "${key} ${field} ${r}, which the list doesn't hold"
        );
    in
    if !lib.elem e.side sideNames then
      bad "${key} has side ${e.side}"
    else if !lib.elem e.type types then
      bad "${key} has type ${e.type}"
    else if !lib.isList e.playthrough then
      bad "${key}'s playthrough is a list of playthroughs"
    else if e.type == "library" && e.playthrough != [ ] then
      bad "${key} is a library, which only comes in through requires, but names a playthrough"
    else if e.permanent != null && (!lib.isString e.permanent || e.permanent == "") then
      bad "${key}'s permanent says what a world loses without the mod"
    else if
      e.test != null
      &&
        lib.attrNames e.test != [
          "build"
          "hash"
          "played"
        ]
    then
      bad "${key}'s test names hash, build and played, nothing else"
    else
      named "overrides" (named "requires" e e.requires) e.overrides
  ) mods;

  holdApplies = key: entries.${key}.hold != null && entries.${key}.hold.hash == entries.${key}.hash;

  requiresClosure =
    keys:
    map (x: x.key) (
      lib.genericClosure {
        startSet = map (key: { inherit key; }) keys;
        operator = x: map (key: { inherit key; }) entries.${x.key}.requires;
      }
    );

  blocked = key: lib.any holdApplies (requiresClosure [ key ]);

  playthroughs = lib.unique (lib.concatLists (lib.mapAttrsToList (_: e: e.playthrough) entries));
  sel = {
    playthrough = null;
    sides = bad "selection ${name} names no sides";
    types = bad "selection ${name} names no types";
  }
  // selection;
  checked =
    if
      lib.attrNames (
        removeAttrs selection [
          "sides"
          "types"
          "playthrough"
        ]
      ) != [ ]
    then
      bad "selection ${name} names more than sides, types and a playthrough"
    else if sel.sides == [ ] || lib.any (s: !lib.elem s sideNames) sel.sides then
      bad "selection ${name} deploys sides that aren't among ${toString sideNames}"
    else if lib.any (t: t == "library" || !lib.elem t types) sel.types then
      bad "selection ${name} enables a type that isn't one of ${toString (lib.remove "library" types)}"
    else if sel.playthrough != null && !lib.elem sel.playthrough playthroughs then
      bad "selection ${name}'s playthrough ${sel.playthrough} has no mods"
    else
      sel;

  matches =
    _: e:
    lib.elem e.side checked.sides
    && (
      if e.playthrough != [ ] then
        lib.elem checked.playthrough e.playthrough
      else
        e.type != "library"
        && !(e.type == "content" && checked.playthrough != null)
        && lib.elem e.type checked.types
    );

  wanted = lib.attrNames (lib.filterAttrs matches entries);
  deployed = requiresClosure (lib.filter (key: !blocked key) wanted);

  # Compared against the deploy without holds, so a permanent library that only loses its dependents counts too.
  lost = lib.filter (key: entries.${key}.permanent != null) (
    lib.subtractLists deployed (requiresClosure wanted)
  );
  holdsIn = keys: lib.filter holdApplies (requiresClosure keys);
  holdsDropping =
    lostKey:
    if blocked lostKey then
      holdsIn [ lostKey ]
    else
      holdsIn (lib.filter (key: lib.elem lostKey (requiresClosure [ key ])) wanted);
  kept =
    if lost == [ ] then
      deployed
    # Only --ignore-build launches a paused selection, and a world opened then still needs its permanent mods.
    else if paused then
      requiresClosure wanted
    else
      bad "selection ${name} would lose permanent mods to a hold: ${
        lib.concatMapStringsSep "; " (
          key: "${key}, held through ${toString (holdsDropping key)} (${entries.${key}.permanent})"
        ) lost
      }. Pause the selection instead, or remove the entry";

  label =
    e:
    if e.test == null || e.test.hash != e.hash || e.test.build != build then
      "untested"
    else if e.test.played then
      "tested here"
    else
      "loads, not played";
in
{
  mods = map (
    key:
    if lib.elem entries.${key}.side checked.sides then
      entries.${key} // { label = label entries.${key}; }
    else
      bad "${key} is pulled in by requires but is ${entries.${key}.side}-side, which selection ${name} doesn't deploy"
  ) kept;

  warnings = lib.concatLists (
    lib.mapAttrsToList (
      key: e:
      lib.optional (
        e.hold != null && !holdApplies key
      ) "${prefix} the hold on ${key} names a build it no longer has, so it lapsed (${e.hold.why})"
    ) entries
  );
}
