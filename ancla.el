;;; ancla.el --- Pin files per project and jump to them instantly  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Daniel Tinivella

;; Author: Daniel Tinivella
;; Maintainer: Daniel Tinivella
;; URL: https://github.com/tinix/ancla
;; Version: 0.1.0
;; Package-Requires: ((emacs "28.1"))
;; Keywords: convenience, files

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Ancla ("anchor" in Spanish) lets you pin a handful of files per
;; project and jump to each one with a single key, in the spirit of
;; Harpoon for Neovim.
;;
;; - Pins are kept per project (using the built-in `project.el') and
;;   persisted to disk, so they survive restarts.
;; - Each pin remembers the cursor position.
;; - `ancla-menu' opens an editable buffer: reorder or delete lines and
;;   press C-c C-c to save.
;; - No external dependencies.
;;
;; Quick start (Evil, SPC as leader):
;;
;;   (evil-set-leader 'normal (kbd "SPC"))
;;   (evil-define-key 'normal 'global (kbd "<leader>a") 'ancla-command-map)
;;
;; Then: SPC a a pins the current file, SPC a 1..9 jumps to a slot,
;; SPC a m opens the menu, SPC a n / SPC a p cycle through pins.
;;
;; Without Evil, bind the map to any prefix, for example:
;;
;;   (keymap-global-set "C-c a" 'ancla-command-map)

;;; Code:

(require 'cl-lib)
(require 'project)
(require 'subr-x)

(defgroup ancla nil
  "Pin files per project and jump between them."
  :group 'convenience
  :prefix "ancla-")

(defcustom ancla-data-file (locate-user-emacs-file "ancla.eld")
  "File where Ancla stores its pins."
  :type 'file)

(defcustom ancla-per-project t
  "When non-nil, keep a separate list of pins for each project.
When nil, a single global list is used everywhere."
  :type 'boolean)

(defvar ancla--db nil
  "Alist of (KEY . PINS).
KEY is a project root or \"global\".  PINS is a list of (FILE . POINT).")

(defvar ancla--loaded nil
  "Non-nil once `ancla-data-file' has been read.")

;;;; Storage

(defun ancla--ensure-loaded ()
  "Read pins from `ancla-data-file' the first time they are needed."
  (unless ancla--loaded
    (setq ancla--db
          (when (file-exists-p ancla-data-file)
            (with-temp-buffer
              (insert-file-contents ancla-data-file)
              (ignore-errors (read (current-buffer))))))
    (add-hook 'kill-buffer-hook #'ancla--remember-point)
    (add-hook 'kill-emacs-hook #'ancla--remember-all-points)
    (setq ancla--loaded t)))

(defun ancla--save ()
  "Write all pins to `ancla-data-file'."
  (let ((print-length nil)
        (print-level nil))
    (with-temp-file ancla-data-file
      (insert ";; -*- mode: lisp-data -*-\n")
      (prin1 ancla--db (current-buffer)))))

(defun ancla--key ()
  "Return the key of the current pin list."
  (or (and ancla-per-project
           (when-let* ((pr (project-current)))
             (expand-file-name (project-root pr))))
      "global"))

(defun ancla--pins (&optional key)
  "Return the pins for KEY, or for the current project."
  (ancla--ensure-loaded)
  (alist-get (or key (ancla--key)) ancla--db nil nil #'equal))

(defun ancla--set-pins (key pins)
  "Set the pins of KEY to PINS and save."
  (ancla--ensure-loaded)
  (setf (alist-get key ancla--db nil 'remove #'equal) pins)
  (ancla--save))

(defun ancla--current-file ()
  "Return the absolute file name of the current buffer, or nil."
  (when buffer-file-name
    (expand-file-name buffer-file-name)))

(defun ancla--remember-point ()
  "Store point for the current buffer if its file is pinned."
  (when-let* ((file (ancla--current-file))
              (cell (assoc file (ancla--pins))))
    (unless (eql (cdr cell) (point))
      (setcdr cell (point))
      (ancla--save))))

(defun ancla--remember-all-points ()
  "Store point for every live buffer visiting a pinned file.
Runs from `kill-emacs-hook', which does not run `kill-buffer-hook'."
  (dolist (buf (buffer-list))
    (with-current-buffer buf
      (ancla--remember-point))))

(defun ancla--visit (pin)
  "Visit PIN, restoring its position if the file was not already open."
  (let ((file (car pin)))
    (unless (file-exists-p file)
      (user-error "Ancla: %s no longer exists" (abbreviate-file-name file)))
    (ancla--remember-point)
    (let ((already-open (find-buffer-visiting file)))
      (find-file file)
      (when (and (not already-open) (integerp (cdr pin)))
        (goto-char (min (cdr pin) (point-max)))))))

;;;; Commands

;;;###autoload
(defun ancla-add ()
  "Pin the current file to the end of the list."
  (interactive)
  (let* ((file (or (ancla--current-file)
                   (user-error "Ancla: this buffer is not visiting a file")))
         (key (ancla--key))
         (pins (ancla--pins key)))
    (if-let* ((pos (cl-position file pins :key #'car :test #'equal)))
        (message "Ancla: already pinned at slot %d" (1+ pos))
      (ancla--set-pins key (append pins (list (cons file (point)))))
      (message "Ancla %d → %s" (1+ (length pins))
               (file-name-nondirectory file)))))

;;;###autoload
(defun ancla-remove ()
  "Unpin the current file."
  (interactive)
  (let* ((file (or (ancla--current-file)
                   (user-error "Ancla: this buffer is not visiting a file")))
         (key (ancla--key))
         (pins (ancla--pins key)))
    (if (assoc file pins)
        (progn
          (ancla--set-pins key (cl-remove file pins :key #'car :test #'equal))
          (message "Ancla: unpinned %s" (file-name-nondirectory file)))
      (message "Ancla: this file is not pinned"))))

;;;###autoload
(defun ancla-clear ()
  "Remove every pin of the current project."
  (interactive)
  (when (yes-or-no-p "Ancla: remove all pins for this project? ")
    (ancla--set-pins (ancla--key) nil)
    (message "Ancla: pins cleared")))

;;;###autoload
(defun ancla-jump (n)
  "Jump to the file pinned in slot N (1-based).
Interactively, N is the prefix argument."
  (interactive "p")
  (let ((pin (and (> n 0) (nth (1- n) (ancla--pins)))))
    (if pin
        (ancla--visit pin)
      (message "Ancla: slot %d is empty" n))))

(dotimes (i 9)
  (let ((n (1+ i)))
    (defalias (intern (format "ancla-jump-%d" n))
      (lambda () (interactive) (ancla-jump n))
      (format "Jump to the file pinned in slot %d." n))))

(defun ancla--cycle (step)
  "Visit the pin STEP positions away from the current file."
  (let* ((pins (ancla--pins))
         (len (length pins)))
    (when (zerop len)
      (user-error "Ancla: no pins in this project"))
    (let* ((pos (cl-position (ancla--current-file) pins
                             :key #'car :test #'equal))
           (next (if pos
                     (mod (+ pos step) len)
                   (if (> step 0) 0 (1- len)))))
      (ancla--visit (nth next pins)))))

;;;###autoload
(defun ancla-next ()
  "Visit the next pinned file, wrapping around."
  (interactive)
  (ancla--cycle 1))

;;;###autoload
(defun ancla-prev ()
  "Visit the previous pinned file, wrapping around."
  (interactive)
  (ancla--cycle -1))

;;;; Menu

(defvar-local ancla--menu-key nil
  "Pin list key edited in the current menu buffer.")

(defvar-local ancla--menu-pins nil
  "Pins as they were when the menu buffer was opened.")

(defun ancla--display (file key)
  "Return FILE as shown in the menu for KEY."
  (if (and (not (equal key "global")) (file-in-directory-p file key))
      (file-relative-name file key)
    (abbreviate-file-name file)))

(defun ancla--undisplay (line key)
  "Turn menu LINE back into an absolute file name for KEY."
  (expand-file-name line (if (equal key "global") "~/" key)))

(defun ancla--menu-commit ()
  "Save the lines of the menu buffer as the new pin list."
  (let* ((key ancla--menu-key)
         (old ancla--menu-pins)
         (files (mapcar (lambda (line) (ancla--undisplay line key))
                        (split-string (buffer-string) "\n" t "[ \t]+")))
         (pins (mapcar (lambda (f) (or (assoc f old) (cons f nil)))
                       (delete-dups files))))
    (ancla--set-pins key pins)
    (setq ancla--menu-pins (copy-tree pins))
    (set-buffer-modified-p nil)
    pins))

(defun ancla-menu-save ()
  "Save the menu and close it."
  (interactive)
  (let ((pins (ancla--menu-commit)))
    (quit-window t)
    (message "Ancla: %d pin(s) saved" (length pins))))

(defun ancla-menu-cancel ()
  "Close the menu without saving."
  (interactive)
  (quit-window t))

(defun ancla-menu-visit ()
  "Save the menu and visit the file on the current line."
  (interactive)
  (let ((line (string-trim (buffer-substring-no-properties
                            (line-beginning-position) (line-end-position)))))
    (unless (string-empty-p line)
      (when (buffer-modified-p)
        (ancla--menu-commit))
      (let* ((file (ancla--undisplay line ancla--menu-key))
             (pin (or (assoc file ancla--menu-pins) (cons file nil))))
        (quit-window t)
        (ancla--visit pin)))))

(defvar ancla-menu-mode-map
  (let ((map (make-sparse-keymap)))
    (define-key map (kbd "C-c C-c") #'ancla-menu-save)
    (define-key map (kbd "C-c C-k") #'ancla-menu-cancel)
    (define-key map (kbd "RET") #'ancla-menu-visit)
    map)
  "Keymap for `ancla-menu-mode'.")

(declare-function evil-define-key* "evil-core")

(define-derived-mode ancla-menu-mode text-mode "Ancla"
  "Major mode for editing Ancla pins.
One file per line.  Reorder or delete lines to change the slots.

\\{ancla-menu-mode-map}"
  (when (fboundp 'evil-define-key*)
    (evil-define-key* 'normal ancla-menu-mode-map
                      (kbd "RET") #'ancla-menu-visit
                      "q" #'ancla-menu-cancel)))

;;;###autoload
(defun ancla-menu ()
  "Open an editable list of the pins of the current project."
  (interactive)
  (let* ((key (ancla--key))
         (pins (ancla--pins key))
         (buf (get-buffer-create "*ancla*")))
    (with-current-buffer buf
      (ancla-menu-mode)
      (erase-buffer)
      (insert (mapconcat (lambda (p) (ancla--display (car p) key)) pins "\n"))
      (setq ancla--menu-key key
            ancla--menu-pins (copy-tree pins))
      (setq header-line-format
            (substitute-command-keys
             (format " Ancla: %s  \\<ancla-menu-mode-map>\\[ancla-menu-save] save  \\[ancla-menu-cancel] cancel  \\[ancla-menu-visit] visit"
                     (if (equal key "global") "global"
                       (abbreviate-file-name key)))))
      (set-buffer-modified-p nil)
      (goto-char (point-min)))
    (pop-to-buffer buf)))

;;;; Keymap

(defvar ancla-command-map
  (let ((map (make-sparse-keymap)))
    (define-key map "a" #'ancla-add)
    (define-key map "d" #'ancla-remove)
    (define-key map "c" #'ancla-clear)
    (define-key map "m" #'ancla-menu)
    (define-key map "n" #'ancla-next)
    (define-key map "p" #'ancla-prev)
    (dotimes (i 9)
      (define-key map (number-to-string (1+ i))
                  (intern (format "ancla-jump-%d" (1+ i)))))
    map)
  "Keymap with every Ancla command.  Bind it to a prefix key.")
(fset 'ancla-command-map ancla-command-map)

(provide 'ancla)
;;; ancla.el ends here
