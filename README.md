# nixos-config

NixOS configuration for my desktop and laptop: a flake with Home Manager as a
NixOS module. It replaces my Arch + GNU Stow
[dotfiles](https://github.com/jpierre-7/dotfiles). A fresh install becomes the
full system with one `nixos-install` (or `nixos-rebuild switch`).

- nixpkgs **nixos-26.05**, Home Manager **release-26.05** (keep them on the same release)
- Hosts: `desktop` and `laptop`; user `john` on both

| Piece | Choice |
|---|---|
| Compositor / shell | [Niri](https://github.com/YaLTeR/niri) + [Noctalia](https://noctalia.dev) |
| Login | Omarchy-style Quickshell greeter on greetd, GNOME Keyring unlocked through PAM |
| Terminal, shell, prompt | WezTerm, Fish, Starship |
| Editor | Neovim with LazyVim; LSPs and formatters from Nix |
| Launcher | Vicinae |
| Boot | Limine (UEFI) |
| Network | NetworkManager, Tailscale, NixOS firewall |
| Sync | Syncthing (user service) |
| Mouse, keyboard, clipboard sharing | Lan Mouse + lan-clip, over the tailnet |
| Game streaming | Sunshine (desktop) → Moonlight (laptop), over the tailnet |
| Keys | kanata: home-row mods, Caps Lock → Escape (`config/kanata/keymap.kbd`); keymap viewer on Mod+Ctrl+Slash |
| Font | Maple Mono (+ Nerd Font builds), Noto, Noto Color Emoji |

## Layout

```
flake.nix               inputs, the two hosts, checks, formatter
overlays/default.nix    the only packages not taken from stable nixpkgs
pkgs/                   local derivations (librepods, lan-clip, Vencord with userplugins, backlog, mod)
hosts/<host>/           default.nix (hostname-specific bits, stateVersion)
                        hardware-configuration.nix (generated on the machine)
                        niri-outputs.kdl (desktop only: monitor layout)
                        sunshine.nix (desktop only: game streaming)
                        lan-mouse.toml (screen side and trusted peer)
                        disko.nix (gmktec only: disk layout, applied at install)
secrets/                encrypted secrets and who can read them (see SECURITY.md)
modules/nixos/          system modules (boot, networking, audio, desktop, ...)
                        default.nix: every host; workstation.nix: the graphical session
modules/home/           Home Manager modules (shell, terminal, editor, apps, ...)
                        default.nix: every host; workstation.nix: the rest
home/john.nix           my user's entry point
config/                 plain config files that the modules read or link
```

Shared settings live in `modules/`. A host's `default.nix` only holds what
differs on that machine. The desktop and laptop import
`modules/nixos/workstation.nix` there: niri, audio, Steam, kanata, the
secrets, and the Home Manager modules for all of it. A headless host leaves it
out and gets only the base (boot, networking, Tailscale, Nix, the user and its
fish shell).

### Store-managed vs. live configs

Most configs are built into the Nix store and linked read-only: edit the file
in this repo, then rebuild. A few are **live** symlinks into the checkout
(`config.lib.file.mkOutOfStoreSymlink`). Edits to those take effect at once,
and apps can write to them. This requires the repo to be cloned at
**`~/nixos-config`** (set as `repoDir` in `flake.nix`).

| Live (edit without rebuilding) | Why |
|---|---|
| `config/nvim/` → `~/.config/nvim` | Edit Lua without a rebuild; lazy.nvim writes `lazy-lock.json` |
| `config/claude/settings.json` → `~/.claude/settings.json` | Claude Code rewrites it (`/config`, `/model`, plugins). Linked directly by an activation script, because its writes fail through a store link |
| `config/claude/keybindings.json` → `~/.claude/keybindings.json` | `/keybindings` opens it for editing |
| `config/claude/CLAUDE.md` → `~/.claude/CLAUDE.md` | `/memory` opens it for editing |
| `config/claude/rules/pstack-models.md` → `~/.claude/rules/pstack-models.md` | `/pstack:setup-pstack` rewrites it. Linked directly by an activation script, like `settings.json` |
| `config/vicinae/settings.json` | Vicinae's GUI rewrites it |
| `config/herdr/config.toml` | herdr rewrites it |

Because apps write into these files, check `git status` for changes you
didn't make before you commit.

Noctalia is the exception that needs neither: its shared config is generated
read-only by `modules/home/noctalia.nix`, and anything changed in its GUI goes
to `~/.local/state/noctalia/settings.toml`, which overrides it. Per-monitor
settings belong in that state file, not in the repo.

Two things follow from that:

- A key set in the state file replaces the repo's value as a whole. Enabling
  one plugin in the GUI saves the machine's entire `plugins.enabled` list
  there, so plugins added to the repo later never reach that machine. To
  share a GUI change, copy it into `noctalia.nix` and delete the key from the
  state file.
- Noctalia downloads enabled plugins only when it starts. After a rebuild
  that adds a plugin, log out and back in (or restart Noctalia) before its
  widget shows up.

The window rims, terminal, prompt, system monitor (btop), editor, launcher, screensaver and Claude
Code (theme and status line) take their colors from Noctalia. `noctalia.nix` registers a template
for each, and Noctalia renders them again each time its palette changes (palette
source, scheme or light/dark mode). The repo sets Noctalia's built-in
Eldritch palette on both hosts, so these colors stay the same when the
wallpaper changes. A palette picked in Noctalia's GUI overrides it on that
machine (see above):

| Output | Template | Picked up by |
|---|---|---|
| `~/.config/niri/noctalia.kdl` | Noctalia's niri template | `config/niri/config.kdl` includes it; niri reloads when it changes |
| `~/.config/wezterm/colors/Noctalia.toml` | Noctalia's WezTerm template | `wezterm.lua` loads it and reloads when it changes |
| `~/.config/starship.toml` | `config/starship.toml` | Starship, on the next prompt |
| `~/.config/btop/themes/noctalia.theme` | Noctalia's btop template | btop (`color_theme = "noctalia"`); an open btop reloads on SIGUSR2 |
| `~/.config/nvim/colors/noctalia.lua` (gitignored) | community `lazyvim` | LazyVim's colorscheme; open Neovims reload on SIGUSR1 |
| `~/.local/share/vicinae/themes/noctalia.toml` | community `vicinae` | Vicinae, through `vicinae theme set noctalia` |
| `~/.claude/themes/noctalia.json` | community `claude-code` | Claude Code (`"theme": "custom:noctalia"` in `config/claude/settings.json`), on change |
| `~/.cache/noctalia/claude-statusline-colors.sh` | `config/claude/statusline-colors.sh` | `statusline.sh`, on its next update |
| `~/.cache/noctalia/screensaver-colors.sh` | `config/screensaver/colors.sh` | The [idle screensaver](#idle-screensaver), when it starts |
| `~/.local/share/color-schemes/noctalia.colors` | Noctalia's KColorScheme template | Dolphin (`ColorScheme=noctalia` in `kdeglobals`, set by `dolphin.nix`), when it starts; the colors are also merged into `kdeglobals` |

herdr uses its built-in `terminal` theme, which draws with WezTerm's colors,
so it follows along without a template. Its
[agent cards](#agent-cards-in-herdr) read WezTerm's `colors/Noctalia.toml`
directly. The community templates come from the `noctalia-templates` flake
input; `nix flake update noctalia-templates`
refreshes them.

The outputs are Noctalia's, so don't edit them. `config/starship.toml` is the
whole prompt config, with the palette as template placeholders, so Home
Manager doesn't link `starship.toml`: to change the prompt, edit the repo
file and rebuild. If an output looks stale, run `noctalia msg
templates-apply`. Don't enable the matching templates under Noctalia's
Templates page. Their hooks edit the apps' configs in place, which fails on
the read-only ones and rewrites the live ones in this repo.

## Fresh install (from the NixOS ISO)

The steps are the same for both machines. Every command reads the machine from
`$host`, so the blocks can be pasted as they are.

1. **Boot the ISO in UEFI mode** with Secure Boot off (neither the ISO nor
   this Limine setup is signed; `ls /sys/firmware/efi` must succeed). Use the
   graphical or minimal ISO and get a shell as root:
   `sudo -i`. Get online: wired works automatically. For Wi-Fi on the graphical
   ISO, use the network applet. On the minimal ISO, use `nmtui` if it's there,
   otherwise `wpa_cli` (see the NixOS manual, "Networking in the installer").
   Then name the machine you are installing:

   ```sh
   host=laptop    # or: host=desktop
   ```

   If it has an NVIDIA GPU, read "Graphics" below first.

2. **Partition** (UEFI, GPT). This wipes the disk. Find the disk name with
   `lsblk` and use it in place of `/dev/nvme0n1`. Make the ESP **1 GiB**:
   Limine keeps a kernel and initrd per generation on it. No swap partition is
   needed (zram is on).

   ```sh
   parted /dev/nvme0n1 -- mklabel gpt
   parted /dev/nvme0n1 -- mkpart ESP fat32 1MiB 1GiB
   parted /dev/nvme0n1 -- set 1 esp on
   parted /dev/nvme0n1 -- mkpart root ext4 1GiB 100%
   mkfs.fat -F 32 -n boot /dev/nvme0n1p1
   mkfs.ext4 -L nixos /dev/nvme0n1p2
   mount /dev/disk/by-label/nixos /mnt
   mount --mkdir -o umask=077 /dev/disk/by-label/boot /mnt/boot
   ```

3. **Clone this repo and generate the hardware configuration** (filesystems,
   kernel modules, CPU microcode) straight into it. The ISO has git.

   ```sh
   git clone https://github.com/jpierre-7/nixos-config.git /mnt/home/john/nixos-config
   cd /mnt/home/john/nixos-config
   nixos-generate-config --root /mnt --show-hardware-config > hosts/$host/hardware-configuration.nix
   git add hosts/$host/hardware-configuration.nix   # flakes only see files git tracks
   ```

   Don't skip this on a reinstall. The committed `hardware-configuration.nix`
   is from the machine's previous install and mounts filesystems by UUID.
   Formatting gave the partitions new UUIDs, so the old file still installs
   but the system can't find its disks at boot.

4. **Delete old Limine boot entries.** The firmware keeps its boot entries
   when the disk is wiped. If one named `Limine` is left from an earlier
   install, NixOS reuses it at its old place in the boot order instead of
   putting Limine first, and the machine keeps booting something else. With no
   old entry, the new one goes first.

   ```sh
   for n in $(efibootmgr | sed -n 's/^Boot\([0-9A-Fa-f]\{4\}\)\*\{0,1\} Limine.*/\1/p'); do efibootmgr -q -b $n -B; done
   ```

5. **Install:**

   ```sh
   nixos-install --flake /mnt/home/john/nixos-config#$host
   ```

   It asks for a root password at the end.

6. **Set your user password** (no passwords live in this repo) and give
   yourself the checkout:

   ```sh
   nixos-enter --root /mnt -c 'passwd john'
   nixos-enter --root /mnt -c 'chown -R john:users /home/john/nixos-config'
   reboot
   ```

   You should get the Limine menu, then the login screen, then niri.
   If the machine starts something else instead, open the firmware setup
   (usually F2 or Del at power-on) and make Limine the first boot option.

7. **Commit the hardware configuration** after logging in, so the next install
   of this machine has it. `gh auth login` also sets up git to push over HTTPS.

   ```sh
   cd ~/nixos-config
   gh auth login
   git add hosts/*/hardware-configuration.nix
   git commit -m "Add hardware configuration"
   git push
   ```

### Already installed with the graphical installer

This is how the desktop was set up. It works, with a few extra steps:

- Name the installer's user **`john`**. This config declares only `john`, and
  the first rebuild deletes any other account the installer created.
- Clone and generate the hardware configuration as above, without `--root`.
  The installed system has no git yet, so get a shell with it first:

  ```sh
  nix-shell -p git
  git clone https://github.com/jpierre-7/nixos-config.git ~/nixos-config
  cd ~/nixos-config
  nixos-generate-config --show-hardware-config > hosts/laptop/hardware-configuration.nix
  git add hosts/laptop/hardware-configuration.nix
  ```

- In a terminal window (sudo can't ask for a password elsewhere), apply it for
  the next boot. A live `switch` would end the GNOME session, and the boot
  loader changes from systemd-boot to Limine:

  ```sh
  sudo nixos-rebuild boot --flake ~/nixos-config#laptop
  reboot
  ```

- If you still get systemd-boot's menu (GNOME entries), make Limine the first
  boot option in the firmware setup.
- `sudo rm /etc/nixos/configuration.nix`, so a rebuild without `--flake` fails
  instead of bringing GNOME back. Then commit as in step 7.

### One-time steps after the first login

These need an account or a login, so they can't be declared:

- Copy `~/.ssh/id_ed25519` from the other machine before rebuilding again, so
  agenix can decrypt secrets (see [SECURITY.md](SECURITY.md)).
- `nix develop` in `~/nixos-config`: installs the pre-commit leak check. You can
  leave the shell right after.
- `sudo tailscale up`: log the machine into your tailnet
- `claude`: log in to Claude Code
- `agy`: log in to the Antigravity CLI with a Google account
- `herdr integration install claude`: writes `~/.claude/hooks/herdr-agent-state.sh`,
  which the SessionStart hook in `config/claude/settings.json` runs. If it
  rewrites `settings.json`, review the diff.
- Syncthing: open http://127.0.0.1:8384 and pair the two machines (device IDs
  are per machine). Don't share `~/nixos-config` there; git keeps it in sync
  (see [Everyday use](#everyday-use)). Accept the Bookmarks folder
  (`~/.config/qutebrowser/bookmarks`) before you first open qutebrowser, or
  delete the empty `bookmarks/urls` it creates: when both machines have a
  `urls`, the newer one wins, and the full list ends up in a
  `urls.sync-conflict-*` file. Then, in the folder's Edit → File Versioning,
  pick Simple File Versioning (keep 10), so a replaced list stays in
  `bookmarks/.stversions/`. qutebrowser can be open on both machines: each
  save merges in the other machine's changes
  (`config/qutebrowser/bookmarksync.py`), though a bookmark added there shows
  up here only after your next bookmark change or a restart.
- Lan Mouse: trust each machine's certificate on the other one (see
  [Sharing the mouse and keyboard](#sharing-the-mouse-and-keyboard)).
- Sunshine and Moonlight: choose the web login and pair the laptop (see
  [Playing desktop games on the laptop](#playing-desktop-games-on-the-laptop)).
- Open `nvim` once and let lazy.nvim install plugins. It installs the commits
  in `config/nvim/lazy-lock.json`. `:Lazy update` and `:Lazy sync` (`U`/`S` in
  its window) move past them; commit the lock file after updating on purpose,
  or `:Lazy restore` to go back.
- rbw (Bitwarden for qutebrowser): `rbw config set email <your Bitwarden email>`,
  then `rbw login`. The email stays out of the repo (see
  [qutebrowser](#qutebrowser)).
- Wake-on-LAN (desktop): in the firmware setup (Del at boot, F6 for Advanced
  Mode), set these under Advanced → ACPI Configuration:
  - "PCIE Devices Power On" → Enabled. The onboard NIC sits on PCIe.
  - "Restore on AC/Power Loss" → Power On. After a power cut the NIC stays dead
    until the machine has been switched on once, so without it `wake-desktop`
    times out.
  - "Deep Sleep" → Disabled. It cuts power to the NIC.

  That's the ASRock B850M-C. On other boards the names differ ("Wake On LAN",
  "Power On By PCI-E", ErP). See
  [Waking the desktop](#waking-the-desktop) for the router side.

## Everyday use

Rebuild after changing anything (the hostname picks the matching config):

```sh
sudo nixos-rebuild switch --flake ~/nixos-config        # same as #desktop on the desktop
sudo nixos-rebuild switch --flake ~/nixos-config#laptop # explicit
```

Home Manager is part of the system build, so this updates your dotfiles too.
Use `nixos-rebuild boot` instead of `switch` to apply on the next reboot.
The fish abbreviation `nrs` expands to the first line.

### Apps at login

Niri starts a few apps on fixed workspaces (top of `config/niri/config.kdl`):

| Workspace | Apps |
|---|---|
| 1 `web` | qutebrowser, two windows: sessions `personal` and `naaic` |
| 2 `agents` | Herdr desktop app |
| 3 `chat` | Vesktop, Slack |

These three named workspaces always exist, even when empty; on the desktop
they're on the ultrawide (DP-3). Only windows that open in niri's first 60
seconds go there; later ones open where you are.

### Sending windows elsewhere

| Keys | Does |
|---|---|
| `Mod+Shift+1` to `9` | Sends the focused window to that workspace on the current monitor |
| `Mod+Shift+0` | Sends the focused window to the LG monitor (desktop, HDMI) |
| ``Mod+Shift+` `` | Sends the focused window to the ultrawide (desktop, DP-3) |

You stay where you are. Focus doesn't follow the window. `Mod+Ctrl+1` to `9`
move the whole column and take focus along. `Mod+Shift+/` lists every bind.
The monitor binds find each monitor by name (`config/niri/config.kdl`), so
they work on any port, and do nothing when that monitor isn't plugged in.

`Mod+Ctrl+M` mirrors the laptop screen onto the HDMI output and turns the
mirror off again. Niri can't mirror outputs, so `wl-mirror` shows the laptop
screen fullscreen on the HDMI. The HDMI stays its own monitor underneath, so the
pointer can still move onto it.

### Bind palette

`Mod+Slash` opens one Vicinae search over every keybind, each trigger beside
what it does, so searching "split" or "workspace" finds the key:

```
[niri]        Mod+C                        center-column
[noctalia]    F8                           Play/pause
[herdr]       Ctrl+Space t                 new tab
[nvim]        <Space><Space>               Find Files (Root Dir)
```

Picking a `niri` or `noctalia` row runs it. Picking any other row copies its
trigger and shows it in a notification. Ctrl+J and Ctrl+K move the selection,
as in every Vicinae list (`"keybinding": "vim"` in `config/vicinae/settings.json`).

Binds already learned get out of the way. The **Hide binds** row (last in the
list) opens the shown binds; Enter hides one and reopens the list without it,
so several go one after another (the search starts over each time: Vicinae
can't bind an extra key or keep the query). **Hidden binds** lists the hidden
ones, where Enter shows one again. Both write `config/bind-palette/ignore`,
linked live: `scope<Tab>trigger` lines hide one row, and `~regex` lines hide
whole families (`~^kanata\tHold `), matched against scope, trigger and action
joined by tabs. It starts with the common families hidden: niri's
hjkl/arrow/workspace-number binds, kanata's home-row mods, qutebrowser's
readline and vim basics, nvim's built-in defaults. A pattern that doesn't
compile is reported and skipped.

| Scope | Read from |
|---|---|
| niri, Noctalia | the `binds` blocks of the running `config.kdl` (Noctalia's are the ones spawning `noctalia msg`); Alt+Tab's switcher rows only copy, `niri msg` can't run them |
| qutebrowser | `~/.cache/qutebrowser/binds.json`, which `config/qutebrowser/bindsdump.py` writes each time the config loads (asking over IPC would raise the window) |
| nvim | a headless nvim's global maps with a description (buffer-local ones stay on `<leader>sk`) |
| kanata | the home-row mods and base-layer remaps in `config/kanata/keymap.kbd` |
| herdr | only the keys `config/herdr/config.toml` sets: herdr can't list its defaults |
| herdr-app | the desktop app's `~/.config/herdr-app/keys.json`, defaults included (the app writes the whole file); its `terminal` binds show as `terminal: <key>` |
| claude | only the keys `config/claude/keybindings.json` sets (Claude Code can't list its defaults); non-Global ones show as `<context>: <key>`, unbinds (`null`) don't show |
| WezTerm | only the keys that differ from WezTerm's defaults (`show-keys` with and without the config) |

It reads each app's active config every time it opens, so a bind shows up
exactly when it works: after `nrs` for niri, kanata and WezTerm (qutebrowser
also needs a restart or `:config-source`), right away for nvim, herdr, the herdr desktop app
and Claude Code.
WezTerm's Lua callbacks in `config/wezterm/keys.lua` are named events, so they
list as `move-pane-left-or-send-to-nvim` rather than `user-defined-3`.
`bind-palette list` prints the shown rows as TSV, `list --all` every row and
`list --hidden` the hidden ones with what hides each; the `bind-palette` check in
`nix flake check` makes sure every niri row it would run is a valid
`niri msg action`. Adapted from
[HefKer/nixos-config](https://github.com/HefKer/nixos-config)'s bind-palette:
`pkgs/bind-palette/`, `modules/home/bind-palette.nix`.

### Keymap viewer

**Mod+Ctrl+Slash** toggles a drawing of the kanata keymap in a small floating
window. Number keys (or `h`/`l`) switch layers. `/` searches every layer by
legend or kbd action (`esc`, `@hra`, `Super`), Enter jumps to the next layer
with a hit, Esc clears the search or closes the window. The last layer,
`wooting-fn`, is the desktop Wooting's Fn layer (see [Wooting keyboard](#wooting-keyboard)).

A path unit redraws it with [keymap-drawer](https://github.com/caksoylar/keymap-drawer)
whenever `config/kanata/keymap.kbd` or `config/kanata/keymap-drawer.yaml` is
saved in the checkout, so the drawing can be ahead of the running kanata until
you rebuild. keymap-drawer can't read `deftemplate`/`t!`, so
`keymap-drawer.yaml` gives the home-row mod aliases their legends: a new alias
it can't read goes there. Colors follow Noctalia's palette (its
`kanata-keymap` template). The page runs in a bare qutebrowser window with a
throwaway profile. Adapted from
[HefKer/nixos-config](https://github.com/HefKer/nixos-config#kanata-keymap):
`pkgs/kanata-keymap/`, `modules/home/kanata-keymap.nix`.

### Repeat key

**Mod+Shift+Period** (Mod + `>`) replays the last repeatable action, like
vim's `.` (`repeat`, adapted from
[HefKer/nixos-config](https://github.com/HefKer/nixos-config#repeat),
`pkgs/repeat/`). Mod+Period was already taken by expel-window-from-column.

Each action records its own replay when it completes, skipping its menu, and a
cancelled menu records nothing:

| Action | What the repeat key does |
|---|---|
| `backlog prompt` (Mod+B) | opens the same project's box, no picker |
| `sound-pick` (Mod+G) | plays the same sound again, no picker |
| `sound-add` (Mod+Shift+G) | saves the clipboard's new link, with the trim and tags prompts |
| Bind palette (Mod+Slash), a niri row | runs that row again, no palette |

The record is the replay's argv, NUL-separated, in
`~/.local/state/repeat/last`, so file names with spaces or quotes replay
exactly. A new action that opens a menu can join with
`repeat record CMD ARG...` once it finishes (and `repeat` in its
`runtimeInputs`).

### Call overlay

A call follows you around: one window, small in the bottom-right corner, on
whatever workspace you're on, on either monitor (`call-overlay`,
`pkgs/call-overlay/`).

| Key | Does |
|---|---|
| `Mod+O` | Makes the focused window the overlay; again on it puts it back |
| `Mod+Shift+O` | Hides it (it stays where it is) / brings it back here |
| `Mod+Y` | Focuses it, to click its buttons; again goes back |

The overlay is the call app's own window, so it shows what the app shows: who's
talking, streams and screen shares, the tile to watch, hang up and mute.

- **Discord**: open the call's Pop Out (top right of the call view) and pin
  that. Vesktop's main window can't shrink below 940x500.
- **Teams**: teams-for-linux has no meeting pop-out, so pin the main window
  in the meeting. It stays as big as Teams allows.

Niri has no sticky windows, so a user service (`call-overlay follow`) watches
niri's event stream and moves the window to each workspace that gets focus,
without taking focus. The overlay's id lives in
`$XDG_RUNTIME_DIR/call-overlay.json`, so it ends at logout. Closing the window
ends it too.

### Music and volume keys

| Key | Does |
|---|---|
| `F6` | Stops the music |
| `F7` | Previous song |
| `F8` | Play/pause |
| `F9` | Next song |
| `F10` | Mutes the speakers |

Niri sends them to Noctalia (`noctalia msg media …`, `noctalia msg volume-…`),
which controls whichever player is active and shows the volume OSD. They work
on the lock screen too, and so do real media keys (the laptop's, and the
Wooting's Fn layer). F6 to F10 no longer reach apps.

### Backlog

`Mod+B` files an idea as a GitHub issue without leaving what you're doing.
Pick the project in Vicinae (the guess from the focused window comes first,
then the most recent), then type one line in a small fuzzel box:

```
Fix: bar clock is cut off // only on the laptop
└──────── title ────────┘    └──── body ────┘
```

| Key in the box | Does |
|---|---|
| `Enter` | Files it in the background; a notification links the issue |
| `Shift+Enter` | Same, with the clipboard's image attached |
| `Esc` | Closes, keeping the text as that project's draft (marked ✎ in the picker, back in the box next time) |
| `Ctrl+G` | Closes and discards the text |

Every issue gets the `capture` label and the planning tickets' layout (What,
Notes, Done when; What holds the line, the rest is for triage). A title
starting `Add:`, `Fix:` or `Change:` also gets `type:feature`, `type:bug` or
`type:change`. Offline, the idea (and its image) is queued and filed by the
next capture or a user timer every 15 minutes (`backlog queue` lists it). A
line the repo refuses comes back as the draft.

From a shell or an agent: `backlog add [project] "title // body"`, guessing the
project from the working directory; stdin is appended to the body, and
`--image FILE` attaches a file. `backlog projects` lists the projects.

The project list names a private tracker, so it's an agenix secret,
`secrets/backlog-projects.age`, that backlog decrypts itself with
`~/.ssh/id_ed25519` on each run. Nothing to set up on a fresh install, and no
rebuild after an edit:

```sh
cd ~/nixos-config/secrets && agenix -e backlog-projects.age   # then commit
backlog config      # prints what backlog reads
backlog setup       # after adding a repo or label: creates missing labels and the private attachments repo
```

Images are committed to that private attachments repo and embedded by URL,
since GitHub's API can't attach files to issues; a public one is refused, as
is any public tracker unless its entry says `public_ok: true`. Vicinae's dmenu
only returns a picked row, never typed text, which is why the line goes into
fuzzel. Fuzzel takes Noctalia's dark colors from its `fuzzel` template
(`modules/home/noctalia.nix`); if they haven't been rendered yet, backlog runs
`noctalia msg templates-apply` first, since fuzzel's own colors are light. Adapted from
[HefKer/nixos-config](https://github.com/HefKer/nixos-config)'s backlog:
`pkgs/backlog/`, `modules/home/backlog.nix`; the tests run in `nix flake check`.

### Login screen

The login screen copies the look of [Omarchy](https://github.com/basecamp/omarchy)'s
SDDM theme: a lock and an outlined password box, under the NixOS logo (the
screensaver's, `config/screensaver/nixos-logo.txt`) and a "Welcome back!" that
types itself out in pixel letters and then ripples every few seconds. The
hostname sits in small letters under the box. The
animation never holds up the password: you can type from the first frame. Type
the password and press Enter; Escape clears it. The box and lock turn
red after a wrong password. There is no user or session to pick: it logs `john`
into niri. To power off from it, press the power button.

greetd runs it as a niri of its own with a Quickshell greeter as the only
client (`modules/nixos/greeter.nix`, `config/greeter/`). That niri has no key
binds and gets the host's monitor layout. The other machine's mouse and keyboard
reach it through Lan Mouse (see [Sharing the mouse and
keyboard](#sharing-the-mouse-and-keyboard)). Colors are Noctalia's: Noctalia
renders them to `/var/lib/greeter-palette/palette.json`, outside your home so
the greeter user can read it. Until it has run once, the greeter uses Omarchy's
Tokyo Night colors.

If the login screen is broken, press Ctrl+Alt+F2 for a text login, then
`sudo nixos-rebuild switch --rollback`, or pick the previous generation in the
Limine menu (see [Rolling back](#rolling-back)).

### Keeping both machines in sync

Git is the only sync for this repo. Commit and push from the machine where you
made the change, then on the other one:

```sh
nup   # git pull, then nixos-rebuild switch
```

Each machine has to rebuild on its own; pulling only changes the files.

### Waking the desktop

From the laptop, at home or away:

```sh
wake-desktop && ssh john@desktop
```

The desktop arms Wake-on-LAN on its wired ports (`hosts/desktop/default.nix`).
A magic packet only travels inside the home LAN, so `wake-desktop`
(`hosts/laptop/default.nix`) SSHes into the router over Tailscale and has it
send one with `etherwake`, then waits until the desktop answers
`tailscale ping`. It wakes from shutdown and from suspend, but not after a
power cut until the desktop has been switched on once.

One-time router setup (GL.iNet GL-BE9300, which is in the tailnet):

1. Admin panel → System → Advanced Settings opens LuCI (install it if asked).
   There, System → Administration → SSH-Keys: add the laptop's
   `~/.ssh/id_ed25519.pub`.
2. SSH into the router and run `opkg update && opkg install etherwake` if
   `etherwake` isn't there yet. Firmware upgrades can remove it. The login is
   line 1 of `/run/agenix/wake-desktop`.
3. Test from the laptop while the desktop is off: `wake-desktop`.

Line 2 of the secret is the MAC of the port the desktop is plugged in with. It
has more than one, and a packet to the other port does nothing. The right one
is the router's DHCP lease for `desktop` (`grep desktop /tmp/dhcp.leases` on
the router).

If SSH to the router times out while `tailscale ping` still answers, the
router's `tailscale0` has lost its address: `ip addr show tailscale0` on the
router shows no `inet 100.x` line, and `ip route show table 52` is empty.
Tailscale's own pings still work, since tailscaled answers them without the
kernel. Fix it with `/etc/init.d/tailscale restart` on the router, which keeps
the exit node and Advertise settings. Restarting from the admin panel
(Applications → Tailscale → Enable off and on) clears them. To reach the router
while its Tailscale is broken, go through the Pi on the LAN:
`ssh -A -t john@pi ssh root@192.168.8.1`. The Pi blocks port forwarding, so
`ssh -J` and `-L` don't work, but agent forwarding does, so the router takes
the laptop's key.

The cause is GL.iNet's `/etc/hotplug.d/iface/19-tailscale-iface`. It restarts
Tailscale in the background each time any interface comes up, and the init
script runs `tailscaled --cleanup` on start. When two interfaces come up
together (a WAN reconnect), the second restart's cleanup strips the address
from the daemon the first one started. procd then leaves that daemon running,
because its config hasn't changed. The router's copy wraps the restart in
`flock /tmp/gl_tailscale.lock` so restarts run one at a time; the original is
in `/root/19-tailscale-iface.orig`. A firmware upgrade can put the original
back, so check that line after upgrading.

The router's local domain must stay `lan` (OpenWrt's default), not the
tailnet's `<tailnet>.ts.net`. The router gives that domain to every machine on
the LAN, and systemd-resolved then sends tailnet names like `laptop` to the
router as well as to Tailscale's DNS. The router answers "no such name", and
every so often that answer wins and is cached for 5 minutes:
lan-clip, Lan Mouse's lock sync and `ssh john@pi` lose the other machine until
it expires. `resolvectl status` shows the domain on each link. To check and fix
it on the router:

```sh
uci show dhcp | grep '\.domain='     # should be 'lan'
uci set dhcp.@dnsmasq[0].domain=lan && uci commit dhcp && /etc/init.d/dnsmasq restart
```

Each machine takes the new domain when its DHCP lease renews; reconnect the
network to take it at once.

### Sharing the mouse and keyboard

[Lan Mouse](https://github.com/feschber/lan-mouse) moves the cursor between the
machines across a screen edge: the laptop sits below the desktop. To move it,
change `position` in both `hosts/*/lan-mouse.toml`. Left Ctrl+Right Ctrl
(or D+K held, the home-row mods) brings a stuck cursor back.

While one machine shows its lock screen or screensaver, the other turns its
edge off, so the cursor can't drift over and get stuck behind the lock screen.
A lock while you're over there ends the crossing too, which brings the cursor
back. Each machine sends its state once a second (`lan-mouse-lock-notify`,
UDP 4244 on `tailscale0`) and `lan-mouse-lock-sync` on the other turns the edge
off or on (`lan-mouse cli deactivate 0`). `lan-mouse cli list` shows whether
it's on.

Super+M does the same as crossing the edge: it sends the keyboard and mouse to
the other machine, and pressed again there, it brings them back. Lan Mouse
can't switch on command, so `lan-mouse-switch` (`modules/home/lan-mouse.nix`)
pushes the cursor into the shared edge with a virtual pointer (`wlrctl`). It
reads the edge from the host's `lan-mouse.toml`, which must list exactly one
client. It still works while the other machine is locked: it turns the edge
back on first, so you can cross over and type the password. The edge then stays
on until that machine locks again. Like the edge, it can't bring input back from
a machine that is still locked: unlock it, or press Left Ctrl+Right Ctrl.

Each machine generates its own certificate on first start and rejects the other
until it trusts it. On each machine, print the fingerprint:

```sh
nix shell nixpkgs#openssl -c openssl x509 -in ~/.config/lan-mouse/lan-mouse.pem -outform DER | sha256sum | cut -d' ' -f1 | sed 's/../&:/g; s/:$//'
```

Add it under `[authorized_fingerprints]` in the *other* host's `lan-mouse.toml`
as `"<fingerprint>" = "<hostname>"`. Fingerprints aren't secret; never commit
`lan-mouse.pem`, which holds the private key. A reinstall generates a new
certificate, so update its fingerprint on the other host; until then the
machines reject each other.

Traffic stays on the tailnet: UDP 4242 is open only on `tailscale0`, and the
peers are addressed by their tailnet hostnames. Lan Mouse's sender doesn't verify
the receiver's certificate, so WireGuard does that part. Lan Mouse looks the name
up only once, when it starts, so it waits up to 30 s for MagicDNS first: a rebuild
that restarts tailscaled used to leave it with no address. If the cursor still
won't cross, `systemctl --user restart lan-mouse`.

Both daemons run as user services, so they start when you log in. The login
screen runs a Lan Mouse of its own (`modules/nixos/greeter.nix`) that only
receives: cross over from the logged-in machine and type the password. It trusts
the same fingerprints as the host's `lan-mouse.toml` and has its own certificate
in `/var/lib/greeter`, which the sender doesn't check, so there's nothing to add
on the other host. It never sends the login screen's input away, and lan-clip
doesn't run there. The lock screen works too. Suspend doesn't, including
Noctalia's "Lock and suspend": use that machine's own keyboard to wake it.

[lan-clip](https://github.com/johanjongsma/lan-clip) adds clipboard sharing: every
copy of text, HTML or a PNG goes to the other machine at once, over TCP 4243 on
the tailnet, using Lan Mouse's certificates. Files aren't shared. Copies marked
`x-kde-passwordManagerHint` stay local, which covers the Noctalia Bitwarden
plugin. A password copied from something that doesn't set that type, such as a
browser extension, does get sent. `lan-clip status` shows the peer and the last
sync; `lan-clip pause` and `lan-clip resume` turn sharing off and on until the
daemon restarts.

The `lan-clip` flake input is pinned to a reviewed commit, because the daemon
reads the private key and every copy. Read the diff before moving it.

### Playing desktop games on the laptop

[Sunshine](https://docs.lizardbyte.dev/projects/sunshine/latest/) on the desktop
(`hosts/desktop/sunshine.nix`) streams its screen to
[Moonlight](https://moonlight-stream.org) on the laptop, at home or away. Both
go through the tailnet: Sunshine's ports are open on `tailscale0` only, and it
never asks the router to forward one.

**One-time setup**, at home:

1. After the first rebuild, reboot the desktop and log in, so the new device
   permissions apply.
2. On the desktop, open https://localhost:47990 (accept the self-signed
   certificate) and choose the web login. It's stored in `~/.config/sunshine`,
   not here. Settings and apps can't be changed in that page; they're in
   `hosts/desktop/sunshine.nix`.
3. On the laptop, open Moonlight, add a PC by hand with the address `desktop`,
   and click it. Type the PIN it shows into the web page's PIN tab. The web page
   answers only the desktop itself; from the laptop, reach it with
   `ssh -L 47990:localhost:47990 john@desktop` and the same address.
4. In Moonlight's settings:
   - "Capture system keyboard shortcuts" → on, always. Otherwise Super and
     Alt+Tab act on the laptop.
   - "Quit app on host PC after ending stream" → on. It puts the monitor back
     after *Desktop 16:9*; a running game isn't closed.
   - Leave "Optimize mouse for remote desktop" off. With it the cursor isn't
     held, can cross the laptop's top edge through Lan Mouse, and games that
     turn the camera with the mouse don't work.
   - Video bitrate: below the upload speed at home.

**From away:**

1. `wake-desktop` ([above](#waking-the-desktop)). Moonlight's own wake button
   only works on the home LAN.
2. If the desktop was shut down, it now waits at the login screen, where
   Sunshine isn't running yet: it starts with your session. Log in without
   seeing it: press Super+M on the laptop, type the password, Enter, then Left
   Ctrl+Right Ctrl to get the keyboard back
   ([Lan Mouse](#sharing-the-mouse-and-keyboard)). After some seconds the
   desktop shows as online in Moonlight. If it doesn't, try again: press Escape
   before the password to clear the box. After a suspend you're still logged in,
   so skip this step.
3. In Moonlight, start *Desktop*, or *Desktop 16:9* to fill the laptop's screen
   (it puts the G9 in 2560x1440 while it runs; *Desktop* shows the whole 32:9
   picture as a band). Quitting *Desktop 16:9* also closes Steam, its games and
   every other X app, so X sees the ultrawide again. If the lock screen is up, type the password into it. Then
   start the game as usual. Set its resolution to the monitor's.
4. Ctrl+Alt+Shift+Q ends the stream. To lock the desktop right away, lock it
   before that; otherwise it locks by itself after 15 idle minutes.

Good to know:

- Type on the laptop's own keyboard while streaming, not on the desktop's
  through Lan Mouse. Moonlight doesn't see Ctrl+Alt+Shift+Q through Lan Mouse,
  so the stream can't be ended, and the keys go through the desktop's kanata
  twice.
- The desktop's own cursor doesn't show in the stream, only a game's. Outside a
  game, Ctrl+Alt+Shift+M turns on "Optimize mouse for remote desktop" for the
  current stream, so the laptop draws its cursor. Press it again before playing.
- The desktop's monitors show everything you do, and anyone there can use the
  keyboard and mouse while it's unlocked.
- Leave the G9 in standby, not switched off at its button: a monitor that is
  gone can't be streamed.
- If a *Desktop 16:9* stream drops instead of being ended, the G9 stays in 16:9
  until you reconnect and quit, or run
  `niri msg output DP-3 mode 5120x1440@240.000`.
- A power cut or a crash of the desktop means waking it and logging in again.
- `tailscale ping desktop` should end with "via" an IP address. "via DERP" means
  the traffic goes through Tailscale's relay, which is too slow for games; some
  hotel and company networks force that.

While a stream runs, `sunshine-stream-guard` (same file) holds off the idle
screensaver and lock, because controller input doesn't count as activity, and
keeps Lan Mouse's edge on the desktop off, because the streamed cursor would
cross it back to the laptop. Both return when the stream ends or drops.

**Keys.** Home-row mods run once, on the desktop: kanata there grabs Sunshine's
virtual keyboard like any other, so [game layers](#game-layers) work as if you
sat at it. The laptop switches to `passthrough` while Moonlight has focus.
Kanata leaves mice and controllers alone. Plug the controller into the laptop;
Sunshine creates a matching one on the desktop.

If something fails, see `journalctl --user -u sunshine -u sunshine-stream-guard`
on the desktop.

### Idle screensaver

After 10 idle minutes the NixOS logo plays on every monitor, animated by
[terminaltexteffects](https://github.com/ChrisBuilds/terminaltexteffects) in
fullscreen WezTerms, as on [Omarchy](https://github.com/basecamp/omarchy). Each
round picks a random effect, in the current Noctalia colors. Any key or mouse
move locks the session first and then ends the screensaver, so it never leads
back to an unlocked desktop. Nothing happens before those 10 minutes, on either
host. If the screensaver plays on for 5 more minutes, the session locks and the
monitors go off; at the lock screen they go off after one idle minute. The
timeout is `idleTimeout` in `modules/home/noctalia.nix`.

Noctalia's idle settings run it (`idle` in `modules/home/noctalia.nix`); there is
no other idle daemon. Its caffeine toggle and apps that inhibit idle (video)
hold it off. `nixos-screensaver start` shows it right away and
`nixos-screensaver stop` locks and ends it. The script is
`config/screensaver/screensaver.sh`, the logo `config/screensaver/nixos-logo.txt`
(from `fastfetch --print-logos`).

The shared mouse and keyboard count as input on the idle machine, so crossing
over with Lan Mouse wakes it and types the password. The lock screen hides Lan
Mouse's edge, so the cursor can't cross back until that machine is unlocked;
Left Ctrl+Right Ctrl brings it back.

### qutebrowser

The default browser, keyboard-driven. The config is in
`modules/home/qutebrowser.nix`, with ideas from
[HefKer's](https://github.com/HefKer/dots/tree/main/qutebrowser). Its colors
follow Noctalia like the other apps. Tabs are a narrow column of favicons on
the left, with no titles. Searches go to Brave Search.

Pages are dark: sites with a dark theme use it, the rest get Chromium's dark
filter (not on `file://`). Binds added on top of the defaults:

| Keys | Does |
|---|---|
| `x` | close the tab, go to the one before it |
| `d` / `u` | page down / up (undo a closed tab is `Ctrl+Shift+T`) |
| `,ut` | tab column always shown, or only while switching |
| `,ud` | dark mode on/off everywhere, until restart |
| `,uw` | dark mode on/off for this site, kept across restarts |
| `,c` | open this page in Chrome (for passkey logins, which stall here) |

A finished download leaves the bar at the top after 5 seconds; the file is in
`~/Downloads`. `:download-open` only works until then. A failed one stays until
you run `:download-retry` or `:download-clear`.

**Bitwarden.** [qutewarden](https://github.com/HefKer/qutewarden) fills from
the vault through `rbw`. It matches Items by URI, not by name. The picker is
Vicinae, except where qutewarden asks for typed text (`,qg` on a page whose form
has no username yet): Vicinae's dmenu never returns typed text, so that prompt
is a fuzzel box. The master password prompt is pinentry-qt. Binds:

| Keys | Does |
|---|---|
| `,qf` | fill login (or TOTP on a code-only page) |
| `,qt` | fill TOTP |
| `,qg` | generate a password, save it, fill it |
| `,qv` | pick any Item from the vault |
| `,qc` / `,qi` | fill a card / an address |
| `,qu` `,ql` `,qs` `,qS` | unlock, lock, sync, status |

It needs the one-time `rbw config set email` and `rbw login`
([above](#one-time-steps-after-the-first-login)). The email is set by hand
because Home Manager would put it into the store. A rebuild sets only rbw's
pinentry. rbw is a separate client from the `bw` CLI that Noctalia's
Bitwarden plugin uses, so each one has its own login.

**Ad blocking.** qutebrowser's built-in blocker runs EasyList, EasyPrivacy
and uBlock Origin's lists. A user timer refreshes them while qutebrowser is
open: when the list changes, and otherwise weekly. Run `:adblock-update` to do
it now. The blocker only blocks requests. It can't hide page elements, and it
can't run uBO's scriptlets. It is off on YouTube, which stops videos after
about 40 seconds with "Something went wrong" when requests from its pages are
blocked. There, `config/qutebrowser/youtube-ads.js` (greasemonkey) hides the
ad slots and mutes and fast-forwards video ads. When YouTube changes its
markup, update that file's selectors.

### Agent cards in herdr

The `agent-cards` plugin replaces herdr's sidebar with a panel at the left of
every tab. Its look follows herdr's desktop app, as
[herdr-layout-catppuccin](https://github.com/MarcozVD/herdr-layout-catppuccin)
paints it: spaces with colored letter tiles, agents grouped by state, and
Settings at the bottom. The tab pills and pane cards aren't here, because the
terminal herdr draws its own tab bar and pane dividers.

Each agent is a pixel Claude bot in its own costume, kept until the agent ends.
A bot walks while its agent works, waves when it needs you, raises its arms
when it's done, and blinks when it's idle. There are 16 costumes, and a 17th
agent shares one. The choices are in
`~/.local/state/herdr/agent-cards-costumes.json`. Other panes in an agent's tab
hang from it on a tree guide. The time beside an agent is how long it's been in
that state. A panel can only time changes it saw, so it's blank at first.

Click a row to go there. Right-click a space to rename it, open a new tab in it,
or close it, and right-click an agent or pane to rename or close it. Closing
asks first. `+` beside Spaces asks for a name and creates a space. Enter
confirms, Esc cancels.

`Ctrl+Space w` moves the keyboard into the panel: `j`/`k` step through the rows,
Enter goes to the highlighted one, `r` renames it, Esc goes back. `Ctrl+Space a`
closes or reopens the panel in the current tab. Herdr's own picker moved to
`Ctrl+Space W`, since its highlight is in the hidden sidebar, and renaming a
space moved from there to `Ctrl+Space S`. `Alt+Shift+j`/`Alt+Shift+k` go
straight to the next or previous space, without opening the panel. (`Alt+j`/`k`
are Claude Code's scroll.)

Settings opens `config/herdr/config.toml` in Neovim and reloads it when you quit.
Herdr's `menu` is in its hidden sidebar: `Ctrl+Space b` shows it.

Colors come from the palette Noctalia writes for WezTerm, so the panel and the
bots' costumes change with Noctalia's palette. The bots themselves stay Claude orange
(`#D77757`) in every palette. A palette made from a wallpaper is often one hue, so the
plugin fans out the brightest accent's hue to tell spaces apart.

On a screen 64 columns wide or less, like Terminus on a phone, the panel shrinks
to a thin rail of status marks. Tap it or press `Ctrl+Space w` to open it, and
pick a row or press Esc to shrink it again. With another client attached at the
same time, herdr sizes the layout for the one that attached or typed last, so
the rail or panel can look off on the other until you use it.

Herdr plugins can only draw in panes, which has a few consequences:

- Each tab holds its own panel pane, and zooming a pane covers it.
- A new tab docks by itself. Herdr can't add a pane at a layout's root, so a
  tab that's already split when the panel opens gets it beside the top-left
  pane only, not at full height.
- A session restore brings the panes back as shells, and the plugin's startup
  hook restarts the panels in them. A panel closes itself when its tab has no
  other panes left.

After the first rebuild, herdr only docks new tabs. Run `herdr-agent-cards dock`
in a herdr pane to dock the existing ones, and press `Ctrl+Space b` to hide the
sidebar until herdr's next launch hides it.

A panel that's already open keeps running its old code after a rebuild. New tabs
get the new code, and the rest get it the next time herdr's server starts
(`herdr server stop`, then `herdr`).

The code is `config/herdr/agent-cards/`, packaged and linked by
`modules/home/herdr.nix`.

### Herdr desktop app

`herdr-app` (or Herdr in the launcher) is herdr's GUI. It doesn't run the
herdr TUI's sessions: its terminals and agents live in herdr-core (`hc`), a
separate background daemon, so they keep running when the window closes.
`hc ls` lists them from any terminal.

The app is `pkgs/herdr-app.nix`, a pinned upstream binary like the terminal
browser, so it doesn't update itself: bump the version and hash there (both are
in `https://releases.herdr.dev/app/latest.json`). herdr-core comes from
unstable. The package sets `HERDR_TELEMETRY=0`, which stops the daily usage
report the release builds send by default. It needs a working Vulkan driver.

[Pixel HQ](https://github.com/bnhan2710/pixel-hq) is installed as an extra
layout: agents as pixel pets at desks in an office. Pick it in Settings > Look,
or `Ctrl+Shift+L` to cycle layouts. `modules/home/herdr.nix` links its layout,
theme and `company-*` mods from the `pixel-hq` flake input, so they are
read-only: its built-in updater is turned off, and `nix flake update pixel-hq`
updates it (read the diff first; mods are unsandboxed code that runs programs).
Its HP/SP bars on Claude desks need its own Claude status line, which it
doesn't set while yours is there.

Its terminals use Maple Mono, as WezTerm does. The app's own JetBrains Mono drew
bold as plain text, which hid Claude Code's bold and headings. A rebuild sets
`font` in `~/.config/herdr-app/settings.json` only while it has none, so a font
picked in Settings stays.

In a terminal, `Alt+J`/`Alt+K` go to the program, so they scroll Claude Code
as in the TUI, instead of moving pane focus. The app writes
`~/.config/herdr-app/keys.json` itself, so a rebuild adds the two keys to its
`terminal` section when they are missing (after a `Ctrl+Alt+Shift+Escape` key
reset, say). `Alt+H`/`Alt+L` still move focus. The same patch binds
`Ctrl+Alt+J`/`Ctrl+Alt+K` to the next/previous space (the app's own keys for
that are `Ctrl+Shift+PgDn`/`PgUp`; `Alt+Shift+J`/`K` swap panes there).

### Session graph in herdr

`Ctrl+Space Z` on a pane running Claude Code opens
[zoetrope](https://github.com/furkankly/zoetrope) over it: a live graph of the
agent, its subagents, and their tool calls. The same key or `q` closes it. It
finds the session through herdr's Claude integration, like the session diff
below, and an agent started before that integration was installed has to be
restarted first. `nix flake update zoetrope` updates it, which also helps when a
Claude Code update changes the transcript format it reads. Its package is
`pkgs/zoetrope.nix`, and `modules/home/herdr.nix` links its plugin.

The package patches its fixed colors to the terminal's own, so the graph follows
Noctalia's palette like everything else. If `nix flake update zoetrope` fails on a
`substituteInPlace` line, upstream moved one of those colors.

### Dialog keys in Claude Code

`Alt+J`/`Alt+K` move the selection down/up in Claude Code's menus
(`config/claude/keybindings.json`): select lists (`/model`, `/resume`,
permission prompts, AskUserQuestion), confirmation dialogs, the `/` and `@`
completion menu, `/config` and plugin selects above the prompt. That includes the
folder-trust dialog ("Is this a project you trust?"). Bare `j`/`k` already work
in most lists, but not there: that dialog throws every letter away and jumps to
"No, exit", so typing can't approve the folder by accident, and no keybinding
gets past that. Bare letters can't move the completion menu or `/config`'s
search box either, because they type.

Claude Code hardcodes a few rows to the arrows and `Ctrl+N`/`Ctrl+P`, and no
keybinding reaches them: a text row in a list (AskUserQuestion's "Type
something.", where `j`/`k` type and `Alt+J`/`Alt+K` do nothing), the "Chat
about this" row under AskUserQuestion (`Alt+K` there declines the question), its
review screen, the agents list's search, and `/config`'s search box before `↓`
moves into the list. Use `Ctrl+N`/`Ctrl+P` there.

Outside fullscreen mode, in a plain WezTerm tab, WezTerm keeps
`Alt+J`/`Alt+K` to scroll its own history. Use the arrows or `Ctrl+N`/`Ctrl+P`
there. Inside herdr the keys reach Claude Code.

### Reviewing a Claude session's changes

In herdr, `Ctrl+Space d` on a pane running Claude Code opens
[hunk](https://www.hunk.dev) in a split to its right, showing what that
session changed. The diff updates as the session works. `q` in hunk, or
`Ctrl+Space d` again, closes it. It finds the session through herdr's Claude
integration, so `herdr integration install claude` (a
[one-time step](#one-time-steps-after-the-first-login)) has to have run on
that machine. Without it, `Ctrl+Space d` shows a notification that says so.

Claude Code hooks in `config/claude/settings.json` run `claude-session-diff`
(`config/claude/session-diff.sh`). At the session's start they save the repo's
work tree as a baseline, and after each Edit, Write or Bash call they record
which files changed. The view shows baseline → now for those files only, so
other sessions in the same repo stay out of it, but your own edits to the same
files show up. `/clear` starts a new session, and with it a new baseline.
State is in `~/.local/state/claude-session-diff/`. Each baseline is a git tree
object, kept from `git gc` by a ref, `refs/claude-session-diff/<session>`,
which goes away with the session's state after 30 days without changes. If the
baseline is lost anyway (the repo's `.git` was re-created), the view says so
and offers to take a new one, so the diff starts from that point.

To ask the session about its changes, press `c` on a line in hunk, write a
note ("explain this", "rename this"), and save it with `Ctrl+S`. Then tell
Claude to look at the diff notes. The `diff-notes` skill
(`config/claude/skills/diff-notes/`) reads the notes you haven't had an
answer to, acts on them, replies under each note in hunk, and answers in the
chat. `R` on a note replies to it, and a reply counts as a new note. Notes
exist only while the hunk pane is open, so keep it open until Claude has
answered. Notes stick to line numbers, so they can move off their line when
the file changes under them.

### Prompt pane for Claude Code

In herdr, `Ctrl+Space i` on a pane running Claude Code opens Neovim beside
it, with Claude's unsent prompt moved in, so long prompts get a full editor.
After that, `Ctrl+Space i` from Claude goes to Neovim, and from Neovim restarts
it, draft kept, to load config changes (not while a file has unsaved changes).
Claude's last reply sits rendered above the draft. Ported from
[HefKer/dots](https://github.com/HefKer/dots/blob/main/nvim/README.md#prompt-pane),
without its table drawing, task list, statusline bar, history, templates
and interrupt.

| Key | Where | Does |
|-----|-------|------|
| `<leader>as` | either window | send the draft to Claude |
| `Alt+j/k/u/d`, `Alt+g/G` | draft, also insert mode | scroll the reply |
| `[r` / `]r` | either window | older / newer reply |
| `<leader>ar` | anywhere in the pane | flip the top window between the reply and the file opened over it last |
| `Shift+H` / `Shift+L` | draft | step the top window through the listed buffers (the reply is `Claude`) |
| `<CR>` | reply (normal or visual) | quote the block or selection at the end of the draft |
| `<leader>aq` / `<leader>aQ` | draft | quote the whole reply / strip quoted lines |
| `<leader>ay` `aY` `an` `a1`..`a9` | either window | answer Claude's permission dialog: yes, yes always, no, option N |
| `<leader>ac` | either window | go to Claude's pane until its next dialog closes (`:ClaudePane`) |
| `<leader>ad` | draft | pick a saved draft from another pane |
| `<leader>al` / `<leader>aL` | draft | stash this session with a note and the draft / and close it |
| `<leader>aH` | draft | pick any session to resume in a new tab (`:ClaudeSessions`) |
| `Ctrl+V` | draft, insert mode | paste text, or a clipboard image saved to `$XDG_RUNTIME_DIR/claude-prompt-images/` as its path |
| `Ctrl+C` | draft, visual (a mouse drag) | copy the selection |
| `:q` | draft | close the pane |

- **Reply.** Read from the session transcript (`~/.claude/projects/*/<session>.jsonl`),
  not the screen. A reply is every text block of its turn, tool calls left out,
  shown as it lands without moving your place; when the turn ends, its last
  block is put at the top of the window, the text before it one scroll up.
  Replies with no prompt of yours between them (a background task finishing)
  join under a rule. The pane follows `/clear` and a restarted Claude within a
  couple of seconds.
- **Files.** A file opened in the pane takes the reply's window, and the reply
  is a buffer like it: the buffer line lists it as `Claude` beside the files,
  without the draft.
- **Drafts.** The draft is saved as you type to
  `~/.local/state/nvim/claude-drafts/<session>.md` and deleted once sent, so a
  crash, reboot or herdr stopping doesn't lose it; the next `Ctrl+Space i` in
  that tab brings it back.
- **Completion.** `/` completes skills and commands, and `@` files in Claude's
  directory, as Claude's own input does (`config/nvim/lua/plugins/blink.lua`).
- **Command queue.** Slash commands leading the draft are sent one at a time,
  each once the one before has finished, then the prose: `/clear`, `/model
  opus`, then a question, in one send. Progress shows in the reply's bar. It
  pauses at a dialog and goes on once it's answered.
- **Permission dialogs.** While Claude is blocked on a tool call, the reply
  gives way to the call (the command, the edit's diff, the questions, the plan)
  and the dialog's options. Each answer is checked against the options on
  Claude's screen first. A dialog the pane can't read (`/model`'s picker, free
  text) hands off: Claude's pane is focused, and the prompt pane
  comes back once the dialog closes.
- **Stash and sessions.** The stash is `~/.local/state/nvim/claude-stash.json`.
  The sessions picker lists stashed sessions first, then this project's, then
  the rest; Enter resumes the pick through `claude-prompt-tab`
  (`config/claude/prompt-tab.sh`), `Ctrl+X` unstashes. The new tab goes to the
  herdr space for the session's repo (`nixos-config`) or linked worktree
  (`nixos-config/feature`), made if missing; outside any repo, to `misc`.

The send goes through `herdr agent prompt`, which pastes, so newlines don't
submit early. The unsent prompt is moved through Claude's Ctrl+G editor:
`VISUAL` in `config/claude/settings.json` is `claude-prompt-editor`, which hands
the input over while `claude-prompt` (`config/claude/prompt-pane.sh`) waits for
it, and opens Neovim as usual otherwise. A Claude started before that setting
existed opens Neovim in its own pane instead; restart it. The pane's binds are
buffer-local, so the claudecode extra's `<leader>a` binds elsewhere are
unchanged. Code: `config/nvim/lua/config/prompt*.lua`.

### Git guardrails

A Claude Code hook checks every Bash command, in every project, for risky git
commands. A plain `git push` opens a prompt, so Claude can push once you approve.
Force-pushes, `reset --hard`, `clean -f`, `branch -D`, `checkout .`, `restore .`,
`filter-repo` and `filter-branch` are blocked: run those yourself if you mean them.

`gh` commands that git can't see also open a prompt: merging a pull request,
changing or deleting a repo, deleting an issue or release, secrets, and writes
through `gh api`. Everyday ones like `gh pr create` and `gh issue create` don't.

It looks at the commands that will run, not at text that only mentions them. A
commit message, a `gh issue create --body`, or a `cat > notes.md <<'EOF'` that
names `git reset --hard` goes through. Text that a shell runs is still checked:
`bash -c "..."`, `eval`, a heredoc fed to `bash`, `ssh host "..."`, and `$(...)`.
Shell code it can't read, like `bash -c "$cmd"` or `curl ... | sh`, opens a
prompt.

It's a guard against mistakes, not a sandbox: commands inside a script file, or
inside another language's code (`python3 -c "..."`), aren't seen. The script is
`config/claude/block-dangerous-git.sh`, and the `git-guardrails` check in
`flake.nix` tests it with sample commands (`nix log` on the check prints each
case and its result).

### Subagent model router

Before Claude starts a subagent, `claude-model-router` asks TypeSafe's Jev
three yes/no questions about the subagent's task: is it only a lookup, does it
need careful reasoning, could a mistake be hard to undo. A clear lookup runs on
haiku, a clear simple edit on sonnet, and everything else stays on the session's
model. It only moves down, and it leaves the call alone when Jev is unsure, when
Claude already named a model, for plugin agents (`pstack:*`), or when the API
can't be reached.

It sends the subagent's description and prompt to `api.typesafe.ai`, using the
`typesafe-api-key` secret (SECURITY.md). Each call takes under a second and
costs a fraction of a cent. Every decision lands in
`~/.local/state/claude-model-router.jsonl` with Jev's three answers, so you can
check its choices: `jq -c '[.model, .answers, .description]' ~/.local/state/claude-model-router.jsonl`.
To turn it off, delete its `Agent` entry under `PreToolUse` in
`config/claude/settings.json`. The script is `config/claude/model-router.sh`;
the `model-router` check in `flake.nix` tests its table.

### "Claude needs you" notifications

When Claude ends a turn waiting on you (a question, a choice, a command to run
and report back), `claude-needs-you` shows a desktop notification with the end
of its message. When it's simply done, nothing pops up. A Stop hook sends the
last message to TypeSafe's Jev, which judges whether Claude is waiting; only a
clear yes notifies, so an unsure answer or a failed call stays quiet. The hook
runs in the background, so Claude never waits on it.

Decisions are logged in `~/.local/state/claude-needs-you.jsonl` with Jev's
answer and the message's first line. To turn it off, delete the `Stop` entry in
`config/claude/settings.json`. The script is `config/claude/needs-you.sh`; the
`needs-you` check in `flake.nix` tests it.

### Prompt cache meter

The `prompt-cache-control` mod draws a row above the Claude Code prompt: how
much of the last request the cache served, and a countdown to when the cache
lapses. `/cache` opens a pane with one row per turn; `/cache stop` closes it.
It's vendored in `config/claude/mods/prompt-cache-control/`, and Claude Code
loads it by itself from `~/.claude/skills`. Its options go in
`config/claude/settings.json`, under
`pluginConfigs."prompt-cache-control@skills-dir".options`. They're listed in
the mod's README.

### Pasted image preview

Paste an image into the Claude Code prompt with Ctrl+V and a thumbnail of it
shows above the prompt, captioned `Image #N` and its size, until you send the
prompt or delete the `[Image #N]` token. The `pasted-image-preview` mod in
`config/claude/mods/pasted-image-preview/` draws it; Claude Code loads it from
`~/.claude/skills`, like the cache meter.

**The thumbnail only draws when Claude Code runs inside herdr or the herdr
desktop app.** In a plain
WezTerm tab the spot shows `preview needs herdr` instead, with the caption
under it. Claude Code draws images in two ways: kitty's Unicode placeholders,
used only on kitty and Ghostty (or when `CLAUDE_CODE_FORCE_TERMINAL_IMAGES` is
set), and iTerm2 inline images, used only when the terminal reports itself as
iTerm2 3.5 or later. WezTerm can't draw the placeholders and reports itself as
WezTerm, so neither applies. herdr reports itself as Ghostty and passes the
images on to WezTerm (see below), and fish sets
`CLAUDE_CODE_FORCE_TERMINAL_IMAGES` in its panes (`modules/home/shell.nix`).
The desktop app draws the placeholders itself; fish spots its panes by
`HC_TERMINAL_SOCKET`, which herdr-core sets, and forces images there too.
A terminal that draws the placeholders itself (kitty, Ghostty) would show the
thumbnail without herdr.

Claude Code holds a pasted image in memory and only lets a mod read it once the
prompt is sent, so the mod reads the clipboard instead: when a new
`[Image #N]` lands in the prompt it runs `claude-paste-preview`
(`config/claude/paste-preview.sh`, packaged in `modules/home/claude.nix`),
which thumbnails the clipboard's image, the one Ctrl+V just attached. A copied
path to an image file works too. An image attached from a dropped or typed
file path never touches the clipboard, so its tile says there's nothing to
preview, or shows whatever image the clipboard still holds. The thumbnail size
is `pluginConfigs."pasted-image-preview@skills-dir".options.rows` (terminal
rows, default 8).

### Active plugins and skills

The `active-skills` mod (`config/claude/mods/active-skills/`) shows what a
session has turned on. One dim line above the prompt lists the skills a
CLAUDE.md `@`-imports (`on: i-have-adhd`) when a session starts, and the skills
the last turn used, with the turn number (`just used: caveman (t4)`). It hides
once you send the next prompt, so it only shows after something changes.
`/active` lists everything: the imported skills, each skill used with its turn
and time, the enabled plugins, and the skills not used yet (`/active all` for
all of them). A plugin that adds its rules through hooks, like ponytail, is
listed under plugins, not skills. Its test runs with
`claude plugin test config/claude/mods/active-skills`.

The `label-colors` mod (`config/claude/mods/label-colors/`) colors the bold
label that opens a paragraph of a reply, like **Next:**, and every title: a
line that is all bold (**Funding bot**) or a markdown heading. The global
`config/claude/CLAUDE.md` asks Claude to write those labels in bold, and
Claude Code's themes have no color for bold. The words in a label or title
pick its color (`PALETTE` in `hooks/register.tsx`, first match wins):

| Words like | Color |
| --- | --- |
| urgent, blocked, broken, failing, risk, don't | red (`error`) |
| test, todo, pending, waiting, not checked, question | yellow (the terminal's ANSI yellow, since Noctalia paints Claude's `warning` purple) |
| done, fixed, works, shipped, merged, passed, changed, added, updated | green (the terminal's ANSI green; Claude's `success` is cyan in Noctalia, too close to `suggestion`) |
| note, why, cause, context, tip, separately | `suggestion` |
| skipped, later, parked, deferred, not doing | `inactive` |
| anything else (Next, Fix, a section name) | magenta (the terminal's ANSI magenta; Claude's `claude` accent is the same green) |

Only terminal reply blocks with a label or title are redrawn, with Claude
Code's own markdown renderer; every other block is drawn as before. A
labelled paragraph that wraps lines its later rows up under the text, not the
label; a title's paragraph goes under the title. Labels and titles in list
items and code blocks are left alone. Its test runs with
`claude plugin test config/claude/mods/label-colors`.

### Terminal browser

The `terminal-browser` plugin opens a Chromium page inside Claude Code with
`/browser`. `config/claude/settings.json` declares the plugin and sets
`CLAUDE_CODE_ENABLE_FUNCTION_HOOKS`, which it needs. The browser itself is
`pkgs/terminal-browser.nix`, a pinned upstream binary, so `terminal-browser
upgrade` does not apply: bump the version and hash there instead. Claude Code
only draws images on kitty and Ghostty, and herdr identifies itself as
`libghostty`, so the page stays blank until
`CLAUDE_CODE_FORCE_TERMINAL_IMAGES` skips that check. Fish sets it only in
herdr's and the desktop app's panes (`HERDR_ENV`, `HC_TERMINAL_SOCKET`,
`modules/home/shell.nix`): in a plain WezTerm tab
the forced images come out as boxes, with the picture drawn at the cursor. It's
tested in herdr on WezTerm, with `experimental.kitty_graphics` on in
`config/herdr/config.toml`.
`modules/home/claude.nix` links the browser's skill, so Claude can drive an open
tab, and turns off the links the browser would make itself. The package sets
`TERMINAL_BROWSER_NO_TELEMETRY`, which stops its usage events and crash reports.

### Ponytail

The [ponytail](https://github.com/DietrichGebert/ponytail) plugin pushes
Claude toward the shortest solution that works: no unrequested abstractions,
the standard library before a dependency. `config/claude/settings.json`
declares its marketplace and enables it, so Claude Code installs it on each
machine the first time it starts after a rebuild. Its hooks inject the rules at
session start, on every prompt, and into each subagent. They run `node`, which
`modules/home/dev.nix` puts on PATH. `/ponytail lite|full|ultra|off` changes
the level for one session; `PONYTAIL_DEFAULT_MODE` in the settings' `env`
changes it for every session. The plugin offers to add its own status line
only when none is set, so it leaves ours alone. Its task board writes one CSV
row per turn to `~/.config/ponytail/band/`. Its webhook is empty, so nothing
leaves the machine.

### ADHD mode

`config/claude/CLAUDE.md` imports the `i-have-adhd` skill, so every session
starts with its rules and nobody has to type `/i-have-adhd`. "stop adhd mode"
turns it off for one session. To turn it off everywhere, delete the import.

### Prompt for a friend

`/friend-prompt <feature...>` (for example `/friend-prompt backlog
bind-palette`) prints a prompt that a friend can paste into their own AI
agent to add those features to their setup. The prompt gives this repo's URL,
and for each feature its README section, its files, and its commits on
`main` in order. It also has a "Not on NixOS" line when the feature works on
other systems. The skill (`config/claude/skills/friend-prompt/`) leaves out
anything from `secrets/`, addresses, and links to private issues, because the
prompt goes to other people.

### Refining a prompt

`/refine-prompt <prompt>` rewrites a prompt you wrote for an AI agent and
prints the refined version in a block ready to copy, sometimes one or two
variants (terse vs. detailed), and a short list of what changed and why. It
does not run the prompt. It keeps your goal, constraints, named files and
tone, and leaves a `<placeholder>` for anything only you can supply. With no
argument it refines your previous message. In a repo it may read the files
the prompt names to make the references exact, but it never edits them. The
skill is `config/claude/skills/refine-prompt/`.

### Finding a machine that dropped off the network

Work up from the bottom and stop at the first layer that fails. An SSH error only
tells you about SSH once the layers under it pass.

| Layer | Check | If it fails |
| --- | --- | --- |
| Tailnet | `tailscale status` | `offline, last seen ...` means it can't reach Tailscale at all, so look at the layers below instead of SSH |
| Power | LEDs on the machine | Off: check the outlet and power supply |
| Link | Lights on the switch port and the machine's port | Off at either end: reseat or swap the cable, try another port |
| IP | The router's DHCP client list | Not listed: no lease, or a static IP from an old setup. A USB network adapter has its own MAC, so look for that too |
| Reachability | `ping -c2 <ip>`, then `ip neigh show <ip>` | `FAILED` or `INCOMPLETE`: nothing answered at that IP |
| SSH | `ssh -v <host>` | Timed out: a firewall or wrong IP. Refused: `sshd` isn't running. Host key error: the machine or its OS changed |

If the IP changed, `ssh-keyscan -t ed25519 <ip>` shows the key a machine presents.
Compare it with `ssh-keygen -F <host>` to confirm it's the machine you want.

If power and link are fine but it never gets an IP, plug in a monitor. It may be
stuck at boot, for example on a disk that's no longer attached.

If it only drops off when the cable is in a USB network adapter, run `lsusb`
after a cold boot. Some Realtek 2.5 Gb adapters start as a driver CD-ROM
(`0bda:8151`), so no network driver loads. A re-plug often hides this, because
the adapter then comes up as a network card. A `udev` rule that runs
`usb_modeswitch` on that ID switches it at boot.

### External SSDs

The dual-bay USB enclosure holds two SSDs, each with one ext4 partition. On
either host, `modules/nixos/external-drives.nix` mounts them by label:

| Drive | Label | Mount point |
|---|---|---|
| Samsung 850 PRO 256GB | `samsung` | `/mnt/samsung` |
| T-FORCE 1TB | `tforce` | `/mnt/tforce` |

Nothing mounts when you plug the enclosure in. A drive mounts the first time
something opens its folder (`ls /mnt/tforce`, a file manager, a copy). It
unmounts after 10 idle minutes. Dolphin lists them under Devices by their
labels (`samsung`, `tforce`) while the enclosure is plugged in; the GTK file
chooser calls them "Samsung SSD" and "T-FORCE SSD". Without
the enclosure, the host boots normally. Opening an empty mount point fails
after 5 seconds.

After a drive is formatted, its root folder belongs to root. Run this once
with the enclosure plugged in. The owner is stored on the drive, so it carries
over to the other host:

```sh
sudo chown john:users /mnt/samsung /mnt/tforce
```

Before you unplug, close anything using the drives, then run
`sudo umount /mnt/samsung /mnt/tforce`. (`umount` also reports "not mounted"
for a drive that idled out; that's fine.)

If the enclosure is pulled while a drive is mounted, systemd stops
automounting it until reboot. Clicking the drive in Dolphin still mounts it,
after a password prompt (Soteria, the polkit agent in
`modules/nixos/desktop.nix`). To get the automount back without a reboot:

```sh
sudo umount /mnt/samsung /mnt/tforce
sudo systemctl start mnt-samsung.automount mnt-tforce.automount
```

A new drive needs an ext4 label (`sudo mkfs.ext4 -L <label> /dev/sdX1`) and a
line in that module.

### Magnifier camera

The magnifying lamp's camera works as a normal USB webcam when the lamp is set
to "PC Camera" mode. It shows up as `GENERAL - UVC`. Plug it in on either
host, then open "Magnifier camera" from Vicinae. That runs mpv in low-latency
mode on the camera's `/dev/v4l/by-id/` path (`modules/home/apps.nix`). Close
the window with `q`. If the window opens but stays empty, check that the lamp
is in PC Camera mode and that `ls /dev/v4l/by-id/` lists `GENERAL`.

### Audio interface

The Focusrite Scarlett Solo (3rd gen) is plugged into the desktop only. It's
class-compliant USB audio, so PipeWire uses it with no setup: pick "Scarlett
Solo USB" as the output or input in Noctalia or `pavucontrol`. Focusrite
Control doesn't run on Linux; **ALSA Scarlett Control Panel**
(`alsa-scarlett-gui`, in Vicinae) sets the hardware switches: 48V phantom
power, Air, Inst. New out of the box it's in MSD mode and also shows up as a
"Scarlett Welcome Disk" USB drive: turn MSD mode off in the control panel,
then power-cycle the interface. Set up in `hosts/desktop/default.nix`.

The Shure MV7X plugs into its XLR input, which is "Scarlett Solo (3rd Gen.)
Input 1 Mic" in the input list. It's a dynamic mic, so leave 48V off and turn
the gain knob up high. Make it the default input once (WirePlumber remembers
it); the soundboard mic below follows the default.

### Wooting keyboard

The desktop's Wooting 60HE is set up with **Wootility** (in Vicinae), which
changes actuation points and rapid trigger. Profiles live on the keyboard, not
in this repo. Wootility runs through XWayland because its window never shows on
native Wayland. Kanata grabs the Wooting like any other keyboard, so home-row
mods work on it with no extra setup. Set up in `hosts/desktop/default.nix`.

Its Fn layer (media keys, arrows, F-keys) runs on the keyboard, below kanata,
so `keymap.kbd` doesn't have it. The keymap viewer shows it as `wooting-fn`,
copied by hand from Wootility into `config/kanata/wooting-fn.yaml`: change it
there too when you change it in Wootility.

### Snapmaker Orca

Snapmaker's slicer for the U1 (`snapmaker-orca`), on the desktop only. nixpkgs has no package for it, so it comes from the
[nix-snapmaker-orca](https://github.com/chrstnwhlrt/nix-snapmaker-orca) flake,
which builds Snapmaker's source against nixpkgs-unstable
(`modules/nixos/snapmaker-orca.nix`, imported by `hosts/desktop/default.nix`).
No binary cache has it, which is why the laptop doesn't get it: the first
rebuild, and each one after its input moves, compiles it locally for a long
while. Settings and printer profiles live in `~/.config/Snapmaker_Orca`, not
here.

The app keeps its account token only in memory. A patch
(`modules/nixos/snapmaker-orca-keep-login.patch`) has its webview save cookies
to `~/.local/share/snapmaker-orca/cookies.sqlite`, so after a restart,
clicking Login signs you in again without an email code. Delete that file to
forget the account.

### Steam

Steam comes from nixpkgs' NixOS module (`programs.steam`,
`modules/nixos/steam.nix`), on both machines. The module adds the 32-bit Mesa
drivers games need and the udev rules for Steam's controllers. Proton is
Steam's own: turn it on under Settings → Compatibility. GE-Proton
(`proton-ge-bin`) is added too, because it ships Wine's Wayland driver, which
`PROTON_ENABLE_WAYLAND=1` needs and Proton Experimental 11 lacks. Pick it per
game under Properties → Compatibility. Games and settings live in
`~/.local/share/Steam`, not here.

Some games need a fix that lives in Steam, not in this repo. Redo it after a
reinstall:

| Game | Problem | Fix |
|------|---------|-----|
| Marvel Rivals (desktop) | Only the left half of the ultrawide takes clicks. xwayland-satellite tells X11 apps DP-3 is 2560 wide, not 5120, so Wine sizes the game's screen to half the monitor. | Launch Options: `PROTON_ENABLE_WAYLAND=1 %command%` (Proton 10 or newer), so the game skips XWayland. Then set Display → Resolution to 5120×1440 in the game, because it keeps the old size it saved. |
| Hellblade II (desktop) | The game draws a 16:9 picture in the middle of the ultrawide, with black bars at both sides. Same cause as Marvel Rivals: through XWayland it thinks the screen is 2560×1440. The game supports 32:9 itself, so it needs no mod. | Launch Options: `PROTON_ENABLE_WAYLAND=1 %command%`. Then set the resolution to 5120×1440 in the game's settings, because it keeps the 2560×1440 it saved. |

### Steam game mods

The desktop can start a Steam game with mods over an untouched install
(`modules/nixos/steam-mods/`). Each game's mods are a list there:
`sons-of-the-forest.nix` and `cyberpunk-2077.nix`. The launcher (`Mod+Space`)
has these entries:

| Entry | What starts |
|---|---|
| Sons of the Forest (mods: host) | hosting friends who have the same mods; Steam's Play button does the same |
| Sons of the Forest (mods: friends) | joining a friend who hosts with these mods |
| Sons of the Forest (mods: online) | joining a world without mods: only mods that need nothing from others |
| Sons of the Forest (mods: solo) | playing alone, with the 3D printer mod |
| Sons of the Forest (vanilla) | no mods |
| Sons of the Forest: mod keys | the cheat sheet, floating over the game |
| Cyberpunk 2077 (mods: main), (vanilla) and : mod keys | the same for Cyberpunk; Steam's Play button starts `main` |

After a game update the game starts **without mods** and says so in a
notification, until the list's `build` is raised. The reason for each launch is in
`~/.local/share/mods/overlay/<game>/launch.log`. Each entry
has **its own saves**, copied once from the normal ones at its first start, and
Steam Cloud doesn't sync the modded ones. Mod settings, saves and game config are backed up daily to
`~/.local/share/mods/backup/` (`mods-backup.timer`, the last 14), on the same
disk.

To add a mod, run `/game-mods` in Claude Code in this repo, or by hand:

1. `mod fetch <download URL>` prints a Nix entry.
2. Paste it into the list, and add `side`, `type` and `requires`
   ([format](modules/nixos/steam-mods/README.md)).
3. Rebuild, then start the game.

Cyberpunk is a non-Steam shortcut, so its list checks the `.exe` instead of
Steam's build number. RED4ext, the mods' loader, needs Microsoft's runtimes in the
game's Proton prefix. They are installed by hand once per prefix, with winetricks:
`d3dcompiler_47` and `vcrun2022`.

`mod` with no arguments lists the other commands (`search`, `info`, `outdated`).
Files it fetches are kept in `~/.local/share/mods/archive/`, so a mod still
builds after its page is gone.

Launch options for a game in the list are written by
[steam-config-nix](https://github.com/different-name/steam-config-nix) and
overwrite any set by hand; other games keep theirs. It writes them only while
Steam is closed, so after a rebuild quit Steam once.

There is no Nexus Mods API key, so download Nexus files in the browser and run
`mod fetch <file> --from <page>`. Cyberpunk's nine Nexus
files and Sons of the Forest's six `.cfg` entries have no URL, so on a fresh install copy
`~/.local/share/mods/archive/` over and run `mod restore` before the first
rebuild (with no `mod` yet: `nix-store --add-fixed sha256 <file>` on each). To
add a key later: encrypt it as `nexus-api-key.age`
([SECURITY.md](SECURITY.md)), and declare `age.secrets.nexus-api-key` with
`owner = "john"` in `modules/nixos/secrets.nix`; `mod` already looks for it.

Adapted from [HefKer/nixos-config](https://github.com/HefKer/nixos-config#mod-deploy).

**Deadlock** is separate: its mods come from the Deadlock Mod Manager app (desktop
only, `hosts/desktop/default.nix`). The app downloads them from GameBanana and
writes them into the game's own folder, so they aren't pinned here and a reinstall
doesn't bring them back.

### Lutris

Lutris (`programs.lutris`, `modules/home/apps.nix`) is the library for
Windows games that don't come from Steam, in place of Playnite, which is
Windows-only. It lists the Proton versions Steam installed as Wine versions
and runs them through `umu-run` (nixpkgs' `umu-launcher`). To add a game:
**+** → Add locally installed game, runner Wine, then pick a Proton under the
game's Runner options → Wine version. To show Steam games too: Preferences →
Sources → Steam, on. Games installed with the `steam-add-game` Claude skill
get a Lutris entry that starts them through their Steam shortcut
(`steam://rungameid/…`), so Steam keeps the only Proton prefix and saves.
Lutris's own settings and games live in
`~/.config/lutris` and `~/.local/share/lutris`, not here.

### Game layers

Home-row mods delay letters to decide tap or hold, which breaks timing in
games. While a game has focus, kanata switches to a layer without them, on
every keyboard, and back to the layer it had before when focus leaves:

| Layer | For | What it is |
|---|---|---|
| `passthrough` | osu! (`osu!`, `steam_app_0`), Moonlight on the laptop | every key stock, no tap-hold, so timing is exact; Caps stays Escape |
| `game` | Steam games (`steam_app_*`), Terraria (`Terraria`), tModLoader (`dotnet`) | passthrough plus arrows on `/` (up), Right Alt (left), Right Super and Menu (down), Right Ctrl (right) |

**Both Shifts + Esc** toggles passthrough by hand, for anything the watcher
doesn't know. Only the physical Shift keys count, not the home-row ones.

The game focus watcher (`pkgs/game-focus-watcher/`,
`modules/home/game-focus-watcher.nix`) is a user service that follows niri's
focus events and talks to each kanata instance over TCP (port 7070, and 7071
for the laptop's second instance, on 127.0.0.1 only). To give another game a
layer, add its app id (`niri msg windows`) to `layers` there. Layers a key only
holds (`layer-while-held`) are never restored after a game, since one would
stay on after its key is released. Adapted from
[HefKer/nixos-config](https://github.com/HefKer/nixos-config#osu-passthrough)
and [HefKer/dots](https://github.com/HefKer/dots/tree/main/kanata#passthrough).

### Soundboard

A soundboard with no app, ported from
[HefKer/nixos-config](https://github.com/HefKer/nixos-config#memes)
(`pkgs/soundboard/`, `modules/home/soundboard.nix`). Sounds play into a
PipeWire "Soundboard mic" that carries your voice too, so set Vesktop's input
device to **Soundboard mic** once (Settings → Voice & Video), and its Input
Profile to **Studio**. Voice Isolation, Discord's Krisp filter, treats the
sounds as noise and suppresses them. Studio loses nothing: the mic already
goes through DeepFilterNet and a +12 dB boost (`modules/nixos/audio.nix`)
before it reaches the soundboard mic.
PipeWire reads that config only when it starts, so after the rebuild that
adds or changes it, run
`systemctl --user restart pipewire pipewire-pulse wireplumber` (or log out
and back in), then restart Vesktop.

- **Mod+Shift+G** (`sound-add [URL|FILE]`): saves a link's or file's audio,
  the clipboard's when given nothing. fuzzel asks for a trim (`5-12`, blank
  for all) and tags, which name the file in `~/sounds`. Clips are saved as
  loudness-normalized Opus. Every rebuild copies the sounds in
  `config/sounds/` into `~/sounds` if they're missing there, so both machines
  start with the same library. To share a new sound, copy it into
  `config/sounds/` and commit it.
- **Mod+G** (`sound-pick`): picks a sound in Vicinae, newest first, and plays
  it to the call and to you. A new pick stops the one playing.
- **Mod+Ctrl+G** (`sound-stop`): stops it.
- `sound-volume CALL [YOU]`: sets both volumes in percent (default 100/20),
  with no rebuild. Bare, it prints them.
- The megaphone in Noctalia's bar (`config/noctalia/plugins/soundboard/`): a
  slider for each volume and a stop button. A new volume applies from the next
  sound, not to the one playing.

Left out of the port: the meme pictures, the Klipy GIF key, repeat-to-stack,
and Shift+Enter to paste a sound as a file (Vicinae's dmenu has no second key).

### Vesktop plugins

Vesktop runs a Vencord built in the Nix store, not the copy it downloads, so
userplugins can be compiled in. The one built in is QuickActions
([HefKer/vc-actions](https://github.com/HefKer/vc-actions)): slash commands,
hotkeys and a palette for voice, streaming and pop-outs. After the first
rebuild, enable it in Vesktop under Settings → Plugins → **QuickActions**; its
settings are kept by Vesktop, not here. Its stream actions also need the
VcPresets plugin, which isn't installed, and say so when run.

The package is `pkgs/vencord-userplugins.nix`, called from
`modules/home/apps.nix` with one entry per plugin. The `vc-actions` input is
pinned to a commit, because the plugin runs inside Discord with your session:
read the upstream diff before changing the rev. The package pins its own
Vencord version, newer than nixpkgs'. To bump it, change `version`, then
rebuild and replace each hash with the one the error reports.

### Routine updates

```sh
cd ~/nixos-config
nix flake update                       # all inputs
nix flake update nixpkgs-unstable      # or one input
sudo nixos-rebuild switch --flake .
git commit -am "Update flake inputs"
```

`flake.lock` pins every input to an exact commit, so both machines run the
same versions once you pull the updated lock file. Stable gets security fixes
and minor updates; the unstable exceptions get whatever is new.

### Upgrading to the next NixOS release

NixOS releases come out in May and November (26.05 → 26.11 → 27.05).

1. Read the release notes (NixOS manual → Release Notes) for breaking changes.
2. In `flake.nix`, bump **both** branches together:
   `nixos-26.05` → `nixos-26.11` and `release-26.05` → `release-26.11`.
3. `nix flake update`, then `sudo nixos-rebuild switch --flake .` and fix any
   evaluation errors or warnings.
4. **Leave `system.stateVersion` (in `hosts/*/default.nix`) and
   `home.stateVersion` (in `home/john.nix`) at `"26.05"`.** They record the
   release each machine was first installed with, so stateful services
   (databases, data formats) keep working. They are not the version you run.
   Change them only after reading what the release notes say would migrate.

### Adding a package

1. Find its attribute name: `nix search nixpkgs <name>` or https://search.nixos.org/packages
   (channel 26.05).
2. Add it to the module where it fits, e.g. `home.packages` in
   `modules/home/apps.nix` for a GUI app or `modules/home/dev.nix` for a tool.
   System-wide things go in `environment.systemPackages` in `modules/nixos/`.
   If Home Manager has a `programs.<name>` module for it, prefer that.
3. Rebuild, then commit. A GUI app shows up in Vicinae right away: every
   switch restarts Vicinae's server, which reads the app list only at start
   (`system.userActivationScripts` in `modules/nixos/desktop.nix`).

If it's missing or too old on stable, add it to the `inherit (unstable)` list in
`overlays/default.nix` (and to the table below) instead of moving the whole
system to unstable.

For a one-off without installing: `nix shell nixpkgs#<name>` or
`nix run nixpkgs#<name>`.

### Rolling back

Every rebuild is a new generation, and older ones stay until garbage collection
(weekly, keeps the last 7 days; see `modules/nixos/nix.nix`).

```sh
sudo nixos-rebuild switch --rollback          # back to the previous generation
nixos-rebuild list-generations                # see what's there
```

If the system doesn't boot, pick an older generation in the Limine menu (up to
10 are listed). Home Manager rolls back with the system, because it is part of
the same generation. To undo a change for good, `git revert` it and rebuild.

### Checking changes

```sh
nix flake check     # evaluates both hosts; validates the niri and Noctalia configs
nix build .#nixosConfigurations.desktop.config.system.build.toplevel
nix build .#nixosConfigurations.laptop.config.system.build.toplevel
nix fmt             # nixfmt on every .nix file
```

`.github/workflows/flake-check.yml` runs `nix flake check` on every pull
request and every push to `main`. It doesn't build the hosts, so run the
`nix build` lines yourself. It keeps the Nix store in the GitHub Actions cache,
saved by the runs on `main`: a PR that doesn't touch `flake.lock` or
`overlays/` takes a few minutes, and one that moves niri or noctalia compiles
them again (about 35 minutes), until it's merged and `main` saves the result.

## GMKtec server

The GMKtec M5 Plus (old desktop, `gmktec` on the tailnet) is a headless
[Incus](https://linuxcontainers.org/incus/) host for VMs: `hosts/gmktec/`. It
skips `modules/nixos/workstation.nix`, so it has no desktop, audio or
secrets. Its one 1 TB NVMe holds an ext4 root and a ZFS pool, `tank`, that
Incus keeps its VMs on (`hosts/gmktec/disko.nix`); the second M.2 slot is
empty. The first boot sets up the Incus storage pool, a NAT bridge
(`incusbr0`, 10.10.10.0/24) and a default profile that uses both.

### Installing

This wipes the disk. Copy anything you want to keep off it first.

1. Boot the NixOS 26.05 minimal ISO from USB, with ethernet plugged in.
2. Partition, format and mount with disko:

   ```sh
   sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- \
     --mode destroy,format,mount --flake github:jpierre-7/nixos-config#gmktec
   ```

3. Install, then set your password:

   ```sh
   sudo nixos-install --flake github:jpierre-7/nixos-config#gmktec --no-root-passwd
   sudo nixos-enter --root /mnt -c 'passwd john'
   ```

4. Reboot without the USB, log in at the console, and run
   `sudo tailscale up --ssh`. The `--ssh` matters on a fresh install: the
   `tailscale set --ssh` that the config runs at boot comes before the first
   login, so it doesn't take. Then take over the pool and rerun the Incus
   setup, once:

   ```sh
   sudo zpool import -f tank
   sudo systemctl restart zfs-import-tank incus-preseed
   ```

   disko created `tank` from the live USB, whose host ID differs from the
   GMKtec's, so the first boot refuses to import it ("previously in use from
   another system") and the Incus setup fails without it. Later boots import
   it on their own.
   Remove the old offline `gmktec` node in the Tailscale admin console first,
   or the new one is named `gmktec-1`.
5. From the desktop or laptop: `ssh john@gmktec`, then
   `git clone https://github.com/jpierre-7/nixos-config ~/nixos-config`.
   From then on, `nup` there pulls and rebuilds.

### Web UI

`https://gmktec:8443`, over the tailnet only (the firewall opens 8443 on
`tailscale0` alone). The UI logs in with a client certificate. Make one on
the machine whose browser should get in, kept in `~/.config/incus-ui/`, out of
the repo:

```sh
mkdir -p ~/.config/incus-ui && chmod 700 ~/.config/incus-ui && cd ~/.config/incus-ui
nix shell nixpkgs#openssl nixpkgs#nssTools -c bash -c '
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:secp384r1 -nodes -sha384 -days 3650 -subj "/CN=incus-ui-$(hostname)" -keyout incus-ui.key -out incus-ui.crt
openssl pkcs12 -export -inkey incus-ui.key -in incus-ui.crt -name incus-ui -passout pass: -out incus-ui.pfx
chmod 600 incus-ui.key incus-ui.pfx
mkdir -p ~/.pki/nssdb; [ -f ~/.pki/nssdb/cert9.db ] || certutil -N -d sql:$HOME/.pki/nssdb --empty-password
pk12util -d sql:$HOME/.pki/nssdb -i incus-ui.pfx -W ""'
ssh john@gmktec 'cat > incus-ui.crt' < incus-ui.crt
ssh john@gmktec incus config trust add-certificate incus-ui.crt --name "incus-ui-$(hostname)"
```

`~/.pki/nssdb` is the certificate store qutebrowser and Chrome both read, so
restart the browser afterwards. The `.crt` is copied over first because
`incus` can't read `/dev/stdin` in a Tailscale SSH session. The UI's own
"create a new certificate" flow works too, but then you import the `.pfx` by
hand.

`incus` works over SSH too, without sudo (`john` is in `incus-admin`, which is
root-equivalent on that host).

### Claude dev VM

An always-on NixOS VM (`hosts/claude-vm/`) where Claude Code runs with
passwordless sudo and `--dangerously-skip-permissions` (the `claude` alias
there). Root inside it protects nothing, so the limits are outside it:

- **Network** (`hosts/gmktec/default.nix`): its own bridge, `claudebr0`
  (10.10.20.0/24), with the internet and nothing else. The host drops its
  traffic to private ranges (the LAN, the other VM bridge), the tailnet
  (100.64.0.0/10) and link-local, and of the host's own ports only DHCP and
  DNS answer it. It isn't on the tailnet.
- **Snapshots**: hourly, kept 2 days (the `claude-vm` Incus profile).
  `incus snapshot list claude-vm`, then `incus snapshot restore claude-vm <name>`.
- **GitHub**: the bot account `jpierre-7-claudebot`, which may push branches
  and open PRs, but not merge them or push to `main`. Every PR it opens is
  reviewed by `.github/workflows/claude-review.yml`. The workflow posts
  comments and fails on a "block" verdict, and the ruleset on `main` needs it
  to pass and needs your approval. Review bot PRs on GitHub; don't check their
  branches out on the desktop, where `config/claude/settings.json` is live
  and its hooks would run at once.

Get in from the GMKtec: `incus exec claude-vm -- su -l john`. The web UI's
console works too.

Created once, on the GMKtec, after a rebuild there adds the bridge and profile:

```sh
incus launch images:nixos/26.05 claude-vm --vm --profile claude-vm
incus exec claude-vm -- env NIX_CONFIG="experimental-features = nix-command flakes" \
  nixos-rebuild switch --flake github:jpierre-7/nixos-config#claude-vm
```

Later changes: `sudo nixos-rebuild switch --flake github:jpierre-7/nixos-config#claude-vm`
inside it.

#### Giving the VM a repo

Once per repo, as yourself (the repo must be public, or on GitHub Pro, for a
ruleset):

1. Install the [Claude GitHub App](https://github.com/apps/claude) on the
   repo; the review action takes its token from it.
2. Run `claude setup-token`, and save the token as the Actions secret
   `CLAUDE_CODE_OAUTH_TOKEN` (repo Settings → Secrets and variables → Actions).
3. Copy `.github/workflows/claude-review.yml` into the repo (it's written for
   this one; adjust its prompt).
4. Add a branch ruleset (Settings → Rules → Rulesets → New branch ruleset):
   target the default branch, add "Repository admin" to the bypass list for
   pull requests only, and turn on restrict deletions, block force pushes,
   require a pull request (1 approval), dismiss stale approvals when new
   commits are pushed (so an approval can't carry over to commits pushed after
   it), and require the `review` status check (it can be picked once the
   workflow has run on a PR).
5. Only then add `jpierre-7-claudebot` as a collaborator with Write access, and
   accept the invite signed in as the bot.

Once, in the VM (`incus exec claude-vm -- su -l john`), with the bot's classic
token (scopes `repo` and `read:org`, which `gh auth login` refuses a token
without; never `workflow`):

```sh
gh auth login --with-token     # paste the token, then Ctrl+D
gh auth setup-git
# setup-git writes gh's /nix/store path, which breaks after an update and
# garbage collection; point the helper at gh on PATH instead
git config --global --replace-all credential.https://github.com.helper '!gh auth git-credential' '^!'
git config --global user.name jpierre-7-claudebot
git config --global user.email 365798795+jpierre-7-claudebot@users.noreply.github.com
claude                         # log in once
```

## Unstable exceptions

Everything comes from stable except these, pulled from `nixpkgs-unstable` in
`overlays/default.nix`:

| Package | Why |
|---|---|
| `noctalia` | Noctalia v5; stable has 5.0.1, unstable follows the 5.x releases. Patched so Bitwarden plugin copies stay out of clipboard histories |
| `herdr` | Not packaged on stable |
| `herdr-core` | Not packaged on stable; the Herdr desktop app needs it |
| `hunk` | Not packaged on stable |
| `lan-mouse` | 0.11 adds DTLS encryption and wlroots modifier emulation; stable has 0.10 |
| `kanata` | 1.12 adds `defhands` and opposite-hand tap-hold, which the home-row mods need |
| `deadlock-mod-manager-cef` | Stable has only 1.0.0. The Chromium (`-cef`) build is the one upstream ships |
| `claude-code` | Ships several times a week; stable is months behind. Built against stable's `alsa-lib`, which its wrapper puts on `LD_LIBRARY_PATH` |
| `antigravity-cli` | Not packaged on stable |
| `tailscale` | Stable sits on 1.98, which the admin console flags as out of date |
| `proton-ge-bin` | Stable's 11-1 lacks the driver answers FSR 4.1.1 needs on the RX 9070 XT, so games fall back to FSR 3 |
| `proton-vpn` | Proton refuses to run stable's 4.15 ("no longer supported"); unstable tracks the 4.x releases |
| `qutebrowser` | Built against unstable's QtWebEngine. Stable's 6.11.2 aborts the whole browser when a page sets `cursor: cell`, which spreadsheets do |
| `wootility` | Wooting's download server no longer serves stable's 5.3.1. Wrapped with `--ozone-platform=x11`, because its window never shows on native Wayland |

`niri` is the one package from neither branch: it is pinned to a commit on
upstream's main, because 26.04 doesn't run binds for virtual keyboards, so Lan
Mouse can't trigger them on the receiving machine. Remove the override once a
release includes the fix (commit `7da6ae4`).

`streamcontroller` stays on stable but is patched: a label font weight that
isn't a named Pango weight (like 250) makes it throw while holding a lock, and
the window freezes the next time you add an action or a state. The patch rounds
the weight to the nearest named one. Drop it once upstream fixes `set_weight`.

`anydesk` stays on stable with a new source hash: AnyDesk replaced its 8.1.0
download under the same URL, so stable's hash fails on any machine that doesn't
already have it. Unstable has the new hash; drop the override once stable does.

## How the Arch setup maps

Packages from the old `packages/pacman.txt` map to nixpkgs packages or NixOS /
Home Manager modules of the same name (`programs.fish`,
`services.tailscale`, ...). The cases that need a note:

| Arch (AUR / other) | Here |
|---|---|
| `vesktop` (AUR) | nixpkgs `vesktop` with a store-built Vencord (see [Vesktop plugins](#vesktop-plugins)), wrapped to always pass `--disable-gpu` (`modules/home/apps.nix`) |
| `vicinae-bin` (AUR) | nixpkgs `vicinae` (stable, 0.23.x) |
| `maplemono-ttf`, `maplemono-nf-unhinted`, `maplemono-nf-cn-unhinted` (AUR) | `maple-mono.truetype`, `.NF-unhinted`, `.NF-CN-unhinted` |
| `visual-studio-code-bin`, `slack-desktop`, `anydesk-bin` (AUR) | `vscode`, `slack`, `anydesk` (unfree; allowed in `modules/nixos/nix.nix`) |
| `onlyoffice-bin` (AUR) | `onlyoffice-desktopeditors`. X11-only; runs through xwayland-satellite. For Microsoft-font documents, add `corefonts` to `fonts.packages`. |
| `quarto-cli-bin` (AUR) | Dropped, along with Molten, image.nvim and quarto-nvim: notebooks moved to Colab |
| Claude Code, herdr (curl installers) | `claude-code`, `herdr` from unstable; update with `nix flake update`, not self-update |
| `pyroclear` (cargo) | Dropped |
| Molten's Python venv (pip) | Dropped with Molten |
| `rustup` | nixpkgs `cargo`, `rustc`, `rust-analyzer`, `clippy`, `rustfmt` (per-project toolchains: a flake devShell) |
| `noto-fonts-emoji` | `noto-fonts-color-emoji` (the old name is an error on 26.05) |
| `yay`, `stow`, `base-devel` | Dropped; Home Manager replaces Stow, `gcc`/`gnumake`/`pkg-config` remain |
| `grub`, `efibootmgr` | Limine (`modules/nixos/boot.nix`) |
| `firewalld` | NixOS firewall (`networking.firewall`) |
| `keyd` | kanata (`modules/nixos/kanata.nix`), which adds home-row mods |
| `zram-generator` | `zramSwap.enable` |
| GPU driver packages | Mesa only (`hardware.graphics.enable`); see "Graphics" below |
| archinstall's Niri profile (alacritty, fuzzel, mako, swaybg, swayidle, swaylock, waybar), `network-manager-applet` | Dropped: Noctalia covers bar, notifications, wallpaper, lock screen and network |
| Wallpapers `git clone` | `wallpapers` flake input, linked to `~/Pictures/Wallpapers` |

Behavior that changed on the way over:

- `spawn-at-startup "xwayland-satellite"` is gone from the niri config. Niri
  starts it itself when an X11 app connects, and a second copy would clash.
- Neovim: Mason is disabled (`config/nvim/lua/plugins/nix.lua`). Language
  servers, formatters and linters are on Neovim's PATH from
  `modules/home/neovim.nix`. A LazyVim extra that needs a new tool means
  adding its nixpkgs package there.
- Starship starts in every interactive fish shell, not only login shells.
- The lsd config keeps only what changed lsd's output: `colors.yaml` had no
  effect (`color.theme: default`), and `icons.yaml` differed from the defaults
  only in the folder icon.

## Python projects

Pip wheels with compiled code (numpy, pandas, ...) can't load against Nix's
Python. Make project venvs with **uv**, which uses its own downloaded Python
builds; nix-ld (`modules/nixos/nix-ld.nix`) lets those run.
`UV_PYTHON_PREFERENCE=only-managed` is set, so uv never picks Nix's Python.

```fish
cd ~/Projects/foo
uv venv --seed venv            # --seed adds pip, for tools that call it
source venv/bin/activate.fish
uv pip install numpy pandas    # or plain `pip install`
```

For projects that need system libraries, a `flake.nix` with a devShell is the
NixOS way.

## Graphics

Both machines use Mesa (`hardware.graphics.enable` in
`modules/nixos/desktop.nix`), which runs AMD and Intel GPUs with no extra
driver. The laptop adds `intel-media-driver` for hardware video decoding, which
Mesa lacks on Intel. If a machine turns out to have an NVIDIA GPU that should
use NVIDIA's driver, add this to that host's `default.nix` (not to the shared
modules):

```nix
services.xserver.videoDrivers = [ "nvidia" ];
hardware.nvidia.open = true;   # Turing (GTX 16xx / RTX 20xx) and newer
```

On a hybrid laptop, also set `hardware.nvidia.prime` with the bus IDs from
`lspci` (see the NixOS wiki page "NVIDIA").

## Secrets

The repo is public and contains no plain-text secrets, passwords or tokens. Most
things that need one are done by hand after install (user password, `tailscale up`,
`gh auth login`, Claude Code login, Syncthing pairing).

The rest are encrypted in `secrets/` with [agenix](https://github.com/ryantm/agenix)
and decrypted on the machine at activation time, except backlog's project list,
which backlog decrypts itself (see Backlog). [SECURITY.md](SECURITY.md) covers
adding a secret, adding a machine, and losing a key. Never put a secret in a plain
Nix string: it ends up world-readable in `/nix/store`.
