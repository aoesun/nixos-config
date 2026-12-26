{ pkgs, ... }:
{
  imports = [
    ../programs/fish.nix
    ../programs/navi.nix
    ../programs/neovim.nix
    ../programs/ssh.nix
    ../programs/yazi.nix
  ];

  home.packages = with pkgs; [
    gh
    jq
    just
    luvus
    wget
    yq-go
    systemctl-tui
  ];

  programs = {
    direnv = {
      enable = true;
      # Already the HM default; set explicitly so the dependency is visible
      nix-direnv.enable = true;
    };
    # Also provides the ls, ll, la, lla and lt aliases; lt replaces `tree`.
    eza = {
      enable = true;
      enableFishIntegration = true;
      icons = "auto";
    };
    fastfetch.enable = true;
    fzf = {
      enable = true;
      enableFishIntegration = true;
    };
    git = {
      enable = true;
      # Registers LFS filters in the global gitconfig, replacing `git lfs install`
      lfs.enable = true;
      settings.user = {
        name = "aoesun";
        email = "37470931+aoesun@users.noreply.github.com";
      };
    };
    lazygit = {
      enable = true;
      settings.notARepository = "skip";
    };
  };
}
