;;; elfgen.el --- AI-Powered Command Discovery and Generation for Emacs -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Clay Harrison

;; Author: Clay Harrison
;; Version: 0.1.0
;; Package-Requires: ((emacs "28.1") (gptel "0.8.0"))
;; Keywords: convenience, tools, ai
;; URL: https://github.com/charrison/work_dotfiles/tree/master/doom/modules/completion/elfgen

;; This file is not part of GNU Emacs.

;; This program is free software: you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; Elfgen (Elisp Function Generation) is an intelligent assistant that enhances
;; Emacs's M-x command execution with AI-powered command discovery and code
;; generation.
;;
;; When you type something in M-x that doesn't match any existing command,
;; Elfgen interprets your intent and either:
;;
;; 1. Suggest an existing command that matches your intent
;; 2. Generate custom elisp code to accomplish more complex tasks
;; 3. Create reusable interactive functions saved for future use
;;
;; Usage:
;;
;;   (require 'elfgen)
;;   (elfgen-setup-presets)
;;   (global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)
;;
;; Then use M-x as normal. When there's no match, select the "Elfgen: <input>"
;; option to process your request through the LLM.
;;
;; You can also explicitly invoke Elfgen with:
;;
;;   M-x elfgen
;;
;; See README.org for full documentation.

;;; Code:

(require 'elfgen-core)
(require 'elfgen-gptel)
(require 'elfgen-storage)
(require 'elfgen-amend)
(require 'elfgen-workshop)

(when (featurep 'elfgen-index)
  (require 'elfgen-index))

;;;###autoload
(defun elfgen-setup-presets ()
  "Set up gptel presets for Elfgen.
This should be called after loading elfgen."
  (interactive)
  (elfgen-gptel-setup-presets))

;;;###autoload
(defun elfgen-install ()
  "Install Elfgen by adding it to the load path and enabling it.
This is a convenience function for first-time setup."
  (interactive)
  (let ((elfgen-dir (file-name-directory (or load-file-name buffer-file-name))))
    (add-to-list 'load-path elfgen-dir)
    (require 'elfgen)
    (elfgen-setup-presets)
    (global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)
    (message "Elfgen installed and enabled. M-x is now Elfgen-aware.")))

;;;###autoload
(declare-function elfgen-smart-m-x "elfgen-core")

(provide 'elfgen)
;;; elfgen.el ends here
