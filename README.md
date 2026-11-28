<p align="center"><img src="assets/logo.svg" width="160" alt="Ancla logo"></p>

<h1 align="center">Ancla</h1>

**Pin files per project and jump to them instantly.** Harpoon-style navigation for Emacs.

*Ancla* means "anchor" in Spanish. You anchor the 3 or 4 files you're actually working on, then jump between them with a single key, without fuzzy-finding or juggling buffer lists.

![demo](demo.gif)

## Features

- **Per-project pins.** Uses the built-in `project.el`, so every project has its own list.
- **Persistent.** Pins are saved to disk and survive restarts.
- **Remembers the cursor.** You come back to where you left off in each file.
- **Editable menu.** Reorder or delete lines in a plain buffer, then press `C-c C-c` to save.
- **Zero dependencies.** Works on Emacs 28.1+, and plays well with Evil.

## Installation

### use-package + vc (Emacs 30+)

```elisp
(use-package ancla
  :vc (:url "https://github.com/tinix/ancla" :rev :newest)
  :bind-keymap ("C-c a" . ancla-command-map))
```

### straight.el

```elisp
(use-package ancla
  :straight (:host github :repo "tinix/ancla")
  :bind-keymap ("C-c a" . ancla-command-map))
```

### Manual

Clone the repo, then:

```elisp
(add-to-list 'load-path "/path/to/ancla")
(require 'ancla)
(keymap-global-set "C-c a" 'ancla-command-map)
```

## Usage

With the prefix bound to `C-c a`:

| Key           | Command        | What it does                         |
|---------------|----------------|--------------------------------------|
| `C-c a a`     | `ancla-add`    | Pin the current file                 |
| `C-c a 1`…`9` | `ancla-jump-N` | Jump to slot N                       |
| `C-c a m`     | `ancla-menu`   | Open the editable menu               |
| `C-c a n`     | `ancla-next`   | Next pin (wraps around)              |
| `C-c a p`     | `ancla-prev`   | Previous pin (wraps around)          |
| `C-c a d`     | `ancla-remove` | Unpin the current file               |
| `C-c a c`     | `ancla-clear`  | Remove all pins of the project       |

In the menu: `RET` visits the file, `C-c C-c` saves, `C-c C-k` cancels (`q` in Evil normal state).

### Evil / leader keys

```elisp
(evil-set-leader 'normal (kbd "SPC"))
(evil-define-key 'normal 'global
  (kbd "<leader>a") #'ancla-add
  (kbd "<leader>h") #'ancla-menu
  (kbd "<leader>1") #'ancla-jump-1
  (kbd "<leader>2") #'ancla-jump-2
  (kbd "<leader>3") #'ancla-jump-3
  (kbd "<leader>4") #'ancla-jump-4)
```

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
