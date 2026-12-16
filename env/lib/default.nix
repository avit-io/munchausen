# The library: a shell is a list of features, and each `withX' adds one.
#
# It is an extensible set: who uses it makes it theirs without a fork.
#
#   env = munchausen.lib.env.extend (final: prev: {
#     withUtils = args: prev.withUtils ({ includeHttp = false; } // args);
#     withShop = { }: final.register (ctx: { shell.buildInputs = [ ctx.pkgs.hello ]; });
#   });
#
# `mkFlake' gives the pipeline the extended set, so b.withUtils there is already theirs.
{
  lib,
  inputs,
  systems,
}:
let
  mkPkgs =
    {
      system,
      nixpkgs ? inputs.nixpkgs,
      ...
    }:
    import nixpkgs {
      localSystem = { inherit system; };
      config.allowUnfree = true;
    };

  defaultSystems = systems;
in
lib.makeExtensible (
  final:
  lib.mergeAttrsList (
    map
      (
        file:
        import file {
          inherit lib;
          inherit (final) register;
        }
      )
      [
        ./modules/base.nix
        ./modules/languages.nix
      ]
  )
  // {
    inherit mkPkgs;

    empty = [ ];
    register = feature: features: features ++ [ feature ];
    withCustom = final.register;

    build = import ./build.nix { inherit lib inputs mkPkgs; };

    # The flake of a project in one call: devShells and formatter, for each system.
    #   mkFlake { } ({ b, pkgs, system, lib }: lib.pipe b.empty [ (b.withNix { }) … ])
    # nixpkgs and treefmt-nix are the ones here, if not said.  Any other argument reaches the
    # features, in their `ctx'.
    mkFlake =
      {
        systems ? defaultSystems,
        pkgsFor ? (system: mkPkgs (args // { inherit system; })),
        ...
      }@args:
      pipeline:
      let
        environments = lib.genAttrs systems (
          system:
          let
            pkgs = pkgsFor system;
          in
          final.build
            (
              removeAttrs args [
                "systems"
                "pkgsFor"
              ]
              // {
                inherit system pkgs;
              }
            )
            (pipeline {
              b = final;
              inherit pkgs system lib;
            })
        );
      in
      {
        devShells = lib.mapAttrs (_: environment: { default = environment.shell; }) environments;
        formatter = lib.mapAttrs (_: environment: environment.formatter) environments;
      };
  }
)
