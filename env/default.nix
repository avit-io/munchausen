# The environments: the library, the template, and what proves them.
{
  lib,
  inputs,
  systems,
}:
let
  library = import ./lib { inherit lib inputs systems; };
in
{
  lib = library;

  templates.default = {
    path = ./templates/default;
    description = "A project whose environment is composed with Munchausen";
  };

  checks =
    { pkgs }:
    import ./checks.nix {
      inherit lib pkgs;
      env = library;
    };
}
