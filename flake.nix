{
  inputs = {
    # Track channels with commits tested and built by hydra
    nixpkgs.url = "https://channels.nixos.org/nixos-26.05/nixexprs.tar.zst";
    nixpkgs-small.url = "github:nixos/nixpkgs/nixos-26.05-small";

    unstable.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";

    fork.url = "github:teutat3s/nixpkgs/init-matrix-authentication-service-module-0.13.0";
    codeberg-pages.url = "github:nixos/nixpkgs/refs/pull/395725/head";
    mastodon-pr-5-0-1.url = "github:nixos/nixpkgs/refs/pull/601702/head";

    home-manager.url = "github:nix-community/home-manager/release-26.05";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    flake-parts.url = "github:hercules-ci/flake-parts";

    deploy-rs.url = "github:serokell/deploy-rs";
    deploy-rs.inputs.nixpkgs.follows = "nixpkgs";

    disko.url = "github:nix-community/disko";
    disko.inputs.nixpkgs.follows = "nixpkgs";

    agenix.url = "github:ryantm/agenix";
    agenix.inputs.nixpkgs.follows = "nixpkgs";

    keycloak-theme-pub-solar.url = "git+https://git.pub.solar/pub-solar/keycloak-theme?ref=main";
    keycloak-theme-pub-solar.inputs.nixpkgs.follows = "nixpkgs";

    keycloak-event-listener.url = "git+https://git.pub.solar/pub-solar/keycloak-event-listener?ref=main";
    keycloak-event-listener.inputs.nixpkgs.follows = "unstable";
    keycloak-event-listener.inputs.flake-parts.follows = "flake-parts";

    element-themes.url = "github:aaronraimist/element-themes/master";
    element-themes.flake = false;

    maunium-stickerpicker.url = "github:maunium/stickerpicker?ref=master";
    maunium-stickerpicker.flake = false;

    element-stickers.url = "git+https://git.pub.solar/pub-solar/maunium-stickerpicker-nix?ref=main";
    element-stickers.inputs.maunium-stickerpicker.follows = "maunium-stickerpicker";
    element-stickers.inputs.nixpkgs.follows = "nixpkgs";

    simple-nixos-mailserver.url = "gitlab:simple-nixos-mailserver/nixos-mailserver/nixos-26.05";
    simple-nixos-mailserver.inputs.nixpkgs.follows = "nixpkgs";

    # NOTE: The ref needs to be compatible with mastodon version we have.
    tangerine-ui.url = "github:mattbirchler/Tangerine-Neue-for-Mastodon?ref=3.0.1";
    tangerine-ui.flake = false;
  };

  outputs =
    inputs@{ self, ... }:
    inputs.flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      imports = [
        ./logins
        ./lib
        ./overlays
        ./hosts
      ];

      perSystem =
        args@{
          system,
          pkgs,
          config,
          lib,
          ...
        }:
        {
          _module.args = {
            inherit inputs;
            pkgs = import inputs.nixpkgs {
              inherit system;
              overlays = [ inputs.agenix.overlays.default ];
            };
            unstable = import inputs.unstable { inherit system; };
          };

          checks =
            let
              machinesPerSystem = {
                x86_64-linux = [
                  "blue-shell"
                  "delite"
                  "limes"
                  "nachtigall"
                  "tankstelle"
                  "trinkgenossin"
                  "underground"
                ];
              };
              nixosMachines = inputs.nixpkgs.lib.mapAttrs' (n: inputs.nixpkgs.lib.nameValuePair "nixos-${n}") (
                inputs.nixpkgs.lib.genAttrs (machinesPerSystem.${system} or [ ]) (
                  name: self.nixosConfigurations.${name}.config.system.build.toplevel
                )
              );
            in
            import ./tests {
              inherit
                config
                inputs
                lib
                pkgs
                self
                system
                ;
            }
            // nixosMachines;

          packages.nginx-dhparam-ffdhe2048 = pkgs.callPackage ./overlays/pkgs/nginx-dhparam-ffdhe2048 { };

          devShells.default = pkgs.mkShell {
            buildInputs = with pkgs; [
              deploy-rs
              inputs.unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.lixPackageSets.latest.nix-fast-build
              agenix
              age-plugin-yubikey
              cachix
              editorconfig-checker
              nix-diff
              # Commented out until https://tracker.nixos.c3d2.de/?pr=540892 reaches nixos-26.05
              # prettier
              nvfetcher
              shellcheck
              shfmt
              treefmt
              nixos-generators
              opentofu
              terraform-backend-git
              terraform-ls
              jq

              # For the tests puppeteer-socket pkg
              nodejs
              typescript
              typescript-language-server
            ];
          };

          devShells.ci = pkgs.mkShell { buildInputs = with pkgs; [ nodejs ]; };

          formatter = pkgs.nixfmt-rfc-style;
        };

      flake = {
        nixosModules = builtins.listToAttrs (
          map (x: {
            name = x;
            value = import (./modules + "/${x}");
          }) (builtins.attrNames (builtins.readDir ./modules))
        );

        checks = builtins.mapAttrs (
          system: deployLib: deployLib.deployChecks self.deploy
        ) inputs.deploy-rs.lib;

        deploy.nodes = self.lib.deploy.mkDeployNodes self.nixosConfigurations {
          nachtigall = {
            hostname = "nachtigall.wg.pub.solar";
          };
          metronom = {
            hostname = "metronom.wg.pub.solar";
          };
          tankstelle = {
            hostname = "tankstelle.wg.pub.solar";
          };
          underground = {
            hostname = "80.244.242.3";
          };
          trinkgenossin = {
            hostname = "trinkgenossin.wg.pub.solar";
          };
          delite = {
            hostname = "delite.wg.pub.solar";
          };
          blue-shell = {
            hostname = "blue-shell.wg.pub.solar";
          };
          limes = {
            hostname = "limes.wg.pub.solar";
          };
        };
      };
    };
}
