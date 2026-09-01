# Migrate from a copied Agents widget

Older installs of `omarchy-grok-cursor-usage` copied a `<username>.agents` directory into `~/.config/omarchy/plugins/` and installed collectors into `~/.config/omarchy/agents/`. Those files are not tied to the source repository, so `omarchy plugin update` cannot update them.

The new plugin is self-contained. Keep the old directory as rollback until the new panel has refreshed successfully.

## 1. Record the current layout

```bash
cp ~/.config/omarchy/shell.json ~/.config/omarchy/shell.json.before-agents-usage
```

If you use multiple profiles, keep `~/.config/omarchy/agents/accounts.json`. The new plugin reads the same file.

## 2. Install the new plugin

```bash
omarchy plugin add https://github.com/gmickel/omarchy-agents-usage.git
```

## 3. Switch the bar

Disable the copied widget and enable the new one through Omarchy's plugin settings, or run:

```bash
omarchy plugin disable "$USER.agents"
omarchy plugin enable io.github.gmickel.agents-usage
```

Press `r` in the new panel. Confirm every expected provider and account before removing anything.

## 4. Remove obsolete user collectors

The new updater still honors user collectors as overrides. Old copies therefore continue to win until removed. Compare them with the bundled files first:

```bash
diff -u \
  ~/.config/omarchy/agents/omarchy-agent-usage-grok \
  ~/.config/omarchy/plugins/io.github.gmickel.agents-usage/collectors/omarchy-agent-usage-grok
```

Move obsolete collector copies and per-account wrapper symlinks to Trash only after the new panel works. Keep `accounts.json`.

## Roll back

```bash
omarchy plugin disable io.github.gmickel.agents-usage
omarchy plugin enable "$USER.agents"
cp ~/.config/omarchy/shell.json.before-agents-usage ~/.config/omarchy/shell.json
```

The plugin and the copied widget use the same usage-state directory. Switching the bar does not discard usage snapshots or history.
