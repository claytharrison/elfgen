;;; elfgen-core.el --- Core Elfgen functionality -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Clay Harrison

;; Author: Clay Harrison
;; Version: 0.1.0
;; Package-Requires: ((emacs "28.1") (gptel "0.8.0"))
;; Keywords: convenience, tools, ai
;; URL: https://github.com/charrison/work_dotfiles/tree/master/doom/modules/completion/elfgen

;;; Commentary:

;; Elfgen (Elisp Function Generation) provides AI-powered command discovery
;; and generation. Works with any completion backend (Vertico, Helm, Ivy, or
;; vanilla Emacs M-x).

;;; Code:

(require 'gptel)
(require 'cl-lib)
(require 'subr-x)

(defgroup elfgen nil
  "AI-powered command discovery and generation."
  :group 'convenience
  :prefix "elfgen-")

(defcustom elfgen/storage-file 
  (expand-file-name "elfgen-functions.el" user-emacs-directory)
  "File where generated functions are stored.
Defaults to ~/.emacs.d/elfgen-functions.el"
  :type 'file
  :group 'elfgen)

(defcustom elfgen/auto-execute nil
  "If non-nil, execute generated code without confirmation.
Use with caution - only enable if you trust your LLM backend."
  :type 'boolean
  :group 'elfgen)

(defcustom elfgen/max-prompt-length 80
  "Maximum length for generated function names including timestamp."
  :type 'integer
  :group 'elfgen)

(defcustom elfgen/gptel-preset-create "elfgen-create"
  "Gptel preset name for creating new functions."
  :type 'string
  :group 'elfgen)

(defcustom elfgen/gptel-preset-amend "elfgen-amend"
  "Gptel preset name for amending existing functions."
  :type 'string
  :group 'elfgen)

(defcustom elfgen/gptel-preset-summarize "elfgen-summarize"
  "Gptel preset name for generating concise function titles."
  :type 'string
  :group 'elfgen)

(defcustom elfgen/context-placement 'top
  "Where to place conversation context in generated files: 'top or 'bottom."
  :type '(choice (const :tag "Top" top)
                 (const :tag "Bottom" bottom))
  :group 'elfgen)

(defcustom elfgen/enable-completions t
  "If non-nil, inject Elfgen option into completion backends."
  :type 'boolean
  :group 'elfgen)

(defcustom elfgen/verify-commands t
  "If non-nil, verify that suggested commands exist before executing."
  :type 'boolean
  :group 'elfgen)

(defcustom elfgen/max-verification-retries 2
  "Maximum number of times to retry command verification before falling back to generation."
  :type 'integer
  :group 'elfgen)

(defcustom elfgen/validate-generated-code t
  "If non-nil, validate generated code syntax before evaluation."
  :type 'boolean
  :group 'elfgen)

(defcustom elfgen/completion-prefix "elfgen: "
  "Prefix that explicitly invokes Elfgen in completion backends."
  :type 'string
  :group 'elfgen)



(defun elfgen--process-request (input)
  "Process INPUT through Elfgen.
INPUT is the user's request/intent."
  (let* ((clean-input (string-trim input)))
    (when (string-empty-p clean-input)
      (user-error "Elfgen requires input"))
    
    (message "Elfgen processing: %s..." clean-input)
    
    ;; Call LLM to determine action
    (let* ((prompt (elfgen--build-prompt clean-input))
           (response (elfgen--call-llm prompt elfgen/gptel-preset-create)))
      
      (when response
        (setq elfgen--last-response response)
        (elfgen--handle-response response clean-input)))))

(defun elfgen--build-prompt (input)
  "Build the LLM prompt for INPUT."
  (format "You are an expert Emacs Lisp programmer and Emacs power user.

A user wants to accomplish this in Emacs: \"%s\"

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
- Window: split-window-below, split-window-right, delete-window, balance-windows
- Buffer: kill-buffer, switch-to-buffer, next-buffer, save-buffer
- File: find-file, write-file, revert-buffer
- Navigation: goto-line, beginning-of-buffer, end-of-buffer, recenter-top-bottom
- And thousands more from standard Emacs

Be concise. Return ONLY the command name or function definition, nothing else."
          input))

(defun elfgen--call-llm (prompt preset)
  "Call LLM with PROMPT using PRESET.
Returns the response string or nil on error."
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
                        (< (- (float-time) start-time) 30))
              (accept-process-output nil 0.1))))
      (error
       (message "Elfgen LLM error: %s" err)))
    
    (when done
      (string-trim response))))

(defun elfgen--clean-response (response)
  "Clean markdown and other formatting from RESPONSE.
Strips code fences, leading/trailing whitespace, and markdown artifacts."
  (when (stringp response)
    (let ((cleaned response))
      ;; Remove markdown code fences
      (setq cleaned (replace-regexp-in-string "```\\(?:elisp\\)?\n?" "" cleaned))
      (setq cleaned (replace-regexp-in-string "```\n?" "" cleaned))
      ;; Remove leading/trailing whitespace
      (setq cleaned (string-trim cleaned))
      cleaned)))

(defun elfgen--handle-response (response input)
  "Handle LLM RESPONSE for INPUT."
  (let ((cleaned (elfgen--clean-response response)))
    (cond
     ;; Check if it's just a command name (single word, no parentheses)
     ((and (stringp cleaned)
           (string-match-p "^[a-z][a-z0-9-]*$" cleaned))
      (elfgen--verify-and-execute-command cleaned input))
     
     ;; Check if it's a function definition
     ((string-prefix-p "(defun" cleaned)
      (elfgen--validate-and-execute-function cleaned input))
     
     ;; Otherwise, treat as code to eval
     (t
      (elfgen--validate-and-eval cleaned input)))))

(defun elfgen--verify-and-execute-command (command-name input)
  "Verify COMMAND-NAME exists and execute it.
Retries up to `elfgen/max-verification-retries' times if verification fails.
INPUT is the original user request."
  (let ((cmd (intern-soft command-name))
        (retries 0))
    (cond
     ;; Command doesn't exist in Emacs
     ((or (null cmd) (not (commandp cmd)))
      (if (< retries elfgen/max-verification-retries)
          ;; Retry with LLM
          (progn
            (cl-incf retries)
            (message "Command '%s' doesn't exist. Asking LLM to try again (%d/%d)..." 
                     command-name retries elfgen/max-verification-retries)
            (let* ((prompt (format "The command '%s' doesn't exist in Emacs. 

User wants: %s

Please suggest a different existing command that accomplishes this, or generate a function if no single command exists.

Return ONLY the command name or function definition." command-name input))
                   (response (elfgen--call-llm prompt elfgen/gptel-preset-create)))
              (when response
                (elfgen--handle-response response input))))
        ;; All retries exhausted, fall back to generation
        (message "All verification attempts failed. Generating custom function...")
        (elfgen--fallback-generate input)))
     
     ;; Command exists - execute it
     (t
      (message "Executing command: %s" cmd)
      (call-interactively cmd)))))

(defun elfgen--validate-and-execute-function (code input)
  "Validate CODE syntax and execute it as a function definition.
INPUT is the original user request."
  (if elfgen/validate-generated-code
      (condition-case err
          (progn
            ;; Try to read/parse the code first
            (read code)
            ;; If successful, ask for confirmation then save and execute
            (if elfgen/auto-execute
                (elfgen--save-and-execute-function code input)
              (when (y-or-n-p (format "Execute this code?\n%s" code))
                (elfgen--save-and-execute-function code input))))
        (error
         (message "Invalid elisp syntax: %s" err)
         (when (y-or-n-p "Generated code has syntax errors. Edit manually? ")
           (elfgen--manual-edit-code code input))))
    ;; Validation disabled, just execute
    (elfgen--save-and-execute-function code input)))

(defun elfgen--validate-and-eval (code input)
  "Validate CODE syntax and evaluate it.
INPUT is the original user request."
  (if elfgen/validate-generated-code
      (condition-case err
          (let ((parsed (read code)))
            (if elfgen/auto-execute
                (progn
                  (eval parsed)
                  (message "Executed generated code"))
              (when (y-or-n-p (format "Execute this code?\n%s" (pp-to-string parsed)))
                (eval parsed))))
        (error
         (message "Invalid elisp syntax: %s" err)
         (when (y-or-n-p "Generated code has syntax errors. Edit manually? ")
           (elfgen--manual-edit-code code input))))
    ;; Validation disabled, just execute
    (if elfgen/auto-execute
        (progn
          (eval (read code))
          (message "Executed generated code"))
      (let ((parsed (read code)))
        (when (y-or-n-p (format "Execute this code?\n%s" (pp-to-string parsed)))
          (eval parsed))))))

(defun elfgen--manual-edit-code (code input)
  "Allow user to manually edit CODE before execution.
INPUT is the original user request."
  (with-current-buffer (get-buffer-create "*Elfgen - Edit Code*")
    (erase-buffer)
    (elisp-mode)
    (insert ";; Generated code for: " input "\n")
    (insert ";; Edit as needed, then C-c C-c to execute\n\n")
    (insert code)
    (goto-char (point-min))
    (display-buffer (current-buffer))
    (local-set-key (kbd "C-c C-c")
                   (lambda ()
                     (interactive)
                     (let ((code (buffer-substring-no-properties 
                                  (point-min) (point-max))))
                       (kill-buffer)
                       (elfgen--validate-and-eval code input))))
    (message "Edit code and press C-c C-c to execute")))

(defun elfgen--fallback-generate (input)
  "Fallback: explicitly request code generation for INPUT."
  (let* ((prompt (format "Generate an interactive elisp function for: %s\n\nUse name format: elfgen/descriptive-name\n\nReturn ONLY the complete function definition." input))
         (response (elfgen--call-llm prompt elfgen/gptel-preset-create)))
    (when response
      (elfgen--validate-and-execute-function response input))))

(defun elfgen--save-and-execute-function (code input)
  "Save generated CODE for INPUT and execute it.
CODE is the function definition. INPUT is the user's request."
  ;; Ensure storage file exists
  (unless (file-exists-p elfgen/storage-file)
    (make-directory (file-name-directory elfgen/storage-file) t)
    (with-temp-file elfgen/storage-file
      (insert ";;; elfgen-functions.el --- Generated Elfgen Functions -*- lexical-binding: t; -*-\n")
      (insert ";; Generated functions are stored here for future use.\n\n")
      (insert ";;; Generated Functions\n\n")))
  
  ;; Generate filename and function name
  (let* ((timestamp (format-time-string "%Y%m%d-%H%M%S"))
         (clean-name (elfgen--clean-prompt input))
         (truncated-name (if (> (length clean-name) 50)
                             (substring clean-name 0 50)
                           clean-name))
         (filename (format "%s-%s.el" timestamp truncated-name)))
    
    ;; Append to storage file
    (with-temp-buffer
      (insert-file-contents elfgen/storage-file)
      (goto-char (point-max))
      (insert "\n;;; Function: " input
              "\n;;; Generated: " (format-time-string "%Y-%m-%d %H:%M:%S")
              "\n"
              code
              "\n")
      (write-file elfgen/storage-file))
    
    (message "Saved to: %s" elfgen/storage-file)
    
    ;; Execute the function
    (condition-case err
        (progn
          ;; Define the function
          (eval (read code))
          ;; Extract function name and call it
          (let* ((func-name (cadr (read code)))
                 (func-sym (if (symbolp func-name) func-name (intern func-name))))
            (when (and func-sym (fboundp func-sym))
              (call-interactively func-sym)
              (message "Executed: %s" func-sym))))
      (error
       (message "Error loading function: %s" err)))))

(defun elfgen--clean-prompt (prompt)
  "Clean PROMPT for use in filename.
Returns lowercase alphanumeric + hyphens only."
  (let ((cleaned (downcase prompt)))
    ;; Keep only lowercase alphanumeric and spaces
    (setq cleaned (replace-regexp-in-string "[^a-z0-9 ]" "" cleaned))
    ;; Replace spaces with hyphens
    (setq cleaned (replace-regexp-in-string " +" "-" cleaned))
    ;; Collapse multiple hyphens
    (setq cleaned (replace-regexp-in-string "-+" "-" cleaned))
    ;; Trim hyphens from ends
    (string-trim cleaned "-")))

;;;###autoload
(defun elfgen (&optional input)
  "Run Elfgen with INPUT.
If INPUT is nil, prompt for it.
This is the main entry point for explicit Elfgen invocation."
  (interactive)
  (let ((input (or input (read-string "Elfgen: "))))
    (elfgen--process-request input)))

;;;###autoload
(defun elfgen-smart-m-x ()
  "Smart M-x that shows commands and offers Elfgen as a fallback.
When no command matches, offers to process the input through Elfgen."
  (interactive)
  (let* ((all-cmds (all-completions "" obarray #'commandp))
         (smart-table
          (lambda (string pred action)
            (cond
             ((eq action 'metadata)
              '(metadata (category . command)))
             ((eq action 'lambda) t)
             (t
              (let* ((input (if (minibufferp) (minibuffer-contents) string))
                     (cmds (all-completions string all-cmds))
                     (virt-entry (format "Elfgen: %s" input)))
                (append cmds (list virt-entry))))))))
    
    (let ((selection (completing-read 
                      "Smart M-x: " 
                      smart-table nil nil nil 
                      'extended-command-history)))
      (cond
       ;; 1. Elfgen fallback
       ((string-match "Elfgen: \\(.*\\)" selection)
        (let ((query (match-string 1 selection)))
          (if (or (not query) (string-empty-p query))
              (message "No input provided for Elfgen.")
            (elfgen--process-request query))))
       
       ;; 2. Real Command
       ((commandp (intern-soft selection))
        (let ((cmd (intern-soft selection)))
          (setq this-command cmd)
          (call-interactively cmd)))
       
       ;; 3. Fallback
       (t (message "No command found for '%s'" selection))))))

(provide 'elfgen-core)
;;; elfgen-core.el ends here
