# Every mod file once under archive/<sha256>/ with its record.json, the dir to back up; also in the store under a GC root.
shopt -s nullglob
archive=$MOD_DIR/archive
roots=$MOD_DIR/roots
workshop_re='^(https://steamcommunity\.com/(sharedfiles|workshop)/filedetails/\?(.*&)?id=|workshop:)([0-9]+)'
appname=(-H "Application-Name: mod" -H "Application-Version: 1")

die() {
  echo "mod: $*" >&2
  exit 1
}

usage() {
  cat >&2 <<'EOF2'
mod fetch SOURCE [--from PAGE] [--name NAME]   archive a mod file and print its Nix entry
mod restore                                    re-add every archived file to the Nix store
mod list                                       one line per archived file
mod search GAME WORDS... [--recent]            Nexus and Workshop mods named so, 20 each: id, name, version, updated,
                                                 endorsements or subscribers; most of those first, --recent newest first
mod info SOURCE                                a mod's version, dates, requirements, files, picture and description
mod outdated [LIST]                            per mod-list entry, the archived and newest version, and: newer, current,
                                                 check (a newer main file, maybe only a variant), withdrawn (the archived
                                                 file or its mod was pulled) or unknown (couldn't compare); only reports
mod labels LIST [SELECTION]                    each mod a selection deploys (default every selection): selection, mod, its
                                                 test on the list's build ("tested here", "loads, not played" or "untested")
                                                 and what a world loses without it, for a permanent one
SOURCE: a GitHub release asset or Thunderstore /package/download/ URL; a Nexus file as an nxm:// link,
  a nexusmods.com URL with file_id, or nexus:GAME/MOD/FILE; a Workshop item URL or workshop:ID; any
  https URL; or a local file or directory, e.g. a hand download (--from names the page it came from).
  info takes any URL of the mod, nexus:GAME/MOD, workshop:ID, github:OWNER/REPO or thunderstore:TEAM/NAME.
GAME is a game's name in a nexusmods.com URL (hyphens dropped); LIST a mod list's file name without .nix, default all.
EOF2
  exit 2
}

# Store names allow only [A-Za-z0-9+._?=-] and can't start with a dot.
storename() {
  local n
  n=$(printf '%s' "$1" | tr -c 'A-Za-z0-9+._?=-' _)
  [[ $n == .* ]] && n=_$n
  printf '%s' "$n"
}

nexus_gql() {
  curl -fsS https://api.nexusmods.com/v2/graphql "${appname[@]}" -H 'content-type: application/json' \
    -d "$(jq -nc --arg q "$1" --argjson v "$2" '{query: $q, variables: $v}')"
}

nexus_key() {
  if [ -n "${NEXUS_API_KEY:-}" ]; then
    printf '%s' "$NEXUS_API_KEY"
  elif [ -r "$NEXUS_API_KEY_FILE" ]; then
    cat "$NEXUS_API_KEY_FILE"
  fi
}

# Sets the record fields for Nexus file $3 of mod $2 in game $1, from the keyless v2 API.
nexus_meta() {
  local game=$1 modid=$2 fileid=$3 gid info file
  gid=$(nexus_gid "$game") || die "no Nexus game $game"
  info=$(nexus_gql 'query($m:ID!,$g:ID!){mod(modId:$m,gameId:$g){name} modFiles(modId:$m,gameId:$g){fileId name version uri detectedFileExtension category}}' \
    "$(jq -nc --arg m "$modid" --arg g "$gid" '{m:$m,g:$g}')")
  file=$(jq -c --argjson f "$fileid" '.data.modFiles[] | select(.fileId == $f)' <<<"$info")
  [ -n "$file" ] || die "Nexus mod $game/$modid has no file $fileid"
  source=nexus mod=$modid fid=$fileid
  title=$(jq -r '.data.mod.name' <<<"$info")
  version=$(jq -r '.version' <<<"$file")
  # Newer uploads have a CDN path for a uri, so their name is built from the title, file id and extension.
  name=$(jq -r 'if (.uri | contains("/")) then "\(.name)-\(.fileId)" + (if .detectedFileExtension then ".\(.detectedFileExtension)" else "" end) else .uri end' <<<"$file")
  page="https://www.nexusmods.com/$game/mods/$modid?tab=files&file_id=$fileid"
  [ "$(jq -r .category <<<"$file")" != REMOVED ] || echo "mod: Nexus lists $name as removed" >&2
}

# Downloads Nexus file $3 of mod $2 in game $1 to $tmp/dl; $4 is an nxm:// link's query, which a free account needs.
nexus_download() {
  local key q link
  key=$(nexus_key)
  [ -n "$key" ] || die "a Nexus download needs an API key (NEXUS_API_KEY or $NEXUS_API_KEY_FILE); without Premium, also the nxm:// link from the site's Mod Manager Download button. Or download it by hand and run: mod fetch FILE --from '$page'"
  q=$(sed -E 's/(^|&)user_id=[^&]*//g; s/^&//' <<<"$4")
  link=$(curl -fsS "${appname[@]}" -H "apikey: $key" \
    "https://api.nexusmods.com/v1/games/$1/mods/$2/files/$3/download_link.json${q:+?$q}" | jq -er '.[0].URI') ||
    die "Nexus refused the download link (free accounts need a fresh nxm:// link)"
  curl -fsSL --retry 3 -o "$tmp/dl" "${link// /%20}"
}

# Sets the record fields for Workshop item $1, from the keyless Steam web API.
workshop_meta() {
  local d
  d=$(steam_details "$1" | jq -ce '.[0] // empty') ||
    die "no Workshop item $1"
  source=workshop mod=$1 fid=$(jq -r .hcontent_file <<<"$d")
  game=$(jq -r .consumer_app_id <<<"$d")
  title=$(jq -r .title <<<"$d")
  version=$(jq -r .time_updated <<<"$d")
  name=workshop-$game-$1-$version.tar
  page="https://steamcommunity.com/sharedfiles/filedetails/?id=$1"
}

# Packs directory $1 into $tmp/dl, byte-identical for identical contents.
pack() {
  tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner --format=gnu -C "$1" -cf "$tmp/dl" .
}

# Names what a Palworld package in directory $1 says it depends on; authors leave some out, so the page has the last word.
dependencies() {
  local deps
  [ -f "$1/Info.json" ] || return 0
  deps=$(jq -r '.Dependencies // [] | join(", ")' "$1/Info.json" 2>/dev/null) || {
    echo "mod: can't read the dependencies in Info.json; check the mod's page" >&2
    return 0
  }
  echo "mod: Info.json lists dependencies: ${deps:-none}; check the mod's page for others" >&2
}

# Sets the record fields from SOURCE ($1); url is set only for a source whose URL always serves these bytes.
resolve() {
  local s=$1 re
  source=url game='' mod='' fid='' version='' title='' url='' page='' name='' nxq=''
  re='^https://github\.com/([^/]+/[^/]+)/releases/download/([^/]+)/([^/?#]+)$'
  if [[ $s =~ $re ]]; then
    source=github mod=${BASH_REMATCH[1]} version=${BASH_REMATCH[2]} name=${BASH_REMATCH[3]} url=$s
    page="https://github.com/$mod/releases/tag/$version"
    return
  fi
  re='^https://thunderstore\.io/package/download/([^/]+)/([^/]+)/([^/]+)/?$'
  if [[ $s =~ $re ]]; then
    source=thunderstore mod=${BASH_REMATCH[1]}/${BASH_REMATCH[2]} version=${BASH_REMATCH[3]} url=$s
    name=${BASH_REMATCH[1]}-${BASH_REMATCH[2]}-$version.zip
    page="https://thunderstore.io/package/${BASH_REMATCH[1]}/${BASH_REMATCH[2]}/"
    return
  fi
  re='^nxm://([^/]+)/mods/([0-9]+)/files/([0-9]+)\??(.*)$'
  if [[ $s =~ $re ]]; then
    game=${BASH_REMATCH[1]} nxq=${BASH_REMATCH[4]}
    nexus_meta "$game" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}"
    return
  fi
  re='^https://(www\.)?nexusmods\.com/([^/]+)/mods/([0-9]+)'
  if [[ $s =~ $re ]]; then
    game=${BASH_REMATCH[2]}
    local m=${BASH_REMATCH[3]} f
    f=$(grep -oP '[?&]file_id=\K[0-9]+' <<<"$s") || die "name the file: add ?tab=files&file_id=N from the file's Files-tab link to $s"
    nexus_meta "$game" "$m" "$f"
    return
  fi
  re='^nexus:([^/]+)/([0-9]+)/([0-9]+)$'
  if [[ $s =~ $re ]]; then
    game=${BASH_REMATCH[1]}
    nexus_meta "$game" "${BASH_REMATCH[2]}" "${BASH_REMATCH[3]}"
    return
  fi
  if [[ $s =~ $workshop_re ]]; then
    workshop_meta "${BASH_REMATCH[4]}"
    return
  fi
  [[ $s == https://* ]] || die "not a source mod knows: $s"
  [[ $s != https://github.com/*/releases/latest/* ]] || die "pin a release: use the asset's /releases/download/TAG/ URL"
  url=$s page=$s
  name=$(basename "${s%%[?#]*}")
}

# Identifies a hand-downloaded Nexus file by its md5, which the keyless v2 API indexes.
nexus_by_md5() {
  local hits
  hits=$(nexus_gql 'query($m:[String!]!){fileHashes(md5s:$m){modFile{fileId modId game{domainName}}}}' \
    "$(jq -nc --arg m "$(md5sum "$1" | cut -d' ' -f1)" '{m:[$m]}')" |
    jq -c '[.data.fileHashes[]?.modFile | select(. != null)] | unique')
  [ "$(jq length <<<"$hits")" = 1 ] || return 1
  game=$(jq -r '.[0].game.domainName' <<<"$hits")
  nexus_meta "$game" "$(jq -r '.[0].modId' <<<"$hits")" "$(jq -r '.[0].fileId' <<<"$hits")"
}

fetch() {
  local src='' from='' rename=''
  while (($#)); do
    case $1 in
      --from) from=${2?--from needs a page}; shift 2 ;;
      --name) rename=${2?--name needs a name}; shift 2 ;;
      -*) usage ;;
      *) [ -z "$src" ] || usage; src=$1; shift ;;
    esac
  done
  [ -n "$src" ] || usage

  mkdir -p "$archive" "$roots"
  tmp=$(mktemp -d "$archive/.fetch-XXXXXX")
  trap 'rm -rf "$tmp"' EXIT

  if [ -e "$src" ]; then
    local path
    path=$(realpath "$src")
    if [ -n "$from" ]; then
      resolve "$from"
    elif [ -f "$path" ] && nexus_by_md5 "$path"; then
      echo "mod: Nexus knows this file as $page" >&2
    else
      source=local game='' mod='' fid='' version='' title='' url='' page='' name=''
    fi
    # A hand download only matches a pinned URL's bytes when it is that release asset; a page's name isn't the file's.
    [[ $source == github || $source == thunderstore ]] && [ -f "$path" ] || url=''
    [ "$source" != url ] || name=''
    if [ -d "$path" ]; then
      pack "$path"
      dependencies "$path"
      [ -n "$name" ] || name=$(basename "$path").tar
    else
      cp "$path" "$tmp/dl"
      [ -n "$name" ] || name=$(basename "$path")
    fi
  else
    [ -z "$from" ] || die "--from is for a local file"
    resolve "$src"
    case $source in
      nexus) nexus_download "$game" "$mod" "$fid" "$nxq" ;;
      workshop)
        # Its own HOME, as in tml-packs: steamcmd given the real one rewrites the Steam client's library list.
        # Kept between runs, since steamcmd re-downloads itself into an empty one; outside /tmp, which steam-run hides.
        local sc=${XDG_CACHE_HOME:-$HOME/.cache}/mod/steamcmd
        local item=$sc/steamapps/workshop/content/$game/$mod
        mkdir -p "$sc"
        # steamcmd failing leaves an earlier run's copy in place, which would be archived as this version.
        rm -rf -- "${item:?}"
        HOME=$sc/home steamcmd +force_install_dir "$sc" +login anonymous \
          +workshop_download_item "$game" "$mod" +quit >&2 || true
        if [ ! -d "$item" ]; then
          echo "mod: anonymous steamcmd can't download app $game's items; asking Steam, which subscribes you to it" >&2
          item=$(steam-item "$STEAM_API" "$game" "$mod" "$version") ||
            die "Steam didn't deliver the item either; subscribe at $page, then run: mod fetch STEAM_LIBRARY/steamapps/workshop/content/$game/$mod --from '$page'"
        fi
        pack "$item"
        dependencies "$item"
        ;;
      *) curl -fsSL --retry 3 -o "$tmp/dl" "$src" ;;
    esac
  fi
  if [ -n "$rename" ]; then name=$rename; fi
  [ -n "$name" ] || die "can't tell the file's name; pass --name"

  local hex sri dir store
  hex=$(sha256sum "$tmp/dl" | cut -d' ' -f1)
  sri=sha256-$(tr a-f A-F <<<"$hex" | basenc --base16 -d | base64 -w0)
  dir=$archive/$hex
  local original=$name
  if [ -f "$dir/record.json" ]; then
    name=$(jq -r .name "$dir/record.json")
    original=$(jq -r .original "$dir/record.json")
    echo "mod: already archived as $name" >&2
  else
    name=$(storename "$name")
    mkdir -p "$dir"
    mv "$tmp/dl" "$dir/$name"
    chmod 444 "$dir/$name"
  fi
  # Kept as first recorded, except that a hand download's record gains the ids a later --from names.
  if [ ! -f "$dir/record.json" ] || { [ "$(jq -r .source "$dir/record.json")" = local ] && [ "$source" != local ]; }; then
    jq -n --arg name "$name" --arg original "$original" --arg hash "$sri" --arg source "$source" \
      --arg game "$game" --arg mod "$mod" --arg file "$fid" --arg version "$version" --arg title "$title" \
      --arg url "$url" --arg page "$page" --arg fetched "$(date -u +%FT%TZ)" --argjson size "$(stat -c %s "$dir/$name")" \
      '{$name, $original, $hash, $size, $source, $game, $mod, $file, $version, $title, $url, $page, $fetched}
       | with_entries(select(.value != ""))' >"$tmp/record.json"
    mv "$tmp/record.json" "$dir/record.json"
  fi
  store=$(add "$dir")
  echo "mod: $store" >&2
  jq -r '"{ name = \(.name | tojson); hash = \(.hash | tojson);"
    + (if .url then " url = \(.url | tojson);" else "" end)
    + (if .page then " page = \(.page | tojson);" else "" end) + " }"' "$dir/record.json"
}

# Adds archive entry $1's file to the store under a GC root and prints its store path.
add() {
  local name store
  name=$(jq -r .name "$1/record.json")
  store=$(nix-store --add-fixed sha256 "$1/$name")
  nix-store --add-root "$roots/$(basename "$1")-$name" --realise "$store" >/dev/null
  echo "$store"
}

# Nexus's numeric id for game domain $1.
nexus_gid() {
  nexus_gql 'query($d:String!){game(domainName:$d){id}}' "$(jq -nc --arg d "$1" '{d:$d}')" | jq -er '.data.game.id'
}

steam_details() {
  local id i=0
  local -a form=(-d "itemcount=$#")
  for id; do
    form+=(-d "publishedfileids[$i]=$id")
    i=$((i + 1))
  done
  curl -fsS https://api.steampowered.com/ISteamRemoteStorage/GetPublishedFileDetails/v1/ "${form[@]}" |
    jq -c '[.response.publishedfiledetails[] | select(.result == 1)]'
}

github_api() {
  curl -fsS -H 'accept: application/vnd.github+json' "https://api.github.com/repos/$1"
}

thunderstore_api() {
  curl -fsS "https://thunderstore.io/api/experimental/package/$1/"
}

# Sets source, game and mod from SOURCE ($1), which names a mod and may name one of its files.
locate() {
  local re
  source='' game='' mod=''
  re='^(https://(www\.)?nexusmods\.com/(games/)?|nxm://|nexus:)([^/]+)/(mods/)?([0-9]+)'
  if [[ $1 =~ $re ]]; then
    source=nexus game=${BASH_REMATCH[4]} mod=${BASH_REMATCH[6]}
    return
  fi
  if [[ $1 =~ $workshop_re ]]; then
    source=workshop mod=${BASH_REMATCH[4]}
    return
  fi
  re='^(https://github\.com/|github:)([^/]+/[^/?#]+)'
  if [[ $1 =~ $re ]]; then
    source=github mod=${BASH_REMATCH[2]%.git}
    return
  fi
  re='^(https://thunderstore\.io/(package/(download/)?|c/[^/]+/p/)|thunderstore:)([^/]+)/([^/?#]+)'
  if [[ $1 =~ $re ]]; then
    source=thunderstore mod=${BASH_REMATCH[4]}/${BASH_REMATCH[5]}
    return
  fi
  die "not a Nexus, Workshop, GitHub or Thunderstore mod: $1"
}

# jq: Unix time to a date, and BBCode or HTML to plain text; only known tags go, so a [bracketed] word stays.
jqlib='
def day: if . then (tonumber | todate[:10]) else "-" end;
def plain:
  gsub("\r"; "") | gsub("<br ?/?>\n?|\n<br ?/?>"; "\n")
  | gsub("\\[img[^\\]]*\\][^\\[]*\\[/img\\]"; ""; "i")
  | gsub("\\[url=\"?(?<u>[^\\]\"]+)\"?\\](?<t>.*?)\\[/url\\]"; "\(.t) (\(.u))"; "i")
  | gsub("\\[youtube\\](?<v>[^\\[]*)\\[/youtube\\]"; "https://youtu.be/\(.v)"; "i")
  | gsub("\\[\\*\\]"; "- ")
  | gsub("\\[/?(b|i|u|s|strike|h[1-6]|hr|line|list|olist|\\*|url|img|center|left|right|size|color|font|quote|code|spoiler|heading|table|tr|td|th|noparse|previewyoutube)(=[^\\]]*)?\\]"; ""; "i")
  | gsub("</?[a-zA-Z][^>]*>"; "")
  | gsub("&#(?<n>[0-9]+);"; [.n | tonumber] | implode)
  | gsub("&lt;"; "<") | gsub("&gt;"; ">") | gsub("&quot;"; "\"") | gsub("&nbsp;"; " ") | gsub("&amp;"; "&")
  | gsub("[ \t]+\n"; "\n") | gsub("\n{3,}"; "\n\n");
def history: .category | IN("OLD_VERSION", "ARCHIVED", "REMOVED");
'

search_nexus() {
  local sort=endorsements
  [ -z "$recent" ] || sort=updatedAt
  nexus_gql "query(\$d:String!,\$w:String!){mods(filter:{gameDomainName:{value:\$d},name:{value:\$w,op:WILDCARD}},sort:{$sort:{direction:DESC}},count:20){nodes{modId name version updatedAt endorsements}}}" \
    "$(jq -nc --arg d "$1" --arg w "$2" '{d:$d,w:$w}')" |
    jq -r --arg d "$1" '.data.mods.nodes[] | ["nexus:\($d)/\(.modId)", .name, .version, .updatedAt[:10], "\(.endorsements) endorsements"] | @tsv'
}

# The search page is the only keyless search; it gives the ids, the web API the rest.
search_workshop() {
  local app ids sort=totaluniquesubscribers order=.subscriptions
  [ -z "$recent" ] || sort=lastupdated order=.time_updated
  app=$(curl -fsSG https://store.steampowered.com/api/storesearch/ --data-urlencode "term=$1" -d l=english -d cc=US |
    jq -er --arg t "$1" 'def norm: ascii_downcase | gsub("[^a-z0-9]"; "");
      [.items[] | select(.name | norm | endswith($t | norm))][0].id') || {
    echo "mod: no Steam game named $1 (or the store did not answer), so no Workshop search" >&2
    return 0
  }
  ids=$(curl -fsSLG -A Mozilla/5.0 https://steamcommunity.com/workshop/browse/ -d "appid=$app" -d "browsesort=$sort" \
    --data-urlencode "searchtext=$2" | { grep -oP 'sharedfiles/filedetails/\?id=\K[0-9]+' || true; } | sort -u) || return 1
  if [ -z "$ids" ]; then
    echo "mod: no Workshop hits for app $app" >&2
    return 0
  fi
  # shellcheck disable=SC2086
  steam_details $ids | jq -r --argjson app "$app" "$jqlib"'[.[] | select(.consumer_app_id == $app)] | sort_by('"$order"') | reverse | .[:20][]
    | ["workshop:\(.publishedfileid)", .title, "-", (.time_updated | day), "\(.subscriptions) subscribers"] | @tsv'
}

search() {
  local game title recent='' failed=''
  local -a words=()
  while (($#)); do
    case $1 in
      --recent) recent=1 ;;
      -*) usage ;;
      *) words+=("$1") ;;
    esac
    shift
  done
  ((${#words[@]} > 1)) || usage
  game=${words[0]}
  title=$(nexus_gql 'query($d:String!){game(domainName:$d){name}}' "$(jq -nc --arg d "${game//-/}" '{d:$d}')" |
    jq -r '.data.game.name // ""') || failed=1
  if [ -n "$title" ]; then
    search_nexus "${game//-/}" "${words[*]:1}" || failed=1
  else
    echo "mod: Nexus has no game ${game//-/} (its name in a nexusmods.com URL), or didn't answer" >&2
  fi
  search_workshop "${title:-${game//-/ }}" "${words[*]:1}" || {
    echo "mod: the Workshop search failed" >&2
    failed=1
  }
  [ -z "$failed" ]
}

info_nexus() {
  local gid
  gid=$(nexus_gid "$game") || die "no Nexus game $game"
  nexus_gql 'query($m:ID!,$g:ID!){mod(modId:$m,gameId:$g){name version status createdAt updatedAt endorsements pictureUrl summary description
      modRequirements{nexusRequirements{nodes{modId modName notes url externalRequirement}} dlcRequirements{notes gameExpansion{name}}}}
    modFiles(modId:$m,gameId:$g){fileId name version category date}}' \
    "$(jq -nc --arg m "$mod" --arg g "$gid" '{m:$m,g:$g}')" |
    jq -er --arg id "nexus:$game/$mod" --arg game "$game" --arg page "https://www.nexusmods.com/$game/mods/$mod" "$jqlib"'
      def note: if (. // "") == "" then "" else " (\(.))" end;
      .data as $d | $d.mod | select(. != null)
      | "name: \(.name)", "source: \($id)", "page: \($page)", "status: \(.status)", "version: \(.version)",
        "created: \(.createdAt[:10])", "updated: \(.updatedAt[:10])", "endorsements: \(.endorsements)", "picture: \(.pictureUrl // "-")",
        "requirements (only those the author ticked):",
        (.modRequirements | (.nexusRequirements.nodes[]
            | "  " + (if .externalRequirement then .url else "nexus:\($game)/\(.modId)" end) + " \(.modName)" + (.notes | note)),
          (.dlcRequirements[] | "  DLC \(.gameExpansion.name)" + (.notes | note))),
        "files:",
        ($d.modFiles | sort_by([(history | not), .date]) | reverse[]
          | "  " + (["\($id)/\(.fileId)", .category, .version, (.date | day), .name] | join("  "))),
        "", (.summary // "" | plain), "", (.description // "" | plain)' || die "no Nexus mod $game/$mod"
}

info_workshop() {
  local item page
  item=$(steam_details "$mod")
  jq -er "$jqlib"'.[0] | select(. != null)
    | "name: \(.title)", "source: workshop:\(.publishedfileid)", "page: https://steamcommunity.com/sharedfiles/filedetails/?id=\(.publishedfileid)",
      "app: \(.consumer_app_id)", "version: \(.time_updated) (its update time)", "created: \(.time_created | day)", "updated: \(.time_updated | day)",
      "subscribers: \(.subscriptions)", "picture: \(.preview_url // "-")", "files:", "  workshop:\(.publishedfileid)  content \(.hcontent_file)"' <<<"$item" ||
    die "no Workshop item $mod"
  # Only the page lists required items.
  echo "requirements:"
  if page=$(curl -fsSL -A Mozilla/5.0 "https://steamcommunity.com/sharedfiles/filedetails/?id=$mod") && [[ $page == *'<!-- created by -->'* ]]; then
    jq -Rrs "$jqlib"'(split("id=\"RequiredItems\">")[1] // "" | split("<!-- created by -->")[0])
      | scan("filedetails/\\?id=([0-9]+)\"[^>]*>\\s*<div class=\"requiredItem\">\\s*([^<]*?)\\s*</div>") | "  workshop:\(.[0]) \(.[1] | plain)"' <<<"$page"
  else
    echo "  unknown: the page didn't load"
  fi
  echo
  jq -r "$jqlib"'.[0].description | plain' <<<"$item"
}

info_github() {
  local repo releases
  repo=$(github_api "$mod") || die "no GitHub repo $mod, or GitHub refused (60 requests an hour)"
  releases=$(github_api "$mod/releases?per_page=10") || die "GitHub refused $mod's releases"
  releases=$(jq -c 'sort_by(.published_at // .created_at) | reverse' <<<"$releases")
  jq -r --argjson releases "$releases" '"name: \(.name)", "source: github:\(.full_name)", "page: \(.html_url)", "archived: \(.archived)",
    "version: \(first($releases[] | select(.prerelease | not)) // $releases[0] | .tag_name // "no releases")", "created: \(.created_at[:10])", "updated: \(.pushed_at[:10])",
    "stars: \(.stargazers_count)", "picture: https://opengraph.githubassets.com/1/\(.full_name)", "requirements: see the README below",
    "files (last 10 releases):",
    ($releases[] | . as $r | .assets[] | "  \(.browser_download_url)  \($r.published_at // $r.created_at | .[:10])" + (if $r.prerelease then "  prerelease" else "" end)),
    "", (.description // "")' <<<"$repo"
  echo
  curl -fsS -H 'accept: application/vnd.github.raw+json' "https://api.github.com/repos/$mod/readme" || echo "(no README)"
}

info_thunderstore() {
  local pkg version
  pkg=$(thunderstore_api "$mod") || die "no Thunderstore package $mod"
  jq -r '"name: \(.name)", "source: thunderstore:\(.namespace)/\(.name)", "page: \(.package_url)", "deprecated: \(.is_deprecated)",
    "version: \(.latest.version_number)", "created: \(.date_created[:10])", "updated: \(.latest.date_created[:10])", "picture: \(.latest.icon)",
    "requirements:", (.latest.dependencies[] | "  \(.)"), "files:", "  \(.latest.download_url)", "", .latest.description, ""' <<<"$pkg"
  version=$(jq -r .latest.version_number <<<"$pkg")
  thunderstore_api "$mod/$version/readme" | jq -r '.markdown // ""'
}

# Each check_* prints [state, archived version, newest version, note] for the archived file its record's fields name.
check_nexus() {
  local gid
  gid=$(nexus_gid "$game") || return 1
  nexus_gql 'query($m:ID!,$g:ID!){mod(modId:$m,gameId:$g){status} modFiles(modId:$m,gameId:$g){fileId name version category date groupId}}' \
    "$(jq -nc --arg m "$mod" --arg g "$gid" '{m:$m,g:$g}')" |
    jq -ce --argjson f "$fid" --arg id "nexus:$game/$mod" "$jqlib"'
      def v: "\(.version) (\(.date | day))";
      def ref: "\($id)/\(.fileId) \(.name)";
      .data.mod.status as $status | .data.modFiles | (map(select(.fileId == $f))[0]) as $pin
      | if $pin == null then ["unknown", "-", "-", "Nexus no longer lists the archived file"] else
          (map(select((history | not) and .date > $pin.date)) | sort_by(.date) | reverse) as $later
          # groupId links the uploads of one file; the other main files are often variants.
          | ($later | map(select($pin.groupId != null and .groupId == $pin.groupId))[0]) as $next
          | ($later | map(select(.category == "MAIN"))[0]) as $main
          | if $next then ["newer", ($pin | v), ($next | v), ($next | ref)]
            elif ($pin | history) and $main then ["newer", ($pin | v), ($main | v), ($main | ref) + "; archived file now \($pin.category)"]
            elif ($pin | history) then ["withdrawn", ($pin | v), "-", "archived file now \($pin.category), no newer main file"]
            elif $status != "published" then ["withdrawn", ($pin | v), "-", "the mod is \($status // "gone")"]
            elif $main then ["check", ($pin | v), ($main | v), "variant or successor: \($main | ref)"]
            else ["current", ($pin | v), ($pin | v), ""] end
        end'
}

check_workshop() {
  steam_details "$mod" | jq -ce --arg f "$fid" --arg t "$version" "$jqlib"'.[0] | select(. != null)
    | (if $f != "" and (.hcontent_file // "") != "" then .hcontent_file != $f else .time_updated > ($t | tonumber) end) as $newer
    | [(if $newer then "newer" else "current" end), "\($t) (\($t | day))", "\(.time_updated) (\(.time_updated | day))", .title]'
}

check_github() {
  local releases pin
  releases=$(github_api "$mod/releases?per_page=100") || return 1
  pin=$(jq -c --arg t "$version" 'map(select(.tag_name == $t))[0] // empty' <<<"$releases") || return 1
  [ -n "$pin" ] || pin=$(github_api "$mod/releases/tags/$version") || return 1
  jq -ce --argjson pin "$pin" --arg digest "sha256:$hex" --arg name "$name" '
    def v: "\(.tag_name) (\(.published_at[:10]))";
    (map(select((.draft | not) and .assets != [] and .published_at > $pin.published_at and ($pin.prerelease or (.prerelease | not))))
      | max_by(.published_at)) as $next
    | ($pin.assets | map(select(.name == $name))[0]) as $asset
    | if $next then ["newer", ($pin | v), ($next | v), $next.html_url]
      elif any($pin.assets[]; .digest == $digest) then ["current", ($pin | v), ($pin | v), ""]
      elif $asset == null then ["unknown", ($pin | v), "-", "the release no longer has the archived file"]
      elif $asset.digest == null then ["unknown", ($pin | v), "-", "no newer release, but GitHub gives no hash to compare the file with"]
      else ["newer", ($pin | v), "\($pin.tag_name) (\($asset.updated_at[:10]))", "same release, file uploaded again: \($asset.browser_download_url)"] end' <<<"$releases"
}

check_thunderstore() {
  local pkg pin
  pkg=$(thunderstore_api "$mod") || return 1
  pin=$(thunderstore_api "$mod/$version") || return 1
  jq -ce --argjson pin "$pin" 'def v: "\(.version_number) (\(.date_created[:10]))";
    [(if .latest.date_created > $pin.date_created then "newer" else "current" end), ($pin | v), (.latest | v),
     (if .is_deprecated then "deprecated" else "" end)]' <<<"$pkg"
}

uncompared() {
  jq -nc --arg why "$1" '["unknown", "-", "-", $why]'
}

outdated() {
  [ $# -le 1 ] && [[ ${1:-} != -* ]] || usage
  local files game_list list entries key hash hex record result
  local source game mod fid version name
  local -a f
  if [ $# = 1 ]; then
    files=("$MOD_LISTS/$1.nix")
    [ -f "${files[0]}" ] || die "no mod list ${files[0]}"
  else
    files=("$MOD_LISTS"/*.nix)
  fi
  for list in "${files[@]}"; do
    game_list=$(basename "$list" .nix)
    # The folder also holds the module's own functions, which have no mods.
    entries=$(nix-instantiate --eval --strict --json --expr --argstr path "$list" \
      '{ path }: let l = import (/. + path); in if builtins.isAttrs l && l ? mods then builtins.mapAttrs (_: m: m.hash) l.mods else null') ||
      die "can't read $list"
    if [ "$entries" = null ]; then
      [ $# = 0 ] || die "$list is not a mod list"
      continue
    fi
    while IFS=$'\t' read -r key hash; do
      hex=$(base64 -d <<<"${hash#sha256-}" | basenc --base16 -w0 | tr A-F a-f)
      record=$archive/$hex/record.json
      result=''
      if [ ! -f "$record" ]; then
        source='-' mod='' result=$(uncompared "not in the archive")
      else
        mapfile -t f < <(jq -r '.source, .game // "", .mod // "", .file // "", .version // "", (.url // "" | split("/") | last) // .original' "$record")
        source=${f[0]} game=${f[1]} mod=${f[2]} fid=${f[3]} version=${f[4]} name=${f[5]}
        case $source in
          nexus | workshop | github | thunderstore)
            result=$("check_$source") || result=$(uncompared "the source could not be read")
            ;;
          *) result=$(uncompared "a plain URL or local file: nothing to ask for a newer one") ;;
        esac
      fi
      [ "$source" != nexus ] || mod=$game/$mod
      jq -r --arg g "$game_list" --arg k "$key" --arg s "$source${mod:+:$mod}" '[.[0], $g, $k, $s] + .[1:] | @tsv' <<<"$result"
    done < <(jq -r 'to_entries[] | [.key, .value] | @tsv' <<<"$entries")
  done
}

labels() {
  { [ $# = 1 ] || [ $# = 2 ]; } && [[ $1 != -* ]] || usage
  local list=$MOD_LISTS/$1.nix out
  [ -f "$list" ] || die "no mod list $list"
  out=$(nix-instantiate --eval --strict --json \
    --argstr path "$list" --argstr select "$MOD_LISTS/select.nix" --argstr lib "$NIXPKGS_LIB" --argstr game "$1" --expr \
    '{ path, select, lib, game }:
      let
        l = import (/. + path);
        pick = import (/. + select) { lib = import (/. + lib); };
        paused = l.paused or { };
      in {
        inherit paused;
        selections = builtins.mapAttrs (name: selection:
          map (m: { inherit (m) key label permanent; })
            (pick { inherit game name selection; inherit (l) build mods; paused = paused ? ${name}; }).mods) l.selections;
      }') || die "can't read $list"
  if [ $# = 2 ]; then
    jq -e --arg s "$2" '.selections | has($s)' <<<"$out" >/dev/null || die "$1 has no selection $2"
    out=$(jq --arg s "$2" '{ paused, selections: { ($s): .selections[$s] } }' <<<"$out")
  fi
  jq -r '.selections as $s | .paused | to_entries[] | select($s[.key]) | "mod: \(.key) is paused: \(.value)"' <<<"$out" >&2
  jq -r '.selections | to_entries[] | .key as $s | .value | sort_by(.key)[]
    | [$s, .key, .label, (if .permanent then "permanent: \(.permanent)" else "" end)] | @tsv' <<<"$out"
}

case ${1:-} in
  fetch) shift; fetch "$@" ;;
  search) shift; search "$@" ;;
  info)
    [ $# = 2 ] || usage
    locate "$2"
    "info_$source"
    ;;
  outdated) shift; outdated "$@" ;;
  labels) shift; labels "$@" ;;
  restore)
    mkdir -p "$roots"
    for r in "$archive"/*/record.json; do
      add "$(dirname "$r")"
    done
    ;;
  list)
    for r in "$archive"/*/record.json; do
      jq -r '[.name, .source, .version // "-", .hash] | @tsv' "$r"
    done
    ;;
  *) usage ;;
esac
