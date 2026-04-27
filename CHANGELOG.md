# Elfgen Changelog

All notable changes to this project will be documented in this file.

## [Unreleased]

### Changed
- Primary interface is now `elfgen-smart-m-x` (no mode required)
- Removed `elfgen-mode` and all advice on `execute-extended-command`
- Simplified to completion-framework agnostic design

## [0.1.0] - 2026-04-24

### Added
- Initial release of Elfgen
- Smart M-x with AI-powered command discovery (`elfgen-smart-m-x`)
- AI-powered elisp function generation
- Workshop workflow for testing and refining generated functions
- Amendment workflow (`elfgen-amend`, `elfgen-amend-last`)
- Gift functionality to migrate functions to your config (`elfgen-gift`)
- Completion framework agnostic design (works with Vertico, Helm, Ivy, or vanilla)

### Core Features
- LLM-powered command suggestion and code generation
- Function storage at `~/.emacs.d/elfgen-functions.el`
- Command verification with retry loop
- Code validation before execution
- Gptel preset system for customizable AI behavior
