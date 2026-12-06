#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/omarchy/bin" "$tmp/config/omarchy/agents"

cat >"$tmp/omarchy/bin/omarchy-agent-usage-lockprobe" <<'EOF'
#!/usr/bin/env bash
count_file="$LOCK_TEST_COUNT"
count=0
[[ ! -f $count_file ]] || count=$(<"$count_file")
printf '%s\n' "$((count + 1))" >"$count_file"
sleep 1
printf '{"ready":true,"limits":[]}'
EOF
chmod +x "$tmp/omarchy/bin/omarchy-agent-usage-lockprobe"

run=(env HOME="$tmp" XDG_CONFIG_HOME="$tmp/config" XDG_STATE_HOME="$tmp/state" OMARCHY_PATH="$tmp/omarchy" LOCK_TEST_COUNT="$tmp/count" bash "$root/collectors/run-usage-update")

"${run[@]}" lockprobe &
first_pid=$!
for _ in {1..50}; do
  [[ -f $tmp/state/omarchy/agents-usage/usage/.agents-usage-update.lock ]] && break
  sleep 0.02
done
"${run[@]}" lockprobe
wait "$first_pid"

[[ $(<"$tmp/count") == 1 ]]
echo "updater lock: pass"

# A wedged user collector must time out without blocking the next provider.
cat >"$tmp/config/omarchy/agents/omarchy-agent-usage-hung" <<'EOF'
#!/usr/bin/env bash
sleep 30
EOF
cat >"$tmp/config/omarchy/agents/omarchy-agent-usage-healthy" <<'EOF'
#!/usr/bin/env bash
[[ ! -e /proc/$$/fd/9 ]] || exit 1
printf '{"ready":true,"limits":[]}'
EOF
chmod +x "$tmp/config/omarchy/agents/omarchy-agent-usage-"*
if OMARCHY_AGENT_COLLECTOR_TIMEOUT=0.2s "${run[@]}" hung healthy; then
  echo 'hung collector was incorrectly reported as successful' >&2
  exit 1
fi
jq -e '.id == "healthy" and .ready' "$tmp/state/omarchy/agents-usage/usage/healthy.json" >/dev/null
# A subsequent update can acquire the lock normally.
"${run[@]}" healthy
