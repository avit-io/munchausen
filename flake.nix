{
  description = "Munchausen: development environments that compose, and the engines of avit-io proved together";

  inputs = {
    nixpkgs.url = "tarball+https://api.flakehub.com/f/pinned/NixOS/nixpkgs/0.2611.1131269%2Brev-4d32be5ef474bfdd57d7074c70e61e1f029b62af/01a25e77-d8f8-7892-8870-e0400cf27f82/source.tar.gz";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix/0d6d739a833ba9a9c93034862e4a7b061a062a1c";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # The engines.  Each is an input once, and an engine that another one uses follows the one
    # here: engines/ proves them together, and that the lock has one copy of each.
    ocra = {
      url = "github:avit-io/ocra";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sinopia = {
      url = "github:avit-io/sinopia";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.ocra.follows = "ocra";
    };
    bardo = {
      url = "github:avit-io/bardo";
      inputs.sinopia.follows = "sinopia";
    };
    concione = {
      url = "github:avit-io/concione";
      inputs.sinopia.follows = "sinopia";
    };
    intonaco = {
      url = "github:avit-io/intonaco";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.sinopia.follows = "sinopia";
      inputs.ocra.follows = "ocra";
    };
    brancaleone = {
      url = "github:avit-io/brancaleone";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.concione.follows = "concione";
      inputs.bardo.follows = "bardo";
    };
    messo = {
      url = "github:avit-io/messo";
      inputs.sinopia.follows = "sinopia";
    };
  };

  # Wiring, and nothing else: each output is from the module that makes it.
  outputs =
    { self, nixpkgs, ... }@inputs:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      env = import ./env { inherit lib inputs systems; };
      forAll = f: lib.genAttrs systems (system: f (env.lib.mkPkgs { inherit system; }));

      # The Baron pulls himself out by his own hair: this repository is worked on in a shell
      # made by the library it offers.
      own = env.lib.mkFlake { } (
        { b, ... }:
        lib.pipe b.empty [
          (b.withNix { })
          (b.withUtils { })
        ]
      );
    in
    {
      lib.env = env.lib;

      inherit (env) templates;
      inherit (own) devShells formatter;

      # nix build .#site → the book as a site
      packages = forAll (pkgs: {
        site = import ./site {
          inherit pkgs lib;
          inherit (inputs) ocra;
          root = ./.;
        };
      });

      checks = forAll (
        pkgs:
        import ./engines {
          inherit inputs lib pkgs;
          lockFile = ./flake.lock;
        }
        // env.checks { inherit pkgs; }
        // {
          inherit (self.packages.${pkgs.stdenv.hostPlatform.system}) site;
        }
      );
    };
}
