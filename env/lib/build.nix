# From a list of features to a shell and a formatter.
#
# A feature is a function of `ctx' that gives a set with these keys, and no other:
#   caps       what it offers, by name: { go = true; }; others ask it with ctx.hasCap "go"
#   aliases    name = command: they become commands, so they work with direnv too
#   formatter  the programs of treefmt
#   packages   packages the environment offers
#   shell      buildInputs, nativeBuildInputs, inputsFrom, hardeningDisable, env, venv,
#              localShellHook
{
  lib,
  inputs,
  mkPkgs,
}:
{
  system,
  nixpkgs ? inputs.nixpkgs,
  treefmt-nix ? inputs.treefmt-nix,
  pkgs ? mkPkgs { inherit system nixpkgs; },
  ...
}@args:
features:
let
  # First round: only the capabilities.  Nix is lazy, so the rest of a feature is not looked
  # at, and one that asks hasCap to say its own capabilities would not end: here it fails.
  caps = lib.mergeAttrsList (
    map (
      feature:
      (feature (
        args
        // {
          inherit
            system
            pkgs
            nixpkgs
            treefmt-nix
            ;
          hasCap = _: throw "munchausen: the caps of a feature cannot depend on hasCap";
        }
      )).caps or { }
    ) features
  );

  ctx = args // {
    inherit
      system
      pkgs
      nixpkgs
      treefmt-nix
      ;
    hasCap = cap: caps.${cap} or false;
  };
  evaluated = map (feature: feature ctx) features;

  # A key that is not known is an error: a slip, as shell.packages, would do nothing, silently.
  keys = [
    "caps"
    "aliases"
    "formatter"
    "packages"
    "shell"
  ];
  shellLists = [
    "buildInputs"
    "nativeBuildInputs"
    "inputsFrom"
    "hardeningDisable"
  ];
  shellKeys = shellLists ++ [
    "env"
    "localShellHook"
    "venv"
  ];
  unknown = lib.unique (
    lib.concatMap (
      feature:
      lib.subtractLists keys (lib.attrNames feature)
      ++ map (key: "shell.${key}") (lib.subtractLists shellKeys (lib.attrNames (feature.shell or { })))
    ) evaluated
  );
  checked = lib.throwIf (unknown != [ ]) ''
    munchausen: a feature has keys that are not known: ${toString unknown}.
    Known: ${toString keys}; in shell: ${toString shellKeys}.'';

  merged = key: lib.mergeAttrsList (map (feature: feature.${key} or { }) evaluated);
  shells = map (feature: feature.shell or { }) evaluated;
  list = key: lib.concatMap (shell: shell.${key} or [ ]) shells;

  # A shell does not change the loader or the libraries of every process in it: those of the
  # system are of another nixpkgs, and break.  A tool that needs it carries it by itself.
  env = lib.mergeAttrsList (map (shell: shell.env or { }) shells);
  leaks = lib.intersectLists (lib.attrNames env) [
    "LD_LIBRARY_PATH"
    "LD_PRELOAD"
    "NIX_LD"
    "NIX_LD_LIBRARY_PATH"
  ];
  closed = lib.throwIf (
    leaks != [ ]
  ) "munchausen: the shell would export ${toString leaks}: wrap the one program that needs it.";

  venv = lib.mergeAttrsList (map (shell: shell.venv or { }) shells);

  commands = lib.mapAttrsToList (
    name: command: pkgs.writeShellScriptBin name ''exec ${command} "$@"''
  ) (merged "aliases");
in
checked (closed {
  shell = pkgs.mkShell (
    lib.genAttrs shellLists list
    // {
      nativeBuildInputs = list "nativeBuildInputs" ++ commands;

      shellHook = ''
        ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: value: ''export ${name}="${value}"'') env)}

        # Which authorities to trust is of the host: behind a proxy that opens TLS the bundle of
        # nixpkgs has not its CA.
        if [ -r /etc/ssl/certs/ca-bundle.crt ]; then
          export NIX_SSL_CERT_FILE=/etc/ssl/certs/ca-bundle.crt SSL_CERT_FILE=/etc/ssl/certs/ca-bundle.crt
        fi

        ${lib.optionalString (venv != { }) ''
          if [ -d "${venv.dir}" ]; then
            . "${venv.dir}/bin/activate"
          else
            ${lib.getExe venv.python} -m venv "${venv.dir}"
            . "${venv.dir}/bin/activate"
            ${venv.postCreationScript or ""}
          fi
        ''}

        ${lib.concatMapStringsSep "\n" (shell: shell.localShellHook or "") shells}
      '';
    }
  );

  formatter = treefmt-nix.lib.mkWrapper pkgs {
    projectRootFile = "flake.nix";
    programs = lib.foldl' lib.recursiveUpdate { } (map (feature: feature.formatter or { }) evaluated);
  };

  packages = merged "packages";
})
