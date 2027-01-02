# Sunshine on a virtual 1440p monitor. The panel is 1080p and niri
# cannot create virtual outputs yet (niri PR #3800), so the kernel's virtual
# display driver provides a second monitor inside the normal niri session.
# Start with `systemctl --user start sunshine-virtual`.
{
  config,
  lib,
  pkgs,
  username,
  ...
}:
let
  output = "Virtual-1";
  niri = lib.getExe config.programs.niri.package;

  settings = config.services.sunshine.settings // {
    # niri renders this output on the iGPU, where wlr-screencopy works without
    # CAP_SYS_ADMIN.
    capture = "wlr";
    output_name = output;
    # Main10 is noticeably slower than Main on this iGPU, and the desktop is
    # SDR anyway.
    hevc_mode = 2;
  };
  sunshineConf = (pkgs.formats.keyValue { }).generate "sunshine-virtual.conf" settings;

  outputOn = pkgs.writeShellScript "sunshine-virtual-output-on" ''
    ${config.systemd.package}/bin/systemctl start virtual-display.service
    for _ in $(${pkgs.coreutils}/bin/seq 50); do
      ${niri} msg -j outputs | ${lib.getExe pkgs.jq} -e 'has("${output}")' >/dev/null && break
      ${pkgs.coreutils}/bin/sleep 0.1
    done
    ${niri} msg output ${output} on
    # The iGPU sustains 60 fps here, but only about 30 at 4K. The driver has no
    # 1440p mode of its own.
    ${niri} msg output ${output} custom-mode 2560x1440@60
    ${niri} msg output ${output} scale 1.333333
  '';
in
{
  # The virtual monitor has no panel of its own; this shows it in a window.
  environment.systemPackages = [ pkgs.wl-mirror ];

  # Loaded on demand rather than at boot, so that the greeter never sees the
  # extra monitor. It stays loaded afterwards; niri just turns the output off.
  systemd.services.virtual-display = {
    description = "Kernel virtual display (vkms)";
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.kmod}/bin/modprobe vkms";
    };
  };
  security.polkit.extraConfig = ''
    polkit.addRule(function(action, subject) {
      if (action.id == "org.freedesktop.systemd1.manage-units" &&
          action.lookup("unit") == "virtual-display.service" &&
          action.lookup("verb") == "start" &&
          subject.user == "${username}") {
        return polkit.Result.YES;
      }
    });
  '';

  systemd.user.services.sunshine-virtual = {
    description = "Sunshine streaming a virtual 1440p monitor";
    # Same ports and pairing state as the 1080p service.
    conflicts = [ "sunshine.service" ];
    after = [ "sunshine.service" ];
    partOf = [ "graphical-session.target" ];
    # Inherit the user manager's PATH, as sunshine.service does.
    environment.PATH = lib.mkForce null;
    serviceConfig = {
      ExecStartPre = outputOn;
      ExecStart = "${config.systemd.package}/bin/systemd-inhibit --what=handle-lid-switch --mode=block --who=Sunshine --why=Streaming ${lib.getExe config.services.sunshine.package} ${sunshineConf}";
      ExecStopPost = "${niri} msg output ${output} off";
    };
  };
}
