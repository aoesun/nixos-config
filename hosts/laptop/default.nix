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
    ../../modules/core
    ../../modules/desktop
    ../../modules/home-manager.nix
    ../../modules/services/mihomo.nix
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

  # The GTX 1650 only renders what is launched through `nvidia-offload`, so
  # niri and the greeter stay on the iGPU and the dGPU can power down.
  # services.xserver.videoDrivers is the switch that loads the NVIDIA driver
  # under Wayland too; it does not enable an X server.
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    # The open kernel module only supports Runtime D3 on Ampere and newer, so
    # on this Turing GPU it would keep the dGPU powered on permanently.
    open = false;
    # With GSP firmware (the default on Turing) the driver still reports Runtime
    # D3 as unsupported; only the proprietary module can run without it.
    moduleParams.nvidia.NVreg_EnableGpuFirmware = 0;
    powerManagement = {
      # Runtime D3: let the dGPU power off while nothing uses it.
      finegrained = true;
      # The proprietary module has no kernel suspend notifier; save and restore
      # GPU state around system suspend through the systemd services instead.
      enable = true;
    };
    prime = {
      offload = {
        enable = true;
        enableOffloadCmd = true;
      };
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  # Prebuilt CUDA-enabled packages (e.g. rin-room's Blender with Cycles
  # CUDA/OptiX) from the NixOS CUDA team; cache.nixos.org does not build
  # unfree CUDA packages, and compiling Blender with CUDA locally takes hours.
  # Lists merge with the caches in modules/core/nix.nix.
  nix.settings = {
    extra-substituters = [ "https://cache.nixos-cuda.org" ];
    extra-trusted-public-keys = [
      "cache.nixos-cuda.org:74DUi4Ye579gUqzH4ziL9IyiJBlDpMRn9MBN8oNan9M="
    ];
  };

  hardware.bluetooth.enable = true;
  # Paired devices and their link keys.
  environment.persistence."/persist".directories = [ "/var/lib/bluetooth" ];

  # Battery state and power profiles for Noctalia's widgets.
  services.upower.enable = true;
  services.power-profiles-daemon.enable = true;

  # Never change this value during a normal system upgrade.
  system.stateVersion = "26.05";
}
