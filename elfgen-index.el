;;; elfgen-index.el --- Optional command indexing for Elfgen -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Clay Harrison

;; Author: Clay Harrison
;; Version: 0.1.0
;; Package-Requires: ((emacs "28.1"))

;;; Commentary:

;; This file provides optional command indexing for enhanced command
;; discovery. Instead of relying solely on the LLM's training, you can
;; build a local index of commands with their docstrings.
;;
;; This is opt-in and not required for basic Elfgen functionality.
;;
;; Usage:
;;   M-x elfgen-build-command-index
;;   M-x elfgen-search-command-index RET split window RET
;;
;; The index is a simple keyword-searchable format, not vectors/RAG,
;; to keep it fast and simple.

;;; Code:

(require 'cl-lib)

(defcustom elfgen/index-file 
  (expand-file-name "elfgen-command-index.el" 
                    (or (eval-when-compile
                          (require 'xdg)
                          (xdg-cache-home))
                        "~/.cache/emacs/elfgen/"))
  "File where the command index is stored.
Defaults to ~/.cache/emacs/elfgen/command-index.el or XDG cache directory."
  :type 'file
  :group 'elfgen)

(defcustom elfgen/index-include-docstrings t
  "If non-nil, include docstrings in the index."
  :type 'boolean
  :group 'elfgen)

(defcustom elfgen/index-interactive-only t
  "If non-nil, only index interactive commands."
  :type 'boolean
  :group 'elfgen)

(defvar elfgen--command-index nil
  "In-memory command index.
Format: alist of (symbol-name . plist-with-metadata)")

;;;###autoload
(defun elfgen-build-command-index (&optional save)
  "Build a local index of all interactive Emacs commands.
With SAVE non-nil, save to `elfgen/index-file'."
  (interactive "P")
  (message "Building command index...")
  
  (let ((index nil)
        (count 0))
    
    ;; Iterate over all symbols
    (mapatoms
     (lambda (sym)
       (when (and (commandp sym)
                  (or (not elfgen/index-interactive-only)
                      (commandp sym)))
         (let ((doc (when elfgen/index-include-docstrings
                      (documentation sym)))
               (name (symbol-name sym)))
           (push (cons name
                       (list :symbol sym
                             :name name
                             :doc doc
                             :keywords (elfgen--extract-keywords name doc)))
                 index)
           (cl-incf count)))))
    
    (setq elfgen--command-index index)
    
    ;; Save if requested
    (when (or save (called-interactively-p 'interactive))
      (elfgen--save-index index))
    
    (message "Indexed %d commands" count)
    index))

(defun elfgen--extract-keywords (name doc)
  "Extract keywords from command NAME and DOC.
Returns a list of searchable keywords."
  (let ((keywords nil))
    ;; Add words from name
    (dolist (word (split-string name "-" t))
      (when (> (length word) 2)  ; Skip short words
        (push (downcase word) keywords)))
    
    ;; Add words from docstring
    (when doc
      (dolist (word (split-string doc "[ \t\n.]" t))
        (when (and (> (length word) 3)
                   (string-match-p "[a-z]" word))
          (push (downcase word) keywords))))
    
    ;; Remove duplicates
    (delete-dups keywords)))

(defun elfgen--save-index (index)
  "Save INDEX to file."
  (make-directory (file-name-directory elfgen/index-file) t)
  
  (with-temp-file elfgen/index-file
    (insert ";;; Elfgen Command Index\n")
    (insert ";; Generated: " (format-time-string "%Y-%m-%d %H:%M:%S") "\n")
    (insert ";; Format: alist of (command-name . metadata)\n\n")
    (insert "(setq elfgen--command-index\n      '(")
    
    ;; Write index in readable format
    (dolist (entry index)
      (let ((name (car entry))
            (data (cdr entry)))
        (insert "\n  '(" name " . (:symbol " name)
        (when-let ((doc (plist-get data :doc)))
          (insert "\n             :doc " (prin1-to-string (substring doc 0 (min 200 (length doc))))))
        (insert ")"))))
    
    (insert "))\n\n")
    (insert "(provide 'elfgen-command-index)\n"))

;;;###autoload
(defun elfgen-load-command-index ()
  "Load the command index from file."
  (interactive)
  (if (file-exists-p elfgen/index-file)
      (progn
        (load elfgen/index-file)
        (message "Loaded command index with %d entries" (length elfgen--command-index)))
    (message "No command index found. Run M-x elfgen-build-command-index first")))

;;;###autoload
(defun elfgen-search-command-index (query)
  "Search the command index for QUERY.
Returns a list of matching commands."
  (interactive "sSearch command index: ")
  
  (unless elfgen--command-index
    (user-error "Command index not loaded. Run M-x elfgen-load-command-index"))
  
  (let* ((query-words (split-string (downcase query) nil t))
         (matches nil))
    
    ;; Search for commands matching all query words
    (dolist (entry elfgen--command-index)
      (let* ((name (car entry))
             (data (cdr entry))
             (keywords (plist-get data :keywords))
             (score 0))
        
        ;; Score based on keyword matches
        (dolist (word query-words)
          (when (or (string-contains-p word name)
                    (member word keywords))
            (cl-incf score)))
        
        (when (> score 0)
          (push (cons score name) matches))))
    
    ;; Sort by score
    (setq matches (sort matches (lambda (a b) (> (car a) (car b)))))
    
    ;; Return top matches
    (if (called-interactively-p 'interactive)
        (elfgen--display-matches matches)
      (mapcar #'cdr matches))))

(defun elfgen--display-matches (matches)
  "Display MATCHES in a helpful format."
  (with-current-buffer (get-buffer-create "*Elfgen Command Search*")
    (erase-buffer)
    (insert "Elfgen Command Search Results\n")
    (insert "==============================\n\n")
    
    (dolist (match (take 50 matches))  ; Limit to top 50
      (let* ((score (car match))
             (name (cdr match))
             (sym (intern name))
             (doc (documentation sym)))
        (insert (propertize name 'face 'font-lock-function-name-face))
        (insert "\n")
        (when doc
          (insert (substring doc 0 (min 150 (length doc))))
          (insert "...\n"))
        (insert "\n")))
    
    (goto-char (point-min))
    (display-buffer (current-buffer))))

;;;###autoload
(defun elfgen-suggest-from-index (intent)
  "Suggest commands from index for INTENT.
Returns a list of candidate command names."
  (let ((matches (elfgen-search-command-index intent)))
    (take 10 matches)))  ; Return top 10

(provide 'elfgen-index)
;;; elfgen-index.el ends here
