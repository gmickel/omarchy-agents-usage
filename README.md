# Agents Usage for Omarchy

![Agents Usage panel](preview.png)

One Omarchy bar panel for the AI coding subscriptions on your machine. It shows what remains, when each allowance resets, and whether the current spend rate will last until reset.

It supports:

- Grok Build and Cursor usage
- Claude Code and Codex, including several authenticated profiles
- Omarchy's packaged Claude, Codex, and Fireworks collectors
- Remaining-over-time charts for Grok, Cursor, and aggregate Codex quota windows
- Optional cross-machine aggregation of local token statistics

The plugin reads logins already held by each application. It does not copy credentials into its repository, config, usage records, or history files.

## Install

Requirements: Omarchy Quattro, Python 3, `jq`, and at least one supported signed-in application.

```bash
omarchy plugin add https://github.com/gmickel/omarchy-agents-usage.git --enable
```

The plugin runs beside Omarchy's stock `omarchy.agents` panel rather than replacing it. Each keeps its own usage records, so you can keep both in the bar or drop the stock one with `omarchy plugin disable omarchy.agents`.

Omarchy's `SUPER + CTRL + X` opens the stock panel. To open this one from the keyboard, add a binding to `~/.config/hypr/bindings.lua`, for example taking over that key and moving the stock panel to `SUPER + ALT + X`:

```lua
o.rebind("SUPER + CTRL + X", "Agents Usage", { panel = "io.github.gmickel.agents-usage" })
o.bind("SUPER + ALT + X", "Agents (Omarchy)", { panel = "omarchy.agents" })
```

The widget refreshes when it starts. Left-click its bar mark to open the panel, then press `r` for a forced refresh.

Refreshes bound each collector to 90 seconds so one stalled provider cannot block the rest. The panel flags stale records and hides expired quota windows until fresh limits arrive; it never assumes a reset means 100% remains. A failed refresh is reported in the panel.

## Multiple Claude and Codex accounts

Copy the example account file into user configuration:

```bash
mkdir -p ~/.config/omarchy/agents
cp ~/.config/omarchy/plugins/io.github.gmickel.agents-usage/examples/accounts.json \
  ~/.config/omarchy/agents/accounts.json
$EDITOR ~/.config/omarchy/agents/accounts.json
```

Each entry points at an existing Claude Code configuration directory or Codex home. The file stores labels and paths, not credentials.

```json
{
  "schemaVersion": 1,
  "accounts": {
    "claude-personal": {
      "provider": "claude",
      "name": "Claude personal",
      "configDir": "~/.claude"
    },
    "claude-work": {
      "provider": "claude",
      "name": "Claude work",
      "configDir": "~/.claude-work"
    },
    "codex-work": {
      "provider": "codex",
      "name": "Codex work",
      "configDir": "~/.codex-work"
    }
  }
}
```

Refresh after saving:

```bash
~/.config/omarchy/plugins/io.github.gmickel.agents-usage/collectors/run-usage-update --force
```

The first successful profile refresh replaces that provider's aggregate card. If every configured profile fails, the packaged aggregate remains available. Full schema and fallback behavior: [multiple account profiles](docs/account-profiles.md).

Coming from a copied `$USER.agents` widget or the installer-based Songlairui repository? Follow the [backup-first migration guide](docs/migration.md). It keeps the old widget available until the new panel has produced every expected account.

## Controls

| Control | Action |
|---|---|
| Left-click | Open or close the panel |
| Middle-click | Move to the next subscription |
| Right-click | Launch the agent picker |
| `j` / `k` | Scroll |
| `r` or Enter | Refresh |
| Tab | Move to the neighboring bar panel |
| Esc | Close |

The panel stacks every ready subscription. There are no tabs to hide the accounts below the fold.

## What the meters mean

Quota collectors report the used fraction. The panel converts that to the percentage left.

- The filled meter is the allowance remaining.
- The red tick is the even-burn target for the current point in the quota window.
- Reserve means the allowance should last past reset at the current spend rate.
- Deficit means the allowance is on course to run out early.

Five-hour session limits appear as meters. Remaining-over-time charts cover weekly or longer windows, where spend pace is useful.

## Providers and data sources

| Provider | Limits | Local activity |
|---|---|---|
| Claude Code | Omarchy's Claude collector and Anthropic OAuth usage | Claude transcripts, plus compatible local agent stores scanned by Omarchy |
| Codex | Bundled Codex collector using app-server RPC | Codex sessions, plus compatible local agent stores |
| Grok Build | Grok CLI proxy billing endpoints | No local activity scan |
| Cursor | Cursor's local signed-in application state | Local Cursor data exposed by the application |
| Fireworks | Omarchy's packaged collector | Fireworks billing and local records supported by Omarchy |

User collectors in `~/.config/omarchy/agents/` override the plugin's bundled collector with the same ID. Bundled collectors override the packaged aggregate collector. This gives users an escape hatch without modifying the cloned plugin.

## Settings

Open Omarchy's plugin settings or use `omarchy bar set` with the permanent plugin ID:

```bash
omarchy bar set io.github.gmickel.agents-usage refreshIntervalSec 300 --json
omarchy bar set io.github.gmickel.agents-usage remainingAxis cycle
```

Important settings:

| Setting | Default | Meaning |
|---|---:|---|
| `refreshIntervalSec` | `900` | Collector refresh interval |
| `remainingAxis` | `days` | Two-day chart or full quota cycle |
| `remainingStyle` | `logo-on-bar` | Bar mark and remaining-meter layout |
| `syncMode` | `Off` | Merge local activity snapshots from a shared folder |

Provider switches live in the plugin settings. A configured profile ID defaults to enabled even when it is absent from the initial manifest.

## Files written

| Path | Contents |
|---|---|
| `~/.config/omarchy/agents/accounts.json` | Optional profile labels and local paths |
| `~/.local/state/omarchy/agents-usage/usage/*.json` | Latest usage snapshots |
| `~/.local/state/omarchy/agents-usage/history/*.json` | Remaining-over-time samples |
| `~/.cache/omarchy/agent-profile-cache/<id>/` | Isolated per-profile collector cache |

Usage snapshots may reveal plan names, reset times, token totals, and spend pace. Keep them out of public repositories.

## Update

```bash
omarchy plugin update io.github.gmickel.agents-usage
```

Updates replace the plugin checkout. `accounts.json`, usage snapshots, history, and application credentials live outside that checkout and remain in place.

Upgrading from 0.1.x moves state out of Omarchy's own `~/.local/state/omarchy/agents/` directory: history moves on the first refresh, and the account records 0.1.x left there are removed once so the stock panel does not show them. Omarchy's own records there are untouched. See [docs/migration.md](docs/migration.md).

## Remove

```bash
omarchy plugin remove io.github.gmickel.agents-usage
```

The plugin manager restores the previous bar layout. Generated state is deliberately retained. To remove it too:

```bash
trash ~/.local/state/omarchy/agents-usage
trash ~/.cache/omarchy/agent-profile-cache
```

Leave `~/.local/state/omarchy/agents/` alone: it belongs to Omarchy's stock panel.

## Development

```bash
git clone https://github.com/gmickel/omarchy-agents-usage.git
cd omarchy-agents-usage
tests/run
```

For visual work, install a separate checkout or plugin ID. Do not edit `/usr/share/omarchy/`. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

This repository builds on several open-source projects:

- [Omarchy](https://github.com/omacom/omarchy), whose first-party `omarchy.agents` plugin defines the panel contract and supplied the original QML under MIT
- [Songlairui's omarchy-grok-cursor-usage](https://github.com/songlairui/omarchy-grok-cursor-usage), the direct foundation for the Grok, Cursor, Codex, charting, and pace work in this repository
- [CodexBar](https://github.com/steipete/CodexBar) by Peter Steinberger, which inspired the remaining-allowance and even-burn presentation
- [Simple Icons](https://simpleicons.org/), used for provider marks where noted in the source repository

Thanks to those maintainers and contributors for making the parts reusable. See [NOTICE.md](NOTICE.md) for the attribution record.

## License

MIT. See [LICENSE](LICENSE).
