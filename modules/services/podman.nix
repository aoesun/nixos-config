{ pkgs, ... }:
{
  virtualisation.podman = {
    enable = true;
    # Lets tools and scripts that hard-code `docker` run unchanged. Mutually
    # exclusive with virtualisation.docker, which this config does not use.
    dockerCompat = true;
    # Containers on the default network resolve each other by name, which
    # compose files rely on.
    defaultNetwork.settings.dns_enabled = true;
    # autoPrune is left off: its podman-prune.service runs as root and only
    # prunes rootful storage, never the rootless images in ~/.local/share.
  };

  # `podman compose` delegates to an external provider; without one installed
  # it fails with "looking up compose provider failed".
  environment.systemPackages = [ pkgs.podman-compose ];

  # Rootful images, containers, and volumes. Rootless storage lives under
  # ~/.local/share/containers, which persists with /home. The subuid/subgid
  # ranges rootless mode needs are allocated in /var/lib/nixos, already
  # persisted by core. This is inert on hosts that do not enable impermanence.
  environment.persistence."/persist".directories = [ "/var/lib/containers" ];
}
