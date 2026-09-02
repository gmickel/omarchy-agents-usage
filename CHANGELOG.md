# Changelog

## Unreleased

- Hide the Claude authentication fallback prompt when authoritative usage is available, reported by @gmickel.

## 0.1.0 - 2026-09-01

- Publish a self-contained Omarchy plugin for Grok, Cursor, Claude Code, Codex, and Fireworks usage
- Add config-driven support for several Claude Code and Codex profiles
- Isolate profile caches so one account cannot reuse another account's quota response
- Add remaining-over-time charts and even-burn spend guidance
- Preserve user collector overrides and packaged-collector fallback
- Add account schema, security notes, migration guidance, and focused tests

The initial release builds on Songlairui's `omarchy-grok-cursor-usage` and Omarchy's first-party Agents widget. Thanks to their maintainers and contributors.
