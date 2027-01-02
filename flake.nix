{
  description = "Declarative NixOS hosts and a portable Home Manager environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Follow Noctalia's cache branch so the desktop shell comes from its binary
    # cache instead of being compiled locally.
    noctalia.url = "github:noctalia-dev/noctalia/cachix";

    disko = {
      url = "github:nix-community/disko/latest";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    spicetify-nix = {
      url = "github:Gerg-L/spicetify-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    luvus = {
      url = "github:RizRiyz/luvus";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Third-party Plymouth theme for the laptop's boot splash.
    nix-packages = {
      url = "github:DanielTallon/nix-packages";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    rime-ice = {
      url = "github:iDvel/rime-ice";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      home-manager,
      ...
    }:
    let
      system = "x86_64-linux";
      username = "ryuk";

      # Shared by NixOS (and Home Manager through useGlobalPkgs) and the
      # standalone outputs, so a profile evaluates the same way everywhere.
      nixpkgsConfig.allowUnfreePredicate =
        pkg:
        builtins.elem (nixpkgs.lib.getName pkg) [
          "spotify"
          # hosts/laptop's GTX 1650: kernel module and userspace driver.
          "nvidia-kernel-modules"
          "nvidia-x11"
          "nvidia-settings"
        ];

      # Expose upstream flake packages and this repository's own packages
      # through pkgs, so NixOS, Home Manager, and the standalone outputs all
      # reference them the same way without extra specialArgs.
      overlay =
        final: prev:
        {
          # Not in ./packages: these override nixpkgs packages of the same
          # name, so they need prev and must not be re-exported from there.
          # Temporary: remove with the file once glycin#364 is fixed upstream.
          loupe = import ./packages/loupe.nix { inherit (prev) loupe jq; };
          # Temporary: remove with the file once nixpkgs builds it with Rust 1.100.
          fragments = import ./packages/fragments.nix { inherit (prev) fragments; };
          luvus = inputs.luvus.packages.${system}.default;
          plymouth-nixos-chase-glitch = inputs.nix-packages.packages.${system}.plymouth-nixos-chase-glitch;
        }
        // import ./packages {
          pkgs = final;
          inherit (inputs) spicetify-nix;
        };

      pkgs = import nixpkgs {
        inherit system;
        config = nixpkgsConfig;
        overlays = [ overlay ];
      };

      mkSystem =
        hostModule:
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            nixpkgsInput = nixpkgs;
            inherit (inputs) noctalia;
            inherit username;
            rimeIce = inputs.rime-ice;
          };
          modules = [
            {
              nixpkgs.config = nixpkgsConfig;
              nixpkgs.overlays = [ overlay ];
            }
            home-manager.nixosModules.home-manager
            inputs.disko.nixosModules.disko
            # Loading the module only declares persistence options. Nothing is
            # persisted or rolled back until a host configures those options.
            inputs.impermanence.nixosModules.impermanence
            inputs.sops-nix.nixosModules.sops
            hostModule
          ];
        };

      mkHome =
        profile:
        home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          modules = [
            ./home/users/${username}.nix
            profile
          ];
        };
    in
    {
      # Output names match the hostnames, so `--flake .` selects the local one.
      nixosConfigurations = {
        # Dell laptop, dual-booting Windows from its second NVMe.
        laptop = mkSystem ./hosts/laptop;
      };

      # This uses the same module as the NixOS integration and can be activated
      # on any x86_64 Linux distribution with Home Manager installed.
      homeConfigurations = {
        ryuk = mkHome ./home/profiles/default.nix;
        "ryuk-tools" = mkHome ./home/profiles/tools.nix;
      };

      # Reusable profiles for consumers that provide their own user identity.
      homeModules = {
        default = import ./home/profiles/default.nix;
        gui = import ./home/profiles/gui.nix;
        niri = import ./home/profiles/niri.nix;
        tools = import ./home/profiles/tools.nix;
      };

      # This repository's own packages, also reachable as pkgs.<name> through
      # the overlay above.
      packages.${system} = import ./packages {
        inherit pkgs;
        inherit (inputs) spicetify-nix;
      };

      formatter.${system} = pkgs.nixfmt-tree.override {
        settings.formatter.nixfmt.excludes = [ "hosts/*/hardware-configuration.nix" ];
      };

      # `nix flake check` builds these; `just check` only evaluates them.
      checks.${system} = {
        home-ryuk = self.homeConfigurations.ryuk.activationPackage;
        home-ryuk-tools = self.homeConfigurations."ryuk-tools".activationPackage;

        # hardware-configuration.nix is generated and kept verbatim.
        nixfmt = pkgs.runCommand "nixfmt-check" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
          find ${self} -name '*.nix' ! -name hardware-configuration.nix -print0 \
            | xargs -0 nixfmt --check
          touch $out
        '';
      };
    };
}
