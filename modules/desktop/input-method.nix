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

      settings.globalOptions.Hotkey = {
        # Always toggle; by default, repeated presses may enumerate instead.
        EnumerateWithTriggerKeys = "False";
        # Super+Space moves only between Rime and Mozc.
        EnumerateSkipFirst = "True";
        # fcitx5 takes Left Shift by default; an empty list frees it so that
        # Rime can toggle its own ASCII mode.
        AltTriggerKeys = "";
      };

      # Right Shift toggles between English and the last used input method. It
      # is not an AltTriggerKey because those do nothing in a new window that
      # is still in English.
      settings.globalOptions."Hotkey/TriggerKeys"."0" = "Shift_R";

      # From English, Super+Space returns to the last used input method. Once one
      # is active, fcitx5 skips ActivateKeys and the enumeration below applies.
      settings.globalOptions."Hotkey/ActivateKeys"."0" = "Super+space";
      settings.globalOptions."Hotkey/EnumerateForwardKeys"."0" = "Super+space";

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
