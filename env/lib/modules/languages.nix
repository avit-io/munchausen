{ lib, register, ... }:
{
  # The whole Racket: r5rs, r6rs, typed/racket, lazy, datalog, htdp, plai and scribble are in it.
  # `languages' adds packages of the catalog (https://pkgs.racket-lang.org), in .racket/:
  #   withRacket { languages = [ "sicp" ]; }   then, in a file: #lang sicp
  withRacket =
    {
      languages ? [ ],
    }:
    register (ctx: {
      caps.racket = true;

      shell = {
        # Not racket-minimal: there sicp compiles half of the distribution again, and sicp-pict
        # does not find the graphic libraries.
        buildInputs = [ ctx.pkgs.racket ];

        localShellHook = ''
          export PLTUSERHOME="$PWD/.racket"
          mkdir -p "$PLTUSERHOME"
          echo '*' > "$PLTUSERHOME/.gitignore"
          ${lib.optionalString (languages != [ ]) ''
            raco pkg install --auto --skip-installed --no-docs ${lib.escapeShellArgs languages}
          ''}
        '';
      };

    });

  # `elisp' is a clean Emacs with no windows, to compile and to test.  It is not called emacs:
  # in the shell of a project that stays the editor of who works there.
  #   withElisp { packages = epkgs: [ epkgs.dash ]; }
  #   elisp -l test/foo-test.el -f ert-run-tests-batch-and-exit
  withElisp =
    {
      packages ? (_: [ ]),
    }:
    register (ctx: {
      caps.elisp = true;

      aliases.elisp = "${ctx.pkgs.emacs-nox.pkgs.withPackages packages}/bin/emacs --batch -Q -L .";
    });
}
