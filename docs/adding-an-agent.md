# Adding an agent

The panel never talks to Grok, Cursor, Codex, or anyone else. It only
renders JSON files in `~/.local/state/omarchy/agents-usage/usage/<id>.json`.
A new subscription is a collector that prints one of those files.

## 1. Write a collector

Name it `omarchy-agent-usage-<id>` (`<id>` is the record `id`, for example
`grok`). It must print one JSON object to stdout. Optional flags:

| Flag | Meaning |
|---|---|
| `--force` | ignore caches, hit the network |
| `--limits-only` | refresh rate limits / plan, skip walking session logs |
| `--write` | also write the record to the usage directory |

Install it executable at `~/.config/omarchy/agents/omarchy-agent-usage-<id>`.
The bundled updater prefers that directory over this plugin's collectors and
Omarchy's packaged collectors.

## 2. Record contract

```json
{
  "schemaVersion": 1,
  "id": "myagent",
  "name": "My Agent",
  "updatedAt": "2026-08-24T00:00:00Z",
  "ready": true,
  "hasLocalStats": false,
  "hasPromptStats": false,
  "scope": "account",
  "tierLabel": "Pro",
  "usageStatusText": "",
  "authHelpText": "",
  "limits": [
    {
      "label": "Weekly limit",
      "title": "Weekly",
      "percent": 0.42,
      "startsAt": "2026-08-18T00:00:00Z",
      "resetsAt": "2026-08-25T00:00:00Z"
    }
  ],
  "balance": null,
  "todayPrompts": 0,
  "todaySessions": 0,
  "todayTotalTokens": 0,
  "todayTokensByModel": {},
  "recentDays": [],
  "totalPrompts": 0,
  "totalSessions": 0,
  "activeDays": 0,
  "activeDates": [],
  "modelUsage": {}
}
```

Field notes:

- `id` is the file stem and settings key. Use lowercase without spaces.
- `percent` is the **used** fraction in `0..1` (0.42 means 42% used, 58% left).
- `title` is `Weekly` / `Monthly` (or any label). Session / 5-hour windows are
  shown as meters but **not** charted. Remaining charts start at 7-day windows.
- `startsAt` / `resetsAt` use ISO-8601. They drive even-burn pace and the
  leftover-vs-time chart. If `startsAt` is missing, a Weekly/Monthly title
  infers it from `resetsAt`.
- `scope`: `"account"` means stats are account-global (do not sum across
  synced machines). Omit or use another value for machine-local transcripts.
- `authHelpText` appears when the user needs to sign in. Leave it empty when
  `ready` is true.
- `balance` is an optional prepaid ledger `{ remaining, funded, spent, currency, estimated }`.

Do not put tokens, emails, or cookie values in the record. Percents and
plan names are enough.

## 3. Optional mark

For a contributed provider, add `assets/<id>.svg` to this repository. A
dark-on-light twin is `<id>-light.svg`. A user collector without a bundled
asset uses the generic agents glyph.

## 4. Remaining history (optional)

`history.py` appends leftover samples for `grok`, `cursor`, and
`codex` into `~/.local/state/omarchy/agents-usage/history/<id>.json`. To chart
another 7-day+ window, add its id to `AGENT_IDS` there and to the
`FileView` / `remainingHistory` map in `Main.qml` and `Panel.qml`.

## 5. Enable it

The collector is picked up on the next panel refresh (`r`, or the 15-minute
timer). To hide one:

```bash
omarchy bar set io.github.gmickel.agents-usage providers '{
  "grok": { "enabled": true },
  "cursor": { "enabled": true },
  "codex": { "enabled": false }
}' --json
```

The plugin ID is permanent: `io.github.gmickel.agents-usage`.

## Existing Claude or Codex account

Do not write another collector just to show a second Claude Code or Codex
configuration directory. Add it to `~/.config/omarchy/agents/accounts.json`
instead. See [Multiple account profiles](account-profiles.md).
