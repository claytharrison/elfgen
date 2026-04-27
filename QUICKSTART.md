# Quick Start

## Installation

```elisp
;; Add to your config
(add-to-list 'load-path "/path/to/elfgen")
(require 'elfgen)
(elfgen-setup-presets)

;; Replace M-x with Elfgen-aware version
(global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)
```

## Usage

Once installed, use `M-x` as normal:

1. **Type your command** - matching commands appear
2. **No match?** - Select "Elfgen: <your-input>" from completions
3. **AI processes** - LLM suggests existing command or generates code

### Explicit Invocation

You can also explicitly invoke Elfgen:

```
M-x elfgen RET <your request>
```

## Examples

### Example 1: Simple Command
```
M-x
Type: "split window three"
Result: Select "Elfgen: split window three" → LLM suggests split-window-below twice
```

### Example 2: Generated Function
```
M-x
Type: "resize all windows equally and open agenda in middle"
Result: LLM generates custom function, saves to workshop
```

### Example 3: Amend Generated Function
```
M-x elfgen-amend-last
Type: "add error handling for small windows"
Result: Function updated with validation
```

## Configuration

```elisp
(require 'elfgen)
(elfgen-setup-presets)

;; Optional: Auto-execute (use with caution!)
(setq elfgen/auto-execute nil)

;; Optional: Custom storage
(setq elfgen/storage-file "~/.emacs.d/elfgen-functions.el")

;; Replace M-x
(global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)
```

## Next Steps

- See [README.md](README.md) for full documentation
- Use `M-x elfgen-list-workshop` to see generated functions
- Use `M-x elfgen-gift` to save polished functions to your config
