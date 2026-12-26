# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

NixOS flake for three hosts (`desktop` and `laptop`, which are workstations, and `gmktec`, a headless Incus server) and one Incus guest on the GMKtec (`claude-vm`), user `john`, with Home Manager as a NixOS module. The README is the user-facing manual (install, everyday use, the Arch-to-NixOS mapping). Keep it accurate when behavior changes.

## Commands

```sh
nix flake check     # evaluates both hosts, runs the niri and Noctalia config checks
nix build .#nixosConfigurations.<host>.config.system.build.toplevel   # full build of one host, no activation
nix fmt             # nixfmt-tree over every .nix file; also reformats the generated hardware-configuration.nix files, so don't commit those hunks
sudo nixos-rebuild switch --flake ~/nixos-config        # apply on this machine (fish abbr: nrs)
```

- **Flakes only see files git tracks.** A new file has to be `git add`ed before `nix flake check` or a build can see it. Otherwise you get "path does not exist" errors.
- `nixos-rebuild` needs sudo and changes the running system. Ask before you run it. `nix flake check` and `nix build` are safe ways to verify a change.
- `nix flake update [input]` changes `flake.lock`. Do it only when asked.

## Architecture

- `flake.nix` `mkHost` builds each host from `hosts/<host>/` + `modules/nixos/` + Home Manager, which loads `home/john.nix` → `modules/home/`. `modules/*/default.nix` are plain import lists of what every host gets, headless ones included. The graphical session and its apps are in `modules/nixos/workstation.nix` (which also adds `modules/home/workstation.nix`), imported by the desktop's and laptop's `default.nix`. Add a new module to the workstation lists unless a headless host needs it too.
- Module args: NixOS modules get `inputs` (`specialArgs`). Home Manager modules get `inputs` and `repoDir` (`extraSpecialArgs`). `useGlobalPkgs = true`, so HM uses the system `pkgs`, overlay included.
- Shared settings go in `modules/`. A host's `default.nix` holds only what differs on that machine. Host-specific HM settings go there under `home-manager.users.john.*` (example: the desktop links `niri/host.kdl`).
- `config/` holds plain config files that modules read (`builtins.readFile`, `lib.importTOML`/`importJSON`) or link.
- `pkgs/` holds local derivations, called with `pkgs.callPackage` from the module that uses them. Their source is a pinned `flake = false` input (e.g. `librepods`).

### Store-managed vs. live configs

Most configs are copied into the Nix store. You must rebuild before an edit takes effect. A few are live symlinks into the checkout via `config.lib.file.mkOutOfStoreSymlink "${repoDir}/config/..."`, so edits take effect at once and apps can write to them:

- `config/nvim/` (lazy.nvim rewrites `lazy-lock.json`)
- `config/claude/settings.json` (Claude Code rewrites it; `home.activation` links it directly to the checkout, because its temp file can't go next to a store link), `config/claude/keybindings.json` (`/keybindings` edits it), `config/claude/CLAUDE.md` (`/memory` edits it; global instructions for every session), `config/claude/rules/pstack-models.md` (`/pstack:setup-pstack` rewrites it; linked by `home.activation` like `settings.json`)
- `config/vicinae/settings.json`, `config/herdr/config.toml` (their apps rewrite them), `config/bind-palette/ignore` (the bind palette's hide lists rewrite it)

This requires the repo at `/home/john/nixos-config` (`repoDir` in `flake.nix`). Because apps write into these files, `git status` can show changes nobody made by hand. Check the diff before you commit them.

Noctalia is different. `modules/home/noctalia.nix` generates its shared config read-only from a Nix attrset. GUI changes go to `~/.local/state/noctalia/settings.toml`, and per-monitor settings belong there, not in the repo.

### Package sources

- Everything comes from stable nixpkgs (`nixos-26.05`) except the short list in `overlays/default.nix`: the `inherit (unstable)` packages, `noctalia`, which is patched on top of unstable, and `niri`, pinned to a commit on upstream's main. To get a missing or outdated package, add it to the `inherit` list. Do not move the system to unstable. Update the README's "Unstable exceptions" table when that list changes.
- nixpkgs and Home Manager must stay on the same release (`nixos-YY.MM` / `release-YY.MM`). Bump both together.
- Never change `system.stateVersion` (`hosts/*/default.nix`) or `home.stateVersion` (`home/john.nix`) on upgrades.
- Prefer a Home Manager `programs.<name>` module over a bare `home.packages` entry when one exists.

### Things that cross files

- **Neovim**: Mason is disabled (`config/nvim/lua/plugins/nix.lua`). Every LSP, formatter, and linter LazyVim uses has to be in `programs.neovim.extraPackages` in `modules/home/neovim.nix`. A new LazyVim extra means adding its tools there. `pyright` and `rust-analyzer` are in `modules/home/dev.nix` instead, because Claude Code's LSP plugins use them too.
- **Niri**: `config/niri/config.kdl` ends with `include optional=true "host.kdl"`. The desktop fills it with `hosts/desktop/niri-outputs.kdl`. The laptop has none. Its last line includes `noctalia.kdl` the same way, Noctalia's rendered colors. The `niri-config` check validates all cases, so keep `config.kdl` valid with and without the includes. The login screen runs a separate niri (`config/greeter/niri.kdl`, `modules/nixos/greeter.nix`) that appends the same host outputs; the check validates it for both hosts. Niri starts `xwayland-satellite` on demand, so do not add it to `spawn-at-startup`.
- **Noctalia plugins**: a plugin's `dependencies` (in its `plugin.toml`, under `~/.local/state/noctalia/plugins/materialized/`) are commands it runs from PATH. Noctalia doesn't install them. They go in `home.packages` in `modules/home/noctalia.nix`, except `gpu-screen-recorder`, which needs the capability wrapper from `programs.gpu-screen-recorder` in `modules/nixos/desktop.nix`. `harveywuk/airpods` depends on the librepods daemon from `modules/home/airpods.nix` + `pkgs/librepods.nix`.
- **Claude Code skills**: `config/claude/skills/` is vendored (HM links each skill file by file). `config/claude/skills-lock.json` pins each skill's source commit. To refresh a skill, re-copy it from source and update the pin. `diff-notes`, `friend-prompt`, `refine-prompt` and `steam-add-game` are written here, so they have no pin. Mods (plugins with hooks) are vendored in `config/claude/mods/` and pinned there too, except `pasted-image-preview` and `active-skills`, which are written here; `pasted-image-preview` runs `claude-paste-preview` (`config/claude/paste-preview.sh`) from PATH. Each is linked into `~/.claude/skills` as one folder in `modules/home/claude.nix`, because Claude Code refuses a module that resolves outside its folder, which file-by-file links do.
- **Git guardrails**: `config/claude/settings.json` runs `block-dangerous-git` (`config/claude/block-dangerous-git.sh`, packaged in `modules/home/claude.nix`) before every Bash call: a plain `git push` and risky `gh` commands (merges, repo changes, `gh api` writes) ask the user, destructive git commands are blocked. It parses the command with `shfmt`, so heredoc bodies and quoted text don't count, but code fed to `bash -c`/`eval`/a shell's stdin does. If it blocks you, stop and ask; don't work around it. Commands it should catch go in the `git-guardrails` check in `flake.nix`. The `git-guardrails-claude-code` skill itself comes from the `mattpocock-skills` flake input, not `config/claude/skills/`, and running it would add a second hook.
- **Claude session diff**: hooks in `config/claude/settings.json` call `claude-session-diff` (`config/claude/session-diff.sh`, packaged in `modules/home/claude.nix`). New tools the script calls go in that package's `runtimeInputs`. The `diff-notes` skill reads the notes. Details are in the README.
- **Herdr agent cards**: `config/herdr/agent-cards/` is a herdr plugin that draws in a pane docked in every tab, because plugins can't touch herdr's sidebar. `config/herdr/config.toml` hides that sidebar. Its colors come from WezTerm's `colors/Noctalia.toml`. The panel claims its right-clicks with `pane.input.set`, so its own menu opens instead of herdr's. Don't use `layout.apply` to place the pane: it kills the processes in a tab's panes. Details are in the README.
- **Bind palette**: `pkgs/bind-palette/` reads every app's live binds (niri's `config.kdl`, qutebrowser's dump from `config/qutebrowser/bindsdump.py`, nvim, kanata's keymap, herdr's `config.toml`, WezTerm's `show-keys`). Its niri reader expects one bind per line in `config.kdl`; the `bind-palette` check fails if a niri row isn't a valid `niri msg action`. WezTerm callbacks in `keys.lua` go through `named()` (a named event), so the palette shows a name.
- **Kanata**: `config/kanata/keymap.kbd` is shared. The laptop runs two instances from it (`hosts/laptop/default.nix`), so `nix flake check` prints a race-condition warning. It doesn't apply, because their device filters never overlap. Each instance needs its own TCP `port` (an assertion in `modules/nixos/kanata.nix` checks): the game focus watcher (`modules/home/game-focus-watcher.nix`) switches all of them. `base` must stay the keymap's first layer, and a new game layer goes in that module's `layers` list.
- **Firewall**: Syncthing runs as a HM user service and can't open ports. Its ports are in `modules/nixos/workstation.nix`, as are Lan Mouse's and lan-clip's (tailnet only).
- **Game streaming**: `hosts/desktop/sunshine.nix` (Sunshine, tailnet only) and Moonlight in `hosts/laptop/default.nix`. The output name and normal mode there must match `hosts/desktop/niri-outputs.kdl`. `sunshine-stream-guard` takes a bound video port (UDP 47998) to mean "a client is streaming", and restarts `lan-mouse-lock-sync` afterwards. Moonlight gets the `passthrough` layer in `modules/home/game-focus-watcher.nix`, because the desktop's kanata already applies the keymap to Sunshine's keyboard.
- **Steam game mods**: `modules/nixos/steam-mods/` (its `README.md` has the mod list format), imported by the desktop only, with the `mod` command in `pkgs/mod/`. `steam-config-nix` (pinned to a commit; read the diff before moving it) writes the launch options of listed games. `mods-launch` runs the game in a `bwrap` overlay, so never put mod files in the install dir. The `game-mods` skill is in this repo's `.claude/skills/`, not `config/claude/skills/`, because it edits its own files. Its notes and cheat sheets are in `~/.local/share/mods/notes/`. The cheat sheet's window rule is `mods-keys` in `config/niri/config.kdl`.
- **Theme colors**: Niri's focus ring and border, WezTerm, Starship, Neovim, Vicinae, qutebrowser, Dolphin, the idle screensaver, Claude Code's theme and its status line, the kanata keymap viewer, and the login screen get their colors from Noctalia templates (`theme.templates.user` in `modules/home/noctalia.nix`). `config/starship.toml`, `config/claude/statusline-colors.sh`, `config/screensaver/colors.sh` and `config/kanata/keymap-colors.css` are templates with `{{colors.<role>.default.hex}}` placeholders, not plain configs. Don't hardcode a color scheme in those apps or enable the built-in/community templates for them: their hooks edit configs in place. `templates.user` entries may use those template files as `input_path` (`noctalia-templates` input), because they write only their output. Neovim's lands in the live checkout as `config/nvim/colors/noctalia.lua`, which is gitignored.
- **qutebrowser**: `modules/home/qutebrowser.nix`. Bitwarden is qutewarden (`qutewarden` flake input, pinned to a commit in its URL; read the diff before moving it) over `rbw`. rbw's `config.json` is not managed by Home Manager, because it holds the Bitwarden email: the email is set by hand, and activation sets only the pinentry. The picker is Vicinae, through an adapter named `dmenu`, because qutewarden passes its prompt only to pickers it knows by name; a prompt with no rows (free text) goes to fuzzel, since Vicinae's dmenu never returns typed text. `qutebrowser-ipc` sends commands to the open instance. Noctalia's color reload and the adblock timer use it. A new uBO `filters-<year>.txt` goes in that module's list, because qutebrowser doesn't follow `!#include`.
- **Backlog**: `pkgs/backlog/` (tests in `tests.nix`, run by `nix flake check`), `modules/home/backlog.nix`, `Mod+B` in `config/niri/config.kdl`. Its project list is `secrets/backlog-projects.age`, decrypted by the script from the checkout, not by an `age.secrets` entry; it names the private tracker, so never write its contents into a tracked file. The picker is Vicinae, but the typed line goes to fuzzel (Vicinae's dmenu never returns typed text); fuzzel's colors come from the `fuzzel` Noctalia template, copied into a config the script writes each run, since fuzzel 1.14 fails on a missing include.
- **Python**: project venvs use `uv` with managed Pythons (`UV_PYTHON_PREFERENCE=only-managed`), which run through nix-ld. Don't add pip-installed native packages to Nix's Python.

## Conventions

- The repo is public. No secrets, passwords, or tokens in Nix code. They would also become world-readable in `/nix/store`. Secrets are set by hand after install, or encrypted with agenix in `secrets/` (`SECURITY.md`). `.gitleaks.toml` is public too, so its rules stay generic.
- Comments explain *why* (often the Arch behavior being reproduced or a bug being worked around) and point to the related file. Follow the same style.
- Pull requests reference their private ticket as `Planning: 12`, a bare number with no `#`. Nothing else about that tracker goes in this repo: not its name, and not its issue text.
- Commit messages: short imperative subject, then a body that explains the reason for the change.
