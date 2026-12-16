;;; sito.el --- The book of munchausen, as a site  -*- lexical-binding: t; -*-

;;; Commentary:
;; The site is the book (libro/*.org), one page a chapter, written by Org's own HTML export.
;; The colours are Ocra's (ocra.css, from avit-io/ocra), and site/style.css only says where
;; things go.  The tool comes from Intonaco (github.com/avit-io/intonaco).
;;
;;   nix build .#site      (site/default.nix)
;;
;; It writes into _build/munchausen: libro/README.org is index.html.

;;; Code:

(require 'ox-html)

(defconst munchausen-sito-root
  (expand-file-name "../" (file-name-directory (or load-file-name buffer-file-name)))
  "The repository.")

(defconst munchausen-sito-dest
  (expand-file-name "_build/munchausen/" munchausen-sito-root)
  "Where the site is written.")

(defconst munchausen-sito-head
  (concat "<meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n"
          "<link rel=\"stylesheet\" href=\"ocra.css\">\n"
          "<link rel=\"stylesheet\" href=\"style.css\">")
  "What every page has in its head.")

(defconst munchausen-sito-preamble
  "<nav><a href=\"index.html\">Per i capelli</a></nav>"
  "What every page has on top: the way back to the index.")

(defun munchausen-sito--index-p (file)
  "Non-nil if FILE is the chapter that becomes the index."
  (equal (file-name-base file) "README"))

(defun munchausen-sito--page (file)
  "The name of the page of FILE, a chapter of the book."
  (concat (if (munchausen-sito--index-p file) "index" (file-name-base file)) ".html"))

(defun munchausen-sito--html (file)
  "FILE, a chapter in Org, as the text of its page."
  (with-temp-buffer
    (insert-file-contents file)
    (let ((default-directory (file-name-directory file))
          (org-export-use-babel nil)
          (org-html-htmlize-output-type nil))
      (delay-mode-hooks (org-mode))
      (org-export-as
       'html nil nil nil
       (list :language "it"
             :html-doctype "html5"
             :html-html5-fancy t
             :html-head munchausen-sito-head
             :html-head-include-default-style nil
             :html-head-include-scripts nil
             :html-preamble munchausen-sito-preamble
             :html-postamble nil
             :section-numbers nil
             :with-toc (if (munchausen-sito--index-p file) nil 2))))))

(defun munchausen-sito--linked (html)
  "HTML with the links to the README pointing to the index, which is where it is."
  (replace-regexp-in-string "href=\"README\\.html" "href=\"index.html" html t t))

(defun munchausen-sito-build ()
  "Write the site: a page for every chapter, and the style."
  (make-directory munchausen-sito-dest t)
  (dolist (file (directory-files (expand-file-name "libro" munchausen-sito-root) t "\\.org\\'"))
    (let ((page (expand-file-name (munchausen-sito--page file) munchausen-sito-dest))
          (html (munchausen-sito--linked (munchausen-sito--html file))))
      (with-temp-file page (insert html))
      (message "%s" (file-name-nondirectory page))))
  (copy-file (expand-file-name "site/style.css" munchausen-sito-root)
             (expand-file-name "style.css" munchausen-sito-dest)
             t))

(provide 'sito)

;;; sito.el ends here
