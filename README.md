# Elfgen - AI-Powered Command Discovery and Generation for Emacs

Elfgen (Elisp Function Generation) is a dirty hack that enhances Emacs's M-x command execution with AI-powered command discovery and code generation.

## Human Introduction
Hi, this entire repo is AI slop from Qwen 3.5 397b, completed over the course of an hour or two. I thought it would be pretty cool if I could just have an llm - a little elf - on tap to do whatever slightly complicated or annoying elisp thing I want or forgot the name of, but I also wanted it to be available from M-x, like every other thing I quickly reach for in Emacs.

I have not done extensive testing, I am not an experienced elisp developer, and I will probably not maintain this repo except to squash bugs that I come across during my own usage of `elfgen`. Taking a page out of the `pi-agent` playbook, I suggest you use/extend a fork of elfgen to maintain itself.

I've put a little bit of thought into the design though. I figured it would probably be handy to have the things I want to do with Emacs automatically saved in case I want to add them to my configuration. Elfgen has a `workshop` where your elf stores all the toys you build together. If you, as Santa, deem them worthy, you can `elfgen-gift` them to yourself - this wraps them up (changes the `elfgen/` prefix to your own (`my/` or your initials or whatever)) and sticks them in your config. At the moment it just appends them to an `.el` file but I want to have the option to generate the `--gift` function using `elfgen` itself, so that more complicated or personalized situations like literate configurations can be handled arbitrarily. I could implement that right now I guess but I just want to get this up first so I can point at a github link from my config.

Everything else here is written by the bot.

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

