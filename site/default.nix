# The book (libro/), a page a chapter, with Org's own HTML export, in the colours of Ocra.
{
  pkgs,
  lib,
  ocra,
  root,
}:
pkgs.runCommand "munchausen-site"
  {
    nativeBuildInputs = [ pkgs.emacs-nox ];
    src = lib.fileset.toSource {
      inherit root;
      fileset = lib.fileset.unions [
        (root + "/libro")
        (root + "/site/style.css")
        (root + "/tools/sito.el")
      ];
    };
  }
  ''
    export HOME=$TMPDIR
    cp -r $src src && chmod -R u+w src && cd src
    emacs --batch -Q -l tools/sito.el -f munchausen-sito-build
    emacs --batch -Q -L ${ocra}/lisp -l ocra -f ocra-batch css > _build/munchausen/ocra.css
    # A page that another one links to is there.
    cd _build/munchausen
    for page in $(grep -ohE 'href="[^":#]+\.html' ./*.html | cut -d'"' -f2 | sort -u); do
      [ -f "$page" ] || { echo "a link to $page, which is not there" >&2; exit 1; }
    done
    cp -r . $out
  ''
