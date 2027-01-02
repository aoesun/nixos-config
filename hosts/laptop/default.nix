{
  config,
  pkgs,
  username,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    ./disko-config.nix
    ./nvidia.nix
    ./sunshine
    ../../modules/core
    ../../modules/desktop
    ../../modules/home-manager.nix
    ../../modules/services/samba.nix
    ../../modules/services/podman.nix
  ];

  boot.loader = {
    systemd-boot = {
      enable = true;
      # Limit boot entries while keeping enough rollback points.
      configurationLimit = 5;
    };
    # This firmware rewrites the partition GUID in boot entries created by the
    # OS, leaving dead items in the F12 menu, and bootctl would add them back on
    # update. Boot through the entry the firmware generates for EFI/BOOT instead,
    # whose loader bootctl still keeps up to date.
    efi.canTouchEfiVariables = false;
  };

  # Boot splash. Without LUKS it only shows between the initrd and greetd, so
  # it is brief; the quiet settings keep kernel and systemd text off it.
  boot.plymouth = {
    enable = true;
    # The glitch variant adds the red/cyan tear bursts; the plain one only chases.
    theme = "nixos-chase-glitch";
    themePackages = [ pkgs.plymouth-nixos-chase-glitch ];
  };
  # Plymouth ignores simpledrm, so without early KMS it waits for i915 to load
  # from the root filesystem and is visible for under a second.
  boot.initrd.kernelModules = [ "i915" ];
  # The plymouth module adds "splash" itself.
  boot.consoleLogLevel = 0;
  boot.kernelParams = [ "quiet" ];

  # Windows lives on the other NVMe with its own ESP, which systemd-boot does
  # not scan; reach it through the firmware boot menu (F12) instead.

  networking.hostName = "laptop";

  # Let `nh os` commands find this host's Flake without an explicit path.
  programs.nh.flake = "${config.users.users.${username}.home}/nixos-config";

  # This host was installed with the Disko layout, whose root-blank snapshot
  # lets modules/core/impermanence.nix reset / on every boot.
  environment.persistence."/persist".enable = true;

  services.fstrim.enable = true;

  # Prefer compressed RAM for routine memory pressure, then fall back to the
  # disk-backed swap file.
  zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50;
    priority = 100;
  };

  # Wi-Fi, Bluetooth, and GPU firmware plus Intel microcode (the generated
  # hardware configuration keys microcode updates off this option).
  hardware.enableRedistributableFirmware = true;

  # Hardware video decoding on the UHD 630 iGPU, which drives the display.
  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];

  hardware.bluetooth.enable = true;
  # Paired devices and their link keys.
  environment.persistence."/persist".directories = [ "/var/lib/bluetooth" ];

  # Battery state and power profiles for Noctalia's widgets.
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  # Never change this value during a normal system upgrade.
  system.stateVersion = "26.05";
}
