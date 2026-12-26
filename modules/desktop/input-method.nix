{
  pkgs,
  rimeIce,
  ...
}:
let
  rimeData = pkgs.runCommand "rime-data" { } ''
    mkdir -p $out/share/rime-data
    cp -r ${rimeIce}/. $out/share/rime-data/
  '';
in
{
  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        fcitx5-gtk
        (fcitx5-rime.override {
          rimeDataPkgs = [ rimeData ];
        })
        fcitx5-mozc
      ];

      settings.globalOptions.Behavior.showInputMethodInformationWhenFocusIn = "True";

      # Super+Space instead of the default Ctrl+Space, which fish and other
      # terminal programs use themselves.
      settings.globalOptions."Hotkey/TriggerKeys"."0" = "Super+space";

      # Right Shift temporarily switches to the English keyboard. fcitx5 takes
      # Left Shift by default; freeing it lets Rime toggle its own ASCII mode.
      settings.globalOptions."Hotkey/AltTriggerKeys"."0" = "Shift_R";

      settings.inputMethod = {
        "Groups/0" = {
          Name = "Default";
          "Default Layout" = "us";
          DefaultIM = "rime";
        };
        "Groups/0/Items/0".Name = "keyboard-us";
        "Groups/0/Items/1".Name = "rime";
        "Groups/0/Items/2".Name = "mozc";
        GroupOrder."0" = "Default";
      };
    };
  };
}
