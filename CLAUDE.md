# CLAUDE.md — Coding Standards for bazel-ts-mode

This file provides coding conventions and standards for AI coding assistants working on `bazel-ts-mode`, an Emacs major mode for Bazel files using tree-sitter (Emacs 30.1+).

---

## Relationship to `bazel.el`

The existing package [`bazel.el`](https://github.com/bazel-contrib/bazel.el) (MELPA name: `bazel`) provides non-tree-sitter major modes for Bazel files. `bazel-ts-mode` is the tree-sitter complement to that package.

### Modes defined by `bazel.el` — do NOT redefine these

| Symbol                 | File pattern                                       |
|------------------------|----------------------------------------------------|
| `bazel-mode`           | abstract parent (not activated directly)           |
| `bazel-build-mode`     | `BUILD`, `BUILD.bazel`                             |
| `bazel-workspace-mode` | `WORKSPACE`, `WORKSPACE.bazel`, `WORKSPACE.bzlmod` |
| `bazel-module-mode`    | `MODULE.bazel`                                     |
| `bazel-repo-mode`      | `REPO.bazel`                                       |
| `bazel-starlark-mode`  | `*.bzl`                                            |

### Modes to define in `bazel-ts-mode`

Mirror the structure of `bazel.el` with tree-sitter variants:

| Symbol                   | Inherits from                                       | File pattern           |
|--------------------------|-----------------------------------------------------|------------------------|
| `bazel-build-ts-mode`    | `bazel-build-mode` (if available) or `prog-mode`    | `BUILD`, `BUILD.bazel` |
| `bazel-module-ts-mode`   | `bazel-module-mode` (if available) or `prog-mode`   | `MODULE.bazel`         |
| `bazel-starlark-ts-mode` | `bazel-starlark-mode` (if available) or `prog-mode` | `*.bzl`                |

Inheriting from the `bazel.el` modes (when available) gives users all of `bazel.el`'s commands (`bazel-build`, `bazel-test`, xref, flymake, etc.) for free. Use `(require 'bazel nil t)` (the `t` suppresses the error when not installed) and guard the inheritance with `(if (featurep 'bazel) ... prog-mode)`.

### Symbol prefix and defgroup

`bazel.el` uses the `bazel-` prefix and `(defgroup bazel ...)`. Our package uses:
- Symbol prefix: `bazel-ts-` (not `bazel-ts-mode-`) to keep names short
- Private symbols: `bazel-ts--` (double-dash)
- Customization group: `bazel-ts`, as a child of `bazel` (or `languages` if `bazel.el` is absent)

```elisp
(defgroup bazel-ts nil
  "Tree-sitter support for Bazel files."
  :group 'bazel
  :prefix "bazel-ts-")
```

### `auto-mode-alist` and `treesit-major-mode-remap-alist`

Use `treesit-major-mode-remap-alist` (Emacs 30+) to register tree-sitter variants as replacements for the `bazel.el` modes. This lets Emacs automatically use the ts-mode when the grammar is available, falling back to the `bazel.el` mode otherwise:

```elisp
;;;###autoload
(when (boundp 'treesit-major-mode-remap-alist)
  (add-to-list 'treesit-major-mode-remap-alist
               '(bazel-build-mode . bazel-build-ts-mode))
  (add-to-list 'treesit-major-mode-remap-alist
               '(bazel-module-mode . bazel-module-ts-mode))
  (add-to-list 'treesit-major-mode-remap-alist
               '(bazel-starlark-mode . bazel-starlark-ts-mode)))
```

Only add `auto-mode-alist` entries as a fallback for users who do not have `bazel.el` installed.

---

## Build System: Eask

This project uses [Eask](https://emacs-eask.github.io/) as its build tool. The `Eask` file at the repository root is the project manifest.

### Key Eask commands

```sh
eask install-deps          # Install runtime and dev dependencies
eask compile               # Byte-compile .el files
eask lint checkdoc         # Run checkdoc linter
eask lint package          # Run package-lint
eask test ert              # Run ERT tests
eask package               # Build the .tar package artifact
```

### Eask DSL conventions

The `Eask` file uses a Lisp-like DSL:

```elisp
;; -*- mode: eask; lexical-binding: t -*-

(package "bazel-ts-mode"
         "0.1.0"
         "Tree-sitter based major mode for Bazel files")

(website-url "https://github.com/owner/bazel-ts-mode")
(keywords "bazel" "languages" "tree-sitter")

(package-file "bazel-ts-mode.el")

(source "gnu")
(source "melpa")

(depends-on "emacs" "30.1")

(development
 (depends-on "ert-runner"))
```

- `package-file` points to the main `.el` file from which package metadata is read.
- Use `(development ...)` to scope dev-only dependencies like test runners.
- Valid `source` aliases include `gnu`, `nongnu`, `melpa`, `melpa-stable`.

---

## File Header Conventions

Every `.el` file must begin with a standard header block. This is mandatory for MELPA and `checkdoc`.

```elisp
;;; bazel-ts-mode.el --- Tree-sitter support for Bazel  -*- lexical-binding: t; -*-

;; Copyright (C) 2024 Your Name

;; Author: Your Name <you@example.com>
;; Maintainer: Your Name <you@example.com>
;; Version: 0.1.0
;; Package-Requires: ((emacs "30.1"))
;; Keywords: bazel languages tree-sitter
;; URL: https://github.com/owner/bazel-ts-mode

;; This package is a tree-sitter complement to the `bazel' package
;; (bazel-contrib/bazel.el).  Install `bazel' to get Bazel commands,
;; xref integration, and flymake support alongside tree-sitter fontification.

;; This file is NOT part of GNU Emacs.

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;;; Commentary:
;;
;; This package provides `bazel-ts-mode', a major mode for editing Bazel
;; build files (BUILD, BUILD.bazel, WORKSPACE, .bzl) using Emacs 29+
;; built-in tree-sitter support.
;;
;; Usage: Files matching the auto-mode-alist patterns will open in
;; `bazel-ts-mode' automatically when tree-sitter grammar is available.

;;; Code:
```

And at the very end:

```elisp
(provide 'bazel-ts-mode)

;;; bazel-ts-mode.el ends here
```

### Header rules

- Line 1: `;;; filename.el --- one-line description  -*- lexical-binding: t; -*-`
  - The description must fit on one line; keep it under 74 characters.
- `Package-Requires` must be a list of lists on a single line (or with continuation lines for Emacs 27+).
- `Keywords` must use only values recognized by `M-x finder-by-keyword` (e.g., `languages`, `tools`, `convenience`). Run `M-x checkdoc-package-keywords` to verify.
- `Version` must be parseable by `version-to-list` (e.g., `"0.1.0"`).
- `;;; Commentary:` section is read by the Finder package — write in complete sentences.
- `;;; Code:` begins the actual code.
- `;;; filename.el ends here` is the footer. Its purpose is to detect truncated files.

---

## Emacs Lisp Coding Conventions

### Lexical binding

Every file must enable lexical binding. This goes on line 1 in the `-*-` cookie:

```elisp
;;; bazel-ts-mode.el --- ...  -*- lexical-binding: t; -*-
```

Lexical binding is required by MELPA reviewers and is now the standard for all new Emacs Lisp code.

### Naming conventions

- All public global symbols use the `bazel-ts-` prefix: `bazel-ts-indent-offset`, `bazel-ts-build-mode`.
- Use double hyphen `--` for internal/private symbols: `bazel-ts--font-lock-settings`, `bazel-ts--base-mode`.
- Predicate functions end in `-p`: `bazel-ts-node-p`.
- Hook variables end in `-hook` and use `-functions` for abnormal hooks.
- Variables storing a single function end in `-function`.
- Do NOT use `*earmuffs*` around variable names (that is a Common Lisp convention, not Emacs convention).
- `define-` prefix for definition macros, consistent with Emacs core.

### Indentation

- Use the default Emacs Lisp indentation (2 spaces for body forms).
- Do NOT put closing parentheses on their own lines.
- Do NOT use tabs for indentation in `.el` files.
- Source files must be UTF-8 encoded.

### `require` and `eval-when-compile`

```elisp
;; Runtime dependencies
(require 'treesit)

;; Compile-time only (macros used at compile time, not at runtime)
(eval-when-compile (require 'rx))

;; Declare C-level functions to suppress byte-compiler warnings
(treesit-declare-unavailable-functions)
```

- Use `(eval-when-compile (require 'rx))` when you use `rx` macros, to avoid loading `rx` at runtime in the compiled package.
- `treesit-declare-unavailable-functions` suppresses warnings for treesit C primitives that may not exist on non-tree-sitter builds.
- Use `(declare-function func "file")` for functions defined in C files or other packages where the compiler would warn about unknown functions.

### Function references

Use `#'` (sharp-quote) for function references, not plain `'`:

```elisp
;; Correct
(setq-local treesit-defun-name-function #'bazel-ts--defun-name)
(seq-filter #'stringp list)

;; Wrong — does not tell the compiler this is a function reference
(setq-local treesit-defun-name-function 'bazel-ts--defun-name)
```

### `cl-lib` not `cl`

Use `(require 'cl-lib)` and `cl-` prefixed functions. The old `cl` package is deprecated.

---

## Docstring Conventions

These rules are enforced by `M-x checkdoc`.

- Every public function, command, variable, and face must have a docstring.
- The **first line** must be a complete sentence, starting with a capital letter and ending with a period. It must stand alone — `M-x apropos` shows only the first line.
- The first line should be at most 74 characters.
- Subsequent lines should wrap at about 60–70 characters.
- Do NOT indent continuation lines to align with the first line's text — that looks wrong in `*Help*` buffers.
- Refer to argument names in UPPERCASE in docstrings: `"Return the node of type TYPE at point."`
- Quote Lisp symbols with backtick/apostrophe: `` `symbol' `` (not Unicode curly quotes). Emacs renders these as typographic quotes in help buffers.
- Do NOT start or end a docstring with whitespace.

```elisp
(defun bazel-ts--defun-name (node)
  "Return the name of the defun NODE, or nil if there is none.
NODE should be a tree-sitter node representing a function, rule,
or macro definition in a Bazel file."
  ...)

(defvar bazel-ts-indent-offset 4
  "Number of spaces for each indentation step in `bazel-ts-mode'.")
```

---

## Tree-sitter Major Mode Structure

### Grammar source registration

Register the tree-sitter grammar source at the top of `;;; Code:`, outside any function or mode definition:

```elisp
(add-to-list
 'treesit-language-source-alist
 '(starlark "https://github.com/tree-sitter-grammars/tree-sitter-starlark"
            :commit "abc123def456")
 t)
```

The `:commit` pin is important for reproducibility. Use `t` as the third argument to `add-to-list` to append rather than prepend (avoids shadowing user configuration).

### Indent rules

```elisp
(defvar bazel-ts--indent-rules
  `((starlark
     ((parent-is "module") column-0 0)
     ((node-is "}") parent-bol 0)
     ((node-is ")") parent-bol 0)
     ((node-is "]") parent-bol 0)
     ((parent-is "function_def_stmt") parent-bol bazel-ts-indent-offset)
     ((parent-is "arguments") parent-bol bazel-ts-indent-offset)
     ((parent-is "dictionary") parent-bol bazel-ts-indent-offset)
     ((parent-is "list") parent-bol bazel-ts-indent-offset)
     (no-node parent-bol 0)))
  "Tree-sitter indent rules for `bazel-ts-mode'.")
```

Key matchers from `treesit-simple-indent-presets`:
- `(parent-is TYPE)` — matches when parent node type matches regexp TYPE.
- `(node-is TYPE)` — matches when the current node type matches TYPE.
- `no-node` — matches when point is on an empty line or inside a multi-line string.
- `catch-all` — always matches; use as a fallback rule.

Key anchors:
- `parent-bol` — start of the line containing the parent node start.
- `parent` — start position of the parent node.
- `standalone-parent` — first ancestor that starts on its own line.
- `column-0` — column zero (used for top-level nodes).
- `no-indent` — returns start of current node (no change).

### Font-lock rules

Define font-lock constants first, then a function that calls `treesit-font-lock-rules`:

```elisp
(defvar bazel-ts--keywords
  '("def" "if" "else" "elif" "for" "in" "return" "load" "and" "or" "not"
    "lambda" "pass" "break" "continue" "True" "False" "None")
  "Bazel/Starlark keywords for tree-sitter font-locking.")

(defun bazel-ts--font-lock-settings ()
  "Return font-lock settings for `bazel-ts-mode'."
  (treesit-font-lock-rules
   :language 'starlark
   :feature 'comment
   '((comment) @font-lock-comment-face)

   :language 'starlark
   :feature 'keyword
   `(([(,@bazel-ts--keywords)] @font-lock-keyword-face))

   :language 'starlark
   :feature 'string
   '((string) @font-lock-string-face)

   :language 'starlark
   :feature 'definition
   '((function_def_stmt name: (identifier) @font-lock-function-name-face))

   :language 'starlark
   :feature 'builtin
   '((call_expression function: (identifier) @font-lock-builtin-face
      (:match "^\\(rule\\|attr\\|glob\\|select\\|package\\)$"
              @font-lock-builtin-face)))

   :language 'starlark
   :feature 'bracket
   '(["(" ")" "[" "]" "{" "}"] @font-lock-bracket-face)))
```

#### `treesit-font-lock-feature-list`

Organize features into decoration levels. Level 1 is minimum, level 4 is maximum (controlled by `treesit-font-lock-level`, default is 3):

```elisp
(setq-local treesit-font-lock-feature-list
            '((comment definition)          ; level 1
              (keyword string)              ; level 2
              (builtin constant)            ; level 3
              (bracket delimiter operator))) ; level 4
```

Commonly used feature names (follow these for consistency):
`comment`, `definition`, `type`, `keyword`, `string`, `builtin`, `constant`,
`operator`, `bracket`, `delimiter`, `variable`, `assignment`, `escape-sequence`,
`function`, `number`, `property`, `doc`.

### Imenu settings

```elisp
(defvar bazel-ts--simple-imenu-settings
  `(("Functions" "function_def_stmt" nil nil)
    ("Rules" "call_expression" nil nil))
  "Settings for `treesit-simple-imenu-settings' in `bazel-ts-mode'.")
```

Each element has the form `(CATEGORY NODE-TYPE PRED NAME-FUNCTION)`:
- CATEGORY: string shown as the Imenu group header.
- NODE-TYPE: regexp matching tree-sitter node types to collect.
- PRED: optional predicate function, or nil.
- NAME-FUNCTION: function to extract the display name, or nil (uses default).

### Navigation: defun and thing settings

```elisp
;; In the mode body:
(setq-local treesit-defun-type-regexp
            (regexp-opt '("function_def_stmt")))

(setq-local treesit-defun-name-function #'bazel-ts--defun-name)

(setq-local treesit-thing-settings
            `((starlark
               (sexp ,(rx bos (or "call_expression"
                                  "binary_expression"
                                  "string"
                                  "list"
                                  "dictionary")
                          eos))
               (sentence ,(rx bos (or "expression_statement"
                                      "return_statement"
                                      "function_def_stmt")
                              eos)))))
```

```elisp
(defun bazel-ts--defun-name (node)
  "Return the name of defun NODE."
  (pcase (treesit-node-type node)
    ("function_def_stmt"
     (treesit-node-text
      (treesit-node-child-by-field-name node "name") t))))
```

### The `define-derived-mode` pattern

This package defines multiple ts-modes (one per Bazel file type). Use a shared internal base mode to hold the common tree-sitter setup, then derive each public mode from it.

```elisp
;; Internal base: holds all tree-sitter setup shared by all Bazel ts-modes.
(define-derived-mode bazel-ts--base-mode prog-mode "Bazel"
  "Internal base mode for Bazel tree-sitter modes.  Do not use directly."
  :group 'bazel-ts

  (when (treesit-ensure-installed 'starlark)
    (setq treesit-primary-parser (treesit-parser-create 'starlark))

    ;; Comments
    (setq-local comment-start "#")
    (setq-local comment-end "")
    (setq-local comment-start-skip (rx "#" (* (syntax whitespace))))

    ;; Navigation
    (setq-local treesit-defun-type-regexp
                (regexp-opt '("function_def_stmt")))
    (setq-local treesit-defun-name-function #'bazel-ts--defun-name)

    (setq-local treesit-thing-settings
                `((starlark
                   (sexp ,(rx bos (or "call_expression" "string" "list") eos))
                   (sentence ,(rx bos (or "expression_statement"
                                          "function_def_stmt") eos)))))

    ;; Indentation
    (setq-local treesit-simple-indent-rules bazel-ts--indent-rules)

    ;; Font-lock
    (setq-local treesit-font-lock-settings (bazel-ts--font-lock-settings))
    (setq-local treesit-font-lock-feature-list
                '((comment definition)
                  (keyword string)
                  (builtin constant)
                  (bracket delimiter operator)))

    ;; Imenu
    (setq-local treesit-simple-imenu-settings bazel-ts--simple-imenu-settings)

    (treesit-major-mode-setup)))

;; Public modes — each inherits from the corresponding bazel.el mode when
;; available, so users get bazel.el commands (build, test, xref) for free.
;;;###autoload
(define-derived-mode bazel-build-ts-mode bazel-ts--base-mode "BUILD.bazel"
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
```

Key rules for the mode body:
- Always wrap treesit setup in `(when (treesit-ensure-installed 'LANGUAGE) ...)`.
- Set `treesit-primary-parser` with `treesit-parser-create`.
- All treesit variables are set with `setq-local` (not `make-local-variable`).
- Call `treesit-major-mode-setup` as the final call inside the `when` block.
- The `\\{MODE-MAP}` placeholder in the docstring inserts current keymap bindings in help output.
- `:group 'bazel-ts` links the mode to the customization group.
- The internal base mode name uses `--` (double-dash) to signal it is private.

### `treesit-ensure-installed` vs `treesit-ready-p`

- `treesit-ensure-installed` (Emacs 30+): also offers to install the grammar automatically based on `treesit-language-source-alist`. Prefer this in new code.
- `treesit-ready-p` (Emacs 29): only checks; does not install. Use with `(treesit-ready-p 'starlark)` for Emacs 29 compatibility.

For Emacs 29 compatibility:
```elisp
(when (treesit-ready-p 'starlark)
  ...)
```

### `auto-mode-alist` registration

Prefer `treesit-major-mode-remap-alist` (documented in the "Relationship to `bazel.el`" section above) over `auto-mode-alist` entries. Only add `auto-mode-alist` entries as a fallback for users without `bazel.el`:

```elisp
;;;###autoload
(unless (boundp 'bazel-build-mode)
  ;; Fallback: bazel.el is not installed; register patterns directly.
  (add-to-list 'auto-mode-alist
               '("\\.bzl\\'" . bazel-starlark-ts-mode))
  (add-to-list 'auto-mode-alist
               '("/\\(?:BUILD\\|BUILD\\.bazel\\)\\'" . bazel-build-ts-mode))
  (add-to-list 'auto-mode-alist
               '("/MODULE\\.bazel\\'" . bazel-module-ts-mode)))
```

### `derived-mode-add-parents`

Declare that the ts-modes are tree-sitter variants of the corresponding `bazel.el` modes so that `bazel-mode-hook` fires when users enter a ts-mode:

```elisp
(when (fboundp 'derived-mode-add-parents)
  (derived-mode-add-parents 'bazel-build-ts-mode    '(bazel-build-mode))
  (derived-mode-add-parents 'bazel-module-ts-mode   '(bazel-module-mode))
  (derived-mode-add-parents 'bazel-starlark-ts-mode '(bazel-starlark-mode)))

---

---

## Testing

### ERT basics

Use ERT (Emacs Lisp Regression Testing), which is built into Emacs. Test files go in `test/` or a `tests/` subdirectory.

```elisp
;;; bazel-ts-mode-tests.el --- Tests for bazel-ts-mode  -*- lexical-binding: t; -*-

;;; Code:

(require 'ert)
(require 'ert-x)
(require 'treesit)
(require 'bazel-ts-mode)

(ert-deftest bazel-ts-mode-test-indentation ()
  "Test indentation rules."
  (skip-unless (treesit-ready-p 'starlark))
  (ert-test-erts-file (ert-resource-file "indent.erts")))

(ert-deftest bazel-ts-mode-test-font-lock ()
  "Test font-lock rules."
  (skip-unless (treesit-ready-p 'starlark))
  (let ((treesit-font-lock-level 4))
    (ert-font-lock-test-file (ert-resource-file "font-lock.bzl")
                             'bazel-ts-mode)))

(provide 'bazel-ts-mode-tests)
;;; bazel-ts-mode-tests.el ends here
```

Always add `(skip-unless (treesit-ready-p 'LANGUAGE))` to tree-sitter tests so they skip gracefully when the grammar is not installed (e.g., in CI without grammars compiled).

### Indentation tests with `.erts` files

Create `test/resources/indent.erts`. The `=-=` line separates before from after. If there is no `=-=` separator, before and after are the same (confirming the indentation is already correct):

```
;; Test: basic function indentation
Name: function-call-args

=-=-=
rule(
    name = "my_rule",
    srcs = ["foo.bzl"],
)
=-=-=
```

The test function:
```elisp
(ert-test-erts-file "test/resources/indent.erts"
                    (lambda ()
                      (bazel-ts-mode)
                      (indent-region (point-min) (point-max))))
```

### Font-lock tests with annotated source files

Create `test/resources/font-lock.bzl` with inline assertions using comment annotations:

```python
def my_function(arg):
#   ^ font-lock-function-name-face
#<- font-lock-keyword-face
    pass
#   ^ font-lock-keyword-face
```

- `^ face-name` checks the face at the column above the caret.
- `<- face-name` checks the face at the first non-whitespace column of the assertion line.
- Prefix with `!` to assert a face is NOT applied: `^ !font-lock-comment-face`.

### Running tests with Eask

```sh
eask install-deps --dev
eask test ert
```

For batch-mode ERT without Eask:
```sh
emacs -Q --batch \
  -L . \
  -l test/bazel-ts-mode-tests.el \
  -f ert-run-tests-batch-and-exit
```

---

## Byte-Compilation Requirements

All code must byte-compile without errors or warnings. Key rules:

1. Declare all functions from C files with `declare-function`:
   ```elisp
   (declare-function treesit-parser-create "treesit.c")
   (declare-function treesit-node-type "treesit.c")
   ```
   Or use the convenience macro `(treesit-declare-unavailable-functions)`.

2. Use `(eval-when-compile (require 'PACKAGE))` for packages only needed at compile time (e.g., for macros).

3. Avoid referencing undefined variables. Declare them with `defvar` or use `(defvar VAR)` declarations.

4. Use `#'` for function references (helps the compiler).

5. Run byte-compilation regularly:
   ```sh
   eask compile
   ```

### `checkdoc` compliance

Run before every commit:
```sh
eask lint checkdoc
```

Or interactively: `M-x checkdoc` in the buffer, or `M-x checkdoc-current-buffer`.

`checkdoc` enforces:
- First sentence ends with a period.
- Argument names in UPPERCASE.
- Correct symbol quoting with backtick/apostrophe.
- No missing docstrings on public symbols.

---

## MELPA Distribution Conventions

### Recipe file format

MELPA uses a recipe file in the `melpa/melpa` repository under `recipes/bazel-ts-mode`:

```elisp
(bazel-ts-mode :fetcher github
               :repo "owner/bazel-ts-mode")
```

For multi-file packages specifying which files to include:
```elisp
(bazel-ts-mode :fetcher github
               :repo "owner/bazel-ts-mode"
               :files ("*.el" (:exclude "*-tests.el")))
```

### Package-Requires

The `Package-Requires` header in the `.el` file must list all runtime dependencies with minimum versions:

```elisp
;; Package-Requires: ((emacs "30.1"))
```

For multiple dependencies:
```elisp
;; Package-Requires: ((emacs "30.1")
;;                    (compat "30.1"))
```

`emacs` is a virtual package representing the running Emacs version. This package requires Emacs `"30.1"` for `treesit-ensure-installed`.

### MELPA quality checklist

Before submitting to MELPA, verify:

- [ ] `lexical-binding: t` on line 1 of every `.el` file.
- [ ] All public symbols have docstrings passing `checkdoc`.
- [ ] `Package-Requires` lists all runtime dependencies.
- [ ] `Version` header is present and parseable by `version-to-list`.
- [ ] `Keywords` uses only recognized Finder keywords.
- [ ] Package byte-compiles without warnings.
- [ ] `package-lint` passes (install via MELPA: `M-x package-install RET package-lint`).
- [ ] Face definitions only use `:inherit` without overriding inherited attributes.
- [ ] Function references use `#'` not `'`.
- [ ] No `eval-after-load` or `with-eval-after-load` in library code.
- [ ] No advice on functions from other packages.
- [ ] GPL-compatible license boilerplate present.
- [ ] Repository has a `LICENSE` or `COPYING` file.
- [ ] AI-assisted code attributed with `Assisted-by:` line per MELPA guidelines:
  ```elisp
  ;; Author: Your Name <you@example.com>
  ;; Assisted-by: Claude:claude-sonnet-4-6
  ```

---

## Customization Groups

Define a `bazel-ts` group as a child of `bazel` (from `bazel.el`) when available:

```elisp
(defgroup bazel-ts nil
  "Tree-sitter support for Bazel files."
  :group (if (featurep 'bazel) 'bazel 'languages)
  :prefix "bazel-ts-")
```

All `defcustom` variables should include `:group 'bazel-ts` and a `:version` tag:

```elisp
(defcustom bazel-ts-indent-offset 4
  "Number of spaces for each indentation step in `bazel-ts-mode'."
  :version "0.1"
  :type 'integer
  :safe 'integerp
  :group 'bazel-ts)
```

Use `:safe 'integerp` for integer customization variables so they are safe as dir-locals.

---

## Section Structure Summary

A complete `bazel-ts-mode.el` should follow this section order:

1. **File header** (`lexical-binding`, copyright, metadata headers, Commentary, Code marker)
2. **`require` statements** (`treesit`; `(require 'bazel nil t)` for optional `bazel.el`)
3. **`treesit-language-source-alist` registration** (`starlark` grammar URL)
4. **`defgroup bazel-ts`**
5. **`defcustom`** variables (public, `bazel-ts-` prefix)
6. **`defvar` for keyword/operator/builtin lists** (private)
8. **`defvar` for indent rules** (private, keyed on `starlark`)
9. **`defun` for font-lock settings** (private, `:language 'starlark`)
10. **`defvar` for imenu settings** (private)
11. **`defun` helper functions** (`bazel-ts--defun-name`, etc.)
12. **`define-derived-mode bazel-ts--base-mode`** (internal, `--` prefix)
13. **`define-derived-mode bazel-build-ts-mode`** (public, `;;;###autoload`)
14. **`define-derived-mode bazel-module-ts-mode`** (public, `;;;###autoload`)
15. **`define-derived-mode bazel-starlark-ts-mode`** (public, `;;;###autoload`)
16. **`treesit-major-mode-remap-alist` registration** (inside `;;;###autoload`)
17. **`auto-mode-alist` fallback** (only when `bazel.el` is absent)
18. **`derived-mode-add-parents`** calls
19. **`provide`**
20. **Footer comment** `;;; bazel-ts-mode.el ends here`
