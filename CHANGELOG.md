# Changelog

## Unreleased

- Run beside Omarchy's stock `omarchy.agents` panel instead of replacing it. The manifest no longer claims `clonedFrom: omarchy.agents`, so Omarchy's `SUPER + CTRL + X` opens the stock panel again; the README shows how to bind this one.
- Keep usage records and history in `~/.local/state/omarchy/agents-usage/`. The updater runs Omarchy's packaged collectors itself (two at a time, idle priority) because `omarchy-agent-usage-update` can only write to Omarchy's own directory, where the two updaters removed and showed each other's records. On upgrade, history moves across and the account records 0.1.x left in Omarchy's directory are removed once.
- Fix Codex usage refresh hanging on a live app-server stderr pipe after an RPC timeout. Read RPC frames with a deadline, clean up the child process, and bound collectors so one provider cannot freeze all account updates.
- Prevent collector children from retaining the updater lock after their parent exits. Report a busy forced refresh instead of silently succeeding.
- Mark old usage records as stale and hide quota windows after their reset time until fresh data arrives. Show incomplete refreshes in the panel.
- Hide the Claude authentication fallback prompt when authoritative usage is available, reported by @gmickel.

## 0.1.0 - 2026-09-01

- Publish a self-contained Omarchy plugin for Grok, Cursor, Claude Code, Codex, and Fireworks usage
- Add config-driven support for several Claude Code and Codex profiles
- Isolate profile caches so one account cannot reuse another account's quota response
- Add remaining-over-time charts and even-burn spend guidance
- Preserve user collector overrides and packaged-collector fallback
- Add account schema, security notes, migration guidance, and focused tests

The initial release builds on Songlairui's `omarchy-grok-cursor-usage` and Omarchy's first-party Agents widget. Thanks to their maintainers and contributors.
