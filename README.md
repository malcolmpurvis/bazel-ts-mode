# bazel-ts-mode

Tree-sitter based major modes for Bazel files in Emacs 30.1+.

Provides `bazel-build-ts-mode` for `BUILD` and `BUILD.bazel` files,
`bazel-module-ts-mode` for `MODULE.bazel`, and `bazel-starlark-ts-mode`
for `.bzl` Starlark files.

When used alongside the [`bazel`](https://github.com/bazel-contrib/bazel.el)
package, opening a Bazel file automatically activates the appropriate ts-mode
(via `treesit-major-mode-remap-alist`), adding tree-sitter fontification and
indentation on top of `bazel`'s commands, xref, and flymake support.

## Requirements

- Emacs 30.1 or later (built with tree-sitter support)
- The [`bazel`](https://melpa.org/#/bazel) package
- The `tree-sitter-starlark` grammar (see below)

## Installation

### From MELPA

```
M-x package-install RET bazel-ts-mode
```

### Install the tree-sitter grammar

After installing the package, install the Starlark tree-sitter grammar:

```
M-x treesit-install-language-grammar RET starlark
```

This requires a C compiler (`cc`) to be available on your system. The grammar
source URL is pre-configured by this package in `treesit-language-source-alist`.

### Manual installation

Clone the repository and add it to your load path:

```elisp
(add-to-list 'load-path "/path/to/bazel-ts-mode")
(require 'bazel-ts-mode)
```

Or with `use-package` and `straight.el`:

```elisp
(use-package bazel-ts-mode
  :straight (bazel-ts-mode :type git :host github :repo "malcolmp/bazel-ts-mode")
  :config
  (treesit-install-language-grammar 'starlark))
```

## Usage

Once installed, Bazel files open automatically in the appropriate mode:

| File                   | Mode                     |
|------------------------|--------------------------|
| `BUILD`, `BUILD.bazel` | `bazel-build-ts-mode`    |
| `MODULE.bazel`         | `bazel-module-ts-mode`   |
| `*.bzl`                | `bazel-starlark-ts-mode` |

### Commands

These commands are available in all three modes and locate targets relative
to the package containing the current buffer:

| Command                       | Description                                |
|-------------------------------|--------------------------------------------|
| `bazel-ts-build-in-directory` | Build a target from the current package    |
| `bazel-ts-run-in-directory`   | Run a target from the current package      |
| `bazel-ts-test-in-directory`  | Run a test target from the current package |

When the `bazel` package is installed, its commands (`C-c C-b` for build,
`C-c C-t` for test, etc.) are also available in all ts-modes.

### Customization

`bazel-ts-indent-offset` (default: `4`) controls the indentation step size.

```elisp
(setopt bazel-ts-indent-offset 2)
```

## License

GPL-3.0-or-later. See `LICENSE`.
