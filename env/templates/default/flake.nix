{
  description = "A project";

  inputs.munchausen.url = "github:avit-io/munchausen";

  # Versions are those of munchausen: `nix flake update' brings them all.
  outputs =
    { munchausen, ... }:
    munchausen.lib.env.mkFlake { } (
      { b, lib, ... }:
      lib.pipe b.empty [
        (b.withNix { })
        (b.withUtils { })
      ]
    );
}
