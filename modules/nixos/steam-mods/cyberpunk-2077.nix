# Mod list for Cyberpunk 2077 (format: README.md here); entries are what `mod fetch` prints, plus side, type, requires and where they land.
{
  # The id of the non-Steam shortcut, not the store's 1091500: this copy isn't installed through Steam.
  appId = "2935926241";
  title = "Cyberpunk 2077";
  install = "Cyberpunk 2077";
  exe = "bin/x64/Cyberpunk2077.exe";
  # Patch 2.51 (3.0.88.65183), as the .exe's sha256; another one launches vanilla.
  build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
  app = {
    compatTool = "GE-Proton";
    # Without Wine's Wayland driver the game sees half the ultrawide (README, "Ultrawide fixes").
    env.PROTON_ENABLE_WAYLAND = 1;
    # GE-Proton leaves FSR 4 off, and out of the game's menu, until asked. Needs 11-2 or later (overlays/default.nix).
    env.PROTON_FSR4_UPGRADE = 1;
    # RED4ext starts as a proxy winmm.dll, which Wine would take from its builtins.
    dllOverrides.winmm = "n,b";
  };
  roots = [
    "bin/x64/winmm.dll"
    # Only the config framework's bridge to Cyber Engine Tweaks, which nothing loads without CET.
    "bin/x64/plugins"
    "red4ext"
    "engine"
    "r6"
    "archive/pc/mod"
    # Loot Icons Extension has its readme beside the game folders.
    "LootIconsExtension_readme.txt"
  ];

  # Mod settings, kept when a stale writable dir is cleared and backed up.
  settings = [
    "red4ext/plugins/mod_settings/user.ini"
    "r6/storages/*"
  ];
  config = [
    "drive_c/users/steamuser/AppData/Local/CD Projekt Red/Cyberpunk 2077/UserSettings.json"
  ];
  # Modded saves stay apart, so the unmodded playthrough can't be harmed.
  owned = [
    {
      "in" = "prefix";
      path = "drive_c/users/steamuser/Saved Games/CD Projekt Red/Cyberpunk 2077";
      save = true;
    }
  ];

  default = "main";
  selections.main = {
    sides = [ "client" ];
    types = [
      "visual"
      "performance"
      "qol"
      "fix"
    ];
  };

  mods = {
    red4ext = {
      name = "red4ext-1.32.3.zip";
      hash = "sha256-RM1nL2QEAfi4rwkmb4fzDM8ipJg7rBpGUao7iNuykWU=";
      url = "https://github.com/wopss/RED4ext/releases/download/v1.32.3/red4ext-1.32.3.zip";
      page = "https://github.com/wopss/RED4ext/releases/tag/v1.32.3";
      side = "client";
      type = "library";
      test = {
        hash = "sha256-RM1nL2QEAfi4rwkmb4fzDM8ipJg7rBpGUao7iNuykWU=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    # 0.5.32, not 1.0.x: the rewrite still breaks some mods on 2.51 (jac3km4/redscript issues 231, 234, 236).
    redscript = {
      name = "redscript-v0.5.32-windows.zip";
      hash = "sha256-iCxXqAsH5FO8ijTNhDD0YKzu14lYHeh0Njjhnc+3k28=";
      url = "https://github.com/jac3km4/redscript/releases/download/v0.5.32/redscript-v0.5.32-windows.zip";
      page = "https://github.com/jac3km4/redscript/releases/tag/v0.5.32";
      side = "client";
      type = "library";
      requires = [ "red4ext" ];
      test = {
        hash = "sha256-iCxXqAsH5FO8ijTNhDD0YKzu14lYHeh0Njjhnc+3k28=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    archive-xl = {
      name = "ArchiveXL-1.29.3.zip";
      hash = "sha256-GAM7ijj4v39PpqOzzLc5uHVaBly8qrI+2/Qgi1FS6jw=";
      url = "https://github.com/psiberx/cp2077-archive-xl/releases/download/v1.29.3/ArchiveXL-1.29.3.zip";
      page = "https://github.com/psiberx/cp2077-archive-xl/releases/tag/v1.29.3";
      side = "client";
      type = "library";
      requires = [
        "red4ext"
        "redscript"
      ];
      test = {
        hash = "sha256-GAM7ijj4v39PpqOzzLc5uHVaBly8qrI+2/Qgi1FS6jw=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    tweak-xl = {
      name = "TweakXL-1.13.1.zip";
      hash = "sha256-bMUTiW1FD4KBoY8gyhITncdoAICLzZgBRtL6wtQyoc0=";
      url = "https://github.com/psiberx/cp2077-tweak-xl/releases/download/v1.13.1/TweakXL-1.13.1.zip";
      page = "https://github.com/psiberx/cp2077-tweak-xl/releases/tag/v1.13.1";
      side = "client";
      type = "library";
      requires = [
        "red4ext"
        "redscript"
      ];
      test = {
        hash = "sha256-bMUTiW1FD4KBoY8gyhITncdoAICLzZgBRtL6wtQyoc0=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    codeware = {
      name = "Codeware-1.22.4.zip";
      hash = "sha256-+AbAO0mYgwk8ISwKMo6ejy59DP0YhMX+/il2JrNPJVc=";
      url = "https://github.com/psiberx/cp2077-codeware/releases/download/v1.22.4/Codeware-1.22.4.zip";
      page = "https://github.com/psiberx/cp2077-codeware/releases/tag/v1.22.4";
      side = "client";
      type = "library";
      requires = [
        "red4ext"
        "redscript"
      ];
      test = {
        hash = "sha256-+AbAO0mYgwk8ISwKMo6ejy59DP0YhMX+/il2JrNPJVc=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    mod-settings = {
      name = "mod_settings_v0.2.39.zip";
      hash = "sha256-j+h7UloJl2ItYWi4NwMee0jhgdJ+p/lsmLgwdUxBZ80=";
      url = "https://github.com/jackhumbert/mod_settings/releases/download/v0.2.39/mod_settings_v0.2.39.zip";
      page = "https://github.com/jackhumbert/mod_settings/releases/tag/v0.2.39";
      side = "client";
      type = "library";
      requires = [
        "archive-xl"
        "red4ext"
        "redscript"
      ];
      test = {
        hash = "sha256-j+h7UloJl2ItYWi4NwMee0jhgdJ+p/lsmLgwdUxBZ80=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    input-loader = {
      name = "input_loader_v0.2.7.zip";
      hash = "sha256-egsaYojBnM0B1r98tcOSiWT3DpvE6uW5eMcAEfVJ/2M=";
      url = "https://github.com/jackhumbert/cyberpunk2077-input-loader/releases/download/v0.2.7/input_loader_v0.2.7.zip";
      page = "https://github.com/jackhumbert/cyberpunk2077-input-loader/releases/tag/v0.2.7";
      side = "client";
      type = "library";
      requires = [ "red4ext" ];
      test = {
        hash = "sha256-egsaYojBnM0B1r98tcOSiWT3DpvE6uW5eMcAEfVJ/2M=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    # Can make web requests, only once its own .ini allows a site; nothing in this list asks for one.
    redfunctions = {
      name = "redfunctions-0.25.1.zip";
      hash = "sha256-TWQv14x+owDFcfp8ziMprrKEvk4nJ68GO7XpmQ2DLCI=";
      page = "https://www.nexusmods.com/cyberpunk2077/mods/32312?tab=files&file_id=194127";
      side = "client";
      type = "library";
      requires = [
        "red4ext"
        "redscript"
      ];
      test = {
        hash = "sha256-TWQv14x+owDFcfp8ziMprrKEvk4nJ68GO7XpmQ2DLCI=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    redscript-config-framework = {
      name = "redscript-config-framework-3.4.3.zip";
      hash = "sha256-Vj7w7AugOkBEBNgNyKYjUR9QDKi5VKLiAcCmZly8B+I=";
      page = "https://www.nexusmods.com/cyberpunk2077/mods/30726?tab=files&file_id=192808";
      side = "client";
      type = "library";
      requires = [
        "codeware"
        "input-loader"
        "red4ext"
        "redfunctions"
        "redscript"
      ];
      test = {
        hash = "sha256-Vj7w7AugOkBEBNgNyKYjUR9QDKi5VKLiAcCmZly8B+I=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    # Also puts its own injectors and cyberware on ripperdocs' shelves: bought ones would go with the mod.
    digitalvixen-core = {
      name = "digitalvixen-core-5.1.1.zip";
      hash = "sha256-4CgJueBYJnLPokLARWDrLIqw75EeotcHXBM9EqGmLUs=";
      page = "https://www.nexusmods.com/cyberpunk2077/mods/28390?tab=files&file_id=192636";
      side = "client";
      type = "library";
      requires = [
        "archive-xl"
        "codeware"
        "input-loader"
        "redscript"
        "redscript-config-framework"
        "tweak-xl"
      ];
      test = {
        hash = "sha256-4CgJueBYJnLPokLARWDrLIqw75EeotcHXBM9EqGmLUs=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    # Codeware is only for its hotkeys.
    nearby-auto-loot = {
      name = "nearby-auto-loot-3.0.0.zip";
      hash = "sha256-UAfYaRbqyci0dzu5LYPZ/BO+QZOADyC4Z5D3xYlKBfM=";
      page = "https://www.nexusmods.com/cyberpunk2077/mods/34650?tab=files&file_id=192241";
      side = "client";
      type = "qol";
      requires = [
        "archive-xl"
        "codeware"
        "mod-settings"
        "red4ext"
        "redscript"
      ];
      test = {
        hash = "sha256-UAfYaRbqyci0dzu5LYPZ/BO+QZOADyC4Z5D3xYlKBfM=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    # Turns itself off beside Better Loot Markers.
    loot-icons-extension = {
      name = "loot-icons-extension-1.70.zip";
      hash = "sha256-tUPZEicetLKHwLrqYWzxa0uLr+PxQbieOXXkkpLFqN0=";
      page = "https://www.nexusmods.com/cyberpunk2077/mods/16386?tab=files&file_id=193739";
      side = "client";
      type = "qol";
      requires = [
        "archive-xl"
        "codeware"
        "mod-settings"
        "redscript"
        "tweak-xl"
      ];
      test = {
        hash = "sha256-tUPZEicetLKHwLrqYWzxa0uLr+PxQbieOXXkkpLFqN0=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    load-begone = {
      name = "load-begone-3.5.1.zip";
      hash = "sha256-PqEhzH0s77hhPSRqU5XY9yVAepl3jN7liGf+WmhexVQ=";
      page = "https://www.nexusmods.com/cyberpunk2077/mods/8144?tab=files&file_id=194459";
      side = "client";
      type = "qol";
      requires = [
        "mod-settings"
        "red4ext"
        "redscript"
      ];
      test = {
        hash = "sha256-PqEhzH0s77hhPSRqU5XY9yVAepl3jN7liGf+WmhexVQ=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    hide-read-shards = {
      name = "hide-read-shards-0.4.zip";
      hash = "sha256-06MeWmg3r0sN8xxX4raVFFXGkYxGQ3HPnkpnOFRiKog=";
      page = "https://www.nexusmods.com/cyberpunk2077/mods/2820?tab=files&file_id=132106";
      side = "client";
      type = "qol";
      requires = [
        "redscript"
      ];
      test = {
        hash = "sha256-06MeWmg3r0sN8xxX4raVFFXGkYxGQ3HPnkpnOFRiKog=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    real-vendor-names = {
      name = "real-vendor-names-2.2.0.zip";
      hash = "sha256-0l3Rn3FcS8Xihu0ReP5ph9DMrAH5rBwhZu5vwnzCOl4=";
      page = "https://www.nexusmods.com/cyberpunk2077/mods/4941?tab=files&file_id=185620";
      side = "client";
      type = "qol";
      requires = [
        "redscript"
      ];
      test = {
        hash = "sha256-0l3Rn3FcS8Xihu0ReP5ph9DMrAH5rBwhZu5vwnzCOl4=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
    # Clashes with the Immersive First Person mods.
    true-first-person-camera = {
      name = "true-first-person-camera-9.3.1.zip";
      hash = "sha256-nNFRu+PsOB3AueNOqn7GRpiML7xWo9Qsb+xN3wLib0Q=";
      page = "https://www.nexusmods.com/cyberpunk2077/mods/30558?tab=files&file_id=192814";
      side = "client";
      type = "visual";
      requires = [
        "codeware"
        "digitalvixen-core"
        "red4ext"
        "redfunctions"
        "redscript"
        "redscript-config-framework"
        "tweak-xl"
      ];
      test = {
        hash = "sha256-nNFRu+PsOB3AueNOqn7GRpiML7xWo9Qsb+xN3wLib0Q=";
        build = "d9e567071cf23b4d7ba2cc6c2e9c2333da43292aba3a5a5405c4752b90d299b2";
        played = true;
      };
    };
  };
}
