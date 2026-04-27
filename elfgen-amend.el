;;; elfgen-amend.el --- Amendment workflow for Elfgen -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Clay Harrison

;; Author: Clay Harrison
;; Version: 0.1.0
;; Package-Requires: ((emacs "28.1") (gptel "0.8.0"))

;;; Commentary:

;; This file provides the amendment workflow for modifying existing
;; elfgen-generated functions.

;;; Code:

(require 'gptel)
(require 'elfgen-storage)

(defcustom elfgen-amend-include-history t
  "Whether to include previous amendment history when amending."
  :type 'boolean
  :group 'elfgen)

(defcustom elfgen-amend-max-history 3
  "Maximum number of previous amendments to include in context."
  :type 'integer
  :group 'elfgen)

;;;###autoload
(defun elfgen-amend (func-name)
  "Amend an existing function.
Works with workshop functions (elfgen/*) or any user-defined function.
FUNC-NAME is the function to amend."
  (interactive
   (list (completing-read "Amend function: "
                          (elfgen--collect-amendable-functions))))
  
  (let ((code (elfgen--get-function-code-anywhere func-name)))
    (if (null code)
        (user-error "Cannot find function '%s'" func-name)
      
      (let ((amendment (read-string
                        (format "Amendment for %s: " func-name))))
        (when (and code (not (string-empty-p amendment)))
          (let ((new-code (elfgen--generate-amendment
                           func-name code amendment nil)))
            (when new-code
              (if (string-prefix-p "elfgen/" func-name)
                  ;; Workshop function - replace in workshop
                  (elfgen--apply-amendment func-name code new-code amendment)
                ;; User function - insert in *scratch* or new buffer
                (elfgen--apply-amendment-user-function func-name code new-code amendment)))))))))

(defun elfgen--collect-amendable-functions ()
  "Collect all functions that can be amended.
Includes workshop functions and user-defined functions."
  (let (functions)
    ;; Add workshop functions
    (when (file-exists-p elfgen/storage-file)
      (setq functions (append functions
                              (mapcar #'car (elfgen-list-stored-functions)))))
    
    ;; Add user-defined functions (optional, could be filtered)
    ;; For now, just add elfgen/ prefixed ones from workshop
    functions))

(defun elfgen--get-function-code-anywhere (func-name)
  "Get code for FUNC-NAME from workshop or user config."
  ;; Try workshop first
  (let ((code (elfgen-get-function-code func-name)))
    (if code
        code
      ;; Try to find in user's loaded functions
      (when (functionp (intern-soft func-name))
        (let ((sym (intern-soft func-name)))
          (when (symbol-function sym)
            ;; Try to get source
            (let ((src (condition-case nil
                           (let ((buf (find-file-noselect (symbol-file sym))))
                             (with-current-buffer buf
                               (goto-char (point-min))
                               (when (search-forward (format "(defun %s" func-name) nil t)
                                 (backward-char)
                                 (forward-list 1)
                                 (buffer-substring-no-properties
                                  (match-beginning 0) (point)))))
                         (error nil))))
              (or src
                  ;; Fall back to printing the function
                  (pp-to-string (symbol-function sym))))))))))

;;;###autoload
(defun elfgen-amend-function (func-name)
  "Amend the function named FUNC-NAME.
FUNC-NAME should include the 'elfgen/' prefix."
  (interactive
   (list (completing-read
          "Amend function: "
          (mapcar #'car (elfgen-list-stored-functions)))))
  
  (let* ((code (elfgen-get-function-code func-name))
         (history (when elfgen-amend-include-history
                    (elfgen--get-amendment-history func-name)))
         (amendment (read-string
                     (format "Amendment for %s: " func-name))))
    
    (when (and code (not (string-empty-p amendment)))
      (let ((new-code (elfgen--generate-amendment
                       func-name code amendment history)))
        (when new-code
          (elfgen--apply-amendment func-name code new-code amendment))))))

;;;###autoload
(defun elfgen-amend-last ()
  "Amend the most recently generated function."
  (interactive)
  (elfgen-ensure-storage-file)
  
  (let ((latest (elfgen-get-latest-function)))
    (if latest
        (elfgen-amend-function (car latest))
      (user-error "No elfgen-generated functions found"))))

(defun elfgen--get-amendment-history (func-name)
  "Get amendment history for FUNC-NAME.
Returns a list of previous amendments."
  (let ((history nil)
        (storage (elfgen-get-storage-file)))
    
    (unless (file-exists-p storage)
      return nil)
    
    (with-temp-buffer
      (insert-file-contents storage)
      (goto-char (point-min))
      
      ;; Search for obsolete markers
      (while (re-search-forward
              (format ";; \\[obsolete version\\] %s" (regexp-quote func-name))
              nil t)
        (let ((context-start (point))
              (context-end nil))
          ;; Find next function or obsolete marker
          (when (or (re-search-forward "^(defun " nil t)
                    (re-search-forward ";; \\[obsolete version\\]" nil t))
            (backward-char)
            (setq context-end (point))
            (push (buffer-substring-no-properties context-start context-end)
                  history))))
    
    ;; Take only the most recent N amendments
    (when (> (length history) elfgen-amend-max-history)
      (setq history (cl-subseq history 0 elfgen-amend-max-history)))
    
    (nreverse history))))

(defun elfgen--generate-amendment (func-name original-code amendment history)
  "Generate amended code.
FUNC-NAME is the function name. ORIGINAL-CODE is the current code.
AMENDMENT is the user's request. HISTORY is previous amendments."
  (let* ((prompt (format "You are amending an existing Emacs Lisp function.

Function name: %s

Original function:
```elisp
%s
```

Amendment request: %s
%s

Generate the complete amended function. Maintain the same function name.
Return ONLY the function definition, nothing else."
                         func-name
                         original-code
                         amendment
                         (if history
                             (format "\n\nPrevious amendments:\n%s"
                                     (mapconcat #'identity history "\n---\n"))
                           "")))
         (response (elfgen--call-llm-amendment prompt)))
    
    (when response
      ;; Clean markdown from response
      (elfgen--clean-response response))))

(defun elfgen--call-llm-amendment (prompt)
  "Call LLM with PROMPT for amendment generation."
  (let ((response nil)
        (done nil))
    (condition-case err
        (progn
          (gptel-request (format "@%s\n%s" elfgen/gptel-preset-amend prompt)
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
       (message "Elfgen amendment error: %s" err)))
    
    (when done
      response)))

(defun elfgen--apply-amendment (func-name old-code new-code amendment)
  "Apply the amendment.
FUNC-NAME is the function name. OLD-CODE is the original.
NEW-CODE is the amended version. AMENDMENT is the user's request."
  (let ((context (list
                  (format "User request: %s" amendment)
                  (format "Amended on: %s" (format-time-string "%Y-%m-%d %H:%M:%S")))))
    
    ;; Mark old version as obsolete
    (elfgen-mark-function-obsolete func-name context)
    
    ;; Save new version
    (elfgen-save-function new-code func-name context)
    
    ;; Load the new function
    (eval (read new-code))
    
    (message "Amended %s successfully" func-name)))

(defun elfgen--apply-amendment-user-function (func-name old-code new-code amendment)
  "Apply amendment to a user-defined (non-workshop) function.
FUNC-NAME is the function name. OLD-CODE is the original.
NEW-CODE is the amended version. AMENDMENT is the user's request."
  (let ((buffer-name (format "*Elfgen - Amend %s*" func-name)))
    (with-current-buffer (get-buffer-create buffer-name)
      (erase-buffer)
      (elisp-mode)
      (insert ";; Amended function: " func-name "\n")
      (insert ";; Original amendment request: " amendment "\n")
      (insert ";; Generated: " (format-time-string "%Y-%m-%d %H:%M:%S") "\n")
      (insert ";;\n")
      (insert ";; Copy this to your config, replacing the old definition\n\n")
      (insert new-code)
      (goto-char (point-min))
      (display-buffer buffer-name))
    
    (message "Amended function in %s - copy to your config" buffer-name)))

(provide 'elfgen-amend)
;;; elfgen-amend.el ends here
