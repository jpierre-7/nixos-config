# One selection's mod files merged into one directory; fails on a file outside the game's roots or an undeclared clash.
{
  lib,
  runCommand,
  libarchive,
  file,
}:
{
  game,
  name,
  roots,
  mods,
}:
let
  isArchive = n: builtins.match ".*\\.(zip|7z|rar|tar|tar\\..*)" (lib.toLower n) != null;
in
runCommand "mods-${game}-${name}" { nativeBuildInputs = [ libarchive ]; } ''
  set -euo pipefail
  roots=(${lib.escapeShellArgs roots})
  # Proton resolves paths case-insensitively: compare lowercased, fold a folder to its first spelling (a root's first).
  declare -A owner dirs overrides
  for r in "''${roots[@]}"; do dirs[''${r,,}]=$r; done
  ${lib.concatMapStrings (
    m: lib.concatMapStrings (o: "overrides[${lib.escapeShellArg "${m.key}>${o}"}]=1\n") m.overrides
  ) mods}
  ${lib.concatMapStrings (
    m:
    let
      key = lib.escapeShellArg m.key;
      src = file (
        builtins.intersectAttrs {
          name = null;
          hash = null;
          url = null;
          page = null;
        } m
      );
    in
    ''
      unpacked=$TMPDIR/unpacked
      rm -rf "$unpacked" && mkdir "$unpacked"
      ${
        if isArchive m.name then
          ''
            bsdtar -xf ${src} -C "$unpacked"
            src=$unpacked/${lib.escapeShellArg (if m.root == null then "" else m.root)}
          ''
        else if m.root != null then
          ''echo ${key}": ${m.name} is a single file, so it takes no root" >&2; exit 1''
        else
          ''
            cp ${src} "$unpacked"/${lib.escapeShellArg m.name}
            src=$unpacked
          ''
      }
      [ -d "$src" ] || { echo ${key}": no ${lib.escapeShellArg (toString m.root)} inside" >&2; exit 1; }
      link=$(find "$src" -type l -printf '%P\n' | head -1)
      [ -z "$link" ] || { echo ${key}" ships a symlink, $link" >&2; exit 1; }
      to=${lib.escapeShellArg (lib.removeSuffix "/" m.to)}
      while IFS= read -r f; do
        dest=''${to:+$to/}$f
        inroot=
        for r in "''${roots[@]}"; do
          [[ ''${dest,,} == "''${r,,}" || ''${dest,,} == "''${r,,}"/* ]] && inroot=1
        done
        [ -n "$inroot" ] || { echo ${key}" ships $dest, outside the roots: ''${roots[*]}" >&2; exit 1; }
        folded= rest=$dest
        while [[ $rest == */* ]]; do
          d=''${folded:+$folded/}''${rest%%/*} rest=''${rest#*/}
          folded=''${dirs[''${d,,}]:-$d}
          dirs[''${d,,}]=$folded
        done
        dest=''${folded:+$folded/}$rest lc=''${dest,,}
        if [ -z "''${owner[$lc]:-}" ]; then
          install -D -m 644 "$src/$f" "$out/$dest"
          owner[$lc]=${key}:$dest
        elif ! cmp -s "$src/$f" "$out/''${owner[$lc]#*:}"; then
          other=''${owner[$lc]%%:*}
          if [ -n "''${overrides[${key}>$other]:-}" ]; then
            install -m 644 "$src/$f" "$out/''${owner[$lc]#*:}"
            owner[$lc]=${key}:''${owner[$lc]#*:}
          elif [ -z "''${overrides[$other>${key}]:-}" ]; then
            echo ${key}" and $other ship different $dest; declare which overrides the other" >&2
            exit 1
          fi
        fi
      done < <(cd "$src" && find . -type f -printf '%P\n')
    ''
  ) mods}
  mkdir -p "$out"
''
