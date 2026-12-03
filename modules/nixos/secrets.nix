# Secrets kept encrypted in secrets/ and decrypted to /run/agenix at activation.
# SECURITY.md covers adding a secret, adding a machine, and losing a key.
{
  config,
  inputs,
  pkgs,
  ...
}:
{
  imports = [ inputs.agenix.nixosModules.default ];

  # agenix defaults to the OpenSSH host keys, but neither host runs OpenSSH:
  # Tailscale SSH handles logins. So it uses the user key every machine has.
  age.identityPaths = [ "/home/john/.ssh/id_ed25519" ];

  # TypeSafe (Jev) API key, for every repo and Claude Code hook rather than a
  # .env per repo. shellInit, not interactive: scripts and hooks started from
  # fish need it too. Skipped when the file is missing, so fish still starts.
  age.secrets.typesafe-api-key = {
    file = ../../secrets/typesafe-api-key.age;
    owner = "john";
  };
  home-manager.users.john.programs.fish.shellInit = ''
    test -r ${config.age.secrets.typesafe-api-key.path}
    and set -gx TYPESAFE_API_KEY (cat ${config.age.secrets.typesafe-api-key.path})
  '';

  environment.systemPackages = [
    inputs.agenix.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
