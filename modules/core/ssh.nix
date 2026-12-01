{ ... }:
{
  programs.ssh = {
    # Cache unlocked SSH keys for the duration of the desktop login session.
    startAgent = true;

    # Pin GitHub's published host key so a fresh installation never has to
    # trust whatever key the first connection presents. Source:
    # https://api.github.com/meta
    knownHosts."github.com".publicKey =
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";
  };

  services.openssh = {
    enable = true;
    settings = {
      # Use the normal wheel user for administration instead of root login.
      PermitRootLogin = "no";
      PasswordAuthentication = true;
      KbdInteractiveAuthentication = false;
    };
  };
}
