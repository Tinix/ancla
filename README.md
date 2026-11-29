<p align="center"><img src="assets/logo.svg" width="160" alt="Ancla logo"></p>

<h1 align="center">Ancla</h1>

**Pin files per project and jump to them instantly.** Harpoon-style navigation for Emacs.

*Ancla* means "anchor" in Spanish. You anchor the 3 or 4 files you're actually working on, then jump between them with a single key, without fuzzy-finding or juggling buffer lists.

<p align="center"><img src="assets/menu.svg" width="760" alt="Ancla key bindings under SPC a"></p>

## Features

- **Per-project pins.** Uses the built-in `project.el`, so every project has its own list.
- **Persistent.** Pins are saved to disk and survive restarts.
- **Remembers the cursor per pin.** Each pin keeps its own position, updated whenever you jump between pins and when Emacs exits. It is similar to the built-in `save-place-mode`, but scoped to your pins and independent of it.
- **Editable menu.** Reorder or delete lines in a plain buffer, then press `C-c C-c` to save.
- **Zero dependencies.** Works on Emacs 28.1+, and plays well with Evil.

## Installation

Ancla is designed around a `SPC` leader key (Evil). Install it with your package manager of choice and bind `ancla-command-map` to `SPC a`.

### use-package + vc (Emacs 30+)

```elisp
(use-package ancla
  :vc (:url "https://github.com/tinix/ancla" :rev :newest)
  :after evil
  :demand t
  :config
  (evil-set-leader 'normal (kbd "SPC"))
  (evil-define-key 'normal 'global (kbd "<leader>a") 'ancla-command-map))
```

### straight.el

```elisp
(use-package ancla
  :straight (:host github :repo "tinix/ancla")
  :after evil
  :demand t
  :config
  (evil-set-leader 'normal (kbd "SPC"))
  (evil-define-key 'normal 'global (kbd "<leader>a") 'ancla-command-map))
```

### Manual

Clone the repo, then:

```elisp
(add-to-list 'load-path "/path/to/ancla")
(require 'ancla)
(evil-set-leader 'normal (kbd "SPC"))
(evil-define-key 'normal 'global (kbd "<leader>a") 'ancla-command-map)
```

### Without Evil

Use any prefix you like, for example:

```elisp
(keymap-global-set "C-c a" 'ancla-command-map)
```

## Usage

With the prefix bound to `SPC a`:

| Key           | Command        | What it does                         |
|---------------|----------------|--------------------------------------|
| `SPC a a`     | `ancla-add`    | Pin the current file                 |
| `SPC a 1`…`9` | `ancla-jump-N` | Jump to slot N                       |
| `SPC a m`     | `ancla-menu`   | Open the editable menu               |
| `SPC a n`     | `ancla-next`   | Next pin (wraps around)              |
| `SPC a p`     | `ancla-prev`   | Previous pin (wraps around)          |
| `SPC a d`     | `ancla-remove` | Unpin the current file               |
| `SPC a c`     | `ancla-clear`  | Remove all pins of the project       |

In the menu: `RET` visits the file, `q` cancels (Evil normal state), `C-c C-c` saves, `C-c C-k` cancels.

## Customization

| Variable            | Default                         | Description                      |
|---------------------|---------------------------------|----------------------------------|
| `ancla-data-file`   | `~/.emacs.d/ancla.eld`          | Where pins are stored            |
| `ancla-per-project` | `t`                             | `nil` uses one global list       |

## How is this different from harpoon.el?

[harpoon.el](https://github.com/otavioschwanck/harpoon.el) is the other port of Harpoon to Emacs. Ancla aims to be smaller: it has no dependencies, uses only the built-in `project.el`, remembers the cursor position for each pin, and shows paths relative to the project in its menu.

## Running the tests

```sh
emacs -Q --batch -L . -l test/ancla-test.el -f ert-run-tests-batch-and-exit
```

## License

GPL-3.0-or-later. See [LICENSE](LICENSE).
