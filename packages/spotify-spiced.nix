{
  pkgs,
  spicetify-nix,
}:

let
  spicePkgs = spicetify-nix.legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
spicetify-nix.lib.mkSpicetify pkgs {
  enabledExtensions = with spicePkgs.extensions; [
    adblockify
    shuffle
    popupLyrics
  ];

  enabledCustomApps = with spicePkgs.apps; [
    marketplace
  ];
}
