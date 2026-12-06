# Security

## Data boundary

The plugin reads existing local application logins through provider collectors. It does not copy tokens, cookies, OAuth payloads, or session files into its configuration.

`~/.config/omarchy/agents/accounts.json` should contain labels and local profile paths only. Never place credentials in that file.

Generated usage records contain quota percentages, reset times, plan labels, and local activity totals. Treat `~/.local/state/omarchy/agents-usage/` as private machine data.

## Network access

Claude, Codex, Grok, Cursor, and Fireworks collectors may contact their provider's endpoints to retrieve authenticated usage. The plugin does not proxy those requests through a project-operated service.

Bundled Grok and Cursor requests reject HTTP redirects so an authenticated header cannot be forwarded to another origin.

## Reporting a vulnerability

Use GitHub's private security advisory form for this repository. Do not open a public issue containing credentials, local paths, usage records, or an exploitable proof of concept.
