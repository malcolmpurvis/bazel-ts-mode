;;; combobulate-starlark.el --- Combobulate support for Starlark/Bazel  -*- lexical-binding: t; -*-

;; Copyright (C) 2025 Malcolm Purvis

;; Author: Malcolm Purvis <malcolmp@canva.com>
;; Assisted-by: Claude:claude-sonnet-4-6
;; Package-Requires: ((emacs "30.1") (bazel-ts-mode "0.1.0") (combobulate "0.2"))
;; Keywords: languages
;; URL: https://github.com/malcolmp/bazel-ts-mode

;; This file is NOT part of GNU Emacs.

;; This program is free software: you can redistribute it and/or
;; modify it under the terms of the GNU General Public License as
;; published by the Free Software Foundation, either version 3 of
;; the License, or (at your option) any later version.

;;; Commentary:

;; This file is 100% AI-generated using Claude (claude-sonnet-4-6).
;;
;; Adds Combobulate structural editing and navigation support to
;; `bazel-build-ts-mode', `bazel-module-ts-mode', and
;; `bazel-starlark-ts-mode'.
;;
;; Starlark's grammar closely mirrors Python's, so this file is
;; modelled on `combobulate-python.el'.  Notable differences:
;;
;;   - No class definitions, decorators, or match/case statements.
;;   - `load' statements are represented as ordinary `call' nodes.
;;   - Top-level rule calls (e.g. `cc_binary(...)') are
;;     `expression_statement > call' nodes at module scope.

;;; Code:

(require 'combobulate-settings)
(require 'combobulate-navigation)
(require 'combobulate-interface)
(require 'combobulate-rules)
(require 'combobulate-setup)
(require 'combobulate-manipulation)
(require 'bazel-ts-mode)

(declare-function combobulate--mark-node "combobulate-manipulation")
(declare-function combobulate-indent-region "combobulate-manipulation")

;;; Customization

(defgroup combobulate-starlark nil
  "Combobulate configuration for Starlark and Bazel modes."
  :group 'combobulate
  :prefix "combobulate-starlark-")

(defcustom combobulate-starlark-smart-indent t
  "Enable smarter indentation in Starlark/Bazel buffers.
When non-nil, remaps `indent-for-tab-command' to
`combobulate-starlark-indent-for-tab-command'."
  :type 'boolean
  :group 'combobulate-starlark)

;;; Pretty-printer

(defun combobulate-starlark--get-definition (node)
  "Return name and parameter text for a function_definition NODE."
  (string-join
   (combobulate-query-node-text
    '((_) name: (_) @name parameters: (_) @args)
    node t)
   ""))

(defun combobulate-starlark-pretty-print-node-name (node default-name)
  "Return a readable label for NODE, falling back to DEFAULT-NAME."
  (combobulate-string-truncate
   (replace-regexp-in-string
    (rx (| (>= 2 " ") "\n")) ""
    (pcase (combobulate-node-type node)
      ("function_definition"
       (concat "def " (combobulate-starlark--get-definition node)))
      ("call"
       (concat (combobulate-node-text
                (combobulate-node-child-by-field node "function"))
               "(…)"))
      (_ default-name)))
   40))

;;; Indentation

(defun combobulate-starlark-calculate-indent (pos)
  "Calculate indentation depth at POS based on enclosing block nodes."
  (let ((blocks (save-excursion
                  (goto-char pos)
                  (combobulate-filter-nodes
                   (combobulate-get-parents
                    (combobulate-node-at-point))
                   :keep-types '("block")))))
    (if (null blocks)
        (current-indentation)
      (* bazel-ts-indent-offset (length blocks)))))

(defun combobulate-starlark-indent-for-tab-command (&optional arg)
  "Wrapper for `indent-for-tab-command' with Combobulate-aware indentation."
  (interactive "P")
  (with-navigation-nodes
      (:nodes (append
               (combobulate-production-rules-get "_simple_statement")
               (combobulate-production-rules-get "_compound_statement"))
              :skip-prefix (not (use-region-p))
              :skip-newline nil)
    (let ((node (combobulate--get-nearest-navigable-node)))
      (cond
       ((use-region-p)
        (when (> (point) (mark))
          (exchange-point-and-mark))
        (combobulate-proffer-indentation node)
        (setq deactivate-mark nil)
        (activate-mark))
       ((save-excursion
          (beginning-of-line)
          (looking-at-p "[[:space:]]*$"))
        (indent-for-tab-command arg))
       (t (indent-for-tab-command arg))))))

;;; Language definition

(eval-and-compile
  (defconst combobulate-starlark-definitions
    '((context-nodes '("identifier" "string_content"))

      (pretty-print-node-name-function
       #'combobulate-starlark-pretty-print-node-name)

      (indent-calculate-function
       #'combobulate-starlark-calculate-indent)

      (envelope-indent-region-function nil)

      (highlight-queries-default
       '(;; Highlight load() calls distinctively
         (((call function: (identifier) @hl.keyword
            (:match "^load$" @hl.keyword))))
         ;; Highlight rule name arguments: name = "..."
         (((keyword_argument
            name: (identifier) @hl.gold
            (:match "^name$" @hl.gold))))))

      (procedures-defun
       '((:activation-nodes
          ((:nodes ("function_definition"))))))

      (procedures-sexp
       '((:activation-nodes
          ((:nodes ("function_definition" "call" "string"
                    "list" "dictionary" "tuple"))))))
      (procedures-sibling
       '((:activation-nodes
          ((:nodes
            ("string_content" "interpolation")
            :has-parent ("string")))
          :selector (:match-children
                     (:discard-rules
                      ("string_start" "string_end")
                      :default-mark @match)))
         (:activation-nodes
          ((:nodes
            ;; pattern is a special supertype. It is not a node in the CST.
            ((rule "pattern"))
            ;; Note that we do not find all the parents of pattern
            ;; but only a couple. The main reason is that otherwise
            ;; they'd become potential next/prev siblings in a block
            ;; and that's generally not what people expect when
            ;; they're navigating siblings in a block. By limiting
            ;; ourselves to explicit tuples/lists, the user would
            ;; have to enter these nodes explicitly to navigate them.
            :has-parent ("tuple_pattern" "list_pattern"))
           (:nodes
            ((rule "import_from_statement"))
            :has-parent ("import_from_statement"))
           (:nodes
            ((rule "dictionary"))
            :has-parent ("dictionary"))
           (:nodes
            ((rule "set") (rule "tuple") (rule "list"))
            :has-parent ("set" "tuple" "list"))
           (:nodes
            ((rule "parameter")
             (rule "argument_list")
             (rule "expression")
             (rule "expression_list")
             (rule "primary_expression"))
            :has-parent ("parameters" "lambda_parameters" "argument_list" "expression_list")))
          :selector (:match-children t))
         (:activation-nodes
          ((:nodes
            ((rule "_simple_statement")
             (rule "_compound_statement")
             (rule "module")
             "module" "case_clause")
            :has-parent ("case_clause" "match_statement" "module" "block")))
          :selector (:match-children (:discard-rules ("block"))))))
      (procedures-hierarchy
       '((:activation-nodes
          ((:nodes ((rule "_compound_statement")) :position at))
          :selector (:choose node
                             :match-children (:match-rules ("block"))))
         (:activation-nodes
          ((:nodes ((all)) :has-parent ((all))))
          :selector (:choose node
                             :match-children (:discard-rules ("block"))))))

      (envelope-list
       `((:description
          "def ...():"
          :key "bd"
          :mark-node t
          :nodes ("block" "expression_statement")
          :name "nest-def"
          :template
          ("def " (p name "Name") "(" @ ")" ":" n> r>))

         (:description
          "if ...: ..."
          :key "bi"
          :mark-node t
          :nodes ("block" "expression_statement")
          :name "nest-if"
          :template
          ("if " @ ":" n> r>))

         (:description
          "for ... in ...:"
          :key "bf"
          :mark-node t
          :nodes ("block" "expression_statement")
          :name "nest-for"
          :template
          ("for " @ " in " (p iterable "Iterable") ":" n> r>))

         (:description
          "[ ... ]"
          :key "bl"
          :mark-node t
          :nodes ("string" "integer" "identifier" "call")
          :name "wrap-list"
          :template
          ("[" r> "]"))

         (:description
          "{ ... }"
          :key "bb"
          :mark-node t
          :nodes ("string" "integer" "identifier" "call")
          :name "wrap-dict"
          :template
          ("{" n> r> n> "}")))))))

(define-combobulate-language
 :name starlark
 :language starlark
 :major-modes (bazel-build-ts-mode bazel-module-ts-mode bazel-starlark-ts-mode)
 :custom combobulate-starlark-definitions
 :setup-fn combobulate-starlark-setup)

(defun combobulate-starlark-setup (_)
  "Set up Combobulate for Starlark/Bazel buffers."
  (when (combobulate-read smart-indent)
    (define-key (combobulate-read map)
                [remap indent-for-tab-command]
                #'combobulate-starlark-indent-for-tab-command)))

(provide 'combobulate-starlark)
;;; combobulate-starlark.el ends here
