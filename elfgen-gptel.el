;;; elfgen-gptel.el --- Gptel presets and configuration for Elfgen -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Clay Harrison

;; Author: Clay Harrison
;; Version: 0.1.0
;; Package-Requires: ((emacs "28.1") (gptel "0.8.0"))

;;; Commentary:

;; This file defines the gptel presets used by Elfgen for:
;; - Creating new functions
;; - Amending existing functions
;; - Summarizing prompts for filenames

;;; Code:

(require 'gptel)

;;;###autoload
(defun elfgen-setup-presets ()
  "Set up all Elfgen gptel presets."
  (interactive)
  
  ;; Creation preset
  (gptel-make-preset
   elfgen/gptel-preset-create
   :instructions
   "You are an expert Emacs Lisp programmer and Emacs power user.

A user wants to accomplish something in Emacs.

Your task:
1. If this can be done with a SINGLE existing Emacs command (even if named differently), return ONLY that command name.
2. If this requires multiple steps or custom logic, generate a complete interactive elisp function.

Rules:
- For existing commands: Return ONLY the symbol name (e.g., 'split-window-below')
- For generated functions: 
  - Use name format: elfgen/descriptive-name
  - Include (interactive) and docstring
  - Keep it simple and focused
  - Return the complete function definition

Common Emacs commands you should know:
- Window: split-window-below, split-window-right, delete-window, balance-windows, switch-to-buffer
- Buffer: kill-buffer, switch-to-buffer, next-buffer, save-buffer, revert-buffer
- File: find-file, write-file, revert-buffer, find-file-other-window
- Navigation: goto-line, beginning-of-buffer, end-of-buffer, recenter-top-bottom
- And thousands more from standard Emacs and popular packages

Be concise. Return ONLY the command name or function definition, nothing else.

If you're unsure whether a command exists, prefer to generate a function rather than hallucinate."
   :models '(qwen-coder-30b))
  
  ;; Amendment preset
  (gptel-make-preset
   elfgen/gptel-preset-amend
   :instructions
   "You are an expert Emacs Lisp programmer. The user wants to modify an existing elfgen-generated function.

You will receive:
1. The original function code
2. The user's amendment request
3. Previous conversation context (if any)

Your task:
- Generate a NEW version of the function that incorporates the requested changes
- Maintain the same function name
- Keep it working and idiomatic
- Preserve functionality that wasn't requested to change

Return ONLY the complete new function definition. Do not explain unless the user asks."
   :models '(qwen-coder-30b))
  
  ;; Summarization preset
  (gptel-make-preset
   elfgen/gptel-preset-summarize
   :instructions
   "Generate a concise, descriptive title for an Emacs Lisp function.

Rules:
- Use only lowercase alphanumeric characters and hyphens
- Maximum 50 characters
- Capture the essence of what the function does
- Use verb-noun format (e.g., 'split-window-three-ways')

Return ONLY the title, nothing else."
   :models '(qwen-coder-30b)))

;;;###autoload
(defun elfgen-summarize-prompt (prompt)
  "Summarize PROMPT for use in filename.
Returns a cleaned, shortened version suitable for filenames."
  (let ((cleaned (downcase prompt)))
    ;; First try simple cleaning
    (setq cleaned (replace-regexp-in-string "[^a-z0-9-]" "-" cleaned))
    (setq cleaned (replace-regexp-in-string "-+" "-" cleaned))
    (setq cleaned (string-trim cleaned "-"))
    
    ;; If still too long, use LLM
    (if (<= (length cleaned) elfgen/max-prompt-length)
        cleaned
      (let ((response (elfgen--call-llm
                       (format "Summarize this into a filename (max %d chars, lowercase alphanumeric + hyphens only): %s"
                               (- elfgen/max-prompt-length 14) ; Reserve space for timestamp
                               prompt)
                       elfgen/gptel-preset-summarize)))
        (if response
            (string-trim (downcase (replace-regexp-in-string "[^a-z0-9-]" "-" response)) "-")
          ;; Fallback to truncated version
          (substring cleaned 0 (min 50 (length cleaned))))))))

(defun elfgen--call-llm (prompt preset)
  "Internal helper to call LLM with PROMPT using PRESET.
Synchronous call for use in summarization."
  (let ((response nil)
        (done nil))
    (condition-case err
        (progn
          (gptel-request (format "@%s\n%s" preset prompt)
            :stream nil
            :callback (lambda (resp _info)
                        (setq response resp)
                        (setq done t)))
          ;; Wait for response (with timeout)
          (let ((start-time (float-time)))
            (while (and (not done)
                        (< (- (float-time) start-time) 10))
              (accept-process-output nil 0.1))))
      (error
       (message "Elfgen LLM error: %s" err)))
    
    (when done
      response)))

(provide 'elfgen-gptel)
;;; elfgen-gptel.el ends here
