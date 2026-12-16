# The engines, proved together: the checks of each, run with the versions that flake.nix
# gives it, and a check that the lock has one copy of each.  The locks in the repositories of
# the engines are for their own CI, and decide nothing here.
{
  inputs,
  lib,
  pkgs,
  lockFile,
}:
let
  inherit (pkgs.stdenv.hostPlatform) system;
  engines = [
    "ocra"
    "sinopia"
    "bardo"
    "concione"
    "intonaco"
    "brancaleone"
    "messo"
  ];
  nodes = lib.attrValues (lib.importJSON lockFile).nodes;
  copies =
    engine:
    lib.count (
      node: (node.locked.owner or null) == "avit-io" && (node.locked.repo or null) == engine
    ) nodes;
  twice = lib.filter (engine: copies engine != 1) engines;
in
lib.concatMapAttrs (
  engine: _:
  lib.mapAttrs' (name: lib.nameValuePair "engine-${engine}-${name}") (
    inputs.${engine}.checks.${system} or { }
  )
) (lib.genAttrs engines (_: null))
// {
  engines-once =
    assert lib.assertMsg (
      twice == [ ]
    ) "flake.lock: not one copy of ${toString twice}: an input does not follow";
    pkgs.writeText "engines-once" "";
}
