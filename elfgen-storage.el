;;; elfgen-storage.el --- Storage management for Elfgen functions -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Clay Harrison

;; Author: Clay Harrison
;; Version: 0.1.0
;; Package-Requires: ((emacs "28.1"))

;;; Commentary:

;; This file handles storage and retrieval of elfgen-generated functions.

;;; Code:

(require 'cl-lib)

(defvar elfgen/storage-file nil
  "Storage file path - defined in elfgen-core.el")

(defun elfgen-get-storage-file ()
  "Get the full path to the storage file."
  (or elfgen/storage-file
      (expand-file-name "elfgen-functions.el" user-emacs-directory)))

(defun elfgen-ensure-storage-file ()
  "Ensure storage file exists with proper header."
  (let ((file (elfgen-get-storage-file)))
    (unless (file-exists-p file)
      (make-directory (file-name-directory file) t)
      (with-temp-file file
        (insert ";;; elfgen-functions.el --- Generated Elfgen Functions -*- lexical-binding: t; -*-\n")
        (insert ";; Generated functions are stored here for future use.\n")
        (insert ";; Use M-x elfgen-amend to modify existing functions.\n\n")
        (insert ";;; Generated Functions\n\n")))))

(defun elfgen-save-function (code _prompt &optional context)
  "Save generated CODE with PROMPT and optional CONTEXT.
Returns the filename where the function was saved."
  (elfgen-ensure-storage-file)
  
  (let ((file (elfgen-get-storage-file)))
    (with-temp-buffer
      ;; Insert existing content
      (when (file-exists-p file)
        (insert-file-contents file))
      
      ;; Go to end and add new function
      (goto-char (point-max))
      (insert "\n")
      
      ;; Add context comment if provided
      (when context
        (insert ";; Context:\n")
        (dolist (line context)
          (insert ";; " line "\n"))
        (insert "\n"))
      
      ;; Add function
      (insert code "\n")
      
      ;; Write back
      (write-file file))
    
    file))

(defun elfgen-clean-prompt-for-filename (prompt)
  "Clean PROMPT for use in filename.
Returns lowercase alphanumeric + hyphens only."
  (let ((cleaned (downcase prompt)))
    ;; Replace non-alphanumeric with hyphens
    (setq cleaned (replace-regexp-in-string "[^a-z0-9 ]" "" cleaned))
    (setq cleaned (replace-regexp-in-string " +" "-" cleaned))
    (setq cleaned (replace-regexp-in-string "-+" "-" cleaned))
    (string-trim cleaned "-")))

(defun elfgen-list-stored-functions ()
  "List all functions in storage file.
Returns alist of (function-name . function-code)."
  (let (functions)
    (unless (file-exists-p (elfgen-get-storage-file))
      (cl-return-from elfgen-list-stored-functions nil))
    
    (with-temp-buffer
      (insert-file-contents (elfgen-get-storage-file))
      (goto-char (point-min))
      
      ;; Search for defun, including those preceded by comments
      (while (re-search-forward "(defun \\(elfgen/[^ )]+\\)" nil t)
        (let* ((func-name (match-string 1))
               (start (match-beginning 0))
               (end nil))
          ;; Find end of function
          (forward-list 1)
          (setq end (point))
          (push (cons func-name
                      (buffer-substring-no-properties start end))
                functions))))
    
    (nreverse functions)))

(defun elfgen-get-function-code (func-name)
  "Get the code for FUNC-NAME from storage."
  (let ((functions (elfgen-list-stored-functions)))
    (cdr (assoc func-name functions))))

(defun elfgen-mark-function-obsolete (func-name context)
  "Mark FUNC-NAME as obsolete with CONTEXT.
The function is replaced with a comment marker."
  (let ((storage (elfgen-get-storage-file)))
    (unless (file-exists-p storage)
      (error "Storage file does not exist"))
    
    (with-temp-buffer
      (insert-file-contents storage)
      (goto-char (point-min))
      
      (when (search-forward (format "(defun %s" func-name) nil t)
        (backward-char)
        (let ((start (point))
              (end nil))
          (forward-list 1)
          (setq end (point))
          
          (let ((old-code (buffer-substring-no-properties start end)))
            (delete-region start end)
            (insert ";; [obsolete version] " func-name)
            (insert "\n;; Marked obsolete: " (format-time-string "%Y-%m-%d %H:%M:%S"))
            (insert "\n;; Amendment context:")
            (dolist (line context)
              (insert "\n;;   " line))
            (insert "\n;; Original function:\n")
            (dolist (line (split-string old-code "\n"))
              (insert ";;   " line "\n")))))
      
      (write-file storage))))

(defun elfgen-get-latest-function ()
  "Get the most recently generated function.
Returns (function-name . function-code) or nil."
  (let ((functions (elfgen-list-stored-functions)))
    (car (last functions))))

(defun elfgen-get-function-by-prompt (prompt-fragment)
  "Find a function by PROMPT-FRAGMENT.
Returns (function-name . function-code) or nil."
  (let ((functions (elfgen-list-stored-functions)))
    (cl-find-if
     (lambda (func)
       (string-prefix-p prompt-fragment (car func)))
     functions)))

(defun elfgen-storage-file-stats ()
  "Return statistics about the storage file.
Returns plist with :count, :size, :latest."
  (let ((storage (elfgen-get-storage-file)))
    (unless (file-exists-p storage)
      (return-from elfgen-storage-file-stats nil))
    
    (let ((functions (elfgen-list-stored-functions)))
      (list :count (length functions)
            :size (file-attribute-size (file-attributes storage))
            :latest (if functions
                        (caar (last functions))
                      nil)))))

(provide 'elfgen-storage)
;;; elfgen-storage.el ends here
