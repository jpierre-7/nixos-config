{
  dir,
  keyFile,
  lists,
  callPackage,
  coreutils,
  curl,
  fetchurl,
  gnugrep,
  gnused,
  gnutar,
  jq,
  nix,
  path,
  steamcmd,
  writeShellApplication,
  writers,
}:
let
  # Valve's own copy, from its public Source SDK.
  steamApi = fetchurl {
    url = "https://raw.githubusercontent.com/ValveSoftware/source-sdk-2013/0759e2e8e179d5352d81d0d4aaded72c1704b7a9/src/lib/public/linux64/libsteam_api.so";
    hash = "sha256-wMw9KALl8kY7+gBGxB0vZaYzW6ru+7psfb1WgdXKfEY=";
  };
in
writeShellApplication {
  name = "mod";
  runtimeInputs = [
    coreutils
    curl
    gnugrep
    gnused
    gnutar
    jq
    nix
    steamcmd
    (writers.writePython3Bin "steam-item" { } (builtins.readFile ./steam-item.py))
  ];
  # GraphQL queries are single-quoted on purpose: their $variables are GraphQL's, not the shell's.
  excludeShellChecks = [ "SC2016" ];
  text = ''
    MOD_DIR=''${MOD_DIR:-${dir}}
    NEXUS_API_KEY_FILE=''${NEXUS_API_KEY_FILE:-${keyFile}}
    MOD_LISTS=''${MOD_LISTS:-${lists}}
    STEAM_API=${steamApi}
    NIXPKGS_LIB=${
      builtins.path {
        name = "nixpkgs-lib";
        path = path + "/lib";
      }
    }
  ''
  + builtins.readFile ./mod.sh;
  passthru.file = callPackage ./file.nix { };
}
