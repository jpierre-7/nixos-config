{ pkgs, ... }:
{
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "John Pierre";
        email = "196862652+jpierre-7@users.noreply.github.com";
      };
      # GitHub deletes a PR's branch on merge; drop the stale origin/<name> too.
      fetch.prune = true;
    };
  };
  programs.gh.enable = true;
  programs.lazygit.enable = true;

  # Python project venvs: uv with its own downloaded Python builds (which run
  # through nix-ld), because pip wheels with C extensions don't load against
  # Nix's Python. See "Python projects" in the README.
  home.sessionVariables.UV_PYTHON_PREFERENCE = "only-managed";

  home.packages = with pkgs; [
    jq
    ripgrep
    fd
    unzip
    wget
    wl-clipboard
    caligula # TUI for writing ISOs to USB drives; asks for sudo itself

    # Git hooks: pre-commit runs each repo's .pre-commit-config.yaml. gitleaks
    # is installed here so repos can use the `gitleaks-system` hook instead of
    # having pre-commit build gitleaks with Go on first run.
    pre-commit
    gitleaks

    nodejs # includes npm
    python3 # for scripts; project venvs use uv
    uv

    # Rust from nixpkgs instead of rustup: declarative, no `rustup default`
    # step. Per-project toolchains go in a flake devShell.
    cargo
    rustc
    clippy
    rustfmt
    rust-analyzer # also used by Claude Code's rust-analyzer-lsp plugin
    pyright # also used by Claude Code's pyright-lsp plugin

    antigravity-cli # Google's terminal agent, runs as `agy`

    # Replaces Arch's base-devel: a C toolchain for linking Rust and building
    # native extensions. Anything heavier belongs in a project devShell.
    gcc
    gnumake
    pkg-config
  ];
}
