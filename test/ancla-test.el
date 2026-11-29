;;; ancla-test.el --- Tests for ancla  -*- lexical-binding: t; -*-

;;; Commentary:

;; Run with:
;;   emacs -Q --batch -L . -l test/ancla-test.el -f ert-run-tests-batch-and-exit

;;; Code:

(require 'ert)
(require 'ancla)

(defmacro ancla-test--with-sandbox (&rest body)
  "Run BODY with a temporary data file and three temporary files.
Binds `files' to their names."
  (declare (indent 0))
  `(let* ((dir (make-temp-file "ancla-test" t))
          (ancla-data-file (expand-file-name "ancla.eld" dir))
          (ancla-per-project nil)
          (ancla--db nil)
          (ancla--loaded nil)
          (files (mapcar (lambda (n)
                           (let ((f (expand-file-name n dir)))
                             (with-temp-file f (insert "line 1\nline 2\nline 3\n"))
                             f))
                         '("a.txt" "b.txt" "c.txt"))))
     (unwind-protect
         (progn ,@body)
       (dolist (f files)
         (when-let* ((b (find-buffer-visiting f)))
           (with-current-buffer b (set-buffer-modified-p nil))
           (kill-buffer b)))
       (delete-directory dir t))))

(defun ancla-test--pin-all (files)
  "Visit and pin every file in FILES."
  (dolist (f files)
    (find-file f)
    (ancla-add)))

(ert-deftest ancla-add-and-jump ()
  (ancla-test--with-sandbox
    (ancla-test--pin-all files)
    (should (equal (mapcar #'car (ancla--pins)) files))
    (ancla-jump 2)
    (should (equal buffer-file-name (nth 1 files)))
    (ancla-jump-3)
    (should (equal buffer-file-name (nth 2 files)))))

(ert-deftest ancla-add-is-idempotent ()
  (ancla-test--with-sandbox
    (find-file (car files))
    (ancla-add)
    (ancla-add)
    (should (= (length (ancla--pins)) 1))))

(ert-deftest ancla-persists-to-disk ()
  (ancla-test--with-sandbox
    (ancla-test--pin-all files)
    (setq ancla--db nil ancla--loaded nil)
    (should (equal (mapcar #'car (ancla--pins)) files))))

(ert-deftest ancla-remove-pin ()
  (ancla-test--with-sandbox
    (ancla-test--pin-all files)
    (find-file (nth 1 files))
    (ancla-remove)
    (should (equal (mapcar #'car (ancla--pins))
                   (list (nth 0 files) (nth 2 files))))))

(ert-deftest ancla-cycle-wraps ()
  (ancla-test--with-sandbox
    (ancla-test--pin-all files)
    (ancla-next)
    (should (equal buffer-file-name (nth 0 files)))
    (ancla-prev)
    (should (equal buffer-file-name (nth 2 files)))))

(ert-deftest ancla-remembers-point ()
  (ancla-test--with-sandbox
    (ancla-test--pin-all files)
    (find-file (car files))
    (goto-char (point-min))
    (forward-line 2)
    (let ((pos (point)))
      (ancla-jump 2)
      (kill-buffer (find-buffer-visiting (car files)))
      (ancla-jump 1)
      (should (= (point) pos)))))

(ert-deftest ancla-remembers-point-on-exit ()
  (ancla-test--with-sandbox
    (ancla-test--pin-all files)
    (find-file (car files))
    (goto-char (point-min))
    (forward-line 2)
    (let ((pos (point)))
      (should (memq #'ancla--remember-all-points kill-emacs-hook))
      (ancla--remember-all-points)
      (setq ancla--db nil ancla--loaded nil)
      (should (equal (cdr (assoc (car files) (ancla--pins))) pos)))))

(ert-deftest ancla-menu-reorders ()
  (ancla-test--with-sandbox
    (ancla-test--pin-all files)
    (ancla-menu)
    (with-current-buffer "*ancla*"
      (erase-buffer)
      (insert (nth 2 files) "\n" (nth 0 files) "\n")
      (ancla-menu-save))
    (should (equal (mapcar #'car (ancla--pins))
                   (list (nth 2 files) (nth 0 files))))))

(ert-deftest ancla-empty-slot ()
  (ancla-test--with-sandbox
    (let ((buf (current-buffer)))
      (ancla-jump 5)
      (should (eq buf (current-buffer))))))

(provide 'ancla-test)
;;; ancla-test.el ends here
