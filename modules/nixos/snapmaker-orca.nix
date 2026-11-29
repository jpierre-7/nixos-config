{ pkgs, inputs, ... }:
{
  # Snapmaker Orca, Snapmaker's OrcaSlicer fork for the U1; nixpkgs has only
  # upstream orca-slicer. The flake's module also adds the CJK fonts whose
  # absence crashes its language picker.
  imports = [ inputs.snapmaker-orca.nixosModules.default ];

  programs.snapmaker-orca = {
    enable = true;
    # The workaround forces Mesa's zink to dodge NVIDIA's EGL. Both hosts are
    # AMD/Intel on Mesa already, so use the native driver.
    package =
      (inputs.snapmaker-orca.packages.${pkgs.stdenv.hostPlatform.system}.snapmaker-orca.override {
        withNvidiaGLWorkaround = false;
      }).overrideAttrs
        (old: {
          # Save the webview's cookies, so the Snapmaker account login (and the
          # cloud printers bound to it) lasts across restarts instead of asking
          # for an email code every launch. Details in the patch.
          patches = (old.patches or [ ]) ++ [
            ./snapmaker-orca-keep-login.patch
            # Slicing crashed (Mesa abort, heap corruption) because the
            # thumbnail and G-code preview GL calls ran while the login
            # webview's WebKitGTK context was current. Port of upstream
            # OrcaSlicer #15873 and #16109, which nixpkgs' orca-slicer carries;
            # they don't apply as-is to Snapmaker's fork. Drop once Snapmaker
            # merges them.
            ./snapmaker-orca-gl-context.patch
          ];
        });
  };
}
