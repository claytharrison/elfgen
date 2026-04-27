# Installation

Elfgen can be installed in several ways depending on your Emacs setup.

## Requirements

- **Emacs** 28.1+
- **gptel** 0.8.0+ (available on [MELPA](https://melpa.org/#/gptel))
- A working LLM backend (Ollama, OpenAI, etc.) configured via gptel

## Method 1: Manual Installation

1. Clone or copy the elfgen directory:
```bash
git clone https://github.com/charrison/work_dotfiles.git
```

2. Add to your config:
```elisp
(add-to-list 'load-path "/path/to/elfgen")
(require 'elfgen)
(elfgen-setup-presets)
(global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)
```

## Method 2: Using straight.el

```elisp
(straight-use-package
 '(elfgen :type git :host github :repo "charrison/work_dotfiles"
          :files ("doom/modules/completion/elfgen/*.el")))

(require 'elfgen)
(elfgen-setup-presets)
(global-set-key [remap execute-extended-command] #'elfgen-smart-m-x)
```

## Method 3: Using use-package

```elisp
(use-package elfgen
  :load-path "/path/to/elfgen"
  :config
  (elfgen-setup-presets)
  (global-set-key [remap execute-extended-command] #'elfgen-smart-m-x))
```

## Configure Your LLM Backend

Elfgen requires a working gptel backend. Here are common configurations:

### Ollama (Local)

```elisp
(require 'gptel)
(gptel-make-ollama "Ollama"
  :host "localhost:11434"
  :models '(qwen-coder-30b llava))
(setq gptel-default-backend "Ollama")
```

### OpenAI

```elisp
(require 'gptel)
(gptel-make-openai "OpenAI"
  :api-key "your-api-key"
  :models '(gpt-4 gpt-3.5-turbo))
(setq gptel-default-backend "OpenAI")
```

### Other Backends

gptel supports many backends including Anthropic, Google, Azure, and more. See the [gptel documentation](https://github.com/karthink/gptel).

## Verify Installation

After installation, verify Elfgen is working:

1. Restart Emacs or evaluate your config
2. Run `M-x elfgen-smart-m-x`
3. Type a test query like "split window"
4. You should see matching commands plus an "Elfgen:" option

## Troubleshooting

### "Cannot open load file: elfgen"

Make sure the elfgen directory is in your `load-path`:

```elisp
(add-to-list 'load-path "/path/to/elfgen")
```

### "Symbol's function definition is void: gptel-make-preset"

Make sure gptel is installed and loaded before elfgen:

```elisp
(require 'gptel)
(require 'elfgen)
```

### LLM backend not responding

Check that your gptel backend is properly configured:

```elisp
(gptel)  ; Test gptel directly
```

If gptel works but Elfgen doesn't, check that presets are set up:

```elisp
(elfgen-setup-presets)
```

### Generated code has syntax errors

This can happen with complex requests. Elfgen will:
1. Detect the error
2. Show you the code
3. Offer to let you edit it manually

You can also disable auto-execute to always review code first:

```elisp
(setq elfgen/auto-execute nil)
```

## Next Steps

- See [README.md](README.md) for usage documentation
- See [QUICKSTART.md](QUICKSTART.md) for a quick start guide
- Run `M-x elfgen` to try your first request
