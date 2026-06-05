;;; bazel-ts-mode.el --- Tree-sitter support for Bazel  -*- lexical-binding: t; -*-

;; Copyright (C) 2025 Malcolm Purvis

;; Author: Malcolm Purvis <malcolmp@canva.com>
;; Maintainer: Malcolm Purvis <malcolmp@canva.com>
;; Assisted-by: Claude:claude-sonnet-4-6
;; Version: 0.1.0
;; Package-Requires: ((emacs "30.1") (bazel "0"))
;; Keywords: languages
;; URL: https://github.com/malcolmpurvis/bazel-ts-mode

;; This package is a tree-sitter complement to the `bazel' package
;; (bazel-contrib/bazel.el).  Install `bazel' to get Bazel commands,
;; xref integration, and flymake support alongside tree-sitter
;; fontification.

;; This file is NOT part of GNU Emacs.

;; This program is free software: you can redistribute it and/or
;; modify it under the terms of the GNU General Public License as
;; published by the Free Software Foundation, either version 3 of
;; the License, or (at your option) any later version.

;;; Commentary:
;;
;; This file is 100% AI-generated using Claude (claude-sonnet-4-6).
;;
;; This package provides tree-sitter based major modes for editing
;; Bazel files: `bazel-build-ts-mode' for BUILD and BUILD.bazel files,
;; `bazel-module-ts-mode' for MODULE.bazel, and `bazel-starlark-ts-mode'
;; for .bzl Starlark files.
;;
;; The tree-sitter grammar for Starlark must be installed.  Call
;; `treesit-install-language-grammar' with the `starlark' language to
;; install it, or set `treesit-language-source-alist' (which this
;; package extends) and call `treesit-install-language-grammar'.
;;
;; When the `bazel' package (bazel-contrib/bazel.el) is also installed,
;; opening a Bazel file will activate the appropriate ts-mode via
;; `treesit-major-mode-remap-alist', giving access to `bazel-build',
;; `bazel-test', xref, and flymake alongside tree-sitter features.

;;; Code:

(require 'treesit)
(eval-when-compile (require 'rx))

(require 'bazel)

;;; Grammar

(add-to-list
 'treesit-language-source-alist
 '(starlark "https://github.com/tree-sitter-grammars/tree-sitter-starlark"
            :commit "a453dbf3ba433db0e5ec621a38a7e59d72e4dc69")
 t)

;;; Customization

(defgroup bazel-ts nil
  "Tree-sitter based major modes for Bazel files."
  :group 'bazel
  :prefix "bazel-ts-")

(defcustom bazel-ts-indent-offset 4
  "Number of spaces for each indentation step in Bazel ts modes."
  :version "0.1"
  :type 'integer
  :safe #'integerp
  :group 'bazel-ts)

;;; Keywords

(defvar bazel-ts--keywords
  '("and" "break" "continue" "def" "elif" "else" "for" "if" "in"
    "lambda" "not" "or" "pass" "return")
  "Starlark keywords for tree-sitter font-locking.")

;;; Indent rules

(defvar bazel-ts--indent-rules
  '((starlark
     ((parent-is "module") column-0 0)
     ((node-is "}") parent-bol 0)
     ((node-is ")") parent-bol 0)
     ((node-is "]") parent-bol 0)
     ((parent-is "function_definition") parent-bol bazel-ts-indent-offset)
     ((parent-is "if_statement") parent-bol bazel-ts-indent-offset)
     ((parent-is "for_statement") parent-bol bazel-ts-indent-offset)
     ((parent-is "argument_list") parent-bol bazel-ts-indent-offset)
     ((parent-is "parameters") parent-bol bazel-ts-indent-offset)
     ((parent-is "dict") parent-bol bazel-ts-indent-offset)
     ((parent-is "list") parent-bol bazel-ts-indent-offset)
     (no-node parent-bol 0)))
  "Tree-sitter indent rules for Bazel ts modes.")

;;; Font-lock

(defun bazel-ts--font-lock-settings ()
  "Return tree-sitter font-lock settings for Bazel modes."
  (treesit-font-lock-rules
   :language 'starlark
   :feature 'comment
   '((comment) @font-lock-comment-face)

   :language 'starlark
   :feature 'string
   '((string) @font-lock-string-face)

   :language 'starlark
   :feature 'keyword
   `([(,@bazel-ts--keywords)] @font-lock-keyword-face)

   :language 'starlark
   :feature 'definition
   '((function_definition name: (identifier) @font-lock-function-name-face))

   :language 'starlark
   :feature 'builtin
   '((call function: (identifier) @font-lock-builtin-face
      (:match "^\\(?:glob\\|select\\|package\\|exports_files\\|filegroup\\|config_setting\\)$"
              @font-lock-builtin-face)))

   :language 'starlark
   :feature 'constant
   '([(true) (false) (none)] @font-lock-constant-face)

   :language 'starlark
   :feature 'number
   '([(integer) (float)] @font-lock-number-face)

   :language 'starlark
   :feature 'bracket
   '(["(" ")" "[" "]" "{" "}"] @font-lock-bracket-face)

   :language 'starlark
   :feature 'delimiter
   '(["," ":"] @font-lock-delimiter-face)

   :language 'starlark
   :feature 'operator
   '(["-" "+" "*" "/" "%" "**" "//" "==" "!=" "<" ">" "<=" ">="
      "=" "+=" "-=" "*=" "/=" "//=" "%="]
     @font-lock-operator-face)))

;;; Imenu

(defvar bazel-ts--imenu-settings
  '(("Functions" "function_definition" nil nil))
  "Imenu settings for Bazel tree-sitter modes.")

;;; Navigation

(defun bazel-ts--defun-name (node)
  "Return the name of the defun NODE, or nil if there is none."
  (pcase (treesit-node-type node)
    ("function_definition"
     (treesit-node-text
      (treesit-node-child-by-field-name node "name") t))))

;;; Base mode

(define-derived-mode bazel-ts--base-mode prog-mode "Bazel"
  "Internal base mode for Bazel tree-sitter modes.  Do not use directly."
  :group 'bazel-ts

  (when (treesit-ensure-installed 'starlark)
    (setq treesit-primary-parser (treesit-parser-create 'starlark))

    (setq-local comment-start "# ")
    (setq-local comment-end "")
    (setq-local comment-start-skip (rx "#" (* (syntax whitespace))))

    (setq-local treesit-defun-type-regexp
                (rx bos "function_definition" eos))
    (setq-local treesit-defun-name-function #'bazel-ts--defun-name)

    (setq-local treesit-thing-settings
                `((starlark
                   (sexp ,(rx bos
                              (or "call" "binary_operator" "string"
                                  "list" "dict" "identifier")
                              eos))
                   (sentence ,(rx bos
                                  (or "expression_statement"
                                      "return_statement"
                                      "function_definition"
                                      "if_statement"
                                      "for_statement")
                                  eos)))))

    (setq-local treesit-simple-indent-rules bazel-ts--indent-rules)

    (setq-local treesit-font-lock-settings (bazel-ts--font-lock-settings))
    (setq-local treesit-font-lock-feature-list
                '((comment definition)
                  (keyword string)
                  (builtin constant number)
                  (bracket delimiter operator)))

    (setq-local treesit-simple-imenu-settings bazel-ts--imenu-settings)

    (treesit-major-mode-setup)))

;;; Public modes

;;;###autoload
(define-derived-mode bazel-build-ts-mode bazel-ts--base-mode "BUILD"
  "Major mode for BUILD and BUILD.bazel files, powered by tree-sitter.

\\{bazel-build-ts-mode-map}"
  :group 'bazel-ts)

;;;###autoload
(define-derived-mode bazel-module-ts-mode bazel-ts--base-mode "MODULE.bazel"
  "Major mode for MODULE.bazel files, powered by tree-sitter.

\\{bazel-module-ts-mode-map}"
  :group 'bazel-ts)

;;;###autoload
(define-derived-mode bazel-starlark-ts-mode bazel-ts--base-mode "Starlark"
  "Major mode for Starlark .bzl files, powered by tree-sitter.

\\{bazel-starlark-ts-mode-map}"
  :group 'bazel-ts)

;;; Mode registration

;;;###autoload
(add-to-list 'auto-mode-alist '("\\.bzl\\'" . bazel-starlark-ts-mode))
;;;###autoload
(add-to-list 'auto-mode-alist '("/\\(?:BUILD\\|BUILD\\.bazel\\)\\'" . bazel-build-ts-mode))
;;;###autoload
(add-to-list 'auto-mode-alist '("/MODULE\\.bazel\\'" . bazel-module-ts-mode))

(when (boundp 'treesit-major-mode-remap-alist)
  (add-to-list 'treesit-major-mode-remap-alist
               '(bazel-build-mode . bazel-build-ts-mode))
  (add-to-list 'treesit-major-mode-remap-alist
               '(bazel-module-mode . bazel-module-ts-mode))
  (add-to-list 'treesit-major-mode-remap-alist
               '(bazel-starlark-mode . bazel-starlark-ts-mode)))


(when (fboundp 'derived-mode-add-parents)
  (derived-mode-add-parents 'bazel-build-ts-mode    '(bazel-build-mode))
  (derived-mode-add-parents 'bazel-module-ts-mode   '(bazel-module-mode))
  (derived-mode-add-parents 'bazel-starlark-ts-mode '(bazel-starlark-mode)))

(set-keymap-parent bazel-build-ts-mode-map    bazel-build-mode-map)
(set-keymap-parent bazel-module-ts-mode-map   bazel-module-mode-map)
(set-keymap-parent bazel-starlark-ts-mode-map bazel-starlark-mode-map)

;;; Commands

(declare-function bazel--repository-root "bazel")
(declare-function bazel--package-directory "bazel")
(declare-function bazel--read-target-pattern "bazel")
(declare-function bazel--compile "bazel")

(defun bazel-ts--package-directory ()
  "Return the Bazel package directory for the current buffer.
Signals `user-error' if the buffer is not inside a Bazel package."
  (let* ((file-name (or buffer-file-name default-directory
                        (user-error "Buffer doesn't visit a file or directory")))
         (root (or (bazel--repository-root file-name)
                   (user-error "File is not in a Bazel repository"))))
    (or (bazel--package-directory file-name root)
        (user-error "File is not in a Bazel package"))))

;;;###autoload
(defun bazel-ts-build-in-directory (target)
  "Build a Bazel TARGET from the package containing the current buffer.
Like `bazel-build', but defaults completion to the package of the
current buffer's directory."
  (interactive
   (let ((default-directory (bazel-ts--package-directory)))
     (list (bazel--read-target-pattern "build" nil))))
  (let ((default-directory (bazel-ts--package-directory)))
    (bazel--compile "build" "--" target)))

;;;###autoload
(defun bazel-ts-run-in-directory (target)
  "Run a Bazel TARGET from the package containing the current buffer.
Like `bazel-run', but defaults completion to the package of the
current buffer's directory."
  (interactive
   (let ((default-directory (bazel-ts--package-directory)))
     (list (bazel--read-target-pattern "run" nil))))
  (let ((default-directory (bazel-ts--package-directory)))
    (bazel--compile "run" "--" target)))

;;;###autoload
(defun bazel-ts-test-in-directory (target)
  "Run a Bazel test TARGET from the package containing the current buffer.
Like `bazel-test', but defaults completion to the package of the
current buffer's directory."
  (interactive
   (let ((default-directory (bazel-ts--package-directory)))
     (list (bazel--read-target-pattern "test" :only-tests))))
  (let ((default-directory (bazel-ts--package-directory)))
    (bazel--compile "test" "--" target)))

(provide 'bazel-ts-mode)
;;; bazel-ts-mode.el ends here
