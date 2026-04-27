;;; config.example.el --- Example Elfgen configuration -*- lexical-binding: t; -*-

;;; Commentary:

;; Example configuration for Elfgen. Add this to your config.el or init.el

;;; Code:

;; Add elfgen to load path (adjust path as needed)
(add-to-list 'load-path "/path/to/elfgen")

;; Load elfgen
(require 'elfgen)

;; Set up gptel presets (required)
(elfgen-setup-presets)

;; Replace M-x with Elfgen-aware version
(global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)

;; Optional configuration

;; Auto-execute generated code (⚠️ use with caution - only with trusted LLM)
(setq elfgen/auto-execute nil)

;; Custom storage location (default: ~/.emacs.d/elfgen-functions.el)
(setq elfgen/storage-file "~/.emacs.d/elfgen-functions.el")

;; Verify commands before executing (default: t)
(setq elfgen/verify-commands t)

;; Max retries for command verification (default: 2)
(setq elfgen/max-verification-retries 2)

;; Validate generated code syntax (default: t)
(setq elfgen/validate-generated-code t)

;;; Example gptel backend configuration
;; You need at least one working gptel backend for Elfgen to function

;; Example: Ollama
;; (gptel-make-ollama "Ollama"
;;   :host "localhost:11434"
;;   :models '(qwen-coder-30b))

;; Example: OpenAI
;; (gptel-make-openai "OpenAI"
;;   :api-key "your-key"
;;   :models '(gpt-4))

;; Set the default backend
;; (setq gptel-default-backend "Ollama")

(provide 'config-example)
;;; config.example.el ends here
