{
  config,
  pkgs,
  username,
  ...
}:
{
  imports = [
    ./impermanence.nix
    ./nix.nix
    ./ssh.nix
  ];

  time.timeZone = "Asia/Tokyo";
  i18n.defaultLocale = "en_US.UTF-8";

  networking.networkmanager.enable = true;

  # Needed for a login shell: NixOS environment setup and /etc/shells.
  programs.fish.enable = true;

  # Recreate the account database declaratively on every activation. The
  # password hash is decrypted by sops-nix before users are configured.
  users.mutableUsers = false;

  users.users.${username} = {
    isNormalUser = true;
    description = "Ryuk";
    hashedPasswordFile = config.sops.secrets."users/${username}-password".path;
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    shell = pkgs.fish;
  };

  sops = {
    defaultSopsFile = ../../secrets/secrets.yaml;
    age.keyFile = "/persist/var/lib/sops-nix/key.txt";

    secrets."users/${username}-password" = {
      neededForUsers = true;
    };

    secrets."github/ssh-private-key" = {
      owner = username;
      group = "users";
      mode = "0600";
      path = "${config.users.users.${username}.home}/.ssh/id_ed25519";
    };
  };
}
