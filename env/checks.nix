# What the library promises, by evaluation only: nothing is built but these texts.
{
  lib,
  pkgs,
  env,
}:
let
  inherit (pkgs.stdenv.hostPlatform) system;
  build = env.build { inherit system pkgs; };
  fails = value: !(builtins.tryEval value).success;
  path = drv: builtins.unsafeDiscardStringContext drv.drvPath;
  probe = ctx: { shell.env.PROBE = ctx.word or (if ctx.hasCap "node" then "yes" else "no"); };
  says = word: shell: lib.hasInfix ''PROBE="${word}"'' shell.shellHook;

  # Each withX alone, with no arguments.
  modules = lib.removeAttrs (lib.filterAttrs (name: _: lib.hasPrefix "with" name) env) [
    "withCustom"
  ];
  alone = lib.mapAttrs (_: module: build (module { } env.empty)) modules;

  # Someone makes the library theirs.
  theirs = env.extend (final: _: { withShop = { }: final.register probe; });
  flake = theirs.mkFlake { word = "told"; } ({ b, ... }: b.withShop { } b.empty);
  shop = flake.devShells.${system}.default;

  template = (import ./templates/default/flake.nix).outputs {
    munchausen.lib = { inherit env; };
  };

  promises = {
    "a feature sees what the others offer" =
      says "yes"
        (build [
          (_: { caps.node = true; })
          probe
        ]).shell
      && says "no" (build [ probe ]).shell;
    "a key that is not known is an error" =
      fails
        (build [ (_: { shell.packages = [ ]; }) ]).shell.drvPath;
    "a shell does not export the loader" =
      fails
        (build [ (_: { shell.env.LD_LIBRARY_PATH = "/lib"; }) ]).shell.drvPath;
    "mkFlake gives the extended library, and its arguments to the features" = says "told" shop;
  };
  broken = lib.attrNames (lib.filterAttrs (_: holds: !holds) promises);
in
{
  promises =
    assert lib.assertMsg (broken == [ ]) "munchausen: not true: ${lib.concatStringsSep "; " broken}";
    pkgs.writeText "promises" "";

  modules = pkgs.writeText "modules" (
    lib.concatStrings (
      lib.mapAttrsToList (name: made: "${name} ${path made.shell} ${path made.formatter}\n") alone
    )
  );

  template = pkgs.writeText "template" (path template.devShells.${system}.default);
}
