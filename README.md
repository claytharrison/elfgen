# Elfgen - AI-Powered Command Discovery and Generation

Elfgen (Elisp Function Generation) is an intelligent assistant that enhances Emacs's M-x command execution with AI-powered command discovery and code generation.

## Features

- **Smart command discovery**: When you type something that doesn't match any existing command, Elfgen suggests existing commands or generates custom elisp code
- **AI-powered generation**: Generate reusable interactive functions for complex tasks
- **Completion framework agnostic**: Works with Vertico, Helm, Ivy, or vanilla Emacs
- **Workshop workflow**: Generated functions live in a staging area where they can be tested and refined before being saved to your config

## Quick Start

```elisp
;; Add to your config
(add-to-list 'load-path "/path/to/elfgen")
(require 'elfgen)
(elfgen-setup-presets)

;; Replace M-x with Elfgen-aware version
(global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)
```

That's it! Now when you use `M-x`:
- Type normally - matching commands appear
- No match? Select "Elfgen: <your-input>" to process through AI
- Or explicitly invoke with `M-x elfgen`

## Example Usage

```
M-x
Type: "split window three ways"
Completion shows: [split-window-below, split-window-right, ..., Elfgen: split window three ways]
Select: Elfgen: split window three ways
→ LLM suggests or generates code to split window into three sections
```

## Configuration

```elisp
(require 'elfgen)
(elfgen-setup-presets)

;; Optional: Auto-execute generated code (use with caution)
(setq elfgen/auto-execute nil)

;; Optional: Custom storage location
(setq elfgen/storage-file "~/.emacs.d/elfgen-functions.el")

;; Replace M-x
(global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)
```

## Commands

| Command | Description |
|---------|-------------|
| `M-x elfgen-smart-m-x` | Smart M-x with Elfgen fallback (bind this to M-x) |
| `M-x elfgen` | Explicitly invoke Elfgen |
| `M-x elfgen-amend` | Amend an existing generated function |
| `M-x elfgen-amend-last` | Amend the most recently generated function |
| `M-x elfgen-list-workshop` | List all functions in the workshop |
| `M-x elfgen-gift` | Gift a function from workshop to your config |

## Dependencies

- **Required**: 
  - Emacs 28.1+
  - [gptel](https://github.com/karthink/gptel) 0.8.0+

- **Optional**:
  - Any completion framework (Vertico, Helm, Ivy) - works without

## Installation

### Manual

```elisp
(add-to-list 'load-path "/path/to/elfgen")
(require 'elfgen)
(elfgen-setup-presets)
(global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)
```

### Using straight.el

```elisp
(straight-use-package
 '(elfgen :type git :host github :repo "charrison/work_dotfiles"
          :files ("doom/modules/completion/elfgen/*.el")))
```

### Using use-package

```elisp
(use-package elfgen
  :load-path "/path/to/elfgen"
  :config
  (elfgen-setup-presets)
  (global-set-key [remap execute-extended-command] #'elfgen-smart-m-x))
```

## The Workshop

Generated functions live in "the workshop" (default: `~/.emacs.d/elfgen-functions.el`). Here they can be:
- Tested and refined via `M-x elfgen-amend`
- Amended with version history (obsolete versions preserved)
- "Gifted" to your config with `M-x elfgen-gift`

When a function is polished and ready for permanent use, `elfgen-gift` migrates it from the workshop to your config, renaming it with your personal prefix (e.g., `cth/` or `my/`).

## How It Works

1. You type `M-x` and start typing your intent
2. If commands match, select one normally
3. If no match (or you want AI help), select "Elfgen: <your-input>"
4. Elfgen's LLM determines:
   - **Existing command**: Suggests a command that does what you want
   - **Generated code**: Creates custom elisp for complex tasks
5. Generated functions are saved to the workshop for reuse

## Security

⚠️ **Auto-execute warning**: When `elfgen/auto-execute` is non-nil, generated code runs without confirmation. Only enable with trusted LLM backends.

The default (safe) mode always shows generated code and asks for confirmation before execution.

## License

GPL-3.0-or-later

## Author

Clay Harrison
