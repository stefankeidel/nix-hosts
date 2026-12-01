;;; navigation.el -*- lexical-binding: t; -*-
;;; Project navigation, terminal commands, and keybindings.

(setq git-commit-summary-max-length 80)

;; Watches for every cached project can exhaust the macOS file-descriptor limit
;; when a large virtual environment is replaced. Manual cache updates still work.
(after! projectile
  (setq projectile-auto-update-cache-with-watches nil)
  (dolist (directory '(".venv" "venv" ".direnv"))
    (add-to-list 'projectile-globally-ignored-directories directory)))

(defun kill-buffer-basename ()
  "Copy the basename of the current buffer's file."
  (interactive)
  (kill-new (file-name-base (buffer-file-name))))

(use-package! rg)

(defun lichtblick-dbt-search-model ()
  "Search the current project for the current file's basename."
  (interactive)
  (projectile-ripgrep (file-name-base (buffer-file-name))))

(defun stefan--projectile-run-ghostel-buffer (label &optional where command)
  "Open or switch to a permanent ghostel buffer for the current project.

The buffer is named `**LABEL parent/project**', where parent/project is
the last two path segments of the project root. WHERE controls placement:
nil for the current window, `window' for another window, or `frame' for
another frame. When COMMAND is given, send it to a new buffer."
  ;; Load ghostel before dynamically binding its special variable; otherwise
  ;; the binding would be lexical and ghostel would ignore our buffer name.
  (require 'ghostel)
  (let* ((root (directory-file-name (projectile-project-root)))
         (parent (file-name-nondirectory (directory-file-name (file-name-directory root))))
         (project (file-name-nondirectory root))
         (default-directory (projectile-project-root))
         (buffer-name (format "**%s %s/%s**" label parent project))
         (existing (get-buffer buffer-name)))
    (if existing
        (pcase where
          ('window (switch-to-buffer-other-window existing))
          ('frame (switch-to-buffer-other-frame existing))
          (_ (switch-to-buffer existing)))
      (let* ((ghostel-buffer-name buffer-name)
             (display-buffer-overriding-action
              (pcase where
                ('window '(display-buffer-pop-up-window))
                ('frame '(display-buffer-pop-up-frame))
                (_ display-buffer-overriding-action)))
             (buf (ghostel)))
        (when command
          (with-current-buffer buf
            (ghostel-send-string command)
            (ghostel-send-string "\r")))))))

(defmacro stefan--def-projectile-ghostel-commands (name label &optional command)
  "Define project ghostel commands for NAME and LABEL, optionally sending COMMAND."
  (let ((base (intern (format "stefan-projectile-run-%s" name)))
        (win (intern (format "stefan-projectile-run-%s-other-window" name)))
        (frame (intern (format "stefan-projectile-run-%s-other-frame" name))))
    `(progn
       (defun ,base ()
         ,(format "Open a permanent ghostel buffer in the current project's root%s."
                  (if command (format " and start %s in it" command) ""))
         (interactive)
         (stefan--projectile-run-ghostel-buffer ,label nil ,command))
       (defun ,win ()
         ,(format "Like `%s', but displayed in another window." base)
         (interactive)
         (stefan--projectile-run-ghostel-buffer ,label 'window ,command))
       (defun ,frame ()
         ,(format "Like `%s', but displayed in another frame." base)
         (interactive)
         (stefan--projectile-run-ghostel-buffer ,label 'frame ,command)))))

(stefan--def-projectile-ghostel-commands "ghostel" "term")
(stefan--def-projectile-ghostel-commands "copilot" "copilot" "copilot")
(require 'seq)

(defvar-local stefan--hc-address nil
  "Herdr Core terminal address attached to this buffer.")

(defun stefan--hc-json (&rest args)
  "Run hc with ARGS and parse its JSON output."
  (require 'json)
  (let ((default-directory (expand-file-name "~/")))
    (with-temp-buffer
      (let ((exit-code (apply #'call-process "hc" nil t nil args)))
        (unless (equal exit-code 0)
          (user-error "hc %s failed: %s" (car args) (string-trim (buffer-string)))))
      (goto-char (point-min))
      (json-parse-buffer :object-type 'alist :array-type 'list :null-object nil))))

(defun stefan--hc-terminals ()
  "Return the live terminals reported by Herdr Core."
  (alist-get 'terminals (stefan--hc-json "ls" "--json")))

(defun stefan--hc-attach (address &optional where)
  "Attach to ADDRESS, reusing its buffer and displaying it at WHERE."
  (require 'ghostel)
  (when (string-match-p "/" address)
    (user-error "Remote Herdr terminals do not have a local project directory: %s" address))
  (let* ((terminal (stefan--hc-json "get" "--json" address))
         (cwd (or (alist-get 'cwd (alist-get 'foreground terminal))
                  (alist-get 'cwd terminal)))
         (name (or (alist-get 'name terminal) (alist-get 'agent terminal) "terminal"))
         (existing (seq-find (lambda (buffer)
                               (equal (buffer-local-value 'stefan--hc-address buffer)
                                      address))
                             (buffer-list))))
    (unless (and cwd (file-directory-p cwd))
      (user-error "Herdr terminal %s has no accessible local directory: %s" address cwd))
    (let ((default-directory (file-name-as-directory cwd)))
      (if existing
          (progn
            (with-current-buffer existing
              (setq-local default-directory (file-name-as-directory cwd)))
            (pcase where
              ('window (switch-to-buffer-other-window existing))
              ('frame (switch-to-buffer-other-frame existing))
              (_ (switch-to-buffer existing))))
        (let* ((ghostel-buffer-name (format "**hc %s [%s]**" name address))
               (display-buffer-overriding-action
                (pcase where
                  ('window '(display-buffer-pop-up-window))
                  ('frame '(display-buffer-pop-up-frame))
                  (_ display-buffer-overriding-action))))
          (with-current-buffer (ghostel)
            (setq-local stefan--hc-address address
                        default-directory (file-name-as-directory cwd))
            (ghostel-send-string (concat "hc attach " (shell-quote-argument address)))
            (ghostel-send-string "\r")))))))

(define-error 'stefan-herdr-no-window "No Herdr window is running")

(defun stefan--herdr-app-json (&rest args)
  "Run herdr-app with ARGS and parse its JSON output."
  (require 'json)
  (let ((default-directory (expand-file-name "~/")))
    (with-temp-buffer
      (let ((exit-code (apply #'call-process "herdr-app" nil t nil args)))
        (unless (equal exit-code 0)
          (when (and (equal exit-code 2)
                     (string-prefix-p "herdr-app: no Herdr window at " (buffer-string)))
            (signal 'stefan-herdr-no-window nil))
          (error "herdr-app %s failed: %s" (car args) (string-trim (buffer-string)))))
      (goto-char (point-min))
      (json-parse-buffer :object-type 'alist :array-type 'list :null-object nil))))

(defun stefan--herdr-show-terminal (address directory space-name)
  "Place ADDRESS in the Herdr space SPACE-NAME for DIRECTORY."
  (let* ((spaces (alist-get 'spaces (stefan--herdr-app-json "ls")))
         (space (seq-find
                 (lambda (item)
                   (let ((folder (alist-get 'folder item)))
                     (and (equal (alist-get 'name item) space-name)
                          (null (alist-get 'machine item))
                          folder
                          (equal (file-name-as-directory (expand-file-name folder))
                                 (file-name-as-directory (expand-file-name directory))))))
                 spaces))
         (space-id (or (alist-get 'id space)
                       (alist-get 'space
                                  (stefan--herdr-app-json "do" "space.new"
                                                          "--name" space-name
                                                          "--folder" directory
                                                          "--focus" "false")))))
    (unless space-id
      (error "Herdr did not return a space ID"))
    (stefan--hc-json "label" address (concat "herdr.space=" space-id))))

(defun stefan--hc-open-pi (directory name args space-name &optional where)
  "Open or reuse the named Pi terminal in DIRECTORY and show it in SPACE-NAME."
  (unless (file-directory-p directory)
    (user-error "Directory does not exist: %s" directory))
  (let* ((shell-file (expand-file-name "~/.config/herdr-pi-shell"))
         (terminal (seq-find (lambda (item) (equal (alist-get 'name item) name))
                             (stefan--hc-terminals)))
         (address (alist-get 'address terminal)))
    (unless address
      (unless (file-readable-p shell-file)
        (user-error "Missing %s; activate the Home Manager configuration" shell-file))
      (let ((shell (string-trim (with-temp-buffer
                                  (insert-file-contents shell-file)
                                  (buffer-string)))))
        (unless (file-executable-p shell)
          (user-error "Herdr Pi shell is not executable: %s" shell))
        (setq address
              (alist-get 'address
                         (apply #'stefan--hc-json "run" "--json" "--bg" "--no-parent"
                                "--name" name "--cwd" directory "--"
                                shell "-lic" "exec \"$@\"" "herdr-pi" "pi" args)))))
    (unless address
      (user-error "Herdr Core did not return a terminal address"))
    (condition-case err
        (stefan--herdr-show-terminal address directory space-name)
      (stefan-herdr-no-window nil)
      (error (display-warning 'herdr (format "Could not show terminal in Herdr: %s"
                                             (error-message-string err)))))
    (stefan--hc-attach address where)))

(defun stefan--projectile-run-pi (&optional where)
  "Open or reuse the current project's Herdr Pi terminal at WHERE."
  (let* ((root (file-name-as-directory (file-truename (projectile-project-root))))
         (project-name (file-name-nondirectory (directory-file-name root)))
         (parent (file-name-nondirectory
                  (directory-file-name (file-name-directory (directory-file-name root)))))
         (project (downcase project-name))
         (slug (replace-regexp-in-string "[^a-z0-9_-]" "-" project))
         (name (format "pi-%s-%s" (substring slug 0 (min 16 (length slug)))
                       (substring (secure-hash 'sha256 root) 0 8))))
    (stefan--hc-open-pi root name nil (format "%s/%s" parent project-name) where)))

(defun stefan-projectile-run-pi ()
  "Open or reuse the current project's Herdr Pi terminal."
  (interactive)
  (stefan--projectile-run-pi))

(defun stefan-projectile-run-pi-other-window ()
  "Open the current project's Herdr Pi terminal in another window."
  (interactive)
  (stefan--projectile-run-pi 'window))

(defun stefan-projectile-run-pi-other-frame ()
  "Open the current project's Herdr Pi terminal in another frame."
  (interactive)
  (stefan--projectile-run-pi 'frame))

(defun stefan-orchestrator ()
  "Open or reuse the orchestrator Pi session in the Org directory."
  (interactive)
  (stefan--hc-open-pi (expand-file-name "~/Proton/orgmode/") "orchestrator"
                      '("--model" "litellm/github_copilot/gpt-6-luna" "--name" "orchestrator")
                      "orchestrator"))

(defun stefan-hc-switch-terminal ()
  "Select a live Herdr Core terminal and attach to it in Ghostel."
  (interactive)
  (let ((candidates
         (mapcar (lambda (terminal)
                   (cons (format "%s  %s  [%s]  %s  %s"
                                 (alist-get 'address terminal)
                                 (or (alist-get 'name terminal) "-")
                                 (or (alist-get 'status terminal)
                                     (alist-get 'state terminal) "unknown")
                                 (or (alist-get 'agent terminal) "-")
                                 (or (alist-get 'cwd terminal) "-"))
                         (alist-get 'address terminal)))
                 (stefan--hc-terminals))))
    (unless candidates
      (user-error "No live Herdr Core terminals"))
    (stefan--hc-attach
     (cdr (assoc (completing-read "Herdr terminal: " candidates nil t) candidates)))))

(defun stefan/open-current-gitlab-project ()
  "Open the current Projectile project in the GitLab browser."
  (interactive)
  (unless (fboundp 'projectile-project-root)
    (require 'projectile))
  (let* ((project-root (or (and (fboundp 'projectile-project-root)
                                (projectile-project-root))
                           default-directory))
         (project-name (file-name-nondirectory (directory-file-name project-root)))
         (remote-url (string-trim
                      (shell-command-to-string
                       (format "git -C %s remote get-url origin"
                               (shell-quote-argument project-root)))))
         (repo-path
          (or
           (let ((url (string-trim remote-url)))
             (cond
              ((string-prefix-p "ssh://" url)
               (let* ((rest (substring url (length "ssh://")))
                      (at-pos (string-match "@" rest))
                      (without-user (if at-pos
                                        (substring rest (1+ at-pos))
                                      rest))
                      (slash-pos (string-match "/" without-user)))
                 (if slash-pos
                     (substring without-user (1+ slash-pos))
                   nil)))
              ((or (string-prefix-p "https://" url)
                   (string-prefix-p "http://" url)
                   (string-prefix-p "git://" url))
               (let* ((prefix (cond ((string-prefix-p "https://" url) "https://")
                                    ((string-prefix-p "http://" url) "http://")
                                    ((string-prefix-p "git://" url) "git://")
                                    (t "")))
                      (rest (substring url (length prefix)))
                      (slash-pos (string-match "/" rest)))
                 (if slash-pos
                     (substring rest (1+ slash-pos))
                   nil)))
              ((string-match-p ":" url)
               (let* ((colon-pos (string-match ":" url))
                      (path (substring url (1+ colon-pos))))
                 (if (and path (not (string-prefix-p "/" path)))
                     path
                   nil)))
              (t nil)))
           project-name))
         (normalized-path (replace-regexp-in-string "\\.git$" "" repo-path))
         (url (format "https://gitlab.lichtblick.app/%s" normalized-path)))
    (browse-url url)))

;; Global shortcuts.
(map! "s-m m" #'magit-status
      "s-m j" #'magit-dispatch
      "s-m k" #'magit-file-dispatch
      "s-m l" #'magit-log-buffer-file
      "s-m b" #'magit-blame
      "s-w"   #'next-multiframe-window
      "s-r"   #'stefan-hc-switch-terminal
      "s-e"   #'consult-buffer
      "s-x"   #'stefan-orchestrator
      "s-i e" #'+workspace/switch-to
      "C-c r" #'consult-ripgrep
      "C-s"   #'consult-line
      "s-z"   #'avy-goto-char
      "s-i k" #'kill-buffer-basename
      "s-i s" #'lichtblick-dbt-search-model
      "s-i a" #'org-agenda
      "s-i c" #'org-capture
      "s-i o" #'stefan/open-current-gitlab-project
      "s-i m" #'lab-list-branch-merge-requests
      "s-i p" #'lab-list-project-pipelines
      "M-y"   #'browse-kill-ring)

(bind-key "s-l" lab-map)

(map! :map projectile-mode-map
      "s-p" #'projectile-command-map
      "s-f" #'projectile-ripgrep)

(map! :map projectile-command-map
      "v"   #'stefan-projectile-run-ghostel
      "c"   #'stefan-projectile-run-copilot
      "x"   #'stefan-projectile-run-pi
      "4 v" #'stefan-projectile-run-ghostel-other-window
      "4 c" #'stefan-projectile-run-copilot-other-window
      "4 x" #'stefan-projectile-run-pi-other-window
      "5 v" #'stefan-projectile-run-ghostel-other-frame
      "5 c" #'stefan-projectile-run-copilot-other-frame
      "5 x" #'stefan-projectile-run-pi-other-frame)

(put 'projectile-ripgrep 'disabled nil)
