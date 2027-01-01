;;; harness.el --- lets the GUI test watch the Oz programming interface  -*- lexical-binding: t -*-

;; Loaded with `oz -l harness.el test.oz'.  It does not drive Emacs: the
;; test sends real key presses.  It only starts a server, so that the test
;; can ask Emacs what state it is in, and logs every command that runs.
;; Reports go to the directory named by $GUI_TEST_OUT.

(require 'server)
(require 'cl-lib)

(setq inhibit-startup-screen t
      use-dialog-box nil)
;; A TCP server whose file the test chooses: emacsclient -f $GUI_TEST_SERVER
;; then finds this Emacs however it was started (oz, oz.exe, open(1)).
(let ((file (getenv "GUI_TEST_SERVER")))
  (when file
    (setq server-use-tcp t
          server-auth-dir (file-name-directory file)
          server-name (file-name-nondirectory file))))
(server-start)

(defun gui-test--log-command ()
  (let ((keys (key-description (this-command-keys)))
        (buf (buffer-name)))
    (with-current-buffer (get-buffer-create "*gui-test-keys*")
      (goto-char (point-max))
      (insert (format "%s -> %s in %s\n" keys this-command buf)))))
(add-hook 'pre-command-hook #'gui-test--log-command)

(defun gui-test-ready ()
  "Non-nil once the Oz compiler is connected."
  (and (boundp 'oz-compiler-buffers)
       (cl-some (lambda (b) (and (buffer-live-p b) (get-buffer-process b)))
                oz-compiler-buffers)
       t))

(defun gui-test-selected ()
  "Name of the buffer the user would type into."
  (buffer-name (window-buffer (frame-selected-window))))

(defun gui-test-select-file ()
  "Show test.oz in the selected window, as a user clicking into it would."
  (let ((w (get-buffer-window "test.oz")))
    (if w (select-window w) (switch-to-buffer "test.oz")))
  (gui-test-selected))

(defun gui-test-fed-p ()
  "Non-nil if the key presses ran `oz-feed-buffer'."
  (with-current-buffer (get-buffer-create "*gui-test-keys*")
    (save-excursion
      (goto-char (point-min))
      (and (search-forward "oz-feed-buffer" nil t) t))))

(defun gui-test-fallback ()
  "Replay C-. C-b inside Emacs, without the window system's keyboard."
  (with-selected-window (or (get-buffer-window "test.oz") (selected-window))
    (with-current-buffer "test.oz"
      (execute-kbd-macro (kbd "C-. C-b"))))
  t)

(defun gui-test-report (name)
  "Write the state of Emacs to $GUI_TEST_OUT/NAME.txt.
NAME may be a symbol, which is easier to quote from PowerShell."
  (let ((file (expand-file-name (format "%s.txt" name) (getenv "GUI_TEST_OUT")))
        ;; Never ask which coding system to use: a prompt would block Emacs.
        (coding-system-for-write 'utf-8-unix))
    (with-temp-file file
      (insert (format "emacs: %s\nselected buffer: %s\ncompiler ready: %s\n"
                      emacs-version (gui-test-selected) (gui-test-ready)))
      (insert (format "processes: %S\n"
                      (mapcar (lambda (p) (list (process-name p) (process-status p)))
                              (process-list))))
      (dolist (b (buffer-list))
        (insert (format "buffer: %s (%s)\n"
                        (buffer-name b) (buffer-local-value 'major-mode b))))
      (dolist (name (append '("*gui-test-keys*" "*Oz Emulator*" "*Messages*")
                            (mapcar #'buffer-name
                                    (cl-remove-if-not #'buffer-live-p
                                                      (bound-and-true-p oz-compiler-buffers)))))
        (when (get-buffer name)
          (insert "\n===== " name " =====\n"
                  (with-current-buffer name (buffer-string))))))
    file))

;;; harness.el ends here
