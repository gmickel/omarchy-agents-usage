# Contributing

Bug reports and focused pull requests are welcome.

## Before changing code

- Keep credentials, usage snapshots, account files, and local profile paths out of commits.
- Preserve the stock Omarchy usage-record contract.
- Add a collector instead of adding provider-specific network code to QML.
- Keep the plugin self-contained. Marketplace installs clone this repository and do not run an external installer.

## Test

Run the full local gate (Node.js is used to execute the panel JavaScript tests):

```bash
tests/run
```

Changes with a visible effect also need a live Omarchy check. Use a separate plugin ID or isolated XDG directories so development cannot replace an active widget.

## Pull requests

Describe the behavior change, the files worth reviewing closely, and the exact verification performed. Keep commits narrow and use Conventional Commit subjects.

Provider additions should document their authentication source, network destinations, stored state, failure behavior, and removal path.
