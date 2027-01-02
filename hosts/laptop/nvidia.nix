# GTX 1650 as a PRIME offload GPU that powers down when idle.
{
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
}
