;;; elfgen-workshop.el --- Workshop management and gift functionality -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Clay Harrison

;; Author: Clay Harrison
;; Version: 0.1.0
;; Package-Requires: ((emacs "28.1") (gptel "0.8.0"))

;;; Commentary:

;; The Workshop is where generated functions live temporarily before being
;; "gifted" to your actual config. This file provides:
;; - Workshop management (list, preview, clean)
;; - elfgen-gift: migrate functions to your config with custom prefix
;; - Configuration wizard for first-time gift setup

;;; Code:

(require 'cl-lib)
(require 'comint)

(defgroup elfgen-workshop nil
  "Workshop management and function gifting."
  :group 'elfgen
  :prefix "elfgen-")

(defcustom elfgen/workshop-file 
  (expand-file-name "elfgen-functions.el" user-emacs-directory)
  "File where workshop functions are stored."
  :type 'file
  :group 'elfgen-workshop)

(defcustom elfgen/config-file nil
  "Your main Emacs config file where gifted functions are stored.
If nil, Elfgen will prompt to configure it on first gift."
  :type '(choice (const :tag "Not configured" nil)
                 (file :tag "Config file"))
  :group 'elfgen-workshop)

(defcustom elfgen/function-prefix "cth/"
  "Prefix to use when gifting functions to your config.
Examples: \"cth/\", \"my/\", \"user/\""
  :type 'string
  :group 'elfgen-workshop)

(defcustom elfgen/workshop-backup-count 3
  "Number of backup versions to keep in workshop."
  :type 'integer
  :group 'elfgen-workshop)

(defvar elfgen--gift-history nil
  "History of gifted functions.")

;;;###autoload
(defun elfgen-list-workshop ()
  "List all functions in the workshop."
  (interactive)
  (unless (file-exists-p elfgen/workshop-file)
    (user-error "Workshop is empty. Generate some functions first!"))
  
  (let ((functions (elfgen-workshop--list-functions)))
    (if (null functions)
        (message "Workshop is empty")
      (with-current-buffer (get-buffer-create "*Elfgen Workshop*")
        (erase-buffer)
        (insert "Elfgen Workshop\n")
        (insert "==============\n\n")
        (insert (format "%d function(s) in workshop:\n\n" (length functions)))
        
        (dolist (func functions)
          (let ((name (car func))
                (code (cdr func)))
            (insert (propertize name 'face 'font-lock-function-name-face))
            (insert "\n")
            ;; Show first line of docstring
            (when (string-match "\"\\([^\n]+\\)" code)
              (insert "  " (match-string 1 code) "\n"))
            (insert "\n")))
        
        (goto-char (point-min))
        (display-buffer (current-buffer))
        (message "Press 'g' to gift, 'd' to delete, 'e' to edit, 'q' to quit")))))

;;;###autoload
(defun elfgen-gift (func-name)
  "Gift function FUNC-NAME from workshop to your config.
Renames the function with your configured prefix."
  (interactive
   (list (completing-read "Gift function: " 
                          (mapcar #'car (elfgen-workshop--list-functions)))))
  
  ;; Check if config is configured
  (unless elfgen/config-file
    (if (y-or-n-p "Config file not configured. Set it up now? ")
        (elfgen-workshop--configure-gift)
      (user-error "Cannot gift without configuring config file")))
  
  (let* ((code (elfgen-workshop--get-function-code func-name))
         (new-name (concat elfgen/function-prefix (elfgen-workshop--strip-prefix func-name)))
         (renamed-code (elfgen-workshop--rename-function code new-name)))
    
    (unless code
      (user-error "Function '%s' not found in workshop" func-name))
    
    ;; Append to config file
    (with-current-buffer (find-file-noselect elfgen/config-file)
      (goto-char (point-max))
      (insert "\n;;; Gifted from Elfgen workshop: " (format-time-string "%Y-%m-%d") "\n")
      (insert renamed-code "\n")
      (save-buffer))
    
    ;; Remove from workshop
    (elfgen-workshop--remove-function func-name)
    
    ;; Record in history
    (push (list :function new-name
                :original func-name
                :date (format-time-string "%Y-%m-%d %H:%M")
                :config elfgen/config-file)
          elfgen--gift-history)
    
    (message "Gifted '%s' → '%s' to %s" func-name new-name elfgen/config-file)))

;;;###autoload
(defun elfgen-gift-all ()
  "Gift all functions from workshop to your config."
  (interactive)
  (let ((functions (elfgen-workshop--list-functions)))
    (if (null functions)
        (message "Workshop is empty")
      (when (y-or-n-p (format "Gift all %d functions? " (length functions)))
        (dolist (func functions)
          (elfgen-gift (car func)))))))

;;;###autoload
(defun elfgen-workshop--configure-gift ()
  "Configure gift settings (config file and prefix)."
  (interactive)
  (message "Configuring Elfgen gift settings...")
  
  ;; Get config file
  (let ((config (read-file-name "Your main config file: "
                                nil
                                (expand-file-name "config.el" user-emacs-directory)
                                t)))
    (setq elfgen/config-file config))
  
  ;; Get prefix
  (let ((prefix (read-string "Function prefix (e.g., cth/, my/, user/): "
                             (if (boundp 'user-full-name)
                                 (concat (downcase (car (split-string user-full-name))) "/")
                               "my/"))))
    (setq elfgen/function-prefix prefix))
  
  ;; Save settings
  (when (y-or-n-p "Save these settings for future gifts? ")
    (customize-save-variable 'elfgen/config-file elfgen/config-file)
    (customize-save-variable 'elfgen/function-prefix elfgen/function-prefix))
  
  (message "Gift configured: %s → %s with prefix '%s'"
           elfgen/workshop-file
           elfgen/config-file
           elfgen/function-prefix))

;;;###autoload
(defun elfgen-delete-from-workshop (func-name)
  "Delete function FUNC-NAME from workshop."
  (interactive
   (list (completing-read "Delete function: "
                          (mapcar #'car (elfgen-workshop--list-functions)))))
  (elfgen-workshop--remove-function func-name)
  (message "Deleted '%s' from workshop" func-name))

;;;###autoload
(defun elfgen-clean-workshop ()
  "Clean up workshop, keeping only recent functions."
  (interactive)
  (when (y-or-n-p "Clean workshop, keeping only last %d functions? ")
    (let* ((functions (elfgen-workshop--list-functions))
           (to-keep (take elfgen/workshop-backup-count functions))
           (to-delete (nthcdr elfgen/workshop-backup-count functions)))
      (dolist (func to-delete)
        (elfgen-workshop--remove-function (car func)))
      (message "Cleaned workshop: kept %d, removed %d"
               (length to-keep) (length to-delete)))))

(defun elfgen-workshop--list-functions ()
  "List all functions in workshop.
Returns alist of (name . code)."
  (unless (file-exists-p elfgen/workshop-file)
    (return-from elfgen-workshop--list-functions nil))
  
  (let (functions)
    (with-temp-buffer
      (insert-file-contents elfgen/workshop-file)
      (goto-char (point-min))
      
      ;; Skip header and comments until first function
      (while (and (not (eobp))
                  (or (looking-at "^;")
                      (looking-at "^$")))
        (forward-line 1))
      
      ;; Extract functions
      (while (re-search-forward "^(defun \\(elfgen/[^ )]+\\)" nil t)
        (let* ((name (match-string 1))
               (start (match-beginning 0))
               (end nil))
          (forward-list 1)
          (setq end (point))
          (push (cons name
                      (buffer-substring-no-properties start end))
                functions)))
    
    (nreverse functions))))

(defun elfgen-workshop--get-function-code (func-name)
  "Get code for FUNC-NAME from workshop."
  (let ((functions (elfgen-workshop--list-functions)))
    (cdr (assoc func-name functions))))

(defun elfgen-workshop--remove-function (func-name)
  "Remove FUNC-NAME from workshop."
  (unless (file-exists-p elfgen/workshop-file)
    (return-from elfgen-workshop--remove-function))
  
  (with-temp-buffer
    (insert-file-contents elfgen/workshop-file)
    (goto-char (point-min))
    
    (when (search-forward (format "(defun %s" func-name) nil t)
      (backward-char)
      (let ((start (point)))
        (forward-list 1)
        (delete-region start (point))))
    
    ;; Clean up empty lines
    (goto-char (point-min))
    (while (re-search-forward "\n\n\n+" nil t)
      (replace-match "\n\n"))
    
    (write-file elfgen/workshop-file)))

(defun elfgen-workshop--rename-function (code new-name)
  "Rename function in CODE to NEW-NAME."
  (replace-regexp-in-string 
   "(defun elfgen/[^ )]+"
   (format "(defun %s" new-name)
   code))

(defun elfgen-workshop--strip-prefix (name)
  "Strip elfgen/ prefix from NAME."
  (if (string-prefix-p "elfgen/" name)
      (substring name 7)
    name))

;;;###autoload
(defun elfgen-gift-history ()
  "Show history of gifted functions."
  (interactive)
  (with-current-buffer (get-buffer-create "*Elfgen Gift History*")
    (erase-buffer)
    (insert "Elfgen Gift History\n")
    (insert "===================\n\n")
    
    (if (null elfgen--gift-history)
        (insert "No functions gifted yet.\n")
      (dolist (gift elfgen--gift-history)
        (insert (format "• %s (was %s)\n"
                        (plist-get gift :function)
                        (plist-get gift :original)))
        (insert (format "  Gifted: %s\n" (plist-get gift :date)))
        (insert (format "  To: %s\n\n" (plist-get gift :config)))))
    
    (goto-char (point-min))
    (display-buffer (current-buffer))))

(provide 'elfgen-workshop)
;;; elfgen-workshop.el ends here
