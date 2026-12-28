{
  description = "NixOS configuration for john's desktop, laptop and GMKtec server";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
    # Only for the few packages that are missing or too old on stable;
    # see overlays/default.nix and the README.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    home-manager = {
      # Keep this branch in step with the nixpkgs branch above.
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Linked to ~/Pictures/Wallpapers; Noctalia's default wallpaper comes from here.
    wallpapers = {
      url = "github:jpierre-7/Wallpapers";
      flake = false;
    };
    # Patched AirPods daemon for the Noctalia AirPods plugin; built by pkgs/librepods.nix.
    librepods = {
      url = "github:harveywuk/librepods";
      flake = false;
    };
    # Session graph in herdr; pkgs/zoetrope.nix builds it, and modules/home/herdr.nix
    # links the herdr plugin from the same source.
    zoetrope = {
      url = "github:furkankly/zoetrope";
      flake = false;
    };
    # Pixel HQ, a layout and mods for the herdr desktop app; linked by
    # modules/home/herdr.nix. Mods are unsandboxed JavaScript that runs programs,
    # so read the diff before moving it.
    pixel-hq = {
      url = "github:bnhan2710/pixel-hq";
      flake = false;
    };
    # Clipboard sync for Lan Mouse; built by pkgs/lan-clip.nix. It reads the Lan
    # Mouse private key and every copy, and it's a new project from one author,
    # so it stays on this reviewed commit: read the diff before moving the rev.
    lan-clip = {
      url = "github:johanjongsma/lan-clip/5e5126dfdf99ce9dba92b5e9ef474a6b6831d849";
      flake = false;
    };
    # Bitwarden (rbw) userscript for qutebrowser; its Home Manager module is
    # imported in modules/home/qutebrowser.nix. It handles vault secrets and
    # comes from one author, so it stays on a fixed commit that `nix flake
    # update` can't move: read the diff before changing the rev. Its
    # home-manager input only feeds its own checks.
    qutewarden = {
      url = "github:HefKer/qutewarden/d981ad533121d6a60d59c6714e0eee854c9ceac8";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    # QuickActions, a Vencord userplugin built into Vesktop's Vencord
    # (pkgs/vencord-userplugins.nix). Pinned to a commit: it runs inside
    # Discord with the account's session, so read the diff before moving it.
    vc-actions = {
      url = "github:HefKer/vc-actions/0eb1ff8ef5c62539cb6d1eec482bdc1c6eee4e83";
      flake = false;
    };
    # Only for the git-guardrails-claude-code skill, linked in
    # modules/home/claude.nix. Its hook isn't taken from here: that's
    # config/claude/block-dangerous-git.sh.
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };
    # Snapmaker Orca slicer, built from Snapmaker's source with a recipe based
    # on nixpkgs' orca-slicer; modules/nixos/snapmaker-orca.nix. Not cached
    # anywhere, so each new version compiles locally.
    snapmaker-orca = {
      url = "github:chrstnwhlrt/nix-snapmaker-orca";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };
    # Partition layout of the GMKtec (hosts/gmktec/disko.nix): it formats the
    # disk at install time and supplies fileSystems afterwards.
    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Encrypted secrets, see SECURITY.md.
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Writes per-game Steam launch options, for modules/nixos/steam-mods/. It
    # edits Steam's own config files, so it stays on a reviewed commit: read the
    # diff before moving the rev.
    steam-config-nix = {
      url = "github:different-name/steam-config-nix/64ed84993738d84cf10dfe6011bc85177414ac2d";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # The pre-commit hook that nix develop installs.
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Noctalia's community theme templates, the ones its Templates store
    # downloads. modules/home/noctalia.nix renders the Neovim and Vicinae ones.
    noctalia-templates = {
      url = "github:noctalia-dev/community-templates";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      system = "x86_64-linux";

      # Where this repo is cloned on each machine. Configs that apps rewrite
      # themselves (and the Neovim config) are symlinked here instead of into
      # the read-only Nix store, so they stay editable without a rebuild.
      repoDir = "/home/john/nixos-config";

      mkHost =
        hostname:
        nixpkgs.lib.nixosSystem {
          specialArgs = { inherit inputs; };
          modules = [
            ./hosts/${hostname}
            ./modules/nixos
            home-manager.nixosModules.home-manager
            {
              networking.hostName = hostname;
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                # Move pre-existing files aside instead of failing the first switch.
                backupFileExtension = "hm-backup";
                extraSpecialArgs = { inherit inputs repoDir; };
                users.john = ./home/john.nix;
              };
            }
          ];
        };

      # Package set of a real host, so checks use the same versions (and overlay) as the machines.
      pkgs = self.nixosConfigurations.desktop.pkgs;
      hm = self.nixosConfigurations.desktop.config.home-manager.users.john;

      # gitleaks reads .gitleaks.toml. nixfmt skips the generated hardware
      # configs, as they aren't meant to be reformatted.
      preCommit = inputs.git-hooks.lib.${system}.run {
        src = ./.;
        hooks = {
          gitleaks.enable = true;
          nixfmt = {
            enable = true;
            excludes = [ "hardware-configuration\\.nix$" ];
          };
        };
      };
    in
    {
      nixosConfigurations = {
        desktop = mkHost "desktop";
        laptop = mkHost "laptop";
        gmktec = mkHost "gmktec";
        # Incus guest on the GMKtec, not a machine of its own.
        claude-vm = mkHost "claude-vm";
      };

      formatter.${system} = nixpkgs.legacyPackages.${system}.nixfmt-tree;

      # Entering this shell once installs the pre-commit hook on this machine.
      devShells.${system}.default = pkgs.mkShell {
        inherit (preCommit) shellHook;
        packages = preCommit.enabledPackages;
      };

      # `nix flake check` parses the hand-written niri config and the generated
      # Noctalia config with the exact versions that will run them.
      checks.${system} = {
        niri-config = pkgs.runCommand "niri-config-check" { nativeBuildInputs = [ pkgs.niri ]; } ''
          export HOME=$TMPDIR
          mkdir cfg
          cp ${./config/niri/config.kdl} cfg/config.kdl
          niri validate -c cfg/config.kdl
          # Again with the desktop's outputs in place of the optional include.
          cp ${./hosts/desktop/niri-outputs.kdl} cfg/host.kdl
          niri validate -c cfg/config.kdl
          # Again with Noctalia's colors: a bad one would stop niri loading its config.
          sed -E 's/\{\{[^}]*\}\}/#000000/g' \
            ${pkgs.noctalia}/share/noctalia/assets/templates/niri/niri.kdl > cfg/noctalia.kdl
          niri validate -c cfg/config.kdl
          # The login screen's niri (modules/nixos/greeter.nix), with each host's outputs.
          niri validate -c ${self.nixosConfigurations.desktop.config.environment.etc."greetd/niri.kdl".source}
          niri validate -c ${self.nixosConfigurations.laptop.config.environment.etc."greetd/niri.kdl".source}
          touch $out
        '';

        # Sample commands against the hook, in all three outcomes. Exit 2 blocks;
        # exit 0 asks if the hook printed its JSON and allows if it printed nothing.
        git-guardrails =
          pkgs.runCommand "git-guardrails-check"
            {
              nativeBuildInputs = [
                pkgs.gnugrep
                pkgs.jq
                pkgs.shfmt
              ];
            }
            ''
              # Same shell options as writeShellApplication in modules/home/claude.nix.
              expect() {
                want=$1
                reply=$(jq -n --arg c "$2" '{tool_input: {command: $c}}' \
                  | bash -euo pipefail ${./config/claude/block-dangerous-git.sh} 2>/dev/null) && code=0 || code=$?
                got=allow
                if [ "$code" = 2 ]; then
                  got=block
                elif [ "$code" != 0 ]; then
                  got="exit $code"
                elif [ -n "$reply" ]; then
                  got=$(jq -r .hookSpecificOutput.permissionDecision <<<"$reply")
                fi
                # One row per case, newlines shown as \n: `nix log` prints the table.
                if [ "$got" = "$want" ]; then
                  printf 'ok    %-5s %s\n' "$got" "''${2//$'\n'/\\n}"
                else
                  printf 'FAIL  %-5s %s (want %s)\n' "$got" "''${2//$'\n'/\\n}" "$want"
                  failed=1
                fi
              }
              failed=0

              expect ask 'git push'
              expect ask 'git push origin main'
              expect ask 'git -C /some/path push'
              expect ask 'git -C "/some path" push'
              expect ask 'git -c x=y push'
              expect ask 'git --no-pager push'
              expect ask 'git  push'
              expect ask 'git add . && git push'
              expect ask 'git push --dry-run'
              expect ask 'git push --follow-tags'
              expect ask 'bash -c "git push"'
              expect ask 'sh -c '"'"'git status && git push'"'"
              expect ask 'sudo -u john bash -c "git push"'
              expect ask 'eval "git push origin main"'
              expect ask 'bash <<< "git push"'
              expect ask $'bash <<\'EOF\'\ncd /repo\ngit push\nEOF'
              expect ask $'bash -s <<EOF\ngit push origin "$branch"\nEOF'
              expect ask 'echo "git push" | bash'
              expect ask 'cmd="git push"; bash -c "$cmd"'
              expect ask $'cat <<EOF\n$(git push)\nEOF'
              expect ask 'echo "$(git push)"'
              expect ask 'env GIT_TRACE=1 git push'
              expect ask 'timeout 60 git push'
              expect ask '/usr/bin/git push'
              expect ask 'ssh host "cd repo && git push"'
              expect ask 'herdr pane run 1 "git push"'
              expect ask $'git \\\npush'

              # Shell code the hook can't read asks, even with no git in sight.
              expect ask 'bash -c "$cmd"'
              expect ask 'eval "$(some-tool)"'
              expect ask 'curl -s https://example.com/x.sh | sh'

              expect block 'git push --force'
              expect block 'git push -f origin main'
              expect block 'git push -uf origin main'
              expect block 'git push --force-with-lease'
              expect block 'git push origin +main'
              expect block 'git -C /some/path push --force'
              expect block 'git push --force --dry-run'
              expect block 'git reset --hard'
              expect block 'git reset --hard HEAD~1'
              expect block 'git -C /some/path reset --hard'
              expect block 'git clean -f'
              expect block 'git clean -fd'
              expect block 'git clean -xdf'
              expect block 'git branch -D topic'
              expect block 'git branch --delete --force topic'
              expect block 'git branch -d -f topic'
              expect block 'git checkout .'
              expect block 'git checkout -- .'
              expect block 'git restore .'
              expect block 'git restore --source=HEAD .'
              expect block 'git filter-repo --force'
              expect block 'git filter-branch'
              expect block 'git-filter-repo --force'
              expect block 'git push && git reset --hard'
              expect block 'bash -c "git push --force"'
              expect block 'bash -c "git checkout ."'
              expect block $'bash <<\'EOF\'\ngit reset --hard\nEOF'
              expect block 'eval "git clean -fd"'
              expect block 'sh -c "bash -c '"'"'git push --force'"'"'"'
              expect block 'echo "$(git reset --hard)"'
              expect block 'xargs git branch -D'
              expect block 'git branch -d topic --force'
              expect block 'git branch --force topic -d'
              expect block 'git branch -df topic'
              expect block 'git branch -fd topic'
              expect block 'git branch -rdf origin/topic'
              expect block 'git branch -dr origin/topic -f'
              expect block 'git branch -d -qf topic'
              # -f and -d inside a branch name aren't flags.
              expect allow 'git branch -d cyberpunk-fsr4'
              expect allow 'git branch -f my-dev main'
              expect allow 'git branch -dr origin/my-fix'
              expect block 'ssh host git push --force'
              expect block 'echo "git reset --hard" | bash'
              expect block 'git rebase -x "git push --force" main'

              expect allow 'git status'
              expect allow 'git log --oneline'
              expect allow 'git add .'
              expect allow 'git clean -n'
              expect allow 'git branch -d topic'
              expect allow 'git reset --soft HEAD~1'
              expect allow 'git checkout main'
              expect allow 'git restore file.txt'
              expect allow 'git pull --ff-only; git status -f'
              expect allow 'git push-foo'
              expect allow 'echo hi'

              # Text that only mentions a command: heredoc bodies, quoted strings.
              expect allow $'python3 - <<\'EOF\'\n# the Claude hook that asks before a git push\nprint("ok")\nEOF'
              expect allow $'cat > notes.md <<\'EOF\'\nNever run git reset --hard here.\nEOF'
              expect allow 'git commit -m "Explain why git reset --hard was wrong"'
              expect allow 'git commit -m "explain git push"'
              expect allow $'git commit -F - <<\'EOF\'\nStop git push --force\nEOF'
              expect allow 'gh issue create --title x --body "never git push --force"'
              expect allow 'echo "git push --force" > notes.txt'
              expect allow 'grep -rn "git reset --hard" config'
              expect allow 'ls # not git push --force'
              expect allow 'git log --grep="reset --hard"'
              expect allow 'bash scripts/build.sh'
              expect allow 'bash -c "git status"'
              expect allow 'bash -c '"'"'git commit -m "no git push here"'"'"
              expect allow $'bash <<\'EOF\'\necho "git push"\nEOF'
              expect allow 'git rebase -i main'

              expect ask 'gh pr merge 1 --rebase'
              expect ask 'gh repo delete some/repo --yes'
              expect ask 'gh repo edit --visibility public'
              expect ask 'gh issue delete 1'
              expect ask 'gh release delete v1'
              expect ask 'gh secret set TOKEN'
              expect ask 'gh api -X DELETE repos/some/repo'
              expect ask 'gh api --method=PUT repos/some/repo/branches/main/protection'
              expect ask 'gh api repos/some/repo/issues -f title=x'
              expect ask 'cd /tmp && gh pr merge 1'

              expect allow 'gh pr view 1'
              expect allow 'gh pr create --fill'
              expect allow 'gh issue create --title x --body y'
              expect allow 'gh repo view some/repo'
              expect allow 'gh api repos/some/repo --jq .state'
              expect allow 'gh api -X GET repos/some/repo'
              expect allow 'gh run list; echo pr merge'

              [ "$failed" = 0 ]
              touch $out
            '';

        # The model router's table, with Jev's answers given (no network in a check).
        model-router =
          pkgs.runCommand "model-router-check"
            {
              nativeBuildInputs = [
                pkgs.gnugrep
                pkgs.jq
              ];
            }
            ''
              failed=0
              expect() {
                want=$1
                reply=$(jq -n --arg t "$2" --arg m "$3" \
                  '{tool_input: ({subagent_type: $t, description: "d", prompt: "p"} + (if $m == "" then {} else {model: $m} end))}' \
                  | MODEL_ROUTER_ANSWERS=$4 HOME=$TMPDIR bash -euo pipefail ${./config/claude/model-router.sh})
                got=unchanged
                if [ -n "$reply" ]; then
                  got=$(jq -r .hookSpecificOutput.updatedInput.model <<<"$reply")
                  jq -e '.hookSpecificOutput.updatedInput | .prompt == "p" and .subagent_type == $t' --arg t "$2" <<<"$reply" >/dev/null || got="lost input"
                fi
                if [ "$got" = "$want" ]; then echo "ok    $got $2 $4"; else echo "FAIL  $got $2 $4 (want $want)"; failed=1; fi
              }
              easy_lookup='{"lookup":0.9,"hard":0.1,"risky":0.1}'
              easy_edit='{"lookup":0.1,"hard":0.1,"risky":0.1}'
              expect haiku Explore "" "$easy_lookup"
              expect haiku "" "" "$easy_lookup"
              expect sonnet general-purpose "" "$easy_edit"
              expect unchanged general-purpose "" '{"lookup":0.9,"hard":0.8,"risky":0.1}'
              expect unchanged general-purpose "" '{"lookup":0.1,"hard":0.1,"risky":0.8}'
              expect unchanged general-purpose "" '{"lookup":0.1,"hard":0.5,"risky":0.1}'
              expect unchanged general-purpose "" '{"lookup":0.5,"hard":0.1,"risky":0.5}'
              expect unchanged general-purpose opus "$easy_edit"
              expect unchanged pstack:poteto-agent "" "$easy_edit"
              expect unchanged fork "" "$easy_edit"
              [ "$failed" = 0 ]
              touch $out
            '';

        # The needs-you hook notifies only on a clear "waiting" answer, given here
        # (no network in a check); notify-send is a stub that records its title.
        needs-you =
          pkgs.runCommand "needs-you-check"
            {
              nativeBuildInputs = [
                pkgs.gnugrep
                pkgs.jq
              ];
            }
            ''
              mkdir bin
              printf '#!/bin/sh\necho "$5" >> %s/sent\n' "$PWD" > bin/notify-send
              chmod +x bin/notify-send
              export PATH=$PWD/bin:$PATH HOME=$TMPDIR
              run() {
                jq -n --arg m "$2" '{cwd: "/home/john/nixos-config", last_assistant_message: $m}' \
                  | NEEDS_YOU_ANSWER=$1 bash -euo pipefail ${./config/claude/needs-you.sh}
              }
              run 0.9 "Which one do you want?"
              run 0.5 "Next: optional"
              run 0.1 "Done."
              run 0.9 ""
              [ "$(cat sent)" = "Claude needs you: nixos-config" ] || { echo "FAIL sent: $(cat sent)"; exit 1; }
              touch $out
            '';

        # bind-palette's readers against the real configs: each scope it can read
        # here gives rows, and every niri row it would run is a `niri msg action`
        # niri accepts, flags included; every pattern in the ignore file compiles and the
        # file hides some rows but not all. nvim and WezTerm need their running setup.
        bind-palette =
          pkgs.runCommand "bind-palette-check"
            {
              nativeBuildInputs = [
                pkgs.niri
                (pkgs.callPackage ./pkgs/bind-palette { kanataKeymap = ./config/kanata/keymap.kbd; })
              ];
            }
            ''
              export HOME=$TMPDIR XDG_CONFIG_HOME=$TMPDIR/config
              mkdir -p $XDG_CONFIG_HOME/niri $XDG_CONFIG_HOME/herdr $XDG_CONFIG_HOME/herdr-app $XDG_CONFIG_HOME/bind-palette
              cp ${./config/niri/config.kdl} $XDG_CONFIG_HOME/niri/config.kdl
              cp ${./config/bind-palette/ignore} $XDG_CONFIG_HOME/bind-palette/ignore
              cp ${./config/herdr/config.toml} $XDG_CONFIG_HOME/herdr/config.toml
              mkdir -p $HOME/.claude && cp ${./config/claude/keybindings.json} $HOME/.claude/keybindings.json
              # The app writes keys.json itself, so the repo has none: a sample in its format.
              echo '{"global":{"alt-]":"tab.next","ctrl--":"app.zoom_out"},"terminal":{"ctrl-backspace":"send:\u0017"}}' \
                >$XDG_CONFIG_HOME/herdr-app/keys.json
              bind-palette list --all >rows
              bind-palette list 2>err | wc -l >shown
              bind-palette list --hidden | wc -l >hidden
              ! grep "invalid pattern" err || { echo "FAIL ignore file"; failed=1; }
              [ "$(<shown)" -gt 0 ] && [ "$(<hidden)" -gt 0 ] || { echo "FAIL ignore file hides all or none"; failed=1; }
              for scope in niri noctalia kanata herdr herdr-app claude; do
                n=$(grep -c "^$scope"$'\t' rows || true)
                echo "$scope: $n rows"
                [ "$n" -gt 0 ] || failed=1
              done
              grep -qF $'niri\tMod+Ctrl+Slash\tShow the kanata keymap\t' rows || { echo "FAIL keymap viewer row"; failed=1; }
              grep -qF $'claude\tSelect: Alt+j\tselect next\t' rows || { echo "FAIL claude row"; failed=1; }
              ! grep -qF $'claude\tScroll: Ctrl+end' rows || { echo "FAIL claude null bind shown"; failed=1; }
              for row in $'Alt+]\ttab next' $'Ctrl+-\tapp zoom out' $'terminal: Ctrl+Backspace\tsend ^W'; do
                grep -qF "herdr-app"$'\t'"$row" rows || { echo "FAIL herdr-app row: $row"; failed=1; }
              done
              grep -oP '^niri\t[^\t]*\t[^\t]*\tniri msg action \K.*' rows | sort -u >actions
              while read -r action rest; do
                help=$(niri msg action "$action" --help 2>&1) || { echo "FAIL not an action: $action"; failed=1; continue; }
                for flag in $(grep -oP -- '--[a-z-]+(?= )' <<<"$rest"); do
                  grep -q -- "$flag" <<<"$help" || { echo "FAIL $action has no $flag"; failed=1; }
                done
              done <actions
              [ -z "''${failed:-}" ]
              touch $out
            '';

        noctalia-config =
          pkgs.runCommand "noctalia-config-check" { nativeBuildInputs = [ pkgs.noctalia ]; }
            ''
              export HOME=$TMPDIR XDG_CONFIG_HOME=$TMPDIR/config XDG_STATE_HOME=$TMPDIR/state
              noctalia config validate ${hm.xdg.configFile."noctalia/noctalia-config.toml".source}
              noctalia plugins lint ${./config/noctalia/plugins}
              touch $out
            '';

        # pkgs/backlog/ against fakes of gh, the picker, the box and the clipboard.
        backlog = pkgs.callPackage ./pkgs/backlog/tests.nix { };

        # pkgs/game-focus-watcher/: its layer switching against fake niri events and a fake kanata.
        game-focus-watcher =
          pkgs.runCommand "game-focus-watcher-check" { nativeBuildInputs = [ pkgs.python3 ]; }
            ''
              python3 ${./pkgs/game-focus-watcher/test.py} ${./pkgs/game-focus-watcher/game-focus-watcher.py}
              touch $out
            '';

        # config/qutebrowser/bookmarksync.py: the bookmark merge keeps both machines' changes.
        bookmarksync = pkgs.runCommand "bookmarksync-check" { nativeBuildInputs = [ pkgs.python3 ]; } ''
          python3 ${./config/qutebrowser/bookmarksync.py}
          touch $out
        '';

        # modules/nixos/steam-mods/: which mods a selection deploys, and that a bad list fails.
        steam-mods = pkgs.callPackage ./modules/nixos/steam-mods/tests.nix { };

        # pkgs/repeat/: a replay's argv comes back exactly, with no shell in between.
        repeat = pkgs.callPackage ./pkgs/repeat/tests.nix { };

        # pkgs/kanata-keymap/: keymap-drawer draws config/kanata/keymap.kbd plus the Wooting's Fn
        # layer (config/kanata/wooting-fn.yaml), and every key the base layer maps carries its kbd
        # action, so the viewer's search finds it.
        kanata-keymap =
          pkgs.runCommand "kanata-keymap-check"
            {
              nativeBuildInputs = [
                (pkgs.callPackage ./pkgs/kanata-keymap { })
                pkgs.jq
              ];
            }
            ''
              export XDG_CACHE_HOME=$TMPDIR
              mkdir kanata
              cp ${./config/kanata/keymap.kbd} kanata/keymap.kbd
              cp ${./config/kanata/keymap-drawer.yaml} kanata/keymap-drawer.yaml
              cp ${./config/kanata/wooting-fn.yaml} kanata/wooting-fn.yaml
              kanata-keymap-render kanata
              grep -q '<svg' $TMPDIR/kanata-keymap/keymap.svg
              jq -e '.layers[] | select(.name == "base") | [.keys[] | select(.raw != "")]
                | any(.src == "a" and .raw == "@hra" and .h == "Super")' $TMPDIR/kanata-keymap/keymap.json
              # The passthrough chord's switch alias has its legend, not its raw form.
              jq -e '[.layers[] | select(.name != "wooting-fn") | .keys[] | select(.src == "esc")] | all(.t == "Esc")' $TMPDIR/kanata-keymap/keymap.json
              # The Wooting's Fn layer keeps its own legends: nothing falls through to defsrc.
              jq -e '.layers[] | select(.name == "wooting-fn") | (.keys | length) == 61 and all(.keys[]; .inherited | not)
                and any(.keys[]; .t == "Fn" and .held)' $TMPDIR/kanata-keymap/keymap.json
              touch $out
            '';
      };
    };
}
