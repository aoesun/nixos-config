{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Port of the temporary password-login daemon below.
  passwordPort = 2222;
in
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
      # Keys only: port 22 is open on every network the host joins. Add client
      # keys to ~/.ssh/authorized_keys or users.users.<name>.openssh.authorizedKeys.
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
    };
  };

  # Password logins for clients that should not hold a key, on demand only:
  # `sudo systemctl start sshd-password`, then `ssh -p 2222`. It stops accepting
  # connections after four hours; open sessions survive (KillMode=process).
  systemd.services.sshd-password = {
    description = "Temporary SSH daemon with password authentication";
    after = [
      "network.target"
      "sshd-keygen.service"
    ];
    wants = [ "sshd-keygen.service" ];
    path = [ config.services.openssh.package ];
    environment.LD_LIBRARY_PATH = config.system.nssModules.path;
    serviceConfig = {
      # timeout rather than RuntimeMaxSec, which would mark the unit as failed.
      # -p replaces the ports from sshd_config, and -o overrides its settings.
      ExecStart = lib.concatStringsSep " " [
        "${pkgs.coreutils}/bin/timeout --foreground 4h"
        (lib.getExe' config.services.openssh.package "sshd")
        "-D"
        "-f /etc/ssh/sshd_config"
        "-p ${toString passwordPort}"
        "-o PasswordAuthentication=yes"
      ];
      SuccessExitStatus = 124;
      KillMode = "process";
    };
  };
  networking.firewall.allowedTCPPorts = [ passwordPort ];

  # NixOS drops password checking from sshd's PAM stack when the main daemon is
  # keys-only. Port 22 still refuses passwords through sshd_config.
  security.pam.services.sshd.unixAuth = lib.mkForce true;
}
