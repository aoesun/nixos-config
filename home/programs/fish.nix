{ config, ... }:
{
  imports = [ ../modules/dotfiles.nix ];

  programs = {
    fish = {
      enable = true;

      # Match fish's own `la` (long format); the eza module defaults to `eza -a`.
      shellAliases.la = "eza -la";

      interactiveShellInit = ''
        set -g fish_greeting

        # Default (emacs) keys while typing; Esc enters vi normal mode.
        set -g fish_key_bindings fish_hybrid_key_bindings

        # With a suggestion showing and the cursor at the end, accept one word
        # instead of the whole line. Bind both normal and insert mode.
        bind right _right_arrow_smart
        bind -M insert right _right_arrow_smart

        # Alt+Right accepts the whole suggestion; without one it keeps fish's
        # default (next directory, or forward one word).
        bind alt-right _alt_right_arrow_smart
        bind -M insert alt-right _alt_right_arrow_smart
      '';

      functions._right_arrow_smart = ''
        if commandline --showing-suggestion; and test (commandline -C) -ge (commandline | string collect | string length)
            commandline -f forward-word
        else
            commandline -f forward-char
        end
      '';

      functions._alt_right_arrow_smart = ''
        if commandline --showing-suggestion; and test (commandline -C) -ge (commandline | string collect | string length)
            commandline -f accept-autosuggestion
        else
            commandline -f nextd-or-forward-word
        end
      '';
    };

    starship = {
      enable = true;
      enableFishIntegration = true;
    };
  };

  # Keep the prompt config outside the Nix store. Leave programs.starship.settings
  # unset, since it would generate the same file.
  xdg.configFile."starship.toml".source = config.lib.dotfiles.link "starship/starship.toml";

  # Abbreviations change often, so keep them outside the Nix store. Link only
  # this file: fish itself may write other files into conf.d.
  xdg.configFile."fish/conf.d/abbr.fish".source = config.lib.dotfiles.link "fish/abbr.fish";
}
