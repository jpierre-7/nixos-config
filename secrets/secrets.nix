# Who can decrypt each secret. Public keys only, read by the agenix CLI and
# never by the system build. How to add a secret or a machine is in SECURITY.md.
let
  desktop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJpLda1kWYZqNdpGZnTQ5Y6EvDyUz3/5Q8ORRgzoHpa6";
  laptop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA32N2BUp6kucXkJoKHWMMj7iRy8X3WoQJcK9/e1zma9";
  all = [
    desktop
    laptop
  ];
in
{
  "wake-desktop.age".publicKeys = all;
  # backlog's project list (pkgs/backlog/), decrypted by backlog itself, not at activation.
  "backlog-projects.age".publicKeys = all;
  # TypeSafe (Jev) API key, exported as TYPESAFE_API_KEY by modules/nixos/secrets.nix.
  "typesafe-api-key.age".publicKeys = all;
}
