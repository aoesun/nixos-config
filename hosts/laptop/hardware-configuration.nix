# PLACEHOLDER until the real file is generated on the laptop.
# scripts/install-nixos overwrites this file with the output of
# `nixos-generate-config --no-filesystems --show-hardware-config`; commit that
# version after the first boot. It only exists so the host evaluates and can be
# built ahead of time.
{ lib, ... }:

{
  boot.initrd.availableKernelModules = [ "xhci_pci" "nvme" "usb_storage" "sd_mod" ];
  boot.kernelModules = [ "kvm-intel" ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
}
