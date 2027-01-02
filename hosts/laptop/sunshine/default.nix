# Sunshine on the 1080p panel, and settings shared with virtual.nix.
{ config, pkgs, ... }:
{
  imports = [ ./virtual.nix ];

  # Stream the desktop to Moonlight on the Apple TV. Started on demand with
  # `systemctl --user start sunshine`, so nothing listens the rest of the time.
  services.sunshine = {
    enable = true;
    autoStart = false;
    openFirewall = true;
    # KMS capture reads the scanout buffer and needs CAP_SYS_ADMIN.
    capSysAdmin = true;
    # Setting anything here makes the web UI's configuration page read-only;
    # pairing still works there.
    settings = {
      capture = "kms";
      # Sunshine probes NVENC and Vulkan before VAAPI; pin the iGPU so the dGPU
      # can stay powered down. renderD numbers are not stable, so use by-path.
      encoder = "vaapi";
      adapter_name = "/dev/dri/by-path/pci-0000:00:02.0-render";
      # The default quality level (0) makes iHD fail HEVC encoding on this iGPU
      # and crashes Sunshine on connect. "balanced" (3) fails too, and "quality"
      # (1) cannot sustain 1080p60.
      vaapi_quality = "speed";
    };
  };

  # Closing the lid would suspend the laptop and drop the stream. Hold a lid
  # inhibitor for exactly as long as Sunshine runs; niri keeps rendering to the
  # panel with the lid closed because no other output is connected.
  systemd.user.services.sunshine-lid-inhibit = {
    description = "Ignore the lid switch while Sunshine is running";
    wantedBy = [ "sunshine.service" ];
    bindsTo = [ "sunshine.service" ];
    after = [ "sunshine.service" ];
    serviceConfig.ExecStart = "${config.systemd.package}/bin/systemd-inhibit --what=handle-lid-switch --mode=block --who=Sunshine --why=Streaming ${pkgs.coreutils}/bin/sleep infinity";
  };
}
