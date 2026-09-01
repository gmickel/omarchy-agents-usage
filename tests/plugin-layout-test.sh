#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
plugin_id="io.github.gmickel.agents-usage"

jq -e --arg id "$plugin_id" '
  .schemaVersion == 1 and
  .id == $id and
  .kinds == ["bar-widget"] and
  .entryPoints.barWidget == "Panel.qml" and
  .omarchy.clonedFrom == "omarchy.agents"
' "$root/manifest.json" >/dev/null

grep -Fq "moduleName: \"$plugin_id\"" "$root/Panel.qml"
grep -Fq "ipcTarget: \"$plugin_id\"" "$root/Panel.qml"
grep -Fq 'return dir + "/collectors/run-usage-update"' "$root/Main.qml"
! grep -Rqs 'yourname.agents' "$root" --exclude-dir=.git
! grep -Fq '/.config/omarchy/agents/run-usage-update' "$root/Main.qml"

for path in Agent.qml Main.qml Panel.qml history.py collectors/run-usage-update collectors/account-profile-collector.py; do
  [[ -f "$root/$path" ]]
done

echo "plugin layout: pass"
